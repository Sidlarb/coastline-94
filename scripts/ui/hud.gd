class_name HudController
extends CanvasLayer

const PAPER_MAP_SCRIPT: Script = preload("res://scripts/ui/paper_map.gd")
const ROADBOOK_SCRIPT: Script = preload("res://scripts/ui/roadbook_overlay.gd")
const PAUSE_MENU_SCRIPT: Script = preload("res://scripts/ui/pause_menu.gd")
const ADMIN_PANEL_SCRIPT: Script = preload("res://scripts/ui/admin_panel.gd")
const EXPEDITION_SCORECARD_SCRIPT: Script = preload("res://scripts/ui/expedition_scorecard.gd")

var _toast_timer: float = 0.0
var _hud_refresh_timer: float = 0.0
var _paper_map: Control = null
var _is_grand_tour: bool = false
var _pause_menu: PauseMenu = null
var _admin_panel: Control = null
var _scorecard: Control = null
var _nav_label: Label = null
var _radio_label: Label = null
var _pocket_label: Label = null
var _fatigue_label: Label = null
var _leg_label: Label = null
var _eyelid_top: ColorRect = null
var _eyelid_bottom: ColorRect = null
var _blink_timer: float = 5.0
var _blink_phase: float = 0.0
var _blink_duration: float = 0.0
var _blink_peak: float = 0.0
var _nap_fade_t: float = 0.0
var _nap_fade_dur: float = 0.85
var _drowsy_toast_cd: float = 0.0
var _eyelid_closure: float = 0.0
var _perf_pill: PanelContainer = null
var _perf_label: Label = null
var _perf_pill_enabled: bool = true
var _perf_accum: float = 0.0
var _smoothed_frame_ms: float = 6.9

@onready var _crosshair: ColorRect = $Crosshair
@onready var _prompt_panel: PanelContainer = $PromptPanel
@onready var _prompt_label: Label = $PromptPanel/PromptLabel
@onready var _top_left_panel: PanelContainer = $TopLeftPanel
@onready var _money_label: Label = $TopLeftPanel/VBox/MoneyLabel
@onready var _delivered_label: Label = $TopLeftPanel/VBox/DeliveredLabel
@onready var _atmosphere_label: Label = $TopLeftPanel/VBox/AtmosphereLabel
@onready var _hints_label: Label = $TopLeftPanel/VBox/HintsLabel
@onready var _telemetry_panel: PanelContainer = $TelemetryPanel
@onready var _speed_label: Label = $TelemetryPanel/VBox/SpeedLabel
@onready var _fuel_bar: ProgressBar = $TelemetryPanel/VBox/FuelBar
@onready var _fuel_label: Label = $TelemetryPanel/VBox/FuelLabel
@onready var _heat_label: Label = $TelemetryPanel/VBox/HeatLabel
@onready var _cargo_label: Label = $TelemetryPanel/VBox/CargoLabel
@onready var _flags_label: Label = $TelemetryPanel/VBox/FlagsLabel
@onready var _toast_panel: PanelContainer = $ToastPanel
@onready var _toast_label: Label = $ToastPanel/ToastLabel


