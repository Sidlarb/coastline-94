class_name AdminPanel
extends Control

const TIME_PRESETS: Array[Array] = [
	["morning", "Morning (08:00)", 8.0],
	["noon", "Noon (12:00)", 12.0],
	["sunset", "Sunset (18:30)", 18.5],
	["night", "Night (23:00)", 23.0],
]

const SPEED_OPTIONS: Array[Array] = [
	[1.0, "1x"],
	[5.0, "5x"],
	[20.0, "20x"],
]

const WEATHER_OPTIONS: Array[Array] = [
	["sunny", "Sunny"],
	["overcast", "Overcast"],
	["rain", "Rainy"],
]

var _pause_menu: PauseMenu = null
var _card: PanelContainer = null
var _time_readout_label: Label = null
var _host_only_time_label: Label = null
var _host_only_weather_label: Label = null
var _time_slider: HSlider = null
var _btn_minus_hour: Button = null
var _btn_plus_hour: Button = null
var _btn_freeze_time: Button = null
var _preset_buttons: Dictionary = {}
var _speed_buttons: Dictionary = {}
var _weather_buttons: Dictionary = {}
var _btn_refill_fuel: Button = null
var _btn_repair_engine: Button = null
var _btn_flip_car: Button = null
var _btn_add_money: Button = null

var _refresh_accum: float = 0.0
var _slider_dragging: bool = false
var _net_broadcast_accum: float = 0.0
var _pending_net_broadcast: bool = false
var _style_normal: StyleBoxFlat = null
var _style_hover: StyleBoxFlat = null
var _style_pressed: StyleBoxFlat = null
var _style_disabled: StyleBoxFlat = null
var _style_active: StyleBoxFlat = null
var _style_active_hover: StyleBoxFlat = null


func _ready() -> void:
	name = "AdminPanel"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 45
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)
	_init_styles()
	_build_ui()
	if not GameState.admin_world_state_changed.is_connected(_refresh_ui):
		GameState.admin_world_state_changed.connect(_refresh_ui)


func set_pause_menu_ref(pause_menu: PauseMenu) -> void:
	_pause_menu = pause_menu


func is_panel_open() -> bool:
	return visible


func _init_styles() -> void:
	_style_normal = _make_btn_style(Color(0.14, 0.15, 0.18, 0.94), Color(0.68, 0.60, 0.44, 0.44))
	_style_hover = _make_btn_style(Color(0.22, 0.23, 0.27, 0.98), Color(0.95, 0.80, 0.48, 0.88))
	_style_pressed = _make_btn_style(Color(0.36, 0.26, 0.14, 1.0), Color(1.0, 0.84, 0.50, 1.0))
	_style_disabled = _make_btn_style(Color(0.10, 0.10, 0.12, 0.62), Color(0.34, 0.34, 0.38, 0.32))
	_style_active = _make_btn_style(Color(0.30, 0.23, 0.12, 0.98), Color(0.96, 0.78, 0.42, 0.95))
	_style_active_hover = _make_btn_style(Color(0.38, 0.29, 0.15, 1.0), Color(1.0, 0.86, 0.52, 1.0))


func _make_btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = bg
	st.set_border_width_all(1)
	st.border_color = border
	st.set_corner_radius_all(6)
	st.content_margin_left = 8.0
	st.content_margin_top = 6.0
	st.content_margin_right = 8.0
	st.content_margin_bottom = 6.0
	return st


func _make_card_style() -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.09, 0.11, 0.90)
	st.set_border_width_all(1)
	st.border_color = Color(0.90, 0.72, 0.42, 0.68)
	st.set_corner_radius_all(10)
	st.content_margin_left = 12.0
	st.content_margin_top = 9.0
	st.content_margin_right = 12.0
	st.content_margin_bottom = 9.0
	return st


func _make_pill_label(txt: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.74, 0.40, 0.96))
	var ps: StyleBoxFlat = StyleBoxFlat.new()
	ps.bg_color = Color(0.28, 0.18, 0.08, 0.82)
	ps.set_border_width_all(1)
	ps.border_color = Color(0.95, 0.68, 0.34, 0.70)
	ps.set_corner_radius_all(4)
	ps.content_margin_left = 6.0
	ps.content_margin_right = 6.0
	ps.content_margin_top = 1.0
	ps.content_margin_bottom = 1.0
	lbl.add_theme_stylebox_override("normal", ps)
	lbl.visible = false
	return lbl


func _make_section_title(txt: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.88, 0.88))
	return lbl


