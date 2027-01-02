class_name PauseMenu
extends Control

const GRAPHICS_SETTINGS_SCRIPT: Script = preload("res://scripts/core/graphics_settings.gd")

var _paper_map: Control = null
var _admin_panel: Control = null
var _card: PanelContainer = null
var _main_panel: VBoxContainer = null
var _audio_panel: VBoxContainer = null
var _graphics_panel: VBoxContainer = null
var _graphics_preset_buttons: Dictionary = {}
var _mirror_mode_buttons: Dictionary = {}
var _graphics_summary_label: Label = null
var _convoy_panel: VBoxContainer = null
var _reset_confirm_panel: VBoxContainer = null
var _pending_reset_exp_id: String = ""
var _pending_reset_seed: int = -1
var _edit_player_name: LineEdit = null
var _driver_style_buttons: Dictionary = {}
var _selected_driver_style: String = "leather"
var _edit_host_ip: LineEdit = null
var _edit_port: LineEdit = null
var _convoy_status_label: Label = null
var _btn_convoy_host: Button = null
var _btn_convoy_join: Button = null
var _btn_regroup: Button = null
var _btn_disconnect: Button = null
var _btn_convoy_resume: Button = null
var _convoy_timer: Timer = null
var _convoy_feedback: String = ""
var _convoy_prefs_loaded: bool = false
var _convoy_mode: String = "steam"
var _convoy_mode_init: bool = false
var _btn_mode_steam: Button = null
var _btn_mode_enet: Button = null
var _steam_box: VBoxContainer = null
var _enet_box: VBoxContainer = null
var _steam_state_label: Label = null
var _btn_host_steam: Button = null
var _btn_invite_steam: Button = null
var _edit_lobby_id: LineEdit = null
var _btn_copy_lobby: Button = null
var _btn_join_steam: Button = null
var _subtitle_label: Label = null
var _status_label: Label = null
var _btn_load: Button = null
var _custom_tapes_label: Label = null
var _sliders: Dictionary = {}
var _pct_labels: Dictionary = {}
var _prev_mouse_mode: int = Input.MOUSE_MODE_CAPTURED
var _dim_rect: ColorRect = null
var _center_box: CenterContainer = null


func _ready() -> void:
	name = "PauseMenu"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 40
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	_fit_to_viewport()
	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_fit_to_viewport):
		vp.size_changed.connect(_fit_to_viewport)


func _fit_to_viewport() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _dim_rect != null:
		_dim_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _center_box != null:
		_center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func set_paper_map_ref(paper_map: Control) -> void:
	_paper_map = paper_map


func set_admin_panel_ref(panel: Control) -> void:
	_admin_panel = panel


func _unhandled_input(event: InputEvent) -> void:
	if GameState.is_map_editor_active:
		return
	var is_esc: bool = event.is_action_pressed("toggle_cursor")
	if not is_esc and event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		is_esc = ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE
	if not is_esc:
		return

	if not visible and _admin_panel != null and _admin_panel.visible:
		_admin_panel.call("close_panel")
		get_viewport().set_input_as_handled()
		return

	if not visible and _paper_map != null and _paper_map.visible:
		_paper_map.toggle_visible()
		get_viewport().set_input_as_handled()
		return

	if visible and ((_audio_panel != null and _audio_panel.visible) or (_graphics_panel != null and _graphics_panel.visible) or (_convoy_panel != null and _convoy_panel.visible) or (_reset_confirm_panel != null and _reset_confirm_panel.visible)):
		show_main_panel()
		get_viewport().set_input_as_handled()
		return

	toggle_pause()
	get_viewport().set_input_as_handled()


func is_menu_open() -> bool:
	return visible


func toggle_pause() -> void:
	if visible:
		close_menu()
	else:
		open_menu(false)


func open_menu(show_audio: bool = false) -> void:
	if DisplayServer.get_name() != "headless":
		_prev_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_fit_to_viewport()
	var mgr_open: Node = _get_convoy_manager(false)
	var is_net_online: bool = (mgr_open != null and mgr_open.has_method("is_online") and bool(mgr_open.call("is_online")))
	get_tree().paused = not is_net_online
	_refresh_status_header()
	if _status_label != null:
		_status_label.text = ""
	if _btn_load != null:
		_btn_load.disabled = not GameState.has_save_file()
	_sync_sliders_from_audio()
	_sync_graphics_panel()
	if show_audio:
		show_audio_panel()
	else:
		show_main_panel()
	AudioManager.play_sfx("radio_click", -10.0, 0.92)


func close_menu() -> void:
	visible = false
	if _convoy_timer != null:
		_convoy_timer.stop()
	get_tree().paused = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	AudioManager.play_sfx("radio_click", -10.0, 1.08)


func close_menu_for_overlay() -> void:
	visible = false
	if _convoy_timer != null:
		_convoy_timer.stop()
	get_tree().paused = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_admin_panel_pressed() -> void:
	close_menu_for_overlay()
	if _admin_panel != null and _admin_panel.has_method("open_panel"):
		_admin_panel.call("open_panel")


func show_main_panel() -> void:
	if _main_panel != null:
		_main_panel.visible = true
	if _audio_panel != null:
		_audio_panel.visible = false
	if _graphics_panel != null:
		_graphics_panel.visible = false
	if _convoy_panel != null:
		_convoy_panel.visible = false
	if _reset_confirm_panel != null:
		_reset_confirm_panel.visible = false
	if _convoy_timer != null:
		_convoy_timer.stop()
	_refresh_status_header()


func show_reset_confirm_panel(exp_id: String = "", new_seed: int = -1) -> void:
	_pending_reset_exp_id = exp_id
	_pending_reset_seed = new_seed
	if _main_panel != null:
		_main_panel.visible = false
	if _audio_panel != null:
		_audio_panel.visible = false
	if _graphics_panel != null:
		_graphics_panel.visible = false
	if _convoy_panel != null:
		_convoy_panel.visible = false
	if _reset_confirm_panel != null:
		_reset_confirm_panel.visible = true
	if _convoy_timer != null:
		_convoy_timer.stop()


func show_audio_panel() -> void:
	if _main_panel != null:
		_main_panel.visible = false
	if _audio_panel != null:
		_audio_panel.visible = true
	if _graphics_panel != null:
		_graphics_panel.visible = false
	if _convoy_panel != null:
		_convoy_panel.visible = false
	if _reset_confirm_panel != null:
		_reset_confirm_panel.visible = false
	if _convoy_timer != null:
		_convoy_timer.stop()
	_sync_sliders_from_audio()
	_update_custom_tapes_label()


func show_graphics_panel() -> void:
	if _main_panel != null:
		_main_panel.visible = false
	if _audio_panel != null:
		_audio_panel.visible = false
	if _graphics_panel != null:
		_graphics_panel.visible = true
	if _convoy_panel != null:
		_convoy_panel.visible = false
	if _reset_confirm_panel != null:
		_reset_confirm_panel.visible = false
	if _convoy_timer != null:
		_convoy_timer.stop()
	_sync_graphics_panel()