func _ready() -> void:
	_prompt_panel.visible = false
	_telemetry_panel.visible = false
	_toast_panel.visible = false
	_update_money(GameState.money)
	_update_delivered(GameState.delivered_count)
	_update_driving_state(GameState.is_driving)

	GameState.money_changed.connect(_update_money)
	GameState.delivered_count_changed.connect(_update_delivered)
	GameState.interaction_prompt_changed.connect(_update_prompt)
	GameState.toast_requested.connect(_show_toast)
	GameState.driving_state_changed.connect(_update_driving_state)
	GameState.active_vehicle_changed.connect(_on_active_vehicle_changed)
	GameState.camera_mode_changed.connect(_update_camera_mode)
	GameState.vehicle_telemetry_updated.connect(_update_telemetry)
	GameState.atmosphere_updated.connect(_update_atmosphere)
	GameState.navigation_updated.connect(_update_navigation)
	GameState.pocket_updated.connect(_update_pocket_ui)
	GameState.map_editor_toggled.connect(_on_map_editor_toggled)
	GameState.fatigue_changed.connect(_update_fatigue_ui)
	GameState.nap_fade_requested.connect(_on_nap_fade_requested)
	GameState.expedition_leg_changed.connect(_on_expedition_leg_changed)
	GameState.expedition_completed.connect(_on_expedition_completed)

	var top_vbox: VBoxContainer = $TopLeftPanel/VBox as VBoxContainer
	if top_vbox != null:
		_leg_label = Label.new()
		_leg_label.name = "ExpeditionLegLabel"
		_leg_label.add_theme_font_size_override("font_size", 12)
		_leg_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.48, 0.96))
		_leg_label.visible = false
		top_vbox.add_child(_leg_label)

		_pocket_label = Label.new()
		_pocket_label.name = "PocketLabel"
		_pocket_label.add_theme_font_size_override("font_size", 12)
		_pocket_label.add_theme_color_override("font_color", Color(0.95, 0.90, 0.72, 0.95))
		top_vbox.add_child(_pocket_label)

		_fatigue_label = Label.new()
		_fatigue_label.name = "FatigueLabel"
		_fatigue_label.add_theme_font_size_override("font_size", 12)
		_fatigue_label.visible = false
		top_vbox.add_child(_fatigue_label)
	_update_pocket_ui()
	_update_fatigue_ui(GameState.fatigue_level)

	# Heavy-eyelid overlays for late-night micro-sleep & nap transitions
	_eyelid_top = ColorRect.new()
	_eyelid_top.name = "EyelidTop"
	_eyelid_top.color = Color(0.02, 0.02, 0.03, 1.0)
	_eyelid_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyelid_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_eyelid_top.visible = false
	add_child(_eyelid_top)

	_eyelid_bottom = ColorRect.new()
	_eyelid_bottom.name = "EyelidBottom"
	_eyelid_bottom.color = Color(0.02, 0.02, 0.03, 1.0)
	_eyelid_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyelid_bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_eyelid_bottom.visible = false
	add_child(_eyelid_bottom)

	var vbox: VBoxContainer = _telemetry_panel.get_node_or_null("VBox") as VBoxContainer
	if vbox != null:
		_nav_label = Label.new()
		_nav_label.name = "NavLabel"
		_nav_label.text = "Compass: %s (%03d°) • Trip: %.1f km" % ["N", 0, 0.0]
		_nav_label.add_theme_font_size_override("font_size", 13)
		_nav_label.add_theme_color_override("font_color", Color(0.76, 0.88, 0.90, 0.95))
		vbox.add_child(_nav_label)

		_radio_label = Label.new()
		_radio_label.name = "RadioLabel"
		_radio_label.add_theme_font_size_override("font_size", 12)
		_radio_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.46, 0.96))
		_radio_label.visible = false
		vbox.add_child(_radio_label)

	if not AudioManager.radio_changed.is_connected(_update_radio_label):
		AudioManager.radio_changed.connect(_update_radio_label)
	_update_radio_label(AudioManager.get_current_radio_label())

	var cur_scene: Node = get_tree().current_scene
	_is_grand_tour = cur_scene != null and cur_scene.has_method("get_loaded_chunk_indices")
	if _is_grand_tour:
		_paper_map = ROADBOOK_SCRIPT.new() as Control
	else:
		_paper_map = PAPER_MAP_SCRIPT.new() as Control
	add_child(_paper_map)

	_pause_menu = PAUSE_MENU_SCRIPT.new() as PauseMenu
	_pause_menu.set_paper_map_ref(_paper_map)
	add_child(_pause_menu)

	_admin_panel = ADMIN_PANEL_SCRIPT.new() as Control
	if _admin_panel.has_method("set_pause_menu_ref"):
		_admin_panel.call("set_pause_menu_ref", _pause_menu)
	_pause_menu.set_admin_panel_ref(_admin_panel)
	add_child(_admin_panel)

	_scorecard = EXPEDITION_SCORECARD_SCRIPT.new() as Control
	add_child(_scorecard)

	if _is_grand_tour and cur_scene != null and "peninsula" in cur_scene:
		var rules_init: Variant = cur_scene.get("peninsula")
		if rules_init != null and bool(rules_init.call("is_expedition_mode")):
			var li: Dictionary = rules_init.call("get_leg_info_at_chunk", GameState.expedition_leg_index) as Dictionary
			_on_expedition_leg_changed(
				int(li.get("leg_index", 0)),
				str(li.get("leg_name", "")),
				int(li.get("leg_count", 5)),
				float(li.get("display_km_to_finish", 220.0))
			)

	_update_driving_state(GameState.is_driving)
	_update_atmosphere(GameState.format_clock(), GameState.get_weather_label(), "Aegean Coast" if _is_grand_tour else "Cove Coast")
	_build_perf_pill()