func _make_btn(btn_name: String, txt: String, font_sz: int = 12, min_h: float = 25.0) -> Button:
	var b: Button = Button.new()
	b.name = btn_name
	b.text = txt
	b.custom_minimum_size = Vector2(0.0, min_h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_stylebox_override("normal", _style_normal)
	b.add_theme_stylebox_override("hover", _style_hover)
	b.add_theme_stylebox_override("pressed", _style_pressed)
	b.add_theme_stylebox_override("disabled", _style_disabled)
	b.add_theme_color_override("font_color", Color(0.95, 0.91, 0.82))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.88))
	b.add_theme_color_override("font_disabled_color", Color(0.54, 0.54, 0.56, 0.72))
	return b


func _set_btn_active(b: Button, active: bool) -> void:
	if b == null:
		return
	if active:
		b.add_theme_stylebox_override("normal", _style_active)
		b.add_theme_stylebox_override("hover", _style_active_hover)
		b.add_theme_color_override("font_color", Color(1.0, 0.92, 0.64))
	else:
		b.add_theme_stylebox_override("normal", _style_normal)
		b.add_theme_stylebox_override("hover", _style_hover)
		b.add_theme_color_override("font_color", Color(0.95, 0.91, 0.82))


func _build_ui() -> void:
	_card = PanelContainer.new()
	_card.name = "AdminCard"
	_card.anchor_left = 1.0
	_card.anchor_right = 1.0
	_card.anchor_top = 0.0
	_card.anchor_bottom = 0.0
	_card.offset_left = -352.0
	_card.offset_right = -16.0
	_card.offset_top = 52.0
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.add_theme_stylebox_override("panel", _make_card_style())
	add_child(_card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	_card.add_child(vbox)

	# --- HEADER ---
	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vbox.add_child(hdr)

	var title: Label = Label.new()
	title.text = "ADMIN PANEL"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(0.98, 0.80, 0.44))
	hdr.add_child(title)

	var hotkey_lbl: Label = Label.new()
	hotkey_lbl.text = "[F9]"
	hotkey_lbl.add_theme_font_size_override("font_size", 11)
	hotkey_lbl.add_theme_color_override("font_color", Color(0.70, 0.76, 0.80, 0.75))
	hdr.add_child(hotkey_lbl)

	var btn_close: Button = _make_btn("BtnCloseAdmin", "×", 15, 24.0)
	btn_close.size_flags_horizontal = Control.SIZE_SHRINK_END
	btn_close.custom_minimum_size = Vector2(26.0, 24.0)
	btn_close.pressed.connect(close_panel)
	hdr.add_child(btn_close)

	vbox.add_child(HSeparator.new())

	# --- TIME OF DAY SECTION ---
	var time_hdr: HBoxContainer = HBoxContainer.new()
	time_hdr.add_theme_constant_override("separation", 6)
	vbox.add_child(time_hdr)
	time_hdr.add_child(_make_section_title("TIME OF DAY"))

	_host_only_time_label = _make_pill_label("Host Only")
	_host_only_time_label.name = "HostOnlyTimeLabel"
	time_hdr.add_child(_host_only_time_label)

	_time_readout_label = Label.new()
	_time_readout_label.name = "TimeReadoutLabel"
	_time_readout_label.text = GameState.format_clock()
	_time_readout_label.add_theme_font_size_override("font_size", 14)
	_time_readout_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.48))
	time_hdr.add_child(_time_readout_label)

	var preset_grid: GridContainer = GridContainer.new()
	preset_grid.columns = 2
	preset_grid.add_theme_constant_override("h_separation", 6)
	preset_grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(preset_grid)

	for pdef: Array in TIME_PRESETS:
		var pid: String = str(pdef[0])
		var plbl: String = str(pdef[1])
		var phour: float = float(pdef[2])
		var pb: Button = _make_btn("BtnTime_" + pid, plbl, 12, 25.0)
		pb.pressed.connect(_on_time_preset_pressed.bind(phour))
		preset_grid.add_child(pb)
		_preset_buttons[pid] = pb

	var slider_row: HBoxContainer = HBoxContainer.new()
	slider_row.add_theme_constant_override("separation", 6)
	vbox.add_child(slider_row)

	_btn_minus_hour = _make_btn("BtnMinusHour", "-1h", 12, 26.0)
	_btn_minus_hour.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_btn_minus_hour.custom_minimum_size = Vector2(44.0, 26.0)
	_btn_minus_hour.pressed.connect(_on_step_hour_pressed.bind(-1.0))
	slider_row.add_child(_btn_minus_hour)

	_time_slider = HSlider.new()
	_time_slider.name = "TimeSlider"
	_time_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_time_slider.min_value = 0.0
	_time_slider.max_value = 23.0 + 59.0 / 60.0
	_time_slider.step = 1.0 / 60.0
	_time_slider.focus_mode = Control.FOCUS_NONE
	_time_slider.value_changed.connect(_on_time_slider_changed)
	_time_slider.drag_started.connect(_on_time_slider_drag_started)
	_time_slider.drag_ended.connect(_on_time_slider_drag_ended)
	slider_row.add_child(_time_slider)

	_btn_plus_hour = _make_btn("BtnPlusHour", "+1h", 12, 26.0)
	_btn_plus_hour.size_flags_horizontal = Control.SIZE_SHRINK_END
	_btn_plus_hour.custom_minimum_size = Vector2(44.0, 26.0)
	_btn_plus_hour.pressed.connect(_on_step_hour_pressed.bind(1.0))
	slider_row.add_child(_btn_plus_hour)

	var flow_row: HBoxContainer = HBoxContainer.new()
	flow_row.add_theme_constant_override("separation", 5)
	vbox.add_child(flow_row)

	_btn_freeze_time = _make_btn("BtnFreezeTime", "Freeze Time", 12, 25.0)
	_btn_freeze_time.size_flags_stretch_ratio = 1.65
	_btn_freeze_time.pressed.connect(_on_freeze_time_pressed)
	flow_row.add_child(_btn_freeze_time)

	for sdef: Array in SPEED_OPTIONS:
		var sval: float = float(sdef[0])
		var slbl: String = str(sdef[1])
		var sb: Button = _make_btn("BtnSpeed_" + str(int(sval)), slbl, 12, 25.0)
		sb.size_flags_stretch_ratio = 0.72
		sb.pressed.connect(_on_time_speed_pressed.bind(sval))
		flow_row.add_child(sb)
		_speed_buttons[int(sval)] = sb

	vbox.add_child(HSeparator.new())

	# --- WEATHER SECTION ---
	var w_hdr: HBoxContainer = HBoxContainer.new()
	w_hdr.add_theme_constant_override("separation", 6)
	vbox.add_child(w_hdr)
	w_hdr.add_child(_make_section_title("WEATHER"))

	_host_only_weather_label = _make_pill_label("Host Only")
	_host_only_weather_label.name = "HostOnlyWeatherLabel"
	w_hdr.add_child(_host_only_weather_label)

	var w_row: HBoxContainer = HBoxContainer.new()
	w_row.add_theme_constant_override("separation", 6)
	vbox.add_child(w_row)

	for wdef: Array in WEATHER_OPTIONS:
		var wid: String = str(wdef[0])
		var wlbl: String = str(wdef[1])
		var wb: Button = _make_btn("BtnWeather_" + wid, wlbl, 12, 25.0)
		wb.pressed.connect(_on_weather_pressed.bind(wid))
		w_row.add_child(wb)
		_weather_buttons[wid] = wb

	vbox.add_child(HSeparator.new())

	# --- VEHICLE & DEV SECTION ---
	vbox.add_child(_make_section_title("VEHICLE & DEV"))

	var util_grid: GridContainer = GridContainer.new()
	util_grid.columns = 2
	util_grid.add_theme_constant_override("h_separation", 6)
	util_grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(util_grid)

	_btn_refill_fuel = _make_btn("BtnRefillFuel", "Refill Fuel (100%)", 12, 25.0)
	_btn_refill_fuel.pressed.connect(_on_refill_fuel_pressed)
	util_grid.add_child(_btn_refill_fuel)

	_btn_repair_engine = _make_btn("BtnRepairEngine", "Repair Engine (100%)", 12, 25.0)
	_btn_repair_engine.pressed.connect(_on_repair_engine_pressed)
	util_grid.add_child(_btn_repair_engine)

	_btn_flip_car = _make_btn("BtnFlipCar", "Flip / Unstuck Car", 12, 25.0)
	_btn_flip_car.pressed.connect(_on_flip_car_pressed)
	util_grid.add_child(_btn_flip_car)

	_btn_add_money = _make_btn("BtnAddMoney", "+$5,000", 12, 25.0)
	_btn_add_money.pressed.connect(_on_add_money_pressed)
	util_grid.add_child(_btn_add_money)


