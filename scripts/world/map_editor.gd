class_name MapEditorController
extends Node3D

enum ToolMode { ROAD, PROP, ERASER }
enum RoadDrawMode { CURVED_ARC, FREE_SPLINE }

const MAX_UNDO_STEPS: int = 40
const ROAD_SNAP_RADIUS: float = 14.0

var is_active: bool = false
var _undo_stack: Array[Dictionary] = []
var _redo_stack: Array[Dictionary] = []
var _btn_undo: Button = null
var _btn_redo: Button = null
var _tool_mode: ToolMode = ToolMode.ROAD
var _world: Node3D = null
var _peninsula: PeninsulaData = null
var _prev_cam: Camera3D = null

var _editor_cam: Camera3D = null
var _cam_yaw: float = 0.0
var _cam_pitch: float = -0.66
var _orbiting: bool = false

var _selected_road_id: String = ""
var _selected_pt_idx: int = -1
var _dragging_pt_idx: int = -1
var _drag_dirty_rect: Rect2 = Rect2()
var _road_width_updating: bool = false
var _pending_terrain_bake: bool = false
var _pending_nature_bake: bool = false
var _road_draw_mode: RoadDrawMode = RoadDrawMode.CURVED_ARC
var _snap_to_roads: bool = true
var _arc_stage: int = 0 # 0=pick start, 1=pick bend guide, 2=pick curve end
var _arc_start_pos: Vector3 = Vector3.ZERO
var _arc_bend_pos: Vector3 = Vector3.ZERO
var _last_snap_info: Dictionary = {"snapped": false}
var _midpoint_positions: Array[Vector3] = []

var _selected_prop_kind: String = "tree_pine"
var _brush_mode: bool = false
var _brush_radius: float = 12.0
var _brush_spacing: float = 6.0
var _prop_scale: float = 1.25
var _prop_yaw_deg: float = 0.0
var _avoid_roads: bool = true
var _eraser_radius: float = 10.0
var _painting_stroke: bool = false
var _last_stroke_pos: Vector3 = Vector3(99999.0, 0.0, 99999.0)
var _last_hit_pos: Vector3 = Vector3.ZERO
var _has_hit: bool = false

var _handles_root: Node3D = null
var _preview_line_mi: MeshInstance3D = null
var _preview_line_mesh: ImmediateMesh = null
var _preview_ribbon_mi: MeshInstance3D = null
var _preview_ribbon_mesh: ImmediateMesh = null
var _preview_ribbon_mat: StandardMaterial3D = null
var _snap_ring: MeshInstance3D = null
var _cursor_ring: MeshInstance3D = null
var _cursor_ring_mat: StandardMaterial3D = null
var _handle_mat_normal: StandardMaterial3D = null
var _handle_mat_selected: StandardMaterial3D = null
var _handle_mat_midpoint: StandardMaterial3D = null
var _handle_sphere_mesh: SphereMesh = null
var _handle_midpoint_mesh: SphereMesh = null

var _ui_layer: CanvasLayer = null
var _side_panel: Control = null
var _btn_tool_road: Button = null
var _btn_tool_prop: Button = null
var _btn_tool_eraser: Button = null
var _road_panel: VBoxContainer = null
var _prop_panel: VBoxContainer = null
var _eraser_panel: VBoxContainer = null
var _road_selector: OptionButton = null
var _btn_surf_asphalt: Button = null
var _btn_surf_dirt: Button = null
var _btn_draw_arc: Button = null
var _btn_draw_spline: Button = null
var _btn_cancel_arc: Button = null
var _chk_snap: CheckBox = null
var _arc_step_label: Label = null
var _width_slider: HSlider = null
var _width_label: Label = null
var _pt_info_label: Label = null
var _prop_buttons: Dictionary = {}
var _btn_single: Button = null
var _btn_brush: Button = null
var _radius_slider: HSlider = null
var _radius_label: Label = null
var _spacing_slider: HSlider = null
var _spacing_label: Label = null
var _scale_slider: HSlider = null
var _scale_label: Label = null
var _yaw_slider: HSlider = null
var _yaw_label: Label = null
var _chk_avoid: CheckBox = null
var _eraser_slider: HSlider = null
var _eraser_label: Label = null
var _status_label: Label = null

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(world_node: Node3D) -> void:
	_world = world_node
	_peninsula = world_node.get("peninsula") as PeninsulaData
	_rng.seed = 94066
	_init_visual_helpers()
	_build_ui()
	_select_first_road()
	_set_ui_visible(false)


func _init_visual_helpers() -> void:
	_editor_cam = Camera3D.new()
	_editor_cam.name = "MapEditorCamera"
	_editor_cam.fov = 60.0
	_editor_cam.far = 2200.0
	_editor_cam.near = 0.3
	add_child(_editor_cam)

	_handles_root = Node3D.new()
	_handles_root.name = "RoadHandles"
	_handles_root.visible = false
	add_child(_handles_root)

	_handle_sphere_mesh = SphereMesh.new()
	_handle_sphere_mesh.radius = 1.05
	_handle_sphere_mesh.height = 2.10
	_handle_sphere_mesh.radial_segments = 10
	_handle_sphere_mesh.rings = 5

	_handle_mat_normal = StandardMaterial3D.new()
	_handle_mat_normal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_handle_mat_normal.albedo_color = Color(1.0, 0.66, 0.24)
	_handle_mat_normal.render_priority = 4

	_handle_mat_selected = StandardMaterial3D.new()
	_handle_mat_selected.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_handle_mat_selected.albedo_color = Color(0.28, 0.96, 0.92)
	_handle_mat_selected.render_priority = 5

	_handle_midpoint_mesh = SphereMesh.new()
	_handle_midpoint_mesh.radius = 0.65
	_handle_midpoint_mesh.height = 1.30
	_handle_midpoint_mesh.radial_segments = 8
	_handle_midpoint_mesh.rings = 4

	_handle_mat_midpoint = StandardMaterial3D.new()
	_handle_mat_midpoint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_handle_mat_midpoint.albedo_color = Color(0.98, 0.92, 0.72)
	_handle_mat_midpoint.render_priority = 4

	_preview_line_mesh = ImmediateMesh.new()
	_preview_line_mi = MeshInstance3D.new()
	_preview_line_mi.name = "RoadPreviewLine"
	_preview_line_mi.mesh = _preview_line_mesh
	var lmat: StandardMaterial3D = StandardMaterial3D.new()
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.albedo_color = Color(1.0, 0.80, 0.34)
	lmat.render_priority = 3
	_preview_line_mi.material_override = lmat
	_preview_line_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_preview_line_mi.visible = false
	add_child(_preview_line_mi)

	_preview_ribbon_mesh = ImmediateMesh.new()
	_preview_ribbon_mat = StandardMaterial3D.new()
	_preview_ribbon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_preview_ribbon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_preview_ribbon_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_preview_ribbon_mat.albedo_color = Color(0.28, 0.96, 0.88, 0.42)
	_preview_ribbon_mat.render_priority = 4
	_preview_ribbon_mi = MeshInstance3D.new()
	_preview_ribbon_mi.name = "RoadPreviewRibbon"
	_preview_ribbon_mi.mesh = _preview_ribbon_mesh
	_preview_ribbon_mi.material_override = _preview_ribbon_mat
	_preview_ribbon_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_preview_ribbon_mi.visible = false
	add_child(_preview_ribbon_mi)

	var snap_torus: TorusMesh = TorusMesh.new()
	snap_torus.inner_radius = 2.15
	snap_torus.outer_radius = 2.75
	snap_torus.rings = 24
	snap_torus.ring_segments = 6
	var snap_mat: StandardMaterial3D = StandardMaterial3D.new()
	snap_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	snap_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	snap_mat.albedo_color = Color(0.24, 0.98, 0.72, 0.92)
	snap_mat.render_priority = 5
	_snap_ring = MeshInstance3D.new()
	_snap_ring.name = "RoadSnapRing"
	_snap_ring.mesh = snap_torus
	_snap_ring.material_override = snap_mat
	_snap_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_snap_ring.visible = false
	add_child(_snap_ring)

	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.90
	torus.outer_radius = 1.00
	torus.rings = 28
	torus.ring_segments = 6
	_cursor_ring_mat = StandardMaterial3D.new()
	_cursor_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cursor_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cursor_ring_mat.albedo_color = Color(1.0, 0.72, 0.26, 0.90)
	_cursor_ring_mat.render_priority = 4

	_cursor_ring = MeshInstance3D.new()
	_cursor_ring.name = "EditorCursorRing"
	_cursor_ring.mesh = torus
	_cursor_ring.material_override = _cursor_ring_mat
	_cursor_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cursor_ring.visible = false
	add_child(_cursor_ring)


func _make_panel_style(bg: Color, border: Color, corner: int = 6) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = corner
	sb.corner_radius_top_right = corner
	sb.corner_radius_bottom_left = corner
	sb.corner_radius_bottom_right = corner
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb


func _make_button(label_text: String, min_w: float = 0.0) -> Button:
	var b: Button = Button.new()
	b.text = label_text
	b.focus_mode = Control.FOCUS_NONE
	if min_w > 0.0:
		b.custom_minimum_size = Vector2(min_w, 30.0)
	else:
		b.custom_minimum_size = Vector2(0.0, 30.0)
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", Color(0.96, 0.92, 0.84))
	b.add_theme_stylebox_override("normal", _make_panel_style(Color(0.15, 0.16, 0.18, 0.95), Color(0.36, 0.31, 0.24), 4))
	b.add_theme_stylebox_override("hover", _make_panel_style(Color(0.24, 0.22, 0.19, 0.98), Color(0.96, 0.66, 0.28), 4))
	b.add_theme_stylebox_override("pressed", _make_panel_style(Color(0.42, 0.27, 0.12, 0.98), Color(1.0, 0.72, 0.30), 4))
	return b