func show_convoy_panel() -> void:
	if _main_panel != null:
		_main_panel.visible = false
	if _audio_panel != null:
		_audio_panel.visible = false
	if _graphics_panel != null:
		_graphics_panel.visible = false
	if _convoy_panel != null:
		_convoy_panel.visible = true
	if _reset_confirm_panel != null:
		_reset_confirm_panel.visible = false
	_convoy_feedback = ""
	var mgr: Node = _get_convoy_manager(not GameState._is_audit_mode())
	if not _convoy_mode_init:
		_convoy_mode_init = true
		if mgr != null and mgr.has_method("get_steam_status"):
			var st_s: Dictionary = mgr.call("get_steam_status") as Dictionary
			_convoy_mode = "steam" if bool(st_s.get("installed", false)) else "enet"
		else:
			_convoy_mode = "enet"
	if not _convoy_prefs_loaded:
		_load_convoy_prefs_into_fields()
	_sync_convoy_panel()
	if _convoy_timer != null:
		_convoy_timer.start()


func _refresh_status_header() -> void:
	if _subtitle_label == null:
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	var region_lbl: String = GameState.get_region_name_for_pos(cam.global_position) if cam != null else "Cove Coast"
	var cur_s: Node = get_tree().current_scene
	if cur_s != null and cur_s.has_method("get_loaded_chunk_indices"):
		var mode_tag: String = "Endless"
		var p_var: Variant = cur_s.get("peninsula")
		if p_var != null and p_var.has_method("is_expedition_mode") and bool(p_var.call("is_expedition_mode")):
			var edef: Dictionary = p_var.call("get_expedition_def") as Dictionary
			var legs_arr: Array = edef.get("legs", []) as Array
			var leg_cnt: int = maxi(1, legs_arr.size())
			var exp_lbl: String = str(edef.get("name", "Grand Tour")).split(":")[0]
			mode_tag = "%s • Leg %d/%d" % [exp_lbl, GameState.expedition_leg_index + 1, leg_cnt]
		_subtitle_label.text = "%s • %s • %s • $%d • Seed #%d" % [mode_tag, region_lbl, GameState.format_clock(), GameState.money, GameState.world_seed]
	else:
		_subtitle_label.text = "%s • %s • $%d" % [region_lbl, GameState.format_clock(), GameState.money]


func _update_custom_tapes_label() -> void:
	if _custom_tapes_label != null:
		_custom_tapes_label.text = "Custom Tapes (user://music/): %d loaded" % AudioManager.get_custom_tape_count()


func _sync_sliders_from_audio() -> void:
	for key: String in _sliders.keys():
		var val: float = AudioManager.get_bus_volume(key)
		var sl: HSlider = _sliders[key] as HSlider
		if sl != null:
			sl.set_value_no_signal(val)
		var lbl: Label = _pct_labels.get(key) as Label
		if lbl != null:
			lbl.text = "%d%%" % roundi(val * 100.0)


func _make_card_style() -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.09, 0.11, 0.94)
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = Color(0.90, 0.72, 0.42, 0.72)
	st.corner_radius_top_left = 10
	st.corner_radius_top_right = 10
	st.corner_radius_bottom_right = 10
	st.corner_radius_bottom_left = 10
	st.content_margin_left = 26.0
	st.content_margin_top = 22.0
	st.content_margin_right = 26.0
	st.content_margin_bottom = 22.0
	return st


func _make_button_style(bg: Color, border: Color) -> StyleBoxFlat:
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


func _make_menu_button(text: String, primary: bool = false) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0.0, 38.0)
	b.add_theme_font_size_override("font_size", 15)
	var base_bg: Color = Color(0.24, 0.19, 0.12, 0.96) if primary else Color(0.14, 0.15, 0.17, 0.96)
	var hov_bg: Color = Color(0.36, 0.27, 0.15, 0.98) if primary else Color(0.22, 0.23, 0.26, 0.98)
	var border_col: Color = Color(0.95, 0.76, 0.42, 0.85) if primary else Color(0.70, 0.62, 0.46, 0.48)
	b.add_theme_stylebox_override("normal", _make_button_style(base_bg, border_col))
	b.add_theme_stylebox_override("hover", _make_button_style(hov_bg, Color(1.0, 0.84, 0.50, 0.95)))
	b.add_theme_stylebox_override("pressed", _make_button_style(Color(0.42, 0.30, 0.14, 1.0), Color(1.0, 0.84, 0.50, 1.0)))
	b.add_theme_stylebox_override("disabled", _make_button_style(Color(0.10, 0.10, 0.12, 0.65), Color(0.35, 0.35, 0.38, 0.35)))
	b.add_theme_color_override("font_color", Color(0.98, 0.92, 0.80))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.88))
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.55, 0.55, 0.75))
	return b