func _build_perf_pill() -> void:
	_perf_pill = PanelContainer.new()
	_perf_pill.name = "PerfPill"
	_perf_pill.anchor_left = 1.0
	_perf_pill.anchor_right = 1.0
	_perf_pill.anchor_top = 0.0
	_perf_pill.anchor_bottom = 0.0
	_perf_pill.offset_left = -260.0
	_perf_pill.offset_right = -16.0
	_perf_pill.offset_top = 14.0
	_perf_pill.offset_bottom = 42.0
	_perf_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ps: StyleBoxFlat = StyleBoxFlat.new()
	ps.bg_color = Color(0.07, 0.09, 0.12, 0.78)
	ps.border_color = Color(0.62, 0.72, 0.78, 0.42)
	ps.set_border_width_all(1)
	ps.set_corner_radius_all(6)
	ps.content_margin_left = 10.0
	ps.content_margin_right = 10.0
	ps.content_margin_top = 4.0
	ps.content_margin_bottom = 4.0
	_perf_pill.add_theme_stylebox_override("panel", ps)
	add_child(_perf_pill)

	_perf_label = Label.new()
	_perf_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_perf_label.add_theme_font_size_override("font_size", 12)
	_perf_label.add_theme_color_override("font_color", Color(0.72, 0.96, 0.76))
	_perf_label.text = "FPS --"
	_perf_pill.add_child(_perf_label)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_F3:
			_perf_pill_enabled = not _perf_pill_enabled
			if _perf_pill != null:
				_perf_pill.visible = _perf_pill_enabled and not GameState.is_map_editor_active
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_smoothed_frame_ms = lerpf(_smoothed_frame_ms, delta * 1000.0, clampf(delta * 4.0, 0.0, 1.0))
	if _perf_pill != null:
		_perf_pill.visible = _perf_pill_enabled and not GameState.is_map_editor_active
	if _perf_pill_enabled and _perf_label != null and not GameState.is_map_editor_active:
		_perf_accum += delta
		if _perf_accum >= 0.25:
			_perf_accum = 0.0
			var fps: int = Engine.get_frames_per_second()
			var txt: String = "%d FPS • %.1f ms" % [fps, _smoothed_frame_ms]
			var cm: Node = get_tree().root.get_node_or_null("ConvoyNetManager")
			if cm != null and cm.has_method("is_online") and bool(cm.call("is_online")):
				var st: Dictionary = cm.call("get_status_summary") as Dictionary
				var rtt: int = int(st.get("rtt_ms", 0))
				txt += (" • Ping %d ms" % rtt) if rtt > 0 else " • Ping --"
			_perf_label.text = txt
			if fps >= 60:
				_perf_label.add_theme_color_override("font_color", Color(0.72, 0.96, 0.76))
			elif fps >= 30:
				_perf_label.add_theme_color_override("font_color", Color(0.98, 0.80, 0.42))
			else:
				_perf_label.add_theme_color_override("font_color", Color(0.98, 0.48, 0.42))
	if Input.is_action_just_pressed("toggle_map") and _paper_map != null:
		_paper_map.toggle_visible()
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
		elif _toast_timer < 0.7:
			_toast_panel.modulate.a = clampf(_toast_timer / 0.7, 0.0, 1.0)
		else:
			_toast_panel.modulate.a = 1.0

	if _drowsy_toast_cd > 0.0:
		_drowsy_toast_cd = maxf(0.0, _drowsy_toast_cd - delta)
	if GameState.is_driving and not GameState.is_map_editor_active:
		_hud_refresh_timer += delta
		if _hud_refresh_timer >= 0.05:
			_hud_refresh_timer = 0.0
			_refresh_from_active_vehicle()
	_update_eyelids(delta)