func _set_btn_highlight(btn: Button, active: bool) -> void:
	if btn == null:
		return
	if active:
		btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.50, 0.31, 0.12, 0.98), Color(1.0, 0.74, 0.32), 4))
		btn.add_theme_color_override("font_color", Color(1.0, 0.97, 0.90))
	else:
		btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.15, 0.16, 0.18, 0.95), Color(0.36, 0.31, 0.24), 4))
		btn.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80))


func _make_label(txt: String, font_sz: int = 12, col: Color = Color(0.93, 0.89, 0.80)) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", col)
	return l


func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "MapEditorUI"
	_ui_layer.layer = 15
	add_child(_ui_layer)

	var top_bar: PanelContainer = PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 10.0
	top_bar.offset_right = -10.0
	top_bar.offset_top = 10.0
	top_bar.offset_bottom = 52.0
	top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.10, 0.12, 0.93), Color(0.56, 0.42, 0.24), 6))
	_ui_layer.add_child(top_bar)

	var top_hbox: HBoxContainer = HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 6)
	top_bar.add_child(top_hbox)

	var title_lbl: Label = _make_label("MAP DESIGNER", 13, Color(1.0, 0.72, 0.32))
	top_hbox.add_child(title_lbl)

	var sep1: VSeparator = VSeparator.new()
	top_hbox.add_child(sep1)

	_btn_tool_road = _make_button("[1] Roads", 84.0)
	_btn_tool_road.pressed.connect(func() -> void: set_tool_mode(ToolMode.ROAD))
	top_hbox.add_child(_btn_tool_road)

	_btn_tool_prop = _make_button("[2] Props", 92.0)
	_btn_tool_prop.pressed.connect(func() -> void: set_tool_mode(ToolMode.PROP))
	top_hbox.add_child(_btn_tool_prop)

	_btn_tool_eraser = _make_button("[3] Eraser", 82.0)
	_btn_tool_eraser.pressed.connect(func() -> void: set_tool_mode(ToolMode.ERASER))
	top_hbox.add_child(_btn_tool_eraser)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hbox.add_child(spacer)

	_btn_undo = _make_button("Undo", 62.0)
	_btn_undo.tooltip_text = "Undo [Ctrl+Z]"
	_btn_undo.pressed.connect(func() -> void: undo())
	top_hbox.add_child(_btn_undo)

	_btn_redo = _make_button("Redo", 62.0)
	_btn_redo.tooltip_text = "Redo [Ctrl+Y]"
	_btn_redo.pressed.connect(func() -> void: redo())
	top_hbox.add_child(_btn_redo)

	var btn_tp: Button = _make_button("TP Car", 68.0)
	btn_tp.tooltip_text = "Teleport Car To Camera Focus"
	btn_tp.pressed.connect(_teleport_car_to_cam_focus)
	top_hbox.add_child(btn_tp)

	var btn_bake: Button = _make_button("Bake [B]", 78.0)
	btn_bake.pressed.connect(_bake_world_full)
	top_hbox.add_child(btn_bake)

	var btn_map: Button = _make_button("Map [Tab]", 78.0)
	btn_map.pressed.connect(_toggle_paper_map)
	top_hbox.add_child(btn_map)

	var btn_save: Button = _make_button("Save [Ctrl+S]", 96.0)
	btn_save.pressed.connect(func() -> void: _save_map_action())
	top_hbox.add_child(btn_save)

	var btn_reload: Button = _make_button("Reload", 60.0)
	btn_reload.pressed.connect(_reload_map_action)
	top_hbox.add_child(btn_reload)

	var btn_reset: Button = _make_button("Reset", 54.0)
	btn_reset.pressed.connect(_reset_map_action)
	top_hbox.add_child(btn_reset)

	var btn_exit: Button = _make_button("Drive [F4]", 88.0)
	btn_exit.pressed.connect(func() -> void: set_editor_active(false))
	top_hbox.add_child(btn_exit)

	# Left sidebar panel
	var side_panel: PanelContainer = PanelContainer.new()
	_side_panel = side_panel
	side_panel.anchor_top = 0.0
	side_panel.anchor_bottom = 1.0
	side_panel.offset_left = 10.0
	side_panel.offset_right = 278.0
	side_panel.offset_top = 60.0
	side_panel.offset_bottom = -42.0
	side_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	side_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.10, 0.12, 0.91), Color(0.45, 0.35, 0.22), 6))
	_ui_layer.add_child(side_panel)

	var side_scroll: ScrollContainer = ScrollContainer.new()
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_panel.add_child(side_scroll)

	var side_vbox: VBoxContainer = VBoxContainer.new()
	side_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_vbox.add_theme_constant_override("separation", 8)
	side_scroll.add_child(side_vbox)

	_build_road_sidebar(side_vbox)
	_build_prop_sidebar(side_vbox)
	_build_eraser_sidebar(side_vbox)

	# Bottom status bar
	var bot_bar: PanelContainer = PanelContainer.new()
	bot_bar.anchor_left = 0.0
	bot_bar.anchor_right = 1.0
	bot_bar.anchor_top = 1.0
	bot_bar.anchor_bottom = 1.0
	bot_bar.offset_left = 10.0
	bot_bar.offset_right = -10.0
	bot_bar.offset_top = -36.0
	bot_bar.offset_bottom = -8.0
	bot_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bot_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.09, 0.11, 0.92), Color(0.42, 0.33, 0.20), 5))
	_ui_layer.add_child(bot_bar)

	_status_label = _make_label("Ready", 11, Color(0.88, 0.84, 0.74))
	bot_bar.add_child(_status_label)

	_update_tool_ui()
	_update_road_draw_mode_ui()
	_update_undo_buttons()


func _build_road_sidebar(parent: VBoxContainer) -> void:
	_road_panel = VBoxContainer.new()
	_road_panel.add_theme_constant_override("separation", 6)
	parent.add_child(_road_panel)

	_road_panel.add_child(_make_label("ROAD EDITOR", 13, Color(1.0, 0.72, 0.32)))
	_road_panel.add_child(_make_label("Select Active Road:", 11, Color(0.80, 0.78, 0.72)))

	_road_selector = OptionButton.new()
	_road_selector.focus_mode = Control.FOCUS_NONE
	_road_selector.custom_minimum_size = Vector2(0.0, 30.0)
	_road_selector.item_selected.connect(_on_road_selected)
	_road_panel.add_child(_road_selector)

	var new_row: HBoxContainer = HBoxContainer.new()
	new_row.add_theme_constant_override("separation", 6)
	_road_panel.add_child(new_row)

	var btn_new_asp: Button = _make_button("+ Asphalt", 0.0)
	btn_new_asp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_new_asp.pressed.connect(func() -> void: _create_empty_road("asphalt"))
	new_row.add_child(btn_new_asp)

	var btn_new_dirt: Button = _make_button("+ Dirt", 0.0)
	btn_new_dirt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_new_dirt.pressed.connect(func() -> void: _create_empty_road("dirt"))
	new_row.add_child(btn_new_dirt)

	var btn_del_road: Button = _make_button("Delete Selected Road", 0.0)
	btn_del_road.pressed.connect(_delete_selected_road)
	_road_panel.add_child(btn_del_road)

	_road_panel.add_child(_make_label("Draw Mode:", 11, Color(0.80, 0.78, 0.72)))
	var draw_row: HBoxContainer = HBoxContainer.new()
	draw_row.add_theme_constant_override("separation", 6)
	_road_panel.add_child(draw_row)

	_btn_draw_arc = _make_button("Curved Arc", 0.0)
	_btn_draw_arc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_draw_arc.pressed.connect(func() -> void: _set_road_draw_mode(RoadDrawMode.CURVED_ARC))
	draw_row.add_child(_btn_draw_arc)

	_btn_draw_spline = _make_button("Free Spline", 0.0)
	_btn_draw_spline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_draw_spline.pressed.connect(func() -> void: _set_road_draw_mode(RoadDrawMode.FREE_SPLINE))
	draw_row.add_child(_btn_draw_spline)

	_chk_snap = CheckBox.new()
	_chk_snap.text = "Snap & Auto-Connect Roads"
	_chk_snap.button_pressed = _snap_to_roads
	_chk_snap.focus_mode = Control.FOCUS_NONE
	_chk_snap.add_theme_font_size_override("font_size", 11)
	_chk_snap.toggled.connect(func(on: bool) -> void: _snap_to_roads = on)
	_road_panel.add_child(_chk_snap)

	_arc_step_label = _make_label("Step 1/3: Click start (snaps to roads)", 11, Color(0.38, 0.96, 0.84))
	_arc_step_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_road_panel.add_child(_arc_step_label)

	_btn_cancel_arc = _make_button("Cancel Bend [Esc]", 0.0)
	_btn_cancel_arc.visible = false
	_btn_cancel_arc.pressed.connect(_cancel_arc_bend)
	_road_panel.add_child(_btn_cancel_arc)

	_road_panel.add_child(_make_label("Surface Type:", 11, Color(0.80, 0.78, 0.72)))
	var surf_row: HBoxContainer = HBoxContainer.new()
	surf_row.add_theme_constant_override("separation", 6)
	_road_panel.add_child(surf_row)

	_btn_surf_asphalt = _make_button("Asphalt", 0.0)
	_btn_surf_asphalt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_surf_asphalt.pressed.connect(func() -> void: _set_active_road_surface("asphalt"))
	surf_row.add_child(_btn_surf_asphalt)

	_btn_surf_dirt = _make_button("Dirt", 0.0)
	_btn_surf_dirt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_surf_dirt.pressed.connect(func() -> void: _set_active_road_surface("dirt"))
	surf_row.add_child(_btn_surf_dirt)

	_width_label = _make_label("Road Width: 9.0 m", 11)
	_road_panel.add_child(_width_label)
	_width_slider = HSlider.new()
	_width_slider.min_value = 5.0
	_width_slider.max_value = 14.0
	_width_slider.step = 0.2
	_width_slider.value = 9.0
	_width_slider.focus_mode = Control.FOCUS_NONE
	_width_slider.drag_started.connect(func() -> void: _push_undo_state("Road Width"))
	_width_slider.value_changed.connect(_on_road_width_changed)
	_road_panel.add_child(_width_slider)

	var sep: HSeparator = HSeparator.new()
	_road_panel.add_child(sep)

	_pt_info_label = _make_label("Control Point: None", 11, Color(0.45, 0.92, 0.88))
	_road_panel.add_child(_pt_info_label)

	var elev_row: HBoxContainer = HBoxContainer.new()
	elev_row.add_theme_constant_override("separation", 6)
	_road_panel.add_child(elev_row)

	var btn_raise: Button = _make_button("Raise +1m", 0.0)
	btn_raise.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_raise.pressed.connect(func() -> void: _adjust_selected_pt_height(1.0))
	elev_row.add_child(btn_raise)

	var btn_lower: Button = _make_button("Lower -1m", 0.0)
	btn_lower.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_lower.pressed.connect(func() -> void: _adjust_selected_pt_height(-1.0))
	elev_row.add_child(btn_lower)

	var btn_bridge: Button = _make_button("+4m Bridge Overpass", 0.0)
	btn_bridge.pressed.connect(func() -> void: _adjust_selected_pt_height(4.0))
	_road_panel.add_child(btn_bridge)

	var btn_snap: Button = _make_button("Snap Pt To Ground", 0.0)
	btn_snap.pressed.connect(_snap_selected_pt_to_ground)
	_road_panel.add_child(btn_snap)

	var btn_del_pt: Button = _make_button("Delete Point [Del]", 0.0)
	btn_del_pt.pressed.connect(_delete_selected_point)
	_road_panel.add_child(btn_del_pt)

	var help_lbl: Label = _make_label("• Drag orange sphere: Move point\n• Drag small cream sphere: Bend curve!\n• Hold Right-Mouse: Look around", 11, Color(0.70, 0.72, 0.74))
	help_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_road_panel.add_child(help_lbl)