func _unhandled_input(event: InputEvent) -> void:
	if GameState.is_map_editor_active:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_F9:
				toggle_panel()
				get_viewport().set_input_as_handled()
				return
			if visible and ke.keycode == KEY_ESCAPE:
				close_panel()
				get_viewport().set_input_as_handled()
				return
	if visible and event.is_action_pressed("toggle_cursor"):
		close_panel()
		get_viewport().set_input_as_handled()


func toggle_panel() -> void:
	if visible:
		close_panel()
	else:
		open_panel()


func open_panel() -> void:
	if _pause_menu != null and _pause_menu.is_menu_open():
		_pause_menu.close_menu_for_overlay()
	visible = true
	GameState.is_admin_panel_open = true
	_refresh_accum = 0.0
	_slider_dragging = false
	set_process(true)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_ui()
	AudioManager.play_sfx("radio_click", -10.0, 1.04)


func close_panel() -> void:
	if _pending_net_broadcast:
		_pending_net_broadcast = false
		_broadcast_world_state_if_host()
	visible = false
	GameState.is_admin_panel_open = false
	_slider_dragging = false
	set_process(false)
	if DisplayServer.get_name() != "headless" and (_pause_menu == null or not _pause_menu.is_menu_open()):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	AudioManager.play_sfx("radio_click", -10.0, 0.94)