func _build_ui() -> void:
	_dim_rect = ColorRect.new()
	_dim_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim_rect.color = Color(0.03, 0.04, 0.06, 0.72)
	_dim_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim_rect)

	_center_box = CenterContainer.new()
	_center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_center_box)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(440.0, 0.0)
	_card.add_theme_stylebox_override("panel", _make_card_style())
	_center_box.add_child(_card)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 12)
	_card.add_child(root_vbox)

	var title: Label = Label.new()
	title.text = "COASTLINE '94"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.98, 0.80, 0.44))
	root_vbox.add_child(title)

	_subtitle_label = Label.new()
	_subtitle_label.text = "Cove Coast • 16:30 • $120"
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_size_override("font_size", 13)
	_subtitle_label.add_theme_color_override("font_color", Color(0.76, 0.86, 0.88, 0.92))
	root_vbox.add_child(_subtitle_label)

	var sep: HSeparator = HSeparator.new()
	root_vbox.add_child(sep)

	# --- MAIN PANEL ---
	_main_panel = VBoxContainer.new()
	_main_panel.name = "MainPanel"
	_main_panel.add_theme_constant_override("separation", 9)
	root_vbox.add_child(_main_panel)

	var btn_resume: Button = _make_menu_button("Resume", true)
	btn_resume.pressed.connect(close_menu)
	_main_panel.add_child(btn_resume)

	var btn_save: Button = _make_menu_button("Save Game")
	btn_save.pressed.connect(_on_save_pressed)
	_main_panel.add_child(btn_save)

	_btn_load = _make_menu_button("Load Last Save")
	_btn_load.pressed.connect(_on_load_pressed)
	_main_panel.add_child(_btn_load)

	var btn_audio: Button = _make_menu_button("Audio Settings")
	btn_audio.pressed.connect(show_audio_panel)
	_main_panel.add_child(btn_audio)

	var btn_graphics: Button = _make_menu_button("Graphics Settings")
	btn_graphics.name = "BtnGraphics"
	btn_graphics.pressed.connect(show_graphics_panel)
	_main_panel.add_child(btn_graphics)

	var btn_convoy: Button = _make_menu_button("Online Convoy (Co-op)")
	btn_convoy.name = "BtnOnlineConvoy"
	btn_convoy.pressed.connect(show_convoy_panel)
	_main_panel.add_child(btn_convoy)

	var btn_new_timber: Button = _make_menu_button("New Timber Ridge Highway (76 km)")
	btn_new_timber.pressed.connect(_on_new_timber_ridge_pressed)
	_main_panel.add_child(btn_new_timber)

	var btn_new_exp: Button = _make_menu_button("New Coast to Cape Expedition (220 km)")
	btn_new_exp.pressed.connect(_on_new_expedition_pressed)
	_main_panel.add_child(btn_new_exp)

	var btn_new_endless: Button = _make_menu_button("New Endless Highway (Free Roam)")
	btn_new_endless.pressed.connect(_on_new_endless_pressed)
	_main_panel.add_child(btn_new_endless)

	var btn_reset_game: Button = _make_menu_button("Reset Game & Upgrades")
	btn_reset_game.name = "BtnResetGame"
	btn_reset_game.add_theme_color_override("font_color", Color(1.0, 0.56, 0.44))
	btn_reset_game.pressed.connect(_on_reset_game_pressed)
	_main_panel.add_child(btn_reset_game)

	var btn_admin: Button = _make_menu_button("Admin Panel [F9]")
	btn_admin.name = "BtnAdminPanel"
	btn_admin.custom_minimum_size = Vector2(0.0, 32.0)
	btn_admin.add_theme_font_size_override("font_size", 13)
	btn_admin.add_theme_stylebox_override("normal", _make_button_style(Color(0.11, 0.12, 0.14, 0.88), Color(0.62, 0.56, 0.42, 0.36)))
	btn_admin.add_theme_color_override("font_color", Color(0.84, 0.82, 0.74))
	btn_admin.pressed.connect(_on_admin_panel_pressed)
	_main_panel.add_child(btn_admin)

	var btn_quit: Button = _make_menu_button("Quit to Desktop")
	btn_quit.pressed.connect(_on_quit_pressed)
	_main_panel.add_child(btn_quit)

	# --- RESET CONFIRMATION PANEL ---
	_reset_confirm_panel = VBoxContainer.new()
	_reset_confirm_panel.name = "ResetConfirmPanel"
	_reset_confirm_panel.visible = false
	_reset_confirm_panel.add_theme_constant_override("separation", 12)
	root_vbox.add_child(_reset_confirm_panel)

	var rc_hdr: Label = Label.new()
	rc_hdr.text = "CONFIRM RESET"
	rc_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rc_hdr.add_theme_font_size_override("font_size", 17)
	rc_hdr.add_theme_color_override("font_color", Color(1.0, 0.52, 0.40))
	_reset_confirm_panel.add_child(rc_hdr)

	var rc_msg: Label = Label.new()
	rc_msg.text = "All progress, money, and vehicle upgrades will be reset. Are you sure?"
	rc_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rc_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rc_msg.add_theme_font_size_override("font_size", 14)
	rc_msg.add_theme_color_override("font_color", Color(0.95, 0.90, 0.80))
	_reset_confirm_panel.add_child(rc_msg)

	var rc_btns: HBoxContainer = HBoxContainer.new()
	rc_btns.add_theme_constant_override("separation", 10)
	_reset_confirm_panel.add_child(rc_btns)

	var btn_confirm_reset: Button = _make_menu_button("Confirm Reset", true)
	btn_confirm_reset.name = "BtnConfirmReset"
	btn_confirm_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_confirm_reset.add_theme_color_override("font_color", Color(1.0, 0.62, 0.50))
	btn_confirm_reset.pressed.connect(_on_confirm_reset_pressed)
	rc_btns.add_child(btn_confirm_reset)

	var btn_cancel_reset: Button = _make_menu_button("Cancel")
	btn_cancel_reset.name = "BtnCancelReset"
	btn_cancel_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_cancel_reset.pressed.connect(show_main_panel)
	rc_btns.add_child(btn_cancel_reset)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", Color(0.96, 0.82, 0.44))
	_main_panel.add_child(_status_label)

	# --- AUDIO SETTINGS PANEL ---
	_audio_panel = VBoxContainer.new()
	_audio_panel.name = "AudioPanel"
	_audio_panel.visible = false
	_audio_panel.add_theme_constant_override("separation", 9)
	root_vbox.add_child(_audio_panel)

	var audio_hdr: Label = Label.new()
	audio_hdr.text = "AUDIO MIXER"
	audio_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	audio_hdr.add_theme_font_size_override("font_size", 16)
	audio_hdr.add_theme_color_override("font_color", Color(0.96, 0.86, 0.62))
	_audio_panel.add_child(audio_hdr)

	var rows: Array = [
		["master", "Master Volume"],
		["vehicle", "Engine & Vehicle"],
		["radio", "Radio & Cassettes"],
		["ambience", "Nature & Ambience"],
		["sfx", "Sound Effects (SFX)"]
	]
	for r: Array in rows:
		var key: String = str(r[0])
		var label_txt: String = str(r[1])
		var row_box: VBoxContainer = VBoxContainer.new()
		row_box.add_theme_constant_override("separation", 2)
		_audio_panel.add_child(row_box)

		var top_h: HBoxContainer = HBoxContainer.new()
		row_box.add_child(top_h)

		var lbl: Label = Label.new()
		lbl.text = label_txt
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.90, 0.88, 0.82))
		top_h.add_child(lbl)

		var pct: Label = Label.new()
		pct.text = "85%"
		pct.add_theme_font_size_override("font_size", 13)
		pct.add_theme_color_override("font_color", Color(0.96, 0.80, 0.44))
		top_h.add_child(pct)
		_pct_labels[key] = pct

		var sl: HSlider = HSlider.new()
		sl.name = "Slider_" + key
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.02
		sl.value = AudioManager.get_bus_volume(key)
		sl.value_changed.connect(_on_slider_changed.bind(key))
		row_box.add_child(sl)
		_sliders[key] = sl

	var tape_box: PanelContainer = PanelContainer.new()
	tape_box.add_theme_stylebox_override("panel", _make_button_style(Color(0.11, 0.12, 0.14, 0.90), Color(0.76, 0.66, 0.44, 0.38)))
	_audio_panel.add_child(tape_box)

	var tape_v: VBoxContainer = VBoxContainer.new()
	tape_v.add_theme_constant_override("separation", 6)
	tape_box.add_child(tape_v)

	_custom_tapes_label = Label.new()
	_custom_tapes_label.text = "Custom Tapes (user://music/): 0 loaded"
	_custom_tapes_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_custom_tapes_label.add_theme_font_size_override("font_size", 12)
	_custom_tapes_label.add_theme_color_override("font_color", Color(0.78, 0.88, 0.86))
	tape_v.add_child(_custom_tapes_label)

	var tape_btns: HBoxContainer = HBoxContainer.new()
	tape_btns.add_theme_constant_override("separation", 8)
	tape_v.add_child(tape_btns)

	var btn_open_dir: Button = _make_menu_button("Open Music Folder")
	btn_open_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_open_dir.custom_minimum_size = Vector2(0.0, 32.0)
	btn_open_dir.add_theme_font_size_override("font_size", 12)
	btn_open_dir.pressed.connect(_on_open_music_folder)
	tape_btns.add_child(btn_open_dir)

	var btn_reload: Button = _make_menu_button("Reload Tapes")
	btn_reload.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_reload.custom_minimum_size = Vector2(0.0, 32.0)
	btn_reload.add_theme_font_size_override("font_size", 12)
	btn_reload.pressed.connect(_on_reload_tapes)
	tape_btns.add_child(btn_reload)

	var foot_btns: HBoxContainer = HBoxContainer.new()
	foot_btns.add_theme_constant_override("separation", 8)
	_audio_panel.add_child(foot_btns)

	var btn_reset: Button = _make_menu_button("Reset Defaults")
	btn_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_reset.pressed.connect(_on_reset_defaults)
	foot_btns.add_child(btn_reset)

	var btn_back: Button = _make_menu_button("Back", true)
	btn_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_back.pressed.connect(show_main_panel)
	foot_btns.add_child(btn_back)

	# --- GRAPHICS SETTINGS PANEL ---
	_graphics_panel = VBoxContainer.new()
	_graphics_panel.name = "GraphicsPanel"
	_graphics_panel.visible = false
	_graphics_panel.add_theme_constant_override("separation", 9)
	root_vbox.add_child(_graphics_panel)

	var gfx_hdr: Label = Label.new()
	gfx_hdr.text = "GRAPHICS PRESET"
	gfx_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gfx_hdr.add_theme_font_size_override("font_size", 16)
	gfx_hdr.add_theme_color_override("font_color", Color(0.96, 0.86, 0.62))
	_graphics_panel.add_child(gfx_hdr)

	var preset_defs: Array[Array] = [
		["low", "Low — Max FPS"],
		["medium", "Medium — Balanced"],
		["high", "High — Cinematic"]
	]
	for pdef: Array in preset_defs:
		var pid: String = str(pdef[0])
		var plabel: String = str(pdef[1])
		var pbtn: Button = _make_menu_button(plabel, false)
		pbtn.name = "BtnPreset_" + pid
		pbtn.pressed.connect(_on_graphics_preset_pressed.bind(pid))
		_graphics_panel.add_child(pbtn)
		_graphics_preset_buttons[pid] = pbtn

	var mir_hdr: Label = Label.new()
	mir_hdr.text = "CAR MIRRORS ([F6] IN-CAR)"
	mir_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mir_hdr.add_theme_font_size_override("font_size", 13)
	mir_hdr.add_theme_color_override("font_color", Color(0.96, 0.86, 0.62))
	_graphics_panel.add_child(mir_hdr)

	var mir_row: HBoxContainer = HBoxContainer.new()
	mir_row.add_theme_constant_override("separation", 6)
	_graphics_panel.add_child(mir_row)
	for mdef: Array in [["off", "Off"], ["low", "Low"], ["normal", "Normal"]]:
		var mid: String = str(mdef[0])
		var mlabel: String = str(mdef[1])
		var mbtn: Button = _make_menu_button(mlabel, false)
		mbtn.name = "BtnMirror_" + mid
		mbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mbtn.pressed.connect(_on_mirror_mode_pressed.bind(mid))
		mir_row.add_child(mbtn)
		_mirror_mode_buttons[mid] = mbtn

	var summary_box: PanelContainer = PanelContainer.new()
	summary_box.add_theme_stylebox_override("panel", _make_button_style(Color(0.11, 0.12, 0.14, 0.90), Color(0.76, 0.66, 0.44, 0.38)))
	_graphics_panel.add_child(summary_box)

	_graphics_summary_label = Label.new()
	_graphics_summary_label.name = "GraphicsSummaryLabel"
	_graphics_summary_label.text = ""
	_graphics_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_graphics_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_graphics_summary_label.add_theme_font_size_override("font_size", 12)
	_graphics_summary_label.add_theme_color_override("font_color", Color(0.78, 0.88, 0.86))
	summary_box.add_child(_graphics_summary_label)

	var btn_gfx_back: Button = _make_menu_button("Back", true)
	btn_gfx_back.name = "BtnGraphicsBack"
	btn_gfx_back.pressed.connect(show_main_panel)
	_graphics_panel.add_child(btn_gfx_back)

	_sync_graphics_panel()

	# --- ONLINE CONVOY PANEL (2-4 PLAYERS) ---
	_convoy_panel = VBoxContainer.new()
	_convoy_panel.name = "ConvoyPanel"
	_convoy_panel.visible = false
	_convoy_panel.add_theme_constant_override("separation", 8)
	root_vbox.add_child(_convoy_panel)

	var convoy_hdr: Label = Label.new()
	convoy_hdr.text = "ONLINE CONVOY (2-4 PLAYERS)"
	convoy_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	convoy_hdr.add_theme_font_size_override("font_size", 16)
	convoy_hdr.add_theme_color_override("font_color", Color(0.96, 0.86, 0.62))
	_convoy_panel.add_child(convoy_hdr)

	var mode_row: HBoxContainer = HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	_convoy_panel.add_child(mode_row)

	_btn_mode_steam = _make_menu_button("Steam Lobby (No VPN)", true)
	_btn_mode_steam.name = "BtnModeSteam"
	_btn_mode_steam.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_mode_steam.custom_minimum_size = Vector2(0.0, 34.0)
	_btn_mode_steam.add_theme_font_size_override("font_size", 13)
	_btn_mode_steam.pressed.connect(_set_convoy_mode.bind("steam"))
	mode_row.add_child(_btn_mode_steam)

	_btn_mode_enet = _make_menu_button("Direct IP / LAN", false)
	_btn_mode_enet.name = "BtnModeEnet"
	_btn_mode_enet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_mode_enet.custom_minimum_size = Vector2(0.0, 34.0)
	_btn_mode_enet.add_theme_font_size_override("font_size", 13)
	_btn_mode_enet.pressed.connect(_set_convoy_mode.bind("enet"))
	mode_row.add_child(_btn_mode_enet)

	var name_lbl: Label = Label.new()
	name_lbl.text = "Player Name"
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.add_theme_color_override("font_color", Color(0.88, 0.85, 0.78))
	_convoy_panel.add_child(name_lbl)

	_edit_player_name = _make_line_edit("EditPlayerName", "Driver", "Driver")
	_convoy_panel.add_child(_edit_player_name)

	var style_lbl: Label = Label.new()
	style_lbl.text = "Driver Outfit"
	style_lbl.add_theme_font_size_override("font_size", 12)
	style_lbl.add_theme_color_override("font_color", Color(0.88, 0.85, 0.78))
	_convoy_panel.add_child(style_lbl)

	var style_row: HBoxContainer = HBoxContainer.new()
	style_row.name = "DriverOutfitRow"
	style_row.add_theme_constant_override("separation", 6)
	_convoy_panel.add_child(style_row)
	var style_defs: Array[Array] = [
		["leather", "Leather"],
		["denim", "Denim"],
		["flannel", "Flannel"],
		["windbreaker", "90s Track"]
	]
	for sd: Array in style_defs:
		var sid: String = str(sd[0])
		var slbl: String = str(sd[1])
		var sbtn: Button = _make_menu_button(slbl, sid == _selected_driver_style)
		sbtn.name = "BtnStyle_" + sid
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.custom_minimum_size = Vector2(0.0, 32.0)
		sbtn.add_theme_font_size_override("font_size", 12)
		sbtn.pressed.connect(_on_driver_style_pressed.bind(sid))
		style_row.add_child(sbtn)
		_driver_style_buttons[sid] = sbtn

	# --- STEAM LOBBY TAB (AppID 480, Valve SDR) ---
	_steam_box = VBoxContainer.new()
	_steam_box.name = "SteamConvoyBox"
	_steam_box.add_theme_constant_override("separation", 7)
	_convoy_panel.add_child(_steam_box)

	_steam_state_label = Label.new()
	_steam_state_label.name = "SteamStateLabel"
	_steam_state_label.text = "Steam Offline — Open Steam client to host/join (AppID 480)"
	_steam_state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_steam_state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_steam_state_label.add_theme_font_size_override("font_size", 12)
	_steam_state_label.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96))
	_steam_box.add_child(_steam_state_label)

	var steam_hj_row: HBoxContainer = HBoxContainer.new()
	steam_hj_row.add_theme_constant_override("separation", 8)
	_steam_box.add_child(steam_hj_row)

	_btn_host_steam = _make_menu_button("Host Steam Lobby", true)
	_btn_host_steam.name = "BtnHostSteam"
	_btn_host_steam.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_host_steam.custom_minimum_size = Vector2(0.0, 36.0)
	_btn_host_steam.add_theme_font_size_override("font_size", 14)
	_btn_host_steam.pressed.connect(_on_steam_host_pressed)
	steam_hj_row.add_child(_btn_host_steam)

	_btn_invite_steam = _make_menu_button("Invite Friend", false)
	_btn_invite_steam.name = "BtnInviteSteam"
	_btn_invite_steam.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_invite_steam.custom_minimum_size = Vector2(0.0, 36.0)
	_btn_invite_steam.add_theme_font_size_override("font_size", 14)
	_btn_invite_steam.disabled = true
	_btn_invite_steam.pressed.connect(_on_steam_invite_pressed)
	steam_hj_row.add_child(_btn_invite_steam)

	var lobby_lbl: Label = Label.new()
	lobby_lbl.text = "Steam Lobby ID"
	lobby_lbl.add_theme_font_size_override("font_size", 12)
	lobby_lbl.add_theme_color_override("font_color", Color(0.88, 0.85, 0.78))
	_steam_box.add_child(lobby_lbl)

	var lobby_row: HBoxContainer = HBoxContainer.new()
	lobby_row.add_theme_constant_override("separation", 6)
	_steam_box.add_child(lobby_row)

	_edit_lobby_id = _make_line_edit("EditLobbyID", "", "Paste Steam Lobby ID...")
	_edit_lobby_id.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit_lobby_id.size_flags_stretch_ratio = 2.1
	_edit_lobby_id.text_submitted.connect(func(_t: String) -> void: _on_steam_join_pressed())
	lobby_row.add_child(_edit_lobby_id)

	_btn_copy_lobby = _make_menu_button("Copy ID", false)
	_btn_copy_lobby.name = "BtnCopyLobbyID"
	_btn_copy_lobby.custom_minimum_size = Vector2(72.0, 34.0)
	_btn_copy_lobby.add_theme_font_size_override("font_size", 12)
	_btn_copy_lobby.pressed.connect(_on_steam_copy_lobby_pressed)
	lobby_row.add_child(_btn_copy_lobby)

	_btn_join_steam = _make_menu_button("Join Lobby", false)
	_btn_join_steam.name = "BtnJoinSteam"
	_btn_join_steam.custom_minimum_size = Vector2(88.0, 34.0)
	_btn_join_steam.add_theme_font_size_override("font_size", 12)
	_btn_join_steam.pressed.connect(_on_steam_join_pressed)
	lobby_row.add_child(_btn_join_steam)

	# --- DIRECT ENET UDP TAB (LAN / Tailscale / Radmin VPN) ---
	_enet_box = VBoxContainer.new()
	_enet_box.name = "EnetConvoyBox"
	_enet_box.visible = false
	_enet_box.add_theme_constant_override("separation", 7)
	_convoy_panel.add_child(_enet_box)

	var addr_row: HBoxContainer = HBoxContainer.new()
	addr_row.add_theme_constant_override("separation", 8)
	_enet_box.add_child(addr_row)

	var ip_col: VBoxContainer = VBoxContainer.new()
	ip_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ip_col.size_flags_stretch_ratio = 2.4
	ip_col.add_theme_constant_override("separation", 3)
	addr_row.add_child(ip_col)
	var ip_lbl: Label = Label.new()
	ip_lbl.text = "Host IP / VPN"
	ip_lbl.add_theme_font_size_override("font_size", 12)
	ip_lbl.add_theme_color_override("font_color", Color(0.88, 0.85, 0.78))
	ip_col.add_child(ip_lbl)
	_edit_host_ip = _make_line_edit("EditHostIP", "127.0.0.1", "127.0.0.1")
	ip_col.add_child(_edit_host_ip)

	var port_col: VBoxContainer = VBoxContainer.new()
	port_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	port_col.size_flags_stretch_ratio = 1.0
	port_col.add_theme_constant_override("separation", 3)
	addr_row.add_child(port_col)
	var port_lbl: Label = Label.new()
	port_lbl.text = "Port"
	port_lbl.add_theme_font_size_override("font_size", 12)
	port_lbl.add_theme_color_override("font_color", Color(0.88, 0.85, 0.78))
	port_col.add_child(port_lbl)
	_edit_port = _make_line_edit("EditPort", "24594", "24594")
	port_col.add_child(_edit_port)

	var hj_row: HBoxContainer = HBoxContainer.new()
	hj_row.add_theme_constant_override("separation", 8)
	_enet_box.add_child(hj_row)

	_btn_convoy_host = _make_menu_button("Host Convoy", true)
	_btn_convoy_host.name = "BtnHostConvoy"
	_btn_convoy_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_convoy_host.pressed.connect(_on_convoy_host_pressed)
	hj_row.add_child(_btn_convoy_host)

	_btn_convoy_join = _make_menu_button("Join Convoy", false)
	_btn_convoy_join.name = "BtnJoinConvoy"
	_btn_convoy_join.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_convoy_join.pressed.connect(_on_convoy_join_pressed)
	hj_row.add_child(_btn_convoy_join)

	var c_status_box: PanelContainer = PanelContainer.new()
	c_status_box.add_theme_stylebox_override("panel", _make_button_style(Color(0.11, 0.12, 0.14, 0.90), Color(0.76, 0.66, 0.44, 0.38)))
	_convoy_panel.add_child(c_status_box)

	_convoy_status_label = Label.new()
	_convoy_status_label.name = "ConvoyStatusLabel"
	_convoy_status_label.text = "Offline • Direct ENet UDP\n(Use LAN / Tailscale / Radmin VPN)"
	_convoy_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_convoy_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_convoy_status_label.add_theme_font_size_override("font_size", 12)
	_convoy_status_label.add_theme_color_override("font_color", Color(0.78, 0.88, 0.86))
	c_status_box.add_child(_convoy_status_label)

	var act_row: HBoxContainer = HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	_convoy_panel.add_child(act_row)

	_btn_regroup = _make_menu_button("Regroup to Friend", false)
	_btn_regroup.name = "BtnRegroup"
	_btn_regroup.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_regroup.disabled = true
	_btn_regroup.pressed.connect(_on_convoy_regroup_pressed)
	act_row.add_child(_btn_regroup)

	_btn_disconnect = _make_menu_button("Disconnect", false)
	_btn_disconnect.name = "BtnDisconnect"
	_btn_disconnect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_disconnect.disabled = true
	_btn_disconnect.pressed.connect(_on_convoy_disconnect_pressed)
	act_row.add_child(_btn_disconnect)

	_btn_convoy_resume = _make_menu_button("Drive Now (Lobby Live)", true)
	_btn_convoy_resume.name = "BtnConvoyDriveNow"
	_btn_convoy_resume.visible = false
	_btn_convoy_resume.pressed.connect(close_menu)
	_convoy_panel.add_child(_btn_convoy_resume)

	var btn_convoy_back: Button = _make_menu_button("Back", true)
	btn_convoy_back.name = "BtnConvoyBack"
	btn_convoy_back.pressed.connect(show_main_panel)
	_convoy_panel.add_child(btn_convoy_back)

	_convoy_timer = Timer.new()
	_convoy_timer.wait_time = 0.5
	_convoy_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_convoy_timer.timeout.connect(_sync_convoy_panel)
	add_child(_convoy_timer)