func _build_prop_sidebar(parent: VBoxContainer) -> void:
	_prop_panel = VBoxContainer.new()
	_prop_panel.add_theme_constant_override("separation", 6)
	parent.add_child(_prop_panel)

	_prop_panel.add_child(_make_label("TREES & PROPS", 13, Color(1.0, 0.72, 0.32)))

	var mode_row: HBoxContainer = HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 6)
	_prop_panel.add_child(mode_row)

	_btn_single = _make_button("Single", 0.0)
	_btn_single.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_single.pressed.connect(func() -> void:
		_brush_mode = false
		_update_prop_mode_ui()
	)
	mode_row.add_child(_btn_single)

	_btn_brush = _make_button("Forest Brush", 0.0)
	_btn_brush.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_brush.pressed.connect(func() -> void:
		_brush_mode = true
		_update_prop_mode_ui()
	)
	mode_row.add_child(_btn_brush)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	_prop_panel.add_child(grid)

	var catalog: Array = _world.get("PROP_CATALOG") as Array
	for entry_v: Variant in catalog:
		var entry: Dictionary = entry_v as Dictionary
		var kind: String = str(entry["kind"])
		var label_txt: String = str(entry["label"])
		var btn: Button = _make_button(label_txt, 0.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void: _select_prop_kind(kind))
		grid.add_child(btn)
		_prop_buttons[kind] = btn

	_radius_label = _make_label("Brush Radius: 12 m", 11)
	_prop_panel.add_child(_radius_label)
	_radius_slider = HSlider.new()
	_radius_slider.min_value = 4.0
	_radius_slider.max_value = 30.0
	_radius_slider.step = 1.0
	_radius_slider.value = _brush_radius
	_radius_slider.focus_mode = Control.FOCUS_NONE
	_radius_slider.value_changed.connect(func(v: float) -> void:
		_brush_radius = v
		_radius_label.text = "Brush Radius: %d m" % roundi(v)
	)
	_prop_panel.add_child(_radius_slider)

	_spacing_label = _make_label("Spacing: 6.0 m", 11)
	_prop_panel.add_child(_spacing_label)
	_spacing_slider = HSlider.new()
	_spacing_slider.min_value = 3.0
	_spacing_slider.max_value = 14.0
	_spacing_slider.step = 0.5
	_spacing_slider.value = _brush_spacing
	_spacing_slider.focus_mode = Control.FOCUS_NONE
	_spacing_slider.value_changed.connect(func(v: float) -> void:
		_brush_spacing = v
		_spacing_label.text = "Spacing: %.1f m" % v
	)
	_prop_panel.add_child(_spacing_slider)

	_scale_label = _make_label("Scale: 1.25x", 11)
	_prop_panel.add_child(_scale_label)
	_scale_slider = HSlider.new()
	_scale_slider.min_value = 0.6
	_scale_slider.max_value = 2.2
	_scale_slider.step = 0.05
	_scale_slider.value = _prop_scale
	_scale_slider.focus_mode = Control.FOCUS_NONE
	_scale_slider.value_changed.connect(func(v: float) -> void:
		_prop_scale = v
		_scale_label.text = "Scale: %.2fx" % v
	)
	_prop_panel.add_child(_scale_slider)

	_yaw_label = _make_label("Yaw: 0°  ([R] +15°)", 11)
	_prop_panel.add_child(_yaw_label)
	_yaw_slider = HSlider.new()
	_yaw_slider.min_value = 0.0
	_yaw_slider.max_value = 360.0
	_yaw_slider.step = 5.0
	_yaw_slider.value = _prop_yaw_deg
	_yaw_slider.focus_mode = Control.FOCUS_NONE
	_yaw_slider.value_changed.connect(func(v: float) -> void:
		_prop_yaw_deg = v
		_yaw_label.text = "Yaw: %d°  ([R] +15°)" % roundi(v)
	)
	_prop_panel.add_child(_yaw_slider)

	_chk_avoid = CheckBox.new()
	_chk_avoid.text = "Avoid Roads & Station Lots"
	_chk_avoid.button_pressed = _avoid_roads
	_chk_avoid.focus_mode = Control.FOCUS_NONE
	_chk_avoid.add_theme_font_size_override("font_size", 11)
	_chk_avoid.toggled.connect(func(on: bool) -> void: _avoid_roads = on)
	_prop_panel.add_child(_chk_avoid)

	_update_prop_mode_ui()
	_select_prop_kind(_selected_prop_kind)


func _build_eraser_sidebar(parent: VBoxContainer) -> void:
	_eraser_panel = VBoxContainer.new()
	_eraser_panel.add_theme_constant_override("separation", 6)
	parent.add_child(_eraser_panel)

	_eraser_panel.add_child(_make_label("ERASER TOOL", 13, Color(1.0, 0.44, 0.36)))
	_eraser_label = _make_label("Eraser Radius: 10 m", 11)
	_eraser_panel.add_child(_eraser_label)
	_eraser_slider = HSlider.new()
	_eraser_slider.min_value = 3.0
	_eraser_slider.max_value = 28.0
	_eraser_slider.step = 1.0
	_eraser_slider.value = _eraser_radius
	_eraser_slider.focus_mode = Control.FOCUS_NONE
	_eraser_slider.value_changed.connect(func(v: float) -> void:
		_eraser_radius = v
		_eraser_label.text = "Eraser Radius: %d m" % roundi(v)
	)
	_eraser_panel.add_child(_eraser_slider)

	var btn_clear_all: Button = _make_button("Clear All Custom Props", 0.0)
	btn_clear_all.pressed.connect(func() -> void:
		if _peninsula != null and not _peninsula.custom_props.is_empty():
			_push_undo_state("Clear All Props")
			_peninsula.clear_custom_props()
			_world.call("rebuild_custom_props")
			GameState.show_toast("Cleared all custom placed props.")
	)
	_eraser_panel.add_child(btn_clear_all)

	var help_lbl: Label = _make_label("Left-click or drag to erase custom placed trees and props.\nBase procedural world props stay safe.", 11, Color(0.72, 0.72, 0.74))
	help_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_eraser_panel.add_child(help_lbl)


func _set_ui_visible(vis: bool) -> void:
	if _ui_layer != null:
		_ui_layer.visible = vis


func toggle_editor() -> void:
	set_editor_active(not is_active)


