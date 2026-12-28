class_name ExpeditionScorecard
extends Control

var _dim_rect: ColorRect = null
var _center_box: CenterContainer = null
var _badge_label: Label = null
var _subtitle_label: Label = null
var _stats_grid: GridContainer = null
var _prev_mouse_mode: int = Input.MOUSE_MODE_CAPTURED


func _ready() -> void:
	name = "ExpeditionScorecard"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 45
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_fit_to_viewport):
		vp.size_changed.connect(_fit_to_viewport)


func _fit_to_viewport() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _dim_rect != null:
		_dim_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _center_box != null:
		_center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _make_card_style() -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.09, 0.12, 0.96)
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = Color(0.96, 0.78, 0.36, 0.90)
	st.corner_radius_top_left = 12
	st.corner_radius_top_right = 12
	st.corner_radius_bottom_right = 12
	st.corner_radius_bottom_left = 12
	st.content_margin_left = 28.0
	st.content_margin_top = 24.0
	st.content_margin_right = 28.0
	st.content_margin_bottom = 24.0
	return st


func _make_btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = bg
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 1
	st.border_color = border
	st.corner_radius_top_left = 6
	st.corner_radius_top_right = 6
	st.corner_radius_bottom_right = 6
	st.corner_radius_bottom_left = 6
	st.content_margin_left = 12.0
	st.content_margin_top = 9.0
	st.content_margin_right = 12.0
	st.content_margin_bottom = 9.0
	return st


func _make_button(label_txt: String, primary: bool = false) -> Button:
	var b: Button = Button.new()
	b.text = label_txt
	b.custom_minimum_size = Vector2(0.0, 38.0)
	b.add_theme_font_size_override("font_size", 14)
	var bg: Color = Color(0.28, 0.20, 0.10, 0.96) if primary else Color(0.14, 0.15, 0.18, 0.96)
	var hov: Color = Color(0.40, 0.28, 0.14, 0.98) if primary else Color(0.22, 0.24, 0.28, 0.98)
	var brd: Color = Color(1.0, 0.80, 0.40, 0.92) if primary else Color(0.70, 0.62, 0.46, 0.50)
	b.add_theme_stylebox_override("normal", _make_btn_style(bg, brd))
	b.add_theme_stylebox_override("hover", _make_btn_style(hov, Color(1.0, 0.86, 0.52, 1.0)))
	b.add_theme_stylebox_override("pressed", _make_btn_style(Color(0.44, 0.30, 0.14, 1.0), Color(1.0, 0.86, 0.52, 1.0)))
	b.add_theme_color_override("font_color", Color(0.98, 0.93, 0.80))
	return b


func _build_ui() -> void:
	_dim_rect = ColorRect.new()
	_dim_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim_rect.color = Color(0.03, 0.04, 0.07, 0.76)
	_dim_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim_rect)

	_center_box = CenterContainer.new()
	_center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_center_box)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(490.0, 0.0)
	card.add_theme_stylebox_override("panel", _make_card_style())
	_center_box.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var title: Label = Label.new()
	title.text = "GRAND TOUR COMPLETE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42))
	vbox.add_child(title)

	_subtitle_label = Label.new()
	_subtitle_label.text = "North Cape Lighthouse • Seed #1994"
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_size_override("font_size", 14)
	_subtitle_label.add_theme_color_override("font_color", Color(0.76, 0.88, 0.88))
	vbox.add_child(_subtitle_label)

	var badge_box: PanelContainer = PanelContainer.new()
	badge_box.add_theme_stylebox_override("panel", _make_btn_style(Color(0.22, 0.16, 0.09, 0.94), Color(0.96, 0.76, 0.36, 0.78)))
	vbox.add_child(badge_box)

	_badge_label = Label.new()
	_badge_label.text = "AWARD: COASTAL CRUISER"
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_label.add_theme_font_size_override("font_size", 15)
	_badge_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.56))
	badge_box.add_child(_badge_label)

	var sep: HSeparator = HSeparator.new()
	vbox.add_child(sep)

	_stats_grid = GridContainer.new()
	_stats_grid.columns = 2
	_stats_grid.add_theme_constant_override("h_separation", 24)
	_stats_grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(_stats_grid)

	var sep2: HSeparator = HSeparator.new()
	vbox.add_child(sep2)

	var btn_keep: Button = _make_button("Keep Exploring Cape", true)
	btn_keep.pressed.connect(_on_keep_exploring)
	vbox.add_child(btn_keep)

	var btn_new: Button = _make_button("New Expedition (New Seed)")
	btn_new.pressed.connect(_on_new_expedition)
	vbox.add_child(btn_new)

	var btn_endless: Button = _make_button("Switch to Endless Highway")
	btn_endless.pressed.connect(_on_switch_endless)
	vbox.add_child(btn_endless)