func _on_slider_changed(val: float, key: String) -> void:
	AudioManager.set_bus_volume(key, val, true)
	var lbl: Label = _pct_labels.get(key) as Label
	if lbl != null:
		lbl.text = "%d%%" % roundi(val * 100.0)


func _on_save_pressed() -> void:
	var ok: bool = GameState.save_game()
	AudioManager.play_sfx("radio_click", -8.0, 1.15 if ok else 0.72)
	if _status_label != null:
		_status_label.text = "Game saved!" if ok else "Save unavailable in audit mode."
	if _btn_load != null:
		_btn_load.disabled = not GameState.has_save_file()


func _on_load_pressed() -> void:
	if not GameState.has_save_file():
		if _status_label != null:
			_status_label.text = "No save file found."
		return
	var ok: bool = GameState.load_game("", true)
	if ok:
		close_menu()
		GameState.show_toast("Last save loaded.")
	elif _status_label != null:
		_status_label.text = "Failed to load save."


func _on_new_expedition_pressed() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var next_seed: int = rng.randi_range(1000, 9999)
	show_reset_confirm_panel("coast_to_cape", next_seed)


func _on_new_timber_ridge_pressed() -> void:
	show_reset_confirm_panel("timber_ridge_highway", 1994)


func _on_new_endless_pressed() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var next_seed: int = rng.randi_range(1000, 9999)
	show_reset_confirm_panel("endless_highway", next_seed)