func set_editor_active(active: bool) -> void:
	if is_active == active:
		return
	is_active = active
	if is_active:
		_prev_cam = get_viewport().get_camera_3d()
		GameState.set_map_editor_active(true)
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_focus_camera_near_target()
		_editor_cam.current = true
		_set_ui_visible(true)
		_handles_root.visible = (_tool_mode == ToolMode.ROAD)
		_preview_line_mi.visible = (_tool_mode == ToolMode.ROAD)
		_refresh_road_selector()
		_rebuild_road_handles()
		GameState.show_toast("Map Designer Active — [1] Roads • [2] Props • [3] Eraser • [F4] Test Drive")
	else:
		_dragging_pt_idx = -1
		_painting_stroke = false
		_orbiting = false
		if _pending_terrain_bake or _pending_nature_bake:
			_world.call("rebuild_roads_and_terrain", true, _pending_nature_bake)
			_pending_terrain_bake = false
			_pending_nature_bake = false
		_set_ui_visible(false)
		_handles_root.visible = false
		_preview_line_mi.visible = false
		if _preview_ribbon_mi != null:
			_preview_ribbon_mi.visible = false
		if _snap_ring != null:
			_snap_ring.visible = false
		_cursor_ring.visible = false
		_arc_stage = 0
		if is_instance_valid(_prev_cam):
			_prev_cam.current = true
		GameState.set_map_editor_active(false)
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		GameState.show_toast("Returned to Test Drive.")


func _focus_camera_near_target() -> void:
	var focus: Vector3 = Vector3(0.0, 0.0, -30.0)
	var car: Node3D = _world.get_node_or_null("Car") as Node3D
	var player: Node3D = _world.get_node_or_null("Player") as Node3D
	if GameState.is_driving and is_instance_valid(car):
		focus = car.global_position
	elif is_instance_valid(player):
		focus = player.global_position
	elif is_instance_valid(car):
		focus = car.global_position

	_editor_cam.global_position = focus + Vector3(0.0, 38.0, 44.0)
	_editor_cam.look_at(focus, Vector3.UP)
	var eul: Vector3 = _editor_cam.rotation
	_cam_pitch = clampf(eul.x, -1.46, -0.14)
	_cam_yaw = eul.y
	_editor_cam.rotation = Vector3(_cam_pitch, _cam_yaw, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_map_editor"):
		toggle_editor()
		get_viewport().set_input_as_handled()
		return

	if not is_active:
		return

	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.ctrl_pressed and ke.keycode == KEY_S:
				_save_map_action()
				get_viewport().set_input_as_handled()
				return
			if ke.ctrl_pressed and ke.keycode == KEY_Z:
				if ke.shift_pressed:
					redo()
				else:
					undo()
				get_viewport().set_input_as_handled()
				return
			if ke.ctrl_pressed and ke.keycode == KEY_Y:
				redo()
				get_viewport().set_input_as_handled()
				return
			match ke.keycode:
				KEY_1:
					set_tool_mode(ToolMode.ROAD)
					get_viewport().set_input_as_handled()
					return
				KEY_2:
					set_tool_mode(ToolMode.PROP)
					get_viewport().set_input_as_handled()
					return
				KEY_3:
					set_tool_mode(ToolMode.ERASER)
					get_viewport().set_input_as_handled()
					return
				KEY_B:
					_bake_world_full()
					get_viewport().set_input_as_handled()
					return
				KEY_R:
					if _tool_mode == ToolMode.PROP:
						_prop_yaw_deg = fposmod(_prop_yaw_deg + 15.0, 360.0)
						_yaw_slider.value = _prop_yaw_deg
						get_viewport().set_input_as_handled()
						return
				KEY_DELETE, KEY_BACKSPACE:
					if _tool_mode == ToolMode.ROAD:
						_delete_selected_point()
						get_viewport().set_input_as_handled()
						return
				KEY_ESCAPE:
					if _tool_mode == ToolMode.ROAD and _arc_stage == 2:
						_cancel_arc_bend()
						get_viewport().set_input_as_handled()
						return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_orbiting = mb.pressed
			get_viewport().set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			if mb.ctrl_pressed and _tool_mode == ToolMode.PROP:
				_radius_slider.value = minf(30.0, _brush_radius + 2.0)
			elif mb.ctrl_pressed and _tool_mode == ToolMode.ERASER:
				_eraser_slider.value = minf(28.0, _eraser_radius + 2.0)
			else:
				_editor_cam.global_position += -_editor_cam.global_basis.z * 10.0
			get_viewport().set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if mb.ctrl_pressed and _tool_mode == ToolMode.PROP:
				_radius_slider.value = maxf(4.0, _brush_radius - 2.0)
			elif mb.ctrl_pressed and _tool_mode == ToolMode.ERASER:
				_eraser_slider.value = maxf(3.0, _eraser_radius - 2.0)
			else:
				_editor_cam.global_position += _editor_cam.global_basis.z * 10.0
			get_viewport().set_input_as_handled()
			return

		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_on_left_press(mb.position)
			else:
				_on_left_release()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if _orbiting:
			_cam_yaw -= mm.relative.x * 0.0055
			_cam_pitch = clampf(_cam_pitch - mm.relative.y * 0.0045, -1.48, -0.14)
			_editor_cam.rotation = Vector3(_cam_pitch, _cam_yaw, 0.0)
			get_viewport().set_input_as_handled()
			return
		if _dragging_pt_idx >= 0 and _tool_mode == ToolMode.ROAD:
			_drag_selected_point(mm.position)
			get_viewport().set_input_as_handled()
			return
		if _painting_stroke and (_tool_mode == ToolMode.PROP or _tool_mode == ToolMode.ERASER):
			_continue_stroke(mm.position)
			get_viewport().set_input_as_handled()
			return


func _process(delta: float) -> void:
	if not is_active:
		return

	# Keep the vintage Paper Map completely unobstructed when toggled via [Tab]
	var hud: Node = _world.get_node_or_null("HUD") if _world != null else null
	var pmap: Control = hud.get_node_or_null("PaperMapOverlay") as Control if hud != null else null
	var map_open: bool = pmap != null and pmap.visible
	if _side_panel != null:
		_side_panel.visible = not map_open

	# Smooth free-fly editor camera
	var fwd_flat: Vector3 = Vector3(-sin(_cam_yaw), 0.0, -cos(_cam_yaw))
	var right_flat: Vector3 = Vector3(cos(_cam_yaw), 0.0, -sin(_cam_yaw))
	var move: Vector3 = Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		move += fwd_flat
	if Input.is_key_pressed(KEY_S):
		move -= fwd_flat
	if Input.is_key_pressed(KEY_D):
		move += right_flat
	if Input.is_key_pressed(KEY_A):
		move -= right_flat
	if Input.is_key_pressed(KEY_E):
		move.y += 1.0
	if Input.is_key_pressed(KEY_Q):
		move.y -= 1.0
	if move.length_squared() > 0.001:
		var spd: float = 105.0 if Input.is_key_pressed(KEY_SHIFT) else 35.0
		_editor_cam.global_position += move.normalized() * spd * delta
		_editor_cam.global_position.y = clampf(_editor_cam.global_position.y, 4.0, 260.0)

	# Ground cursor update
	var mpos: Vector2 = get_viewport().get_mouse_position()
	var hit: Dictionary = _raycast_ground(mpos)
	_has_hit = bool(hit.get("ok", false))
	if _has_hit:
		_last_hit_pos = hit["pos"] as Vector3

	if _cursor_ring != null:
		if _has_hit and (_tool_mode == ToolMode.PROP or _tool_mode == ToolMode.ERASER):
			_cursor_ring.visible = true
			var rad: float = _eraser_radius if _tool_mode == ToolMode.ERASER else (_brush_radius if _brush_mode else 1.4)
			_cursor_ring.global_position = _last_hit_pos + Vector3(0.0, 0.28, 0.0)
			_cursor_ring.scale = Vector3(rad, 1.0, rad)
			_cursor_ring_mat.albedo_color = Color(1.0, 0.28, 0.22, 0.90) if _tool_mode == ToolMode.ERASER else Color(1.0, 0.72, 0.26, 0.90)
		else:
			_cursor_ring.visible = false

	_update_road_snap_and_preview()
	_update_status_bar()


func _update_status_bar() -> void:
	if _status_label == null or _peninsula == null:
		return
	var coord: String = ("X:%.0f  Y:%.1f  Z:%.0f" % [_last_hit_pos.x, _last_hit_pos.y, _last_hit_pos.z]) if _has_hit else "No ground"
	var road_cnt: int = _peninsula.roads.size()
	var prop_cnt: int = _peninsula.custom_props.size()
	var snap_txt: String = ""
	if _tool_mode == ToolMode.ROAD and bool(_last_snap_info.get("snapped", false)):
		snap_txt = "  •  [SNAP → %s]" % str(_last_snap_info.get("road_label", "Road"))
	var dirty_txt: String = "  •  [Unbaked Nature — press B]" if _pending_nature_bake else ""
	_status_label.text = "%s   |   Roads: %d   |   Props: %d   |   Ctrl+Z Undo • Ctrl+Y Redo • [F11] Fullscreen%s%s" % [coord, road_cnt, prop_cnt, snap_txt, dirty_txt]


func _raycast_ground(screen_pos: Vector2) -> Dictionary:
	var origin: Vector3 = _editor_cam.project_ray_origin(screen_pos)
	var dir: Vector3 = _editor_cam.project_ray_normal(screen_pos)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + dir * 2200.0, 1)
	var res: Dictionary = space.intersect_ray(q)
	if not res.is_empty():
		return {"ok": true, "pos": res["position"] as Vector3}
	if absf(dir.y) > 0.001:
		var t: float = (0.0 - origin.y) / dir.y
		if t > 0.0 and t < 2000.0:
			var p: Vector3 = origin + dir * t
			var hy: float = _peninsula.sample_terrain_height(p.x, p.z) if _peninsula != null else 0.0
			return {"ok": true, "pos": Vector3(p.x, maxf(hy, PeninsulaData.OCEAN_Y + 0.2), p.z)}
	return {"ok": false, "pos": Vector3.ZERO}