func get_eyelid_closure() -> float:
	return _eyelid_closure


func clear_eyelids() -> void:
	_blink_duration = 0.0
	_blink_phase = 0.0
	_nap_fade_t = 0.0
	_eyelid_closure = 0.0
	if _eyelid_top != null:
		_eyelid_top.visible = false
	if _eyelid_bottom != null:
		_eyelid_bottom.visible = false


func trigger_microsleep_blink(peak: float = 0.72, duration: float = 0.90) -> void:
	_blink_peak = clampf(peak, 0.15, 0.98)
	_blink_duration = maxf(0.25, duration)
	_blink_phase = 0.001


func _on_nap_fade_requested(duration: float) -> void:
	_nap_fade_dur = maxf(0.35, duration)
	_nap_fade_t = _nap_fade_dur


func _update_eyelids(delta: float) -> void:
	if _eyelid_top == null or _eyelid_bottom == null:
		return
	if GameState.is_map_editor_active:
		_eyelid_top.visible = false
		_eyelid_bottom.visible = false
		_eyelid_closure = 0.0
		return

	if GameState.fatigue_level >= 0.65 and _nap_fade_t <= 0.0:
		_blink_timer -= delta
		if _blink_timer <= 0.0:
			var t_fat: float = inverse_lerp(0.65, 1.0, GameState.fatigue_level)
			trigger_microsleep_blink(lerpf(0.55, 0.86, t_fat), randf_range(0.70, 1.15))
			_blink_timer = lerpf(8.5, 3.2, t_fat)
			if _drowsy_toast_cd <= 0.0:
				_show_toast("Eyes getting heavy... pull over for a seat nap ([N]) or grab coffee!")
				_drowsy_toast_cd = 25.0

	var closure: float = 0.0
	if _blink_duration > 0.0:
		_blink_phase += delta
		var p: float = _blink_phase / _blink_duration
		if p >= 1.0:
			_blink_duration = 0.0
			_blink_phase = 0.0
		else:
			closure = sin(p * PI) * _blink_peak

	if _nap_fade_t > 0.0:
		_nap_fade_t = maxf(0.0, _nap_fade_t - delta)
		var np: float = _nap_fade_t / maxf(_nap_fade_dur, 0.01)
		closure = maxf(closure, sin(clampf(np, 0.0, 1.0) * PI))

	_eyelid_closure = clampf(closure, 0.0, 1.0)
	if _eyelid_closure <= 0.008:
		_eyelid_top.visible = false
		_eyelid_bottom.visible = false
		return

	var vp_h: float = get_viewport().get_visible_rect().size.y
	var lid_h: float = _eyelid_closure * vp_h * 0.52
	_eyelid_top.visible = true
	_eyelid_bottom.visible = true
	_eyelid_top.offset_top = 0.0
	_eyelid_top.offset_bottom = lid_h
	_eyelid_bottom.offset_top = -lid_h
	_eyelid_bottom.offset_bottom = 0.0


func _update_fatigue_ui(level: float) -> void:
	if _fatigue_label == null:
		return
	if level < 0.35:
		_fatigue_label.visible = false
		return
	_fatigue_label.visible = true
	var energy_pct: int = clampi(roundi((1.0 - level) * 100.0), 0, 100)
	_fatigue_label.text = "Energy: %d%%" % energy_pct
	if level >= 0.72:
		_fatigue_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.34, 0.98))
	else:
		_fatigue_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.38, 0.95))