func _on_reset_game_pressed() -> void:
	show_reset_confirm_panel("", -1)


func _on_confirm_reset_pressed() -> void:
	var exp_id: String = _pending_reset_exp_id
	var seed_val: int = _pending_reset_seed
	_pending_reset_exp_id = ""
	_pending_reset_seed = -1
	close_menu()
	GameState.reset_all_progress(exp_id, seed_val)
	if exp_id.is_empty():
		GameState.show_toast("Progress and all vehicle upgrades reset to stock.")


func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().quit()


func _on_open_music_folder() -> void:
	var dir_path: String = AudioManager.get_custom_music_dir()
	OS.shell_open(dir_path)


func _on_reload_tapes() -> void:
	var cnt: int = AudioManager.reload_custom_tapes()
	_update_custom_tapes_label()
	AudioManager.play_sfx("cassette_insert", -8.0, 1.0)
	GameState.show_toast("Loaded %d custom tape(s)." % cnt)


func _on_reset_defaults() -> void:
	AudioManager.reset_audio_defaults()
	_sync_sliders_from_audio()
	AudioManager.play_sfx("radio_click", -8.0, 1.0)


func _apply_button_highlight(btn: Button, primary: bool) -> void:
	var base_bg: Color = Color(0.24, 0.19, 0.12, 0.96) if primary else Color(0.14, 0.15, 0.17, 0.96)
	var hov_bg: Color = Color(0.36, 0.27, 0.15, 0.98) if primary else Color(0.22, 0.23, 0.26, 0.98)
	var border_col: Color = Color(0.95, 0.76, 0.42, 0.85) if primary else Color(0.70, 0.62, 0.46, 0.48)
	btn.add_theme_stylebox_override("normal", _make_button_style(base_bg, border_col))
	btn.add_theme_stylebox_override("hover", _make_button_style(hov_bg, Color(1.0, 0.84, 0.50, 0.95)))
	btn.add_theme_stylebox_override("pressed", _make_button_style(Color(0.42, 0.30, 0.14, 1.0), Color(1.0, 0.84, 0.50, 1.0)))
	btn.add_theme_stylebox_override("disabled", _make_button_style(Color(0.10, 0.10, 0.12, 0.65), Color(0.35, 0.35, 0.38, 0.35)))
	btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.80) if primary else Color(0.98, 0.92, 0.80))