func _get_snapped_road_pos(raw_pos: Vector3, allow_loop_self: bool = true) -> Dictionary:
	var out: Dictionary = {"pos": raw_pos, "snapped": false, "road_label": "", "road_id": "", "is_endpoint": false}
	if _peninsula == null or not _snap_to_roads:
		return out
	var snap: Dictionary = _peninsula.find_nearest_road_snap(raw_pos, ROAD_SNAP_RADIUS, _selected_road_id, allow_loop_self)
	if bool(snap.get("snapped", false)):
		var sp: Vector3 = snap["pos"] as Vector3
		sp.y = maxf(sp.y, PeninsulaData.OCEAN_Y + 0.65)
		out["pos"] = sp
		out["snapped"] = true
		out["road_label"] = str(snap.get("road_label", ""))
		out["road_id"] = str(snap.get("road_id", ""))
		out["is_endpoint"] = bool(snap.get("is_endpoint", false))
	return out


func _set_road_draw_mode(mode: RoadDrawMode) -> void:
	_road_draw_mode = mode
	_arc_stage = 0
	if _peninsula != null and not _selected_road_id.is_empty() and _peninsula.roads.has(_selected_road_id):
		var pts: Array[Vector3] = _peninsula.get_road_points(_selected_road_id)
		if not pts.is_empty() and _road_draw_mode == RoadDrawMode.CURVED_ARC:
			_arc_start_pos = pts[pts.size() - 1]
			_arc_stage = 1
	_update_road_draw_mode_ui()


func _cancel_arc_bend() -> void:
	if _arc_stage == 2:
		_arc_stage = 1
		_update_road_draw_mode_ui()


func _update_road_draw_mode_ui() -> void:
	_set_btn_highlight(_btn_draw_arc, _road_draw_mode == RoadDrawMode.CURVED_ARC)
	_set_btn_highlight(_btn_draw_spline, _road_draw_mode == RoadDrawMode.FREE_SPLINE)
	if _btn_cancel_arc != null:
		_btn_cancel_arc.visible = (_road_draw_mode == RoadDrawMode.CURVED_ARC and _arc_stage == 2)
	if _arc_step_label != null:
		if _road_draw_mode == RoadDrawMode.FREE_SPLINE:
			_arc_step_label.text = "Free Spline: Click ground to add smooth points (snaps to roads)."
		elif _arc_stage == 0:
			_arc_step_label.text = "Step 1/3: Click start point (snaps to existing roads)."
		elif _arc_stage == 1:
			_arc_step_label.text = "Step 2/3: Click bend direction / apex point."
		else:
			_arc_step_label.text = "Step 3/3: Click curve end (snaps to roads) • [Esc] cancel bend."


func _update_road_snap_and_preview() -> void:
	if _preview_ribbon_mi == null or _preview_ribbon_mesh == null or _snap_ring == null:
		return
	_preview_ribbon_mesh.clear_surfaces()

	if not is_active or _tool_mode != ToolMode.ROAD or not _has_hit or _peninsula == null:
		_preview_ribbon_mi.visible = false
		_snap_ring.visible = false
		_last_snap_info = {"snapped": false}
		return

	var snap_info: Dictionary = _get_snapped_road_pos(_last_hit_pos, true)
	_last_snap_info = snap_info
	var target_pos: Vector3 = snap_info["pos"] as Vector3
	target_pos.y = maxf(target_pos.y, PeninsulaData.OCEAN_Y + 0.65)

	if bool(snap_info.get("snapped", false)):
		_snap_ring.visible = true
		_snap_ring.global_position = target_pos + Vector3(0.0, 0.35, 0.0)
	else:
		_snap_ring.visible = false

	var hw: float = 4.5
	if not _selected_road_id.is_empty() and _peninsula.roads.has(_selected_road_id):
		hw = float((_peninsula.roads[_selected_road_id] as Dictionary).get("width", 9.0)) * 0.5

	var preview_pts: Array[Vector3] = []
	var is_guide_only: bool = false
	if _road_draw_mode == RoadDrawMode.CURVED_ARC:
		if _arc_stage == 1:
			# Straight direction guide from start A -> cursor G
			preview_pts.append(_arc_start_pos)
			preview_pts.append(_last_hit_pos)
			is_guide_only = true
		elif _arc_stage == 2:
			# Live full-width quadratic Bezier curve A -> G -> snapped B!
			const SEGS: int = 24
			for s: int in range(SEGS + 1):
				var t: float = float(s) / float(SEGS)
				var omt: float = 1.0 - t
				var q: Vector3 = _arc_start_pos * (omt * omt) + _arc_bend_pos * (2.0 * omt * t) + target_pos * (t * t)
				q.y = maxf(PeninsulaData.OCEAN_Y + 0.65, lerpf(_arc_start_pos.y, target_pos.y, t))
				preview_pts.append(q)
	else:
		if not _selected_road_id.is_empty() and _peninsula.roads.has(_selected_road_id):
			var rpts: Array[Vector3] = _peninsula.get_road_points(_selected_road_id)
			if not rpts.is_empty():
				preview_pts.append(rpts[rpts.size() - 1])
				preview_pts.append(target_pos)

	if preview_pts.size() >= 2:
		_preview_ribbon_mi.visible = true
		_preview_ribbon_mat.albedo_color = Color(1.0, 0.78, 0.30, 0.30) if is_guide_only else Color(0.24, 0.96, 0.84, 0.48)
		var r_hw: float = 0.85 if is_guide_only else hw
		_preview_ribbon_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		var prev_l: Vector3 = Vector3.ZERO
		var prev_r: Vector3 = Vector3.ZERO
		for i: int in range(preview_pts.size()):
			var p: Vector3 = preview_pts[i]
			var fwd: Vector3 = Vector3.FORWARD
			if i == 0:
				fwd = preview_pts[1] - p
			elif i == preview_pts.size() - 1:
				fwd = p - preview_pts[i - 1]
			else:
				fwd = preview_pts[i + 1] - preview_pts[i - 1]
			fwd.y = 0.0
			fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
			var right: Vector3 = fwd.cross(Vector3.UP).normalized()
			var cl: Vector3 = p - right * r_hw + Vector3(0.0, 0.38, 0.0)
			var cr: Vector3 = p + right * r_hw + Vector3(0.0, 0.38, 0.0)
			if i > 0:
				_preview_ribbon_mesh.surface_add_vertex(prev_l)
				_preview_ribbon_mesh.surface_add_vertex(cl)
				_preview_ribbon_mesh.surface_add_vertex(cr)
				_preview_ribbon_mesh.surface_add_vertex(prev_l)
				_preview_ribbon_mesh.surface_add_vertex(cr)
				_preview_ribbon_mesh.surface_add_vertex(prev_r)
			prev_l = cl
			prev_r = cr
		_preview_ribbon_mesh.surface_end()
	else:
		_preview_ribbon_mi.visible = false


func _pick_midpoint_handle(screen_pos: Vector2) -> int:
	var best_idx: int = -1
	var best_dist: float = 16.0
	for i: int in range(_midpoint_positions.size()):
		var wp: Vector3 = _midpoint_positions[i] + Vector3(0.0, 0.9, 0.0)
		if _editor_cam.is_position_behind(wp):
			continue
		var sp: Vector2 = _editor_cam.unproject_position(wp)
		var d: float = sp.distance_to(screen_pos)
		if d < best_dist:
			best_dist = d
			best_idx = i
	return best_idx


func _pick_road_handle(screen_pos: Vector2) -> int:
	if _peninsula == null or _selected_road_id.is_empty() or not _peninsula.roads.has(_selected_road_id):
		return -1
	var pts: Array[Vector3] = _peninsula.get_road_points(_selected_road_id)
	var best_idx: int = -1
	var best_dist: float = 20.0
	for i: int in range(pts.size()):
		var wp: Vector3 = pts[i] + Vector3(0.0, 1.0, 0.0)
		if _editor_cam.is_position_behind(wp):
			continue
		var sp: Vector2 = _editor_cam.unproject_position(wp)
		var d: float = sp.distance_to(screen_pos)
		if d < best_dist:
			best_dist = d
			best_idx = i
	return best_idx