func _pick_award(summary: Dictionary) -> String:
	var cond: float = float(summary.get("engine_condition", 100.0))
	var overheats: int = int(summary.get("overheats", 0))
	var stuck: int = int(summary.get("stuck_count", 0))
	if overheats >= 3 or cond < 50.0:
		return "SMOKE & PRAYERS"
	if overheats == 0 and stuck == 0 and cond >= 85.0:
		return "IRON WAGON"
	if stuck >= 2:
		return "SURVIVOR OF THE CAPE"
	return "COASTAL CRUISER"


func _add_stat_row(key_txt: String, val_txt: String) -> void:
	var kl: Label = Label.new()
	kl.text = key_txt
	kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kl.add_theme_font_size_override("font_size", 14)
	kl.add_theme_color_override("font_color", Color(0.84, 0.82, 0.76))
	_stats_grid.add_child(kl)

	var vl: Label = Label.new()
	vl.text = val_txt
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vl.add_theme_font_size_override("font_size", 14)
	vl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.52))
	_stats_grid.add_child(vl)


func show_summary(summary: Dictionary) -> void:
	var finish_name: String = str(summary.get("finish_name", "North Cape Lighthouse"))
	var seed_val: int = int(summary.get("world_seed", GameState.world_seed))
	var elapsed: float = maxf(0.0, float(summary.get("elapsed_sec", 0.0)))
	var mins: int = int(floor(elapsed / 60.0))
	var secs: int = int(floor(elapsed - float(mins) * 60.0))
	var disp_km: float = float(summary.get("display_km", 220.0))
	var fuel_used: float = float(summary.get("fuel_used_l", 0.0))
	var deliveries: int = int(summary.get("deliveries", 0))
	var cond: float = float(summary.get("engine_condition", 100.0))
	var overheats: int = int(summary.get("overheats", 0))
	var repairs: int = int(summary.get("repairs", 0))
	var stuck: int = int(summary.get("stuck_count", 0))

	if _subtitle_label != null:
		_subtitle_label.text = "%s • Seed #%d" % [finish_name, seed_val]
	if _badge_label != null:
		_badge_label.text = "AWARD: %s" % _pick_award(summary)

	if _stats_grid != null:
		for c: Node in _stats_grid.get_children():
			c.queue_free()
		_add_stat_row("Elapsed Time", "%02d:%02d" % [mins, secs])
		_add_stat_row("Distance Covered", "%.0f km" % disp_km)
		_add_stat_row("Fuel Burned", "%.1f L" % fuel_used)
		_add_stat_row("Deliveries Completed", "%d" % deliveries)
		_add_stat_row("Engine Condition", "%d%%" % roundi(cond))
		_add_stat_row("Overheats", "%d" % overheats)
		_add_stat_row("Repairs Made", "%d" % repairs)
		_add_stat_row("Times Stuck", "%d" % stuck)

	if DisplayServer.get_name() != "headless":
		_prev_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_fit_to_viewport()
	if not GameState._is_audit_mode():
		get_tree().paused = true


func _on_keep_exploring() -> void:
	visible = false
	get_tree().paused = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = _prev_mouse_mode if _prev_mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED


func _on_new_expedition() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	GameState.start_expedition("coast_to_cape", rng.randi_range(1000, 9999))


func _on_switch_endless() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	GameState.start_expedition("endless_highway", rng.randi_range(1000, 9999))