func _sync_graphics_panel() -> void:
	var active_id: String = str(GRAPHICS_SETTINGS_SCRIPT.call("get_active_preset_id"))
	var cfg: Dictionary = GRAPHICS_SETTINGS_SCRIPT.call("get_preset_config", active_id) as Dictionary
	for pid_var: Variant in _graphics_preset_buttons.keys():
		var pid: String = str(pid_var)
		var btn: Button = _graphics_preset_buttons[pid] as Button
		if btn != null:
			_apply_button_highlight(btn, pid == active_id)
	var active_mirror: String = str(GRAPHICS_SETTINGS_SCRIPT.call("get_mirror_mode"))
	for mid_var: Variant in _mirror_mode_buttons.keys():
		var mid: String = str(mid_var)
		var mbtn: Button = _mirror_mode_buttons[mid] as Button
		if mbtn != null:
			_apply_button_highlight(mbtn, mid == active_mirror)
	if _graphics_summary_label != null:
		var shadow_mode: int = int(cfg["shadow_mode"])
		var shadow_name: String = "Orthogonal"
		if shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS:
			shadow_name = "2-Split"
		elif shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS:
			shadow_name = "4-Split"
		var tree_sh_txt: String = "Tree shadows on" if bool(cfg["tree_shadows"]) else "Tree shadows off"
		var ssao_txt: String = "%d%%" % roundi(float(cfg["ssao_scale"]) * 100.0) if bool(cfg["ssao"]) else "Off"
		var ssil_txt: String = "On" if bool(cfg["ssil"]) else "Off"
		var fog_txt: String = "Volumetric + Mist" if (bool(cfg["volumetric_fog"]) and bool(cfg["valley_mist"])) else ("Volumetric" if bool(cfg["volumetric_fog"]) else ("Mist" if bool(cfg["valley_mist"]) else "Off"))
		var vis_pct: int = roundi(float(cfg["vis_scale"]) * 100.0)
		var part_pct: int = roundi(float(cfg["particle_ratio"]) * 100.0)
		var bird_pct: int = roundi(float(cfg["bird_scale"]) * 100.0)
		_graphics_summary_label.text = (
			"%s\n"
			+ "Shadows: %s (%.0f m, %s)\n"
			+ "SSAO / SSIL: %s / %s\n"
			+ "Fog: %s\n"
			+ "Draw Distance: %d%%\n"
			+ "Nature Density: %d%% particles • %d%% birds\n"
			+ "Mirrors: %s ([F6] quick toggle)\n"
			+ "Applies live immediately."
		) % [
			str(cfg["label"]),
			shadow_name,
			float(cfg["shadow_dist"]),
			tree_sh_txt,
			ssao_txt,
			ssil_txt,
			fog_txt,
			vis_pct,
			part_pct,
			bird_pct,
			active_mirror.to_upper()
		]


func _on_graphics_preset_pressed(preset_id: String) -> void:
	GRAPHICS_SETTINGS_SCRIPT.call("set_preset", preset_id, get_tree(), true)
	_sync_graphics_panel()
	AudioManager.play_sfx("radio_click", -10.0, 1.04)


func _on_mirror_mode_pressed(mode: String) -> void:
	GRAPHICS_SETTINGS_SCRIPT.call("set_mirror_mode", mode, get_tree(), true)
	_sync_graphics_panel()
	AudioManager.play_sfx("radio_click", -10.0, 1.08)


func _make_line_edit(node_name: String, default_text: String, placeholder: String) -> LineEdit:
	var le: LineEdit = LineEdit.new()
	le.name = node_name
	le.text = default_text
	le.placeholder_text = placeholder
	le.custom_minimum_size = Vector2(0.0, 34.0)
	le.add_theme_font_size_override("font_size", 14)
	le.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84))
	le.add_theme_stylebox_override("normal", _make_button_style(Color(0.11, 0.12, 0.15, 0.96), Color(0.70, 0.62, 0.46, 0.50)))
	le.add_theme_stylebox_override("focus", _make_button_style(Color(0.14, 0.15, 0.18, 0.98), Color(0.98, 0.80, 0.44, 0.92)))
	return le