func _on_left_press(screen_pos: Vector2) -> void:
	if _peninsula == null:
		return
	if _tool_mode == ToolMode.ROAD:
		var hit_idx: int = _pick_road_handle(screen_pos)
		if hit_idx >= 0:
			_push_undo_state("Move Road Point")
			_selected_pt_idx = hit_idx
			_dragging_pt_idx = hit_idx
			_drag_dirty_rect = _peninsula.get_road_bounds_xz(_selected_road_id)
			_rebuild_road_handles()
			return

		var mid_idx: int = _pick_midpoint_handle(screen_pos)
		if mid_idx >= 0 and not _selected_road_id.is_empty():
			_push_undo_state("Bend Road Segment")
			var ins_pos: Vector3 = _midpoint_positions[mid_idx]
			var new_pt_idx: int = _peninsula.insert_road_point(_selected_road_id, mid_idx + 1, ins_pos)
			_selected_pt_idx = new_pt_idx
			_dragging_pt_idx = new_pt_idx
			_drag_dirty_rect = _peninsula.get_road_bounds_xz(_selected_road_id)
			_rebuild_road_handles()
			return

		var ghit: Dictionary = _raycast_ground(screen_pos)
		if not bool(ghit.get("ok", false)):
			return
		if _selected_road_id.is_empty() or not _peninsula.roads.has(_selected_road_id):
			_create_empty_road("asphalt")

		var raw_hp: Vector3 = ghit["pos"] as Vector3
		raw_hp.y = maxf(raw_hp.y, PeninsulaData.OCEAN_Y + 0.65)
		var snap_res: Dictionary = _get_snapped_road_pos(raw_hp, true)
		var hp: Vector3 = snap_res["pos"] as Vector3

		if _road_draw_mode == RoadDrawMode.CURVED_ARC:
			var existing_pts: Array[Vector3] = _peninsula.get_road_points(_selected_road_id)
			if _arc_stage == 0 and not existing_pts.is_empty():
				_arc_start_pos = existing_pts[existing_pts.size() - 1]
				_arc_stage = 1
			if _arc_stage == 0:
				_push_undo_state("Start Road")
				var first_idx: int = _peninsula.append_road_point(_selected_road_id, hp)
				_selected_pt_idx = first_idx
				_arc_start_pos = hp
				_arc_stage = 1
				_update_road_draw_mode_ui()
				_rebuild_road_handles()
				if bool(snap_res.get("snapped", false)):
					GameState.show_toast("Connected start to %s! Now click bend direction." % str(snap_res.get("road_label", "road")))
			elif _arc_stage == 1:
				_arc_bend_pos = raw_hp
				_arc_stage = 2
				_update_road_draw_mode_ui()
			else:
				_push_undo_state("Curved Road Segment")
				var end_idx: int = _peninsula.append_curved_arc(_selected_road_id, _arc_start_pos, _arc_bend_pos, hp)
				_selected_pt_idx = end_idx
				_arc_start_pos = hp
				_arc_stage = 1
				_pending_terrain_bake = true
				_pending_nature_bake = true
				_world.call("rebuild_roads_and_terrain", true, false, _peninsula.get_road_bounds_xz(_selected_road_id))
				_pending_terrain_bake = false
				_update_road_draw_mode_ui()
				_rebuild_road_handles()
				if bool(snap_res.get("snapped", false)):
					GameState.show_toast("Joined smoothly to %s!" % str(snap_res.get("road_label", "road")))
		else:
			_push_undo_state("Add Road Point")
			var new_idx: int = _peninsula.append_road_point(_selected_road_id, hp)
			_selected_pt_idx = new_idx
			_arc_start_pos = hp
			_pending_terrain_bake = true
			_pending_nature_bake = true
			var pts_now: Array[Vector3] = _peninsula.get_road_points(_selected_road_id)
			if pts_now.size() >= 2:
				_world.call("rebuild_roads_and_terrain", true, false, _peninsula.get_road_bounds_xz(_selected_road_id))
				_pending_terrain_bake = false
			_rebuild_road_handles()
			if bool(snap_res.get("snapped", false)):
				GameState.show_toast("Snapped point to %s!" % str(snap_res.get("road_label", "road")))
	elif _tool_mode == ToolMode.PROP:
		var phit: Dictionary = _raycast_ground(screen_pos)
		if not bool(phit.get("ok", false)):
			return
		var pp: Vector3 = phit["pos"] as Vector3
		if _brush_mode:
			_push_undo_state("Brush Props")
			_painting_stroke = true
			_last_stroke_pos = pp
			_scatter_brush_at(pp)
		else:
			_place_single_prop(pp)
	elif _tool_mode == ToolMode.ERASER:
		var ehit: Dictionary = _raycast_ground(screen_pos)
		if not bool(ehit.get("ok", false)):
			return
		_push_undo_state("Erase Props")
		_painting_stroke = true
		var ep: Vector3 = ehit["pos"] as Vector3
		_last_stroke_pos = ep
		erase_props_at(ep, _eraser_radius, false)


func _on_left_release() -> void:
	if _dragging_pt_idx >= 0 and _tool_mode == ToolMode.ROAD:
		_dragging_pt_idx = -1
		if not _selected_road_id.is_empty() and _peninsula != null:
			var cur_rect: Rect2 = _peninsula.get_road_bounds_xz(_selected_road_id)
			var combined: Rect2 = _drag_dirty_rect.merge(cur_rect) if _drag_dirty_rect.size.x > 0.1 else cur_rect
			_world.call("rebuild_roads_and_terrain", true, false, combined)
			_pending_nature_bake = true
	_painting_stroke = false


func _drag_selected_point(screen_pos: Vector2) -> void:
	if _peninsula == null or _selected_road_id.is_empty():
		return
	var ghit: Dictionary = _raycast_ground(screen_pos)
	if not bool(ghit.get("ok", false)):
		return
	var hp: Vector3 = ghit["pos"] as Vector3
	hp.y = maxf(hp.y, PeninsulaData.OCEAN_Y + 0.65)
	var pts_chk: Array[Vector3] = _peninsula.get_road_points(_selected_road_id)
	var is_endpoint: bool = (_dragging_pt_idx == 0 or _dragging_pt_idx == pts_chk.size() - 1)
	if is_endpoint and _snap_to_roads:
		var snap_d: Dictionary = _get_snapped_road_pos(hp, true)
		if bool(snap_d.get("snapped", false)):
			hp = snap_d["pos"] as Vector3
	_peninsula.move_road_point(_selected_road_id, _dragging_pt_idx, hp)
	_rebuild_road_handles()


func _continue_stroke(screen_pos: Vector2) -> void:
	var ghit: Dictionary = _raycast_ground(screen_pos)
	if not bool(ghit.get("ok", false)):
		return
	var hp: Vector3 = ghit["pos"] as Vector3
	var step_min: float = maxf(2.5, (_eraser_radius * 0.45) if _tool_mode == ToolMode.ERASER else (_brush_radius * 0.45))
	if hp.distance_to(_last_stroke_pos) < step_min:
		return
	_last_stroke_pos = hp
	if _tool_mode == ToolMode.PROP and _brush_mode:
		_scatter_brush_at(hp)
	elif _tool_mode == ToolMode.ERASER:
		erase_props_at(hp, _eraser_radius)


func _place_single_prop(hit_pos: Vector3) -> void:
	if _avoid_roads and _peninsula != null:
		if _peninsula.is_near_any_road(hit_pos.x, hit_pos.z, 2.5) or _peninsula.is_near_any_lot(hit_pos.x, hit_pos.z, 2.5):
			GameState.show_toast("Blocked: too close to road or station lot (uncheck Avoid Roads).")
			return
	var gy: float = _peninsula.sample_terrain_height(hit_pos.x, hit_pos.z) if _peninsula != null else hit_pos.y
	if gy < PeninsulaData.OCEAN_Y + 0.25 and _selected_prop_kind != "boulder":
		GameState.show_toast("Cannot place tree/building in deep water.")
		return
	place_prop_at(_selected_prop_kind, Vector3(hit_pos.x, gy, hit_pos.z), deg_to_rad(_prop_yaw_deg), _prop_scale)


func _scatter_brush_at(center: Vector3) -> void:
	if _peninsula == null:
		return
	var count: int = _rng.randi_range(2, 5)
	var added: int = 0
	var sp2: float = _brush_spacing * _brush_spacing
	for _i: int in range(count * 3):
		if added >= count:
			break
		var ang: float = _rng.randf_range(0.0, TAU)
		var r: float = sqrt(_rng.randf()) * _brush_radius
		var px: float = center.x + cos(ang) * r
		var pz: float = center.z + sin(ang) * r
		var py: float = _peninsula.sample_terrain_height(px, pz)
		if py < PeninsulaData.OCEAN_Y + 0.6 and _selected_prop_kind != "boulder":
			continue
		if _avoid_roads and (_peninsula.is_near_any_road(px, pz, 2.8) or _peninsula.is_near_any_lot(px, pz, 3.0)):
			continue
		var too_close: bool = false
		for pr: Dictionary in _peninsula.custom_props:
			var cp: Vector3 = pr["pos"] as Vector3
			var dx: float = cp.x - px
			var dz: float = cp.z - pz
			if dx * dx + dz * dz < sp2:
				too_close = true
				break
		if too_close:
			continue
		var yaw: float = _rng.randf_range(0.0, TAU)
		var sc: float = _prop_scale * _rng.randf_range(0.82, 1.18)
		_peninsula.add_custom_prop(_selected_prop_kind, Vector3(px, py, pz), yaw, sc)
		added += 1
	if added > 0:
		_world.call("rebuild_custom_props")


func set_tool_mode(mode: ToolMode) -> void:
	_tool_mode = mode
	_dragging_pt_idx = -1
	_painting_stroke = false
	_update_tool_ui()
	_update_road_draw_mode_ui()
	_update_undo_buttons()
	if _handles_root != null:
		_handles_root.visible = is_active and (_tool_mode == ToolMode.ROAD)
	if _preview_line_mi != null:
		_preview_line_mi.visible = is_active and (_tool_mode == ToolMode.ROAD)
	if _tool_mode == ToolMode.ROAD:
		_rebuild_road_handles()


func _update_tool_ui() -> void:
	_set_btn_highlight(_btn_tool_road, _tool_mode == ToolMode.ROAD)
	_set_btn_highlight(_btn_tool_prop, _tool_mode == ToolMode.PROP)
	_set_btn_highlight(_btn_tool_eraser, _tool_mode == ToolMode.ERASER)
	if _road_panel != null:
		_road_panel.visible = (_tool_mode == ToolMode.ROAD)
	if _prop_panel != null:
		_prop_panel.visible = (_tool_mode == ToolMode.PROP)
	if _eraser_panel != null:
		_eraser_panel.visible = (_tool_mode == ToolMode.ERASER)