func _update_money(amount: int) -> void:
	_money_label.text = "$%d" % amount


func _update_delivered(count: int) -> void:
	_delivered_label.text = "Deliveries: %d" % count


func _update_prompt(text: String) -> void:
	if text.is_empty():
		_prompt_panel.visible = false
		_set_crosshair_active(false)
	else:
		_prompt_label.text = text
		_prompt_panel.visible = true
		_set_crosshair_active(true)


func _set_crosshair_active(active: bool) -> void:
	if _crosshair == null:
		return
	if active:
		_crosshair.offset_left = -4.0
		_crosshair.offset_top = -4.0
		_crosshair.offset_right = 4.0
		_crosshair.offset_bottom = 4.0
		_crosshair.color = Color(1.0, 0.86, 0.42, 0.95)
	else:
		_crosshair.offset_left = -2.0
		_crosshair.offset_top = -2.0
		_crosshair.offset_right = 2.0
		_crosshair.offset_bottom = 2.0
		_crosshair.color = Color(1.0, 0.96, 0.88, 0.85)


func _on_map_editor_toggled(active: bool) -> void:
	if active:
		if _top_left_panel != null:
			_top_left_panel.visible = false
		_telemetry_panel.visible = false
		_prompt_panel.visible = false
		_crosshair.visible = false
		if _toast_panel != null:
			_toast_panel.offset_top = 60.0
			_toast_panel.offset_bottom = 100.0
	else:
		if _top_left_panel != null:
			_top_left_panel.visible = true
		if _toast_panel != null:
			_toast_panel.offset_top = 18.0
			_toast_panel.offset_bottom = 58.0
		_update_driving_state(GameState.is_driving)


func _update_driving_state(is_driving: bool) -> void:
	if GameState.is_map_editor_active:
		return
	_telemetry_panel.visible = is_driving
	var map_lbl: String = "Roadbook" if _is_grand_tour else "Map"
	if is_driving:
		_hud_refresh_timer = 0.0
		_refresh_from_active_vehicle()
		_prompt_panel.visible = false
		_hints_label.text = "[WASD] Drive • [Tab] %s • [Esc] Menu" % map_lbl
		_crosshair.visible = true
	else:
		_hints_label.text = "[WASD] Walk • [F] Light • [Tab] %s • [E] Interact" % map_lbl
		_crosshair.visible = true


func _on_active_vehicle_changed(_car: Node) -> void:
	_hud_refresh_timer = 0.0
	_refresh_from_active_vehicle()


func _refresh_from_active_vehicle() -> void:
	var car: CarController = GameState.get_active_vehicle()
	if car == null or not is_instance_valid(car):
		return
	var t: Dictionary = car.get_hud_telemetry()
	_update_telemetry(
		float(t["speed_kmh"]),
		float(t["fuel"]),
		float(t["max_fuel"]),
		float(t["engine_condition"]),
		float(t["engine_temp"]),
		int(t["trunk_cargo_count"]),
		float(t["trunk_weight_kg"]),
		bool(t["headlights_on"]),
		bool(t["handbrake_on"]),
		str(t["gear_label"]),
		str(t["drive_mode"]),
		float(t["engine_rpm"])
	)
	_update_navigation(float(t["heading_deg"]), str(t["cardinal"]), float(t["trip_km"]))
	_update_radio_label(AudioManager.get_current_radio_label())


func _update_camera_mode(is_third_person: bool) -> void:
	if GameState.is_driving:
		_crosshair.visible = not is_third_person