func _get_convoy_manager(create_if_missing: bool = false) -> Node:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	var existing: Node = tree.root.get_node_or_null("ConvoyNetManager")
	if existing != null:
		return existing
	if not create_if_missing:
		return null
	var net_path: String = "res://scripts/net/convoy_net_manager.gd"
	if not ResourceLoader.exists(net_path):
		return null
	var net_script: Script = load(net_path) as Script
	if net_script == null:
		return null
	return net_script.call("get_or_create", tree) as Node


func _load_convoy_prefs_into_fields() -> void:
	_convoy_prefs_loaded = true
	var prefs: Dictionary = {}
	var mgr: Node = _get_convoy_manager(false)
	if mgr != null and mgr.has_method("load_net_prefs"):
		prefs = mgr.call("load_net_prefs") as Dictionary
	elif FileAccess.file_exists("user://coastline94_net.json"):
		var raw_txt: String = FileAccess.get_file_as_string("user://coastline94_net.json")
		var parsed: Variant = JSON.parse_string(raw_txt)
		if parsed is Dictionary:
			prefs = parsed as Dictionary
	if prefs.is_empty():
		return
	if _edit_player_name != null and not str(prefs.get("player_name", "")).is_empty():
		_edit_player_name.text = str(prefs["player_name"])
	if _edit_host_ip != null and not str(prefs.get("address", "")).is_empty():
		_edit_host_ip.text = str(prefs["address"])
	if _edit_port != null and int(prefs.get("port", 0)) > 0:
		_edit_port.text = str(int(prefs["port"]))
	if prefs.has("driver_style"):
		_selected_driver_style = str(prefs["driver_style"])


func _on_driver_style_pressed(style_id: String) -> void:
	_selected_driver_style = style_id
	var mgr: Node = _get_convoy_manager(not GameState._is_audit_mode())
	if mgr != null and mgr.has_method("set_local_driver_style"):
		mgr.call("set_local_driver_style", style_id)
	if get_tree() != null:
		get_tree().call_group("local_driver_visual", "set_driver_style", style_id)
	AudioManager.play_sfx("radio_click", -10.0, 1.08)
	_sync_convoy_panel()


func _read_convoy_port() -> int:
	if _edit_port == null:
		return 24594
	var p: int = int(_edit_port.text.strip_edges())
	return clampi(p, 1024, 65535) if p > 0 else 24594


func _on_convoy_host_pressed() -> void:
	var mgr: Node = _get_convoy_manager(true)
	if mgr == null:
		_convoy_feedback = "Convoy networking module missing."
		_sync_convoy_panel()
		return
	var p_name: String = _edit_player_name.text.strip_edges() if _edit_player_name != null else "Driver"
	if p_name.is_empty():
		p_name = "Driver"
	var port: int = _read_convoy_port()
	var res: Dictionary = mgr.call("host_convoy", p_name, port) as Dictionary
	_convoy_feedback = str(res.get("msg", ""))
	AudioManager.play_sfx("radio_click", -8.0, 1.12 if bool(res.get("ok", false)) else 0.72)
	_sync_convoy_panel()


func _on_convoy_join_pressed() -> void:
	var mgr: Node = _get_convoy_manager(true)
	if mgr == null:
		_convoy_feedback = "Convoy networking module missing."
		_sync_convoy_panel()
		return
	var p_name: String = _edit_player_name.text.strip_edges() if _edit_player_name != null else "Driver"
	if p_name.is_empty():
		p_name = "Driver"
	var addr: String = _edit_host_ip.text.strip_edges() if _edit_host_ip != null else "127.0.0.1"
	if addr.is_empty():
		addr = "127.0.0.1"
	var port: int = _read_convoy_port()
	var res: Dictionary = mgr.call("join_convoy", p_name, addr, port) as Dictionary
	_convoy_feedback = str(res.get("msg", ""))
	AudioManager.play_sfx("radio_click", -8.0, 1.12 if bool(res.get("ok", false)) else 0.72)
	_sync_convoy_panel()


func _on_convoy_regroup_pressed() -> void:
	var mgr: Node = _get_convoy_manager(false)
	if mgr == null:
		return
	var ok: bool = bool(mgr.call("regroup_to_friend"))
	_convoy_feedback = "Regrouped next to friend!" if ok else "No connected friend found yet."
	AudioManager.play_sfx("radio_click", -8.0, 1.06 if ok else 0.75)
	_sync_convoy_panel()
	if ok:
		close_menu()


func _on_convoy_disconnect_pressed() -> void:
	var mgr: Node = _get_convoy_manager(false)
	if mgr != null and mgr.has_method("disconnect_convoy"):
		mgr.call("disconnect_convoy")
	_convoy_feedback = "Disconnected from convoy."
	AudioManager.play_sfx("radio_click", -8.0, 0.88)
	_sync_convoy_panel()


func _set_convoy_mode(mode_id: String) -> void:
	_convoy_mode = "steam" if mode_id == "steam" else "enet"
	_convoy_feedback = ""
	AudioManager.play_sfx("radio_click", -10.0, 1.04)
	_sync_convoy_panel()


func _on_steam_host_pressed() -> void:
	var mgr: Node = _get_convoy_manager(true)
	if mgr == null or not mgr.has_method("host_steam_lobby"):
		_convoy_feedback = "Steam convoy module unavailable."
		_sync_convoy_panel()
		return
	var p_name: String = _edit_player_name.text.strip_edges() if _edit_player_name != null else "Driver"
	if p_name.is_empty():
		p_name = "Driver"
	var res: Dictionary = mgr.call("host_steam_lobby", p_name) as Dictionary
	_convoy_feedback = str(res.get("msg", ""))
	var lid: String = str(res.get("lobby_id", ""))
	if _edit_lobby_id != null and not lid.is_empty():
		_edit_lobby_id.text = lid
	AudioManager.play_sfx("radio_click", -8.0, 1.12 if bool(res.get("ok", false)) else 0.72)
	_sync_convoy_panel()


func _on_steam_join_pressed() -> void:
	var mgr: Node = _get_convoy_manager(true)
	if mgr == null or not mgr.has_method("join_steam_lobby"):
		_convoy_feedback = "Steam convoy module unavailable."
		_sync_convoy_panel()
		return
	var p_name: String = _edit_player_name.text.strip_edges() if _edit_player_name != null else "Driver"
	if p_name.is_empty():
		p_name = "Driver"
	var lid_in: String = _edit_lobby_id.text.strip_edges() if _edit_lobby_id != null else ""
	if lid_in.is_empty():
		_convoy_feedback = "Paste a Steam Lobby ID first."
		_sync_convoy_panel()
		return
	var res: Dictionary = mgr.call("join_steam_lobby", p_name, lid_in) as Dictionary
	_convoy_feedback = str(res.get("msg", ""))
	AudioManager.play_sfx("radio_click", -8.0, 1.12 if bool(res.get("ok", false)) else 0.72)
	_sync_convoy_panel()