func _process(delta: float) -> void:
	if not visible:
		set_process(false)
		return
	if _pending_net_broadcast:
		_net_broadcast_accum += delta
		if _net_broadcast_accum >= 0.12:
			_net_broadcast_accum = 0.0
			_pending_net_broadcast = false
			_broadcast_world_state_if_host()
	_refresh_accum += delta
	if _refresh_accum >= 0.25:
		_refresh_accum = 0.0
		_refresh_ui()


func _get_convoy_manager() -> Node:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	return tree.root.get_node_or_null("ConvoyNetManager")


func _can_control_world() -> bool:
	var mgr: Node = _get_convoy_manager()
	if mgr == null or not mgr.has_method("is_online") or not bool(mgr.call("is_online")):
		return true
	return mgr.has_method("is_host") and bool(mgr.call("is_host"))


func _broadcast_world_state_if_host() -> void:
	var mgr: Node = _get_convoy_manager()
	if mgr != null and mgr.has_method("is_online") and bool(mgr.call("is_online")) and mgr.has_method("is_host") and bool(mgr.call("is_host")):
		if mgr.has_method("broadcast_admin_world_state_now"):
			mgr.call("broadcast_admin_world_state_now")


func _get_atmosphere() -> Node:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	return tree.get_first_node_in_group("atmosphere_controller")


func _apply_world_state(hour: float, weather: String, frozen: bool, speed_scale: float, sync_wipers: bool, broadcast_now: bool) -> void:
	if not _can_control_world():
		return
	var wrapped_h: float = fposmod(hour, 24.0)
	var atm: Node = _get_atmosphere()
	if atm != null and atm.has_method("set_admin_world_state"):
		atm.call("set_admin_world_state", wrapped_h, weather, frozen, speed_scale, sync_wipers)
	else:
		GameState.time_of_day = wrapped_h
		GameState.weather_mode = weather
		GameState.time_frozen = frozen
		GameState.time_speed_scale = clampf(speed_scale, 0.0, 50.0)
		GameState.admin_world_state_changed.emit()
	if broadcast_now:
		_pending_net_broadcast = false
		_broadcast_world_state_if_host()
	else:
		_pending_net_broadcast = true
	_refresh_ui()


func _refresh_ui() -> void:
	var can_world: bool = _can_control_world()
	if _card != null:
		var mgr_pos: Node = _get_convoy_manager()
		var convoy_online: bool = mgr_pos != null and mgr_pos.has_method("is_online") and bool(mgr_pos.call("is_online"))
		var target_top: float = 110.0 if convoy_online else 52.0
		_card.offset_top = target_top
		_card.reset_size()
	var h: float = fposmod(GameState.time_of_day, 24.0)
	if _time_readout_label != null:
		_time_readout_label.text = GameState.format_clock()
	if _host_only_time_label != null:
		_host_only_time_label.visible = not can_world
	if _host_only_weather_label != null:
		_host_only_weather_label.visible = not can_world
	if _time_slider != null:
		_time_slider.editable = can_world
		if not _slider_dragging:
			_time_slider.set_value_no_signal(minf(h, _time_slider.max_value))
	if _btn_minus_hour != null:
		_btn_minus_hour.disabled = not can_world
	if _btn_plus_hour != null:
		_btn_plus_hour.disabled = not can_world
	if _btn_freeze_time != null:
		_btn_freeze_time.disabled = not can_world
		_set_btn_active(_btn_freeze_time, GameState.time_frozen)
	for pdef: Array in TIME_PRESETS:
		var pid: String = str(pdef[0])
		var phour: float = float(pdef[2])
		var pb: Button = _preset_buttons.get(pid) as Button
		if pb != null:
			pb.disabled = not can_world
			var diff: float = absf(h - phour)
			var wrap_diff: float = minf(diff, 24.0 - diff)
			_set_btn_active(pb, wrap_diff < 0.08)
	for sdef: Array in SPEED_OPTIONS:
		var sval: float = float(sdef[0])
		var sb: Button = _speed_buttons.get(int(sval)) as Button
		if sb != null:
			sb.disabled = not can_world
			_set_btn_active(sb, absf(GameState.time_speed_scale - sval) < 0.05)
	for wdef: Array in WEATHER_OPTIONS:
		var wid: String = str(wdef[0])
		var wb: Button = _weather_buttons.get(wid) as Button
		if wb != null:
			wb.disabled = not can_world
			_set_btn_active(wb, GameState.weather_mode == wid)