func _update_telemetry(
	speed_kmh: float,
	fuel: float,
	max_fuel: float,
	engine_condition: float,
	engine_temp: float,
	trunk_cargo_count: int,
	trunk_weight_kg: float,
	headlights_on: bool,
	handbrake_on: bool,
	gear_label: String,
	drive_mode: String,
	engine_rpm: float
) -> void:
	_speed_label.text = "%d km/h  [%s]  %d RPM" % [roundi(speed_kmh), gear_label, int(round(engine_rpm / 50.0) * 50)]
	_fuel_bar.max_value = max_fuel
	_fuel_bar.value = fuel
	_fuel_label.text = "Fuel: %.1f / %.0f L" % [fuel, max_fuel]
	_heat_label.text = "Engine: %d%% (%d °C)" % [roundi(engine_condition), roundi(engine_temp)]
	if engine_condition < 35.0:
		_heat_label.modulate = Color(1.0, 0.42, 0.34)
	else:
		_heat_label.modulate = Color(0.95, 0.9, 0.8)
	_cargo_label.text = "Cargo: %d item(s) (%.0f kg)" % [trunk_cargo_count, trunk_weight_kg]
	var active_car: CarController = GameState.get_active_vehicle()
	var far_txt: String = "LIGHTS: OFF"
	if active_car != null and is_instance_valid(active_car) and active_car.headlight_mode == 2:
		far_txt = "LIGHTS: HIGH"
	elif headlights_on:
		far_txt = "LIGHTS: LOW"
	var park_txt: String = " | HANDBRAKE" if handbrake_on else ""
	var buzz_txt: String = " | BUZZED" if GameState.buzz_level > 0.22 else ""
	var tired_txt: String = " | DROWSY!" if GameState.fatigue_level >= 0.72 else (" | TIRED" if GameState.fatigue_level >= 0.55 else "")
	_flags_label.text = "%s • %s%s%s%s" % [drive_mode, far_txt, park_txt, buzz_txt, tired_txt]


func _update_atmosphere(time_str: String, weather_label: String, stage_label: String) -> void:
	if _atmosphere_label != null:
		_atmosphere_label.text = "%s • %s • %s" % [time_str, weather_label, stage_label]


func _update_navigation(heading_deg: float, cardinal: String, trip_km: float) -> void:
	if _nav_label != null:
		_nav_label.text = "Compass: %s (%03d°) • Trip: %.1f km" % [cardinal, roundi(heading_deg) % 360, trip_km]


func _update_radio_label(label_text: String) -> void:
	if _radio_label == null:
		return
	var active: bool = AudioManager.radio_track != 0 and not label_text.is_empty() and label_text != "Off" and label_text != "Radio Off"
	_radio_label.visible = active
	if active:
		_radio_label.text = "♪ %s" % label_text


func _update_pocket_ui() -> void:
	if _pocket_label == null:
		return
	var items: Array[String] = []
	if GameState.has_flashlight:
		items.append("[F] Light")
	if GameState.cigarette_count > 0:
		items.append("[G] Cig: %d" % GameState.cigarette_count)
	if GameState.has_thermos:
		items.append("[J] Coffee: %d/5" % GameState.thermos_sips)
	if GameState.drink_count > 0:
		items.append("[K] Drink: %d" % GameState.drink_count)
	if items.is_empty():
		_pocket_label.text = "Pocket: Empty (Grab gear at Cove table [E])"
	else:
		_pocket_label.text = "Pocket: " + " • ".join(items)


func _on_expedition_leg_changed(leg_index: int, leg_name: String, total_legs: int, display_km_remaining: float) -> void:
	if _leg_label == null:
		return
	if total_legs <= 0 or leg_name.is_empty():
		_leg_label.visible = false
		return
	_leg_label.visible = true
	_leg_label.text = "Leg %d/%d • %s (~%.0f km to Finish)" % [leg_index + 1, total_legs, leg_name, maxf(0.0, display_km_remaining)]


func _on_expedition_completed(summary: Dictionary) -> void:
	if _scorecard != null and _scorecard.has_method("show_summary"):
		_scorecard.call("show_summary", summary)


func _show_toast(message: String) -> void:
	_toast_label.text = message
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	_toast_timer = 3.2