func _update_prop_mode_ui() -> void:
	_set_btn_highlight(_btn_single, not _brush_mode)
	_set_btn_highlight(_btn_brush, _brush_mode)


func _select_prop_kind(kind: String) -> void:
	_selected_prop_kind = kind
	var entry: Dictionary = _world.call("get_prop_catalog_entry", kind) as Dictionary
	if _scale_slider != null:
		_prop_scale = float(entry.get("default_scale", 1.0))
		_scale_slider.value = _prop_scale
	for kv: Variant in _prop_buttons.keys():
		var ks: String = str(kv)
		_set_btn_highlight(_prop_buttons[ks] as Button, ks == kind)


func _select_first_road() -> void:
	if _peninsula == null or _peninsula.roads.is_empty():
		_selected_road_id = ""
		_selected_pt_idx = -1
		return
	var keys: Array = _peninsula.roads.keys()
	_selected_road_id = str(keys[0])
	_selected_pt_idx = -1


func _refresh_road_selector() -> void:
	if _road_selector == null or _peninsula == null:
		return
	_road_selector.clear()
	var keys: Array = _peninsula.roads.keys()
	var sel_idx: int = 0
	for i: int in range(keys.size()):
		var rid: String = str(keys[i])
		var rd: Dictionary = _peninsula.roads[rid] as Dictionary
		var lbl: String = "%s — %s" % [rid, str(rd.get("label", rid))]
		_road_selector.add_item(lbl, i)
		_road_selector.set_item_metadata(i, rid)
		if rid == _selected_road_id:
			sel_idx = i
	if not keys.is_empty():
		_road_selector.select(sel_idx)
		_selected_road_id = str(_road_selector.get_item_metadata(sel_idx))
		_sync_active_road_controls()


func _sync_active_road_controls() -> void:
	if _peninsula == null or not _peninsula.roads.has(_selected_road_id):
		return
	var rd: Dictionary = _peninsula.roads[_selected_road_id] as Dictionary
	var surf: String = str(rd.get("surface", "asphalt"))
	_set_btn_highlight(_btn_surf_asphalt, surf == "asphalt")
	_set_btn_highlight(_btn_surf_dirt, surf == "dirt")
	var w: float = float(rd.get("width", 9.0))
	_road_width_updating = true
	_width_slider.value = w
	_width_label.text = "Road Width: %.1f m" % w
	_road_width_updating = false
	_update_pt_info_label()


func _update_pt_info_label() -> void:
	if _pt_info_label == null:
		return
	if _selected_pt_idx >= 0 and _peninsula != null and _peninsula.roads.has(_selected_road_id):
		var pts: Array[Vector3] = _peninsula.get_road_points(_selected_road_id)
		if _selected_pt_idx < pts.size():
			var p: Vector3 = pts[_selected_pt_idx]
			_pt_info_label.text = "Point #%d: (%.0f, %.1f, %.0f)" % [_selected_pt_idx, p.x, p.y, p.z]
			return
	_pt_info_label.text = "Point: Click sphere or ground"


func _on_road_selected(idx: int) -> void:
	if _road_selector == null:
		return
	_selected_road_id = str(_road_selector.get_item_metadata(idx))
	_selected_pt_idx = -1
	_sync_arc_stage_from_selected_road()
	_sync_active_road_controls()
	_rebuild_road_handles()


func _sync_arc_stage_from_selected_road() -> void:
	if _peninsula == null or _selected_road_id.is_empty() or not _peninsula.roads.has(_selected_road_id):
		_arc_stage = 0
	else:
		var pts: Array[Vector3] = _peninsula.get_road_points(_selected_road_id)
		if pts.is_empty():
			_arc_stage = 0
		else:
			_arc_start_pos = pts[pts.size() - 1]
			_arc_stage = 1
	_update_road_draw_mode_ui()


func _create_empty_road(surface: String) -> void:
	if _peninsula == null:
		return
	_push_undo_state("New Road")
	var w: float = 7.2 if surface == "dirt" else 9.0
	var lbl: String = "Custom Dirt Road" if surface == "dirt" else "Custom Asphalt Road"
	var rid: String = _peninsula.add_road("custom_road", surface, w, lbl, [])
	_selected_road_id = rid
	_selected_pt_idx = -1
	_arc_stage = 0
	_update_road_draw_mode_ui()
	_refresh_road_selector()
	_rebuild_road_handles()
	GameState.show_toast("Created '%s'. Click near any road to snap & start curving!" % rid)


func _delete_selected_road() -> void:
	if _peninsula == null or _selected_road_id.is_empty():
		return
	_push_undo_state("Delete Road")
	var old_rect: Rect2 = _peninsula.get_road_bounds_xz(_selected_road_id)
	var old_id: String = _selected_road_id
	if _peninsula.delete_road(old_id):
		_select_first_road()
		_refresh_road_selector()
		_rebuild_road_handles()
		_world.call("rebuild_roads_and_terrain", true, true, old_rect)
		_pending_nature_bake = false
		GameState.show_toast("Deleted road '%s'." % old_id)


func _set_active_road_surface(surface: String) -> void:
	if _peninsula == null or _selected_road_id.is_empty():
		return
	_push_undo_state("Change Surface")
	_peninsula.set_road_surface(_selected_road_id, surface)
	_sync_active_road_controls()
	_world.call("rebuild_roads_only")
	_world.call("refresh_paper_map")


func _on_road_width_changed(val: float) -> void:
	if _road_width_updating or _peninsula == null or _selected_road_id.is_empty():
		return
	_width_label.text = "Road Width: %.1f m" % val
	_peninsula.set_road_width(_selected_road_id, val)
	_world.call("rebuild_roads_and_terrain", true, false, _peninsula.get_road_bounds_xz(_selected_road_id))
	_pending_nature_bake = true


func _adjust_selected_pt_height(dy: float) -> void:
	if _peninsula == null or _selected_road_id.is_empty() or _selected_pt_idx < 0:
		return
	var pts: Array[Vector3] = _peninsula.get_road_points(_selected_road_id)
	if _selected_pt_idx >= pts.size():
		return
	_push_undo_state("Adjust Point Height")
	var p: Vector3 = pts[_selected_pt_idx]
	p.y = maxf(PeninsulaData.OCEAN_Y + 0.5, p.y + dy)
	_peninsula.move_road_point(_selected_road_id, _selected_pt_idx, p)
	_world.call("rebuild_roads_and_terrain", true, false, _peninsula.get_road_bounds_xz(_selected_road_id))
	_rebuild_road_handles()


func _snap_selected_pt_to_ground() -> void:
	if _peninsula == null or _selected_road_id.is_empty() or _selected_pt_idx < 0:
		return
	var pts: Array[Vector3] = _peninsula.get_road_points(_selected_road_id)
	if _selected_pt_idx >= pts.size():
		return
	_push_undo_state("Snap Point")
	var p: Vector3 = pts[_selected_pt_idx]
	p.y = maxf(PeninsulaData.OCEAN_Y + 0.65, _peninsula.base_island_height(p.x, p.z))
	_peninsula.move_road_point(_selected_road_id, _selected_pt_idx, p)
	_world.call("rebuild_roads_and_terrain", true, false, _peninsula.get_road_bounds_xz(_selected_road_id))
	_rebuild_road_handles()


func _delete_selected_point() -> void:
	if _peninsula == null or _selected_road_id.is_empty() or _selected_pt_idx < 0:
		return
	var pts_chk: Array[Vector3] = _peninsula.get_road_points(_selected_road_id)
	if pts_chk.size() <= 2:
		GameState.show_toast("A road needs at least 2 points (use Delete Road to remove it).")
		return
	_push_undo_state("Delete Point")
	var old_rect: Rect2 = _peninsula.get_road_bounds_xz(_selected_road_id)
	if _peninsula.delete_road_point(_selected_road_id, _selected_pt_idx):
		_selected_pt_idx = maxi(0, _selected_pt_idx - 1)
		_world.call("rebuild_roads_and_terrain", true, false, old_rect)
		_pending_nature_bake = true
		_rebuild_road_handles()


func _rebuild_road_handles() -> void:
	if _handles_root == null or _preview_line_mesh == null or _peninsula == null:
		return
	for ch: Node in _handles_root.get_children():
		_handles_root.remove_child(ch)
		ch.queue_free()
	_preview_line_mesh.clear_surfaces()

	_midpoint_positions.clear()
	if _selected_road_id.is_empty() or not _peninsula.roads.has(_selected_road_id):
		_update_pt_info_label()
		return

	var pts: Array[Vector3] = _peninsula.get_road_points(_selected_road_id)
	for i: int in range(pts.size()):
		var sph: MeshInstance3D = MeshInstance3D.new()
		sph.mesh = _handle_sphere_mesh
		sph.position = pts[i] + Vector3(0.0, 1.0, 0.0)
		sph.material_override = _handle_mat_selected if i == _selected_pt_idx else _handle_mat_normal
		sph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_handles_root.add_child(sph)

	var rd: Dictionary = _peninsula.roads[_selected_road_id] as Dictionary
	var curve: Curve3D = rd.get("curve", null) as Curve3D
	if curve != null and curve.get_point_count() >= 2:
		var total: float = curve.get_baked_length()
		if total > 0.5:
			_preview_line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
			var d: float = 0.0
			while d <= total:
				_preview_line_mesh.surface_add_vertex(curve.sample_baked(d) + Vector3(0.0, 0.45, 0.0))
				d += 4.0
			_preview_line_mesh.surface_add_vertex(curve.sample_baked(total) + Vector3(0.0, 0.45, 0.0))
			_preview_line_mesh.surface_end()

			# Spawn draggable midpoint bend handles between each consecutive pair of points
			for i: int in range(pts.size() - 1):
				var off_a: float = curve.get_closest_offset(pts[i])
				var off_b: float = curve.get_closest_offset(pts[i + 1])
				var mid_pt: Vector3 = curve.sample_baked((off_a + off_b) * 0.5)
				_midpoint_positions.append(mid_pt)
				var msph: MeshInstance3D = MeshInstance3D.new()
				msph.mesh = _handle_midpoint_mesh
				msph.position = mid_pt + Vector3(0.0, 0.9, 0.0)
				msph.material_override = _handle_mat_midpoint
				msph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_handles_root.add_child(msph)

	_update_pt_info_label()