func _on_time_preset_pressed(hour: float) -> void:
	if not _can_control_world():
		return
	AudioManager.play_sfx("radio_click", -10.0, 1.05)
	_apply_world_state(hour, GameState.weather_mode, GameState.time_frozen, GameState.time_speed_scale, false, true)


func _on_step_hour_pressed(delta_h: float) -> void:
	if not _can_control_world():
		return
	AudioManager.play_sfx("radio_click", -11.0, 1.08 if delta_h > 0.0 else 0.92)
	_apply_world_state(GameState.time_of_day + delta_h, GameState.weather_mode, GameState.time_frozen, GameState.time_speed_scale, false, true)


func _on_time_slider_drag_started() -> void:
	_slider_dragging = true


func _on_time_slider_drag_ended(_value_changed: bool) -> void:
	_slider_dragging = false
	if _can_control_world():
		_pending_net_broadcast = false
		_broadcast_world_state_if_host()


func _on_time_slider_changed(val: float) -> void:
	if not _can_control_world():
		return
	_apply_world_state(val, GameState.weather_mode, GameState.time_frozen, GameState.time_speed_scale, false, not _slider_dragging)


func _on_freeze_time_pressed() -> void:
	if not _can_control_world():
		return
	var next_frozen: bool = not GameState.time_frozen
	AudioManager.play_sfx("radio_click", -9.0, 0.90 if next_frozen else 1.12)
	_apply_world_state(GameState.time_of_day, GameState.weather_mode, next_frozen, GameState.time_speed_scale, false, true)
	GameState.show_toast("Time Frozen (%s)" % GameState.format_clock() if next_frozen else "Time Resumed")


func _on_time_speed_pressed(speed_val: float) -> void:
	if not _can_control_world():
		return
	AudioManager.play_sfx("radio_click", -10.0, 1.06)
	_apply_world_state(GameState.time_of_day, GameState.weather_mode, false, speed_val, false, true)
	GameState.show_toast("Time Speed: %dx" % int(speed_val))


func _on_weather_pressed(weather_id: String) -> void:
	if not _can_control_world():
		return
	AudioManager.play_sfx("radio_click", -10.0, 1.02)
	_apply_world_state(GameState.time_of_day, weather_id, GameState.time_frozen, GameState.time_speed_scale, true, true)
	GameState.show_toast("Weather: %s" % GameState.get_weather_label())


func _get_target_vehicle() -> CarController:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	for cn: Node in tree.get_nodes_in_group("player_vehicle"):
		if is_instance_valid(cn) and cn is CarController:
			var cc: CarController = cn as CarController
			if cc.is_occupied or cc.is_passenger_occupied:
				return cc
	var player: Node3D = tree.get_first_node_in_group("player") as Node3D
	var near_pos: Vector3 = player.global_position if is_instance_valid(player) else Vector3.INF
	return GameState.get_active_vehicle(near_pos)


func _on_refill_fuel_pressed() -> void:
	var car: CarController = _get_target_vehicle()
	if car == null:
		GameState.show_toast("No player vehicle found.")
		return
	car.admin_refill_fuel()


func _on_repair_engine_pressed() -> void:
	var car: CarController = _get_target_vehicle()
	if car == null:
		GameState.show_toast("No player vehicle found.")
		return
	car.admin_repair_engine()


func _on_flip_car_pressed() -> void:
	var car: CarController = _get_target_vehicle()
	if car == null:
		GameState.show_toast("No player vehicle found.")
		return
	car.admin_flip_unstuck()


func _on_add_money_pressed() -> void:
	GameState.add_money(5000)
	AudioManager.play_sfx("radio_click", -9.0, 1.18)
	GameState.show_toast("Added +$5,000 ($%d)" % GameState.money)