func _on_steam_invite_pressed() -> void:
	var mgr: Node = _get_convoy_manager(false)
	if mgr == null or not mgr.has_method("invite_steam_friend"):
		return
	var ok: bool = bool(mgr.call("invite_steam_friend"))
	_convoy_feedback = "Opened Steam invite overlay." if ok else "Steam invite overlay unavailable."
	AudioManager.play_sfx("radio_click", -8.0, 1.06 if ok else 0.75)
	_sync_convoy_panel()


func _on_steam_copy_lobby_pressed() -> void:
	var lid: String = _edit_lobby_id.text.strip_edges() if _edit_lobby_id != null else ""
	if lid.is_empty():
		var mgr: Node = _get_convoy_manager(false)
		if mgr != null and mgr.has_method("get_steam_lobby_id"):
			lid = str(mgr.call("get_steam_lobby_id"))
	if lid.is_empty():
		_convoy_feedback = "No Lobby ID to copy yet."
		_sync_convoy_panel()
		return
	DisplayServer.clipboard_set(lid)
	_convoy_feedback = "Lobby ID copied to clipboard!"
	AudioManager.play_sfx("radio_click", -10.0, 1.12)
	_sync_convoy_panel()


func _sync_convoy_panel() -> void:
	if _convoy_status_label == null:
		return
	var mgr: Node = _get_convoy_manager(false)
	var online: bool = (mgr != null and mgr.has_method("is_online") and bool(mgr.call("is_online")))
	var st: Dictionary = (mgr.call("get_status_summary") as Dictionary) if (mgr != null and mgr.has_method("get_status_summary")) else {}
	var active_tmode: String = str(st.get("transport_mode", "enet"))
	var active_lid: String = str(st.get("lobby_id", ""))
	if online and active_tmode in ["steam", "enet"]:
		_convoy_mode = active_tmode

	var is_steam_tab: bool = (_convoy_mode == "steam")
	if _btn_mode_steam != null:
		_apply_button_highlight(_btn_mode_steam, is_steam_tab)
	if _btn_mode_enet != null:
		_apply_button_highlight(_btn_mode_enet, not is_steam_tab)
	if mgr != null and mgr.has_method("get_local_driver_style"):
		_selected_driver_style = str(mgr.call("get_local_driver_style"))
	for sid_var: Variant in _driver_style_buttons.keys():
		var sid: String = str(sid_var)
		var sbtn: Button = _driver_style_buttons[sid] as Button
		if sbtn != null:
			_apply_button_highlight(sbtn, sid == _selected_driver_style)
	if _steam_box != null:
		_steam_box.visible = is_steam_tab
	if _enet_box != null:
		_enet_box.visible = not is_steam_tab

	var is_host_now: bool = bool(st.get("is_host", false))
	var steam_installed: bool = false
	var steam_running: bool = false
	var steam_name: String = ""
	var steam_err: String = ""
	if mgr != null and mgr.has_method("get_steam_status"):
		var s_info: Dictionary = mgr.call("get_steam_status") as Dictionary
		steam_installed = bool(s_info.get("installed", false))
		steam_running = bool(s_info.get("running", false))
		steam_name = str(s_info.get("persona_name", ""))
		steam_err = str(s_info.get("error_msg", ""))
	if _steam_state_label != null:
		if not steam_installed:
			_steam_state_label.text = "GodotSteam not loaded — pull latest & restart Godot (Windows x64)"
			_steam_state_label.add_theme_color_override("font_color", Color(0.98, 0.56, 0.42))
		elif steam_running:
			var disp_n: String = steam_name if not steam_name.is_empty() else "Steam User"
			_steam_state_label.text = "Steam Ready • %s (AppID 480)" % disp_n
			_steam_state_label.add_theme_color_override("font_color", Color(0.72, 0.96, 0.76))
		else:
			var off_txt: String = "Steam Offline — Open Steam client, then click Host/Join"
			if not steam_err.is_empty():
				off_txt += " (%s)" % steam_err
			_steam_state_label.text = off_txt
			_steam_state_label.add_theme_color_override("font_color", Color(0.96, 0.78, 0.56))

	if online and active_tmode == "steam" and not active_lid.is_empty() and _edit_lobby_id != null and not _edit_lobby_id.has_focus():
		_edit_lobby_id.text = active_lid

	# Keep Join Lobby clickable whenever GodotSteam is installed so clicking retries steamInitEx()
	# or cleanly disconnects any stuck attempt and shows exact feedback if Steam is truly closed.
	if _btn_host_steam != null:
		_btn_host_steam.disabled = (not steam_installed) or (online and is_host_now)
	if _btn_join_steam != null:
		_btn_join_steam.disabled = (not steam_installed)
	if _btn_invite_steam != null:
		_btn_invite_steam.disabled = not (online and active_tmode == "steam" and not active_lid.is_empty())
	if _btn_copy_lobby != null:
		var has_any_lid: bool = (not active_lid.is_empty()) or (_edit_lobby_id != null and not _edit_lobby_id.text.strip_edges().is_empty())
		_btn_copy_lobby.disabled = not has_any_lid
	if _btn_regroup != null:
		_btn_regroup.disabled = not online
	if _btn_disconnect != null:
		_btn_disconnect.disabled = not online
	if _btn_convoy_resume != null:
		_btn_convoy_resume.visible = online
	if _btn_convoy_host != null:
		_btn_convoy_host.disabled = online
	if _btn_convoy_join != null:
		_btn_convoy_join.disabled = online
	if visible:
		get_tree().paused = not online

	if not online:
		var base_txt: String = "Offline • Steam Lobby (Valve SDR)\n(No VPN or port forwarding needed)" if is_steam_tab else "Offline • Direct ENet UDP\n(Use LAN / Tailscale / Radmin VPN)"
		_convoy_status_label.text = (base_txt + "\n" + _convoy_feedback) if not _convoy_feedback.is_empty() else base_txt
		return

	var role_raw: String = "HOST" if is_host_now else "CLIENT"
	var role_lbl: String = ("STEAM " + role_raw + ((" • LOBBY " + active_lid) if not active_lid.is_empty() else "")) if active_tmode == "steam" else role_raw
	var pc: int = int(st.get("peer_count", 1))
	var max_p: int = int(st.get("max_players", 4))
	var rtt: int = int(st.get("rtt_ms", 0))
	var ping_txt: String = ("%d ms" % rtt) if rtt > 0 else ("SDR" if active_tmode == "steam" else "0 ms")
	var tx: float = float(st.get("tx_kbs", 0.0))
	var rx: float = float(st.get("rx_kbs", 0.0))
	var lines: Array[String] = [
		"%s\n%d/%d drivers • %s • TX %.2f / RX %.2f KB/s" % [role_lbl, pc, max_p, ping_txt, tx, rx]
	]
	if is_host_now and pc <= 1:
		lines.append("Lobby is LIVE — click 'Drive Now' (or Esc) to drive; friends drop right in!")
	var peers_arr: Array = st.get("peers", []) as Array
	for pv: Variant in peers_arr:
		if pv is Dictionary:
			var pd: Dictionary = pv as Dictionary
			var nm: String = str(pd.get("name", "Driver"))
			var dm: float = float(pd.get("distance_m", 0.0))
			var p_rtt: int = int(pd.get("rtt_ms", 0))
			if p_rtt > 0:
				lines.append("• %s — %.0f m (%d ms)" % [nm, dm, p_rtt])
			else:
				lines.append("• %s — %.0f m" % [nm, dm])
	if not _convoy_feedback.is_empty():
		lines.append(_convoy_feedback)
	_convoy_status_label.text = "\n".join(lines)