func _teleport_car_to_cam_focus() -> void:
	var car: RigidBody3D = _world.get_node_or_null("Car") as RigidBody3D
	if car == null:
		return
	var target: Vector3 = _editor_cam.global_position + (-_editor_cam.global_basis.z) * 35.0
	var gy: float = _peninsula.sample_terrain_height(target.x, target.z) if _peninsula != null else 1.0
	var yaw: float = atan2(-(-_editor_cam.global_basis.z).x, -(-_editor_cam.global_basis.z).z)
	car.global_position = Vector3(target.x, maxf(gy, PeninsulaData.OCEAN_Y + 0.8) + 1.05, target.z)
	car.rotation = Vector3(0.0, yaw, 0.0)
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.reset_physics_interpolation()
	GameState.show_toast("Teleported car to camera focus.")


func _bake_world_full() -> void:
	_world.call("rebuild_roads_and_terrain", true, true)
	_world.call("rebuild_custom_props")
	_pending_terrain_bake = false
	_pending_nature_bake = false
	GameState.show_toast("Baked terrain, roads, and roadside auto-trees!")


func _toggle_paper_map() -> void:
	var hud: Node = _world.get_node_or_null("HUD")
	if hud == null:
		return
	var pmap: Node = hud.get_node_or_null("PaperMapOverlay")
	if pmap != null and pmap.has_method("toggle_visible"):
		pmap.call("toggle_visible")


func _save_map_action() -> void:
	if save_map_to_path(PeninsulaData.DEFAULT_MAP_PATH):
		GameState.show_toast("Saved map to resources/maps/peninsula_map.json!")
	else:
		GameState.show_toast("Error saving map JSON!")


func _capture_snapshot(action_label: String) -> Dictionary:
	return {
		"data": _peninsula.serialize_to_dict(),
		"selected_road_id": _selected_road_id,
		"selected_pt_idx": _selected_pt_idx,
		"label": action_label
	}


func _push_undo_state(action_label: String) -> void:
	if _peninsula == null:
		return
	_undo_stack.append(_capture_snapshot(action_label))
	if _undo_stack.size() > MAX_UNDO_STEPS:
		_undo_stack.remove_at(0)
	_redo_stack.clear()
	_update_undo_buttons()


func _apply_snapshot(snap: Dictionary) -> void:
	if _peninsula == null:
		return
	var data: Dictionary = snap.get("data", {}) as Dictionary
	_peninsula.load_from_dict(data, true)
	var rid: String = str(snap.get("selected_road_id", ""))
	if not rid.is_empty() and _peninsula.roads.has(rid):
		_selected_road_id = rid
		_selected_pt_idx = int(snap.get("selected_pt_idx", -1))
	else:
		_select_first_road()
	_refresh_road_selector()
	_world.call("rebuild_roads_and_terrain", true, false)
	_world.call("rebuild_custom_props")
	_pending_nature_bake = true
	_rebuild_road_handles()


func undo() -> bool:
	if _peninsula == null or _undo_stack.is_empty():
		GameState.show_toast("Nothing to undo.")
		return false
	var snap: Dictionary = _undo_stack.pop_back() as Dictionary
	var lbl: String = str(snap.get("label", "Edit"))
	_redo_stack.append(_capture_snapshot(lbl))
	_apply_snapshot(snap)
	_update_undo_buttons()
	GameState.show_toast("Undo: %s" % lbl)
	return true


func redo() -> bool:
	if _peninsula == null or _redo_stack.is_empty():
		GameState.show_toast("Nothing to redo.")
		return false
	var snap: Dictionary = _redo_stack.pop_back() as Dictionary
	var lbl: String = str(snap.get("label", "Edit"))
	_undo_stack.append(_capture_snapshot(lbl))
	_apply_snapshot(snap)
	_update_undo_buttons()
	GameState.show_toast("Redo: %s" % lbl)
	return true


func _update_undo_buttons() -> void:
	if _btn_undo != null:
		_btn_undo.disabled = _undo_stack.is_empty()
		var u_lbl: String = (" (%s)" % str(_undo_stack.back()["label"])) if not _undo_stack.is_empty() else ""
		_btn_undo.tooltip_text = "Undo [Ctrl+Z]%s" % u_lbl
	if _btn_redo != null:
		_btn_redo.disabled = _redo_stack.is_empty()
		var r_lbl: String = (" (%s)" % str(_redo_stack.back()["label"])) if not _redo_stack.is_empty() else ""
		_btn_redo.tooltip_text = "Redo [Ctrl+Y]%s" % r_lbl


func _reload_map_action() -> void:
	if _peninsula != null and FileAccess.file_exists(PeninsulaData.DEFAULT_MAP_PATH):
		_push_undo_state("Reload JSON")
		if _peninsula.load_from_json(PeninsulaData.DEFAULT_MAP_PATH):
			_select_first_road()
			_refresh_road_selector()
			_bake_world_full()
			_rebuild_road_handles()
			GameState.show_toast("Reloaded map from JSON.")
		else:
			_undo_stack.pop_back()
			_update_undo_buttons()
			GameState.show_toast("Failed to reload map JSON.")
	else:
		GameState.show_toast("No saved map JSON found.")


func _reset_map_action() -> void:
	if _peninsula == null:
		return
	_push_undo_state("Reset Map")
	_peninsula.reset_to_defaults()
	_select_first_road()
	_refresh_road_selector()
	_bake_world_full()
	_rebuild_road_handles()
	GameState.show_toast("Reset map to default Aegean Peninsula.")


# Programmatic API (used by UI and PlaytestAudit)
func create_new_road(surface: String, label: String, pts: Array[Vector3]) -> String:
	if _peninsula == null:
		return ""
	_push_undo_state("New Road")
	var w: float = 7.2 if surface == "dirt" else 9.0
	var rid: String = _peninsula.add_road(label.to_lower().replace(" ", "_"), surface, w, label, pts)
	_selected_road_id = rid
	_selected_pt_idx = pts.size() - 1
	_refresh_road_selector()
	if pts.size() >= 2:
		_world.call("rebuild_roads_and_terrain", true, false, _peninsula.get_road_bounds_xz(rid))
		_pending_nature_bake = true
	_sync_arc_stage_from_selected_road()
	_rebuild_road_handles()
	return rid


func create_curved_connector_road(
	surface: String,
	label: String,
	start_raw: Vector3,
	bend_pt: Vector3,
	end_raw: Vector3
) -> String:
	if _peninsula == null:
		return ""
	_push_undo_state("Curved Connector Road")
	var w: float = 7.2 if surface == "dirt" else 9.0
	var s_snap: Dictionary = _peninsula.find_nearest_road_snap(start_raw, ROAD_SNAP_RADIUS, "", false)
	var e_snap: Dictionary = _peninsula.find_nearest_road_snap(end_raw, ROAD_SNAP_RADIUS, "", false)
	var start_p: Vector3 = (s_snap["pos"] as Vector3) if bool(s_snap.get("snapped", false)) else start_raw
	var end_p: Vector3 = (e_snap["pos"] as Vector3) if bool(e_snap.get("snapped", false)) else end_raw
	var rid: String = _peninsula.add_road(label.to_lower().replace(" ", "_"), surface, w, label, [])
	_peninsula.append_curved_arc(rid, start_p, bend_pt, end_p)
	_selected_road_id = rid
	_selected_pt_idx = _peninsula.get_road_points(rid).size() - 1
	_refresh_road_selector()
	_world.call("rebuild_roads_and_terrain", true, false, _peninsula.get_road_bounds_xz(rid))
	_pending_nature_bake = true
	_sync_arc_stage_from_selected_road()
	_rebuild_road_handles()
	return rid


func place_prop_at(kind: String, pos: Vector3, yaw: float = 0.0, scale_f: float = 1.0) -> int:
	if _peninsula == null:
		return -1
	_push_undo_state("Place Prop")
	var idx: int = _peninsula.add_custom_prop(kind, pos, yaw, scale_f)
	_world.call("rebuild_custom_props")
	return idx


func erase_props_at(pos: Vector3, radius: float, record_undo: bool = false) -> int:
	if _peninsula == null:
		return 0
	if record_undo:
		_push_undo_state("Erase Props")
	var removed: int = _peninsula.remove_custom_props_in_radius(pos, radius)
	if removed > 0:
		_world.call("rebuild_custom_props")
	return removed


func save_map_to_path(path: String = PeninsulaData.DEFAULT_MAP_PATH) -> bool:
	if _peninsula == null:
		return false
	return _peninsula.save_to_json(path)
