extends Node

const SAVE_PATH: String = "user://coastline94_save.json"
const DEV_INFINITE_MONEY: bool = true

signal money_changed(new_amount: int)
signal delivered_count_changed(new_count: int)
signal toast_requested(message: String)
signal interaction_prompt_changed(text: String)
signal vehicle_telemetry_updated(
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
)
signal driving_state_changed(is_driving: bool)
signal active_vehicle_changed(car: Node)
signal camera_mode_changed(is_third_person: bool)
signal upgrade_installed(upgrade_id: String, level: int)
signal atmosphere_updated(time_str: String, weather_label: String, stage_label: String)
signal admin_world_state_changed()
signal cassette_unlocked(track_id: int)
signal car_paint_changed(paint_id: String)
signal dashboard_charm_changed(equipped: bool)
signal navigation_updated(heading_deg: float, cardinal: String, trip_km: float)
signal buzz_changed(level: float)
signal pocket_updated()
signal map_editor_toggled(active: bool)
signal car_wheel_style_changed(style_id: String)
signal fuzzy_dice_changed(equipped: bool)
signal sticker_pack_changed(equipped: bool)
signal car_dirt_changed(level: float)
signal fatigue_changed(level: float)
signal nap_fade_requested(duration: float)
signal expedition_leg_changed(leg_index: int, leg_name: String, total_legs: int, display_km_remaining: float)
signal expedition_completed(summary: Dictionary)

var money: int = 120
var delivered_count: int = 0
var is_driving: bool = false
var is_third_person_camera: bool = false
var current_stage: int = 1 # 1 = Körfez, 2 = Çamlık Geçidi, 3 = Liman & Fener
var time_of_day: float = 16.5 # 0.0..24.0
var weather_mode: String = "sunny" # "sunny", "overcast", "mist", "rain", "storm"
var is_admin_panel_open: bool = false
var time_frozen: bool = false
var time_speed_scale: float = 1.0
var car_fuel: float = 32.0
var car_condition: float = 100.0
var trip_odometer_km: float = 0.0
var car_paint_id: String = "teal"
var unlocked_paints: Array[String] = ["teal"]
var has_dashboard_charm: bool = false
var car_wheel_style: String = "steelie" # "steelie", "alloy5", "rally_black"
var unlocked_wheel_styles: Array[String] = ["steelie"]
var has_fuzzy_dice: bool = false
var has_sticker_pack: bool = false
var car_dirt_level: float = 0.0
var unlocked_cassettes: Array[int] = [1, 2]
var jerrycan_fuel: float = 10.0
var has_flashlight: bool = false
var has_thermos: bool = false
var cigarette_count: int = 0
var drink_count: int = 0
var thermos_sips: int = 0
var buzz_level: float = 0.0
var fatigue_level: float = 0.0
var is_seated_on_bench: bool = false
var is_map_editor_active: bool = false
var world_seed: int = 1994
var expedition_id: String = "coast_to_cape"
var expedition_leg_index: int = 0
var expedition_completed_flag: bool = false
var expedition_elapsed_sec: float = 0.0
var expedition_fuel_used_l: float = 0.0
var expedition_overheat_count: int = 0
var expedition_stuck_count: int = 0
var expedition_repairs_count: int = 0
var _last_tel_fuel: float = -1.0
var _was_overheating: bool = false
var _loaded_world_snapshot: Dictionary = {}
var active_vehicle: Node = null
var active_car_spec_id: String = "wagon"
var installed_upgrades: Dictionary = {
	"engine": 1,
	"radiator": 1,
	"gearbox": 1,
	"exhaust": 1,
	"suspension": 1,
	"tires": 1,
	"headlights": 1,
	"roof_rack": 1
}


func _ready() -> void:
	vehicle_telemetry_updated.connect(_on_telemetry_for_expedition)
	if not _is_audit_mode():
		load_game()
		if DEV_INFINITE_MONEY:
			money = maxi(money, 99999)
			money_changed.emit(money)


func _on_telemetry_for_expedition(
	_speed_kmh: float,
	fuel: float,
	_max_fuel: float,
	_engine_condition: float,
	engine_temp: float,
	_trunk_cargo_count: int,
	_trunk_weight_kg: float,
	_headlights_on: bool,
	_handbrake_on: bool,
	_gear_label: String,
	_drive_mode: String,
	_engine_rpm: float
) -> void:
	if expedition_completed_flag:
		_last_tel_fuel = fuel
		return
	if _last_tel_fuel >= 0.0:
		var delta_f: float = _last_tel_fuel - fuel
		if delta_f > 0.0 and delta_f < 2.0:
			expedition_fuel_used_l += delta_f
	_last_tel_fuel = fuel
	if engine_temp >= 108.0 and not _was_overheating:
		_was_overheating = true
		expedition_overheat_count += 1
	elif engine_temp < 98.0:
		_was_overheating = false


func _unhandled_input(event: InputEvent) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			var toggle_fs: bool = (ke.keycode == KEY_F11) or (ke.alt_pressed and (ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER))
			if toggle_fs:
				var cur_mode: int = DisplayServer.window_get_mode()
				if cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN or cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
					show_toast("Windowed")
				else:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
					show_toast("Fullscreen")
				get_viewport().set_input_as_handled()


func _is_audit_mode() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--audit="):
			return true
	return false


func add_money(amount: int) -> void:
	if amount == 0:
		return
	money = maxi(0, money + amount)
	money_changed.emit(money)


func spend_money(amount: int) -> bool:
	if amount <= 0:
		return true
	if DEV_INFINITE_MONEY and not _is_audit_mode():
		money = maxi(money, 99999)
		money_changed.emit(money)
		return true
	if money < amount:
		return false
	money -= amount
	money_changed.emit(money)
	return true


func register_delivery() -> void:
	delivered_count += 1
	delivered_count_changed.emit(delivered_count)
	_auto_save()


func set_driving_state(driving: bool) -> void:
	if is_driving == driving:
		return
	is_driving = driving
	driving_state_changed.emit(is_driving)


func set_camera_mode(_third_person: bool) -> void:
	# Strictly First-Person (FPP) — 3rd-person camera removed
	if not is_third_person_camera:
		return
	is_third_person_camera = false
	camera_mode_changed.emit(false)


func set_map_editor_active(active: bool) -> void:
	if is_map_editor_active == active:
		return
	is_map_editor_active = active
	map_editor_toggled.emit(is_map_editor_active)


func show_toast(message: String) -> void:
	toast_requested.emit(message)


func set_interaction_prompt(text: String) -> void:
	interaction_prompt_changed.emit(text)


func get_upgrade_level(upgrade_id: String) -> int:
	return int(installed_upgrades.get(upgrade_id, 1))


func set_upgrade_level(upgrade_id: String, level: int) -> void:
	installed_upgrades[upgrade_id] = level
	upgrade_installed.emit(upgrade_id, level)
	_auto_save()


func unlock_cassette(track_id: int) -> bool:
	if unlocked_cassettes.has(track_id):
		return false
	unlocked_cassettes.append(track_id)
	unlocked_cassettes.sort()
	cassette_unlocked.emit(track_id)
	_auto_save()
	return true


func get_paint_color(paint_id: String) -> Color:
	match paint_id:
		"sunset_red":
			return Color(0.76, 0.25, 0.22)
		"mustard":
			return Color(0.84, 0.64, 0.22)
		"pine_green":
			return Color(0.20, 0.40, 0.28)
		_:
			return Color(0.28, 0.56, 0.55)


func get_paint_label(paint_id: String) -> String:
	match paint_id:
		"sunset_red":
			return "Sunset Red"
		"mustard":
			return "Mustard Gold"
		"pine_green":
			return "Pine Green"
		_:
			return "Aegean Teal"


func set_car_paint(paint_id: String) -> void:
	if not unlocked_paints.has(paint_id):
		unlocked_paints.append(paint_id)
	car_paint_id = paint_id
	car_paint_changed.emit(car_paint_id)
	_auto_save()


func unlock_dashboard_charm() -> bool:
	if has_dashboard_charm:
		return false
	has_dashboard_charm = true
	dashboard_charm_changed.emit(true)
	_auto_save()
	return true


func add_buzz(amount: float) -> void:
	buzz_level = clampf(buzz_level + amount, 0.0, 1.0)
	buzz_changed.emit(buzz_level)


func reduce_buzz(amount: float) -> void:
	buzz_level = clampf(buzz_level - amount, 0.0, 1.0)
	buzz_changed.emit(buzz_level)


func add_fatigue(amount: float) -> void:
	var next_val: float = clampf(fatigue_level + amount, 0.0, 1.0)
	if is_equal_approx(next_val, fatigue_level):
		return
	fatigue_level = next_val
	fatigue_changed.emit(fatigue_level)


func reduce_fatigue(amount: float) -> void:
	var next_val: float = clampf(fatigue_level - amount, 0.0, 1.0)
	if is_equal_approx(next_val, fatigue_level):
		return
	fatigue_level = next_val
	fatigue_changed.emit(fatigue_level)


func reset_fatigue() -> void:
	fatigue_level = 0.0
	fatigue_changed.emit(fatigue_level)


func request_nap_fade(duration: float = 0.85) -> void:
	nap_fade_requested.emit(duration)


func pocket_gear(gear_kind: String) -> String:
	match gear_kind:
		"flashlight":
			has_flashlight = true
			pocket_updated.emit()
			_auto_save()
			return "Pocketed yellow flashlight! ([F] to toggle)"
		"thermos":
			has_thermos = true
			thermos_sips = 5
			pocket_updated.emit()
			_auto_save()
			return "Pocketed coffee thermos! (5/5 sips • [J] to drink)"
		"cigarettes":
			cigarette_count += 12
			pocket_updated.emit()
			_auto_save()
			return "Pocketed cigarette pack! (%d left • [G] to smoke)" % cigarette_count
		"drink":
			drink_count += 6
			pocket_updated.emit()
			_auto_save()
			return "Pocketed cold bottles! (%d left • [K] to drink)" % drink_count
		_:
			return ""


func _auto_save() -> void:
	save_game()


func set_wheel_style(style_id: String) -> void:
	car_wheel_style = style_id
	if not unlocked_wheel_styles.has(style_id):
		unlocked_wheel_styles.append(style_id)
	car_wheel_style_changed.emit(car_wheel_style)
	_auto_save()


func unlock_and_equip_wheel_style(style_id: String) -> void:
	if not unlocked_wheel_styles.has(style_id):
		unlocked_wheel_styles.append(style_id)
	car_wheel_style = style_id
	car_wheel_style_changed.emit(car_wheel_style)
	_auto_save()


func set_fuzzy_dice(equipped: bool) -> void:
	has_fuzzy_dice = equipped
	fuzzy_dice_changed.emit(has_fuzzy_dice)
	_auto_save()


func set_sticker_pack(equipped: bool) -> void:
	has_sticker_pack = equipped
	sticker_pack_changed.emit(has_sticker_pack)
	_auto_save()


func set_car_dirt(level: float) -> void:
	car_dirt_level = clampf(level, 0.0, 1.0)
	car_dirt_changed.emit(car_dirt_level)


func has_save_file(custom_path: String = "") -> bool:
	var path: String = SAVE_PATH if custom_path.is_empty() else custom_path
	return FileAccess.file_exists(path)


func save_game(custom_path: String = "", include_world_transforms: bool = true) -> bool:
	if custom_path.is_empty() and _is_audit_mode():
		return false
	var path: String = SAVE_PATH if custom_path.is_empty() else custom_path
	var payload: Dictionary = {
		"money": money,
		"delivered_count": delivered_count,
		"current_stage": current_stage,
		"time_of_day": time_of_day,
		"weather_mode": weather_mode,
		"car_fuel": car_fuel,
		"car_condition": car_condition,
		"trip_odometer_km": trip_odometer_km,
		"car_paint_id": car_paint_id,
		"unlocked_paints": unlocked_paints,
		"has_dashboard_charm": has_dashboard_charm,
		"car_wheel_style": car_wheel_style,
		"unlocked_wheel_styles": unlocked_wheel_styles,
		"has_fuzzy_dice": has_fuzzy_dice,
		"has_sticker_pack": has_sticker_pack,
		"car_dirt_level": car_dirt_level,
		"unlocked_cassettes": unlocked_cassettes,
		"installed_upgrades": installed_upgrades,
		"jerrycan_fuel": jerrycan_fuel,
		"has_flashlight": has_flashlight,
		"has_thermos": has_thermos,
		"cigarette_count": cigarette_count,
		"drink_count": drink_count,
		"thermos_sips": thermos_sips,
		"fatigue_level": fatigue_level,
		"world_seed": world_seed,
		"expedition_id": expedition_id,
		"expedition_leg_index": expedition_leg_index,
		"expedition_completed_flag": expedition_completed_flag,
		"expedition_elapsed_sec": expedition_elapsed_sec,
		"expedition_fuel_used_l": expedition_fuel_used_l,
		"expedition_overheat_count": expedition_overheat_count,
		"expedition_stuck_count": expedition_stuck_count,
		"expedition_repairs_count": expedition_repairs_count,
		"saved_timestamp": Time.get_datetime_string_from_system()
	}
	var tree: SceneTree = get_tree()
	if tree != null:
		var cur_world_mode: String = "grand_tour" if (tree.current_scene != null and tree.current_scene.has_method("get_loaded_chunk_indices")) else "peninsula"
		payload["world_mode"] = cur_world_mode
		if cur_world_mode == "grand_tour":
			var r_save: Variant = tree.current_scene.get("peninsula")
			if r_save != null and "expedition_id" in r_save:
				payload["expedition_id"] = str(r_save.get("expedition_id"))
		var car_node: Node = get_active_vehicle()
		if include_world_transforms and car_node is CarController:
			var car: CarController = car_node as CarController
			car_fuel = car.fuel
			car_condition = car.engine_condition
			active_car_spec_id = car.car_spec_id
			payload["car_spec_id"] = car.car_spec_id
			payload["car_fuel"] = car.fuel
			payload["car_condition"] = car.engine_condition
			var cp: Vector3 = car.global_position
			var cr: Vector3 = car.global_rotation
			payload["car_pos"] = [cp.x, cp.y, cp.z]
			payload["car_rot"] = [cr.x, cr.y, cr.z]
			payload["car_parking_brake"] = car.parking_brake_engaged
			payload["car_headlights"] = car.headlights_on
			payload["car_drive_type"] = int(car.drive_type)
		var player_node: Node = tree.get_first_node_in_group("player")
		if include_world_transforms and player_node is Node3D:
			var pn: Node3D = player_node as Node3D
			var pp: Vector3 = pn.global_position
			payload["player_pos"] = [pp.x, pp.y, pp.z]
			payload["player_yaw"] = pn.rotation.y
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null:
		payload["radio_track"] = 0
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func load_game(custom_path: String = "", apply_world: bool = false) -> bool:
	var path: String = SAVE_PATH if custom_path.is_empty() else custom_path
	if not FileAccess.file_exists(path):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	var data: Dictionary = parsed as Dictionary
	money = maxi(0, int(data.get("money", money)))
	delivered_count = maxi(0, int(data.get("delivered_count", delivered_count)))
	current_stage = clampi(int(data.get("current_stage", current_stage)), 1, 3)
	time_of_day = fposmod(float(data.get("time_of_day", time_of_day)), 24.0)
	weather_mode = str(data.get("weather_mode", weather_mode))
	car_fuel = clampf(float(data.get("car_fuel", car_fuel)), 0.0, 45.0)
	car_condition = clampf(float(data.get("car_condition", car_condition)), 10.0, 100.0)
	trip_odometer_km = maxf(0.0, float(data.get("trip_odometer_km", trip_odometer_km)))
	car_paint_id = str(data.get("car_paint_id", car_paint_id))
	has_dashboard_charm = bool(data.get("has_dashboard_charm", has_dashboard_charm))
	car_wheel_style = str(data.get("car_wheel_style", car_wheel_style))
	has_fuzzy_dice = bool(data.get("has_fuzzy_dice", has_fuzzy_dice))
	has_sticker_pack = bool(data.get("has_sticker_pack", has_sticker_pack))
	car_dirt_level = clampf(float(data.get("car_dirt_level", car_dirt_level)), 0.0, 1.0)
	jerrycan_fuel = clampf(float(data.get("jerrycan_fuel", jerrycan_fuel)), 0.0, 10.0)
	has_flashlight = bool(data.get("has_flashlight", has_flashlight))
	has_thermos = bool(data.get("has_thermos", has_thermos))
	cigarette_count = maxi(0, int(data.get("cigarette_count", cigarette_count)))
	drink_count = maxi(0, int(data.get("drink_count", drink_count)))
	thermos_sips = clampi(int(data.get("thermos_sips", thermos_sips)), 0, 5)
	fatigue_level = clampf(float(data.get("fatigue_level", fatigue_level)), 0.0, 1.0)
	world_seed = int(data.get("world_seed", world_seed))
	expedition_id = str(data.get("expedition_id", "coast_to_cape"))
	expedition_leg_index = maxi(0, int(data.get("expedition_leg_index", 0)))
	expedition_completed_flag = bool(data.get("expedition_completed_flag", false))
	expedition_elapsed_sec = maxf(0.0, float(data.get("expedition_elapsed_sec", 0.0)))
	expedition_fuel_used_l = maxf(0.0, float(data.get("expedition_fuel_used_l", 0.0)))
	expedition_overheat_count = maxi(0, int(data.get("expedition_overheat_count", 0)))
	expedition_stuck_count = maxi(0, int(data.get("expedition_stuck_count", 0)))
	expedition_repairs_count = maxi(0, int(data.get("expedition_repairs_count", 0)))
	_last_tel_fuel = -1.0
	_was_overheating = false

	if data.has("unlocked_paints") and data["unlocked_paints"] is Array:
		var restored_paints: Array[String] = []
		for p: Variant in (data["unlocked_paints"] as Array):
			var pid: String = str(p)
			if not restored_paints.has(pid):
				restored_paints.append(pid)
		if not restored_paints.has("teal"):
			restored_paints.append("teal")
		unlocked_paints = restored_paints

	if data.has("unlocked_cassettes") and data["unlocked_cassettes"] is Array:
		var restored_tapes: Array[int] = []
		for c: Variant in (data["unlocked_cassettes"] as Array):
			var tid: int = int(c)
			if not restored_tapes.has(tid):
				restored_tapes.append(tid)
		restored_tapes.sort()
		if not restored_tapes.is_empty():
			unlocked_cassettes = restored_tapes

	if data.has("installed_upgrades") and data["installed_upgrades"] is Dictionary:
		var upg_dict: Dictionary = data["installed_upgrades"] as Dictionary
		for key: Variant in upg_dict.keys():
			installed_upgrades[str(key)] = int(upg_dict[key])

	if data.has("unlocked_wheel_styles") and data["unlocked_wheel_styles"] is Array:
		var restored_wheels: Array[String] = []
		for w: Variant in (data["unlocked_wheel_styles"] as Array):
			var wid: String = str(w)
			if not restored_wheels.has(wid):
				restored_wheels.append(wid)
		if not restored_wheels.has("steelie"):
			restored_wheels.append("steelie")
		unlocked_wheel_styles = restored_wheels

	_loaded_world_snapshot = {
		"world_mode": str(data.get("world_mode", "peninsula")),
		"world_seed": int(data.get("world_seed", world_seed)),
		"expedition_id": str(data.get("expedition_id", "coast_to_cape"))
	}
	if data.has("car_pos") and data["car_pos"] is Array and (data["car_pos"] as Array).size() == 3:
		_loaded_world_snapshot["car_pos"] = data["car_pos"]
		_loaded_world_snapshot["car_rot"] = data.get("car_rot", [0.0, 0.0, 0.0])
		_loaded_world_snapshot["car_parking_brake"] = bool(data.get("car_parking_brake", false))
		_loaded_world_snapshot["car_headlights"] = bool(data.get("car_headlights", false))
		_loaded_world_snapshot["car_drive_type"] = int(data.get("car_drive_type", 0))
		_loaded_world_snapshot["car_spec_id"] = str(data.get("car_spec_id", ""))
	if data.has("player_pos") and data["player_pos"] is Array and (data["player_pos"] as Array).size() == 3:
		_loaded_world_snapshot["player_pos"] = data["player_pos"]
		_loaded_world_snapshot["player_yaw"] = float(data.get("player_yaw", 0.0))
	_loaded_world_snapshot["radio_track"] = 0

	if DEV_INFINITE_MONEY and not _is_audit_mode():
		money = maxi(money, 99999)
	money_changed.emit(money)
	delivered_count_changed.emit(delivered_count)
	car_paint_changed.emit(car_paint_id)
	dashboard_charm_changed.emit(has_dashboard_charm)
	car_wheel_style_changed.emit(car_wheel_style)
	fuzzy_dice_changed.emit(has_fuzzy_dice)
	sticker_pack_changed.emit(has_sticker_pack)
	car_dirt_changed.emit(car_dirt_level)
	fatigue_changed.emit(fatigue_level)
	pocket_updated.emit()

	if apply_world:
		apply_loaded_world_snapshot()
	return true


func apply_loaded_world_snapshot() -> bool:
	if _loaded_world_snapshot.is_empty():
		return false
	var tree: SceneTree = get_tree()
	if tree == null:
		return false

	var cur_scene: Node = tree.current_scene
	var is_gt: bool = cur_scene != null and cur_scene.has_method("get_loaded_chunk_indices")
	var cur_mode: String = "grand_tour" if is_gt else "peninsula"
	var saved_mode: String = str(_loaded_world_snapshot.get("world_mode", "peninsula"))

	var apply_transforms: bool = (saved_mode == cur_mode)
	var restored_car_pos: Vector3 = Vector3.ZERO
	var has_valid_car_pos: bool = false
	var applied_any_transform: bool = false

	if apply_transforms and is_gt:
		var rules_var: Variant = cur_scene.get("peninsula")
		var saved_seed: int = int(_loaded_world_snapshot.get("world_seed", world_seed))
		var saved_exp_id: String = str(_loaded_world_snapshot.get("expedition_id", "coast_to_cape"))
		var cur_exp_id: String = str(rules_var.get("expedition_id")) if rules_var != null else expedition_id
		if rules_var != null and (saved_seed != int(rules_var.get("world_seed")) or saved_exp_id != cur_exp_id):
			apply_transforms = false
		elif _loaded_world_snapshot.has("car_pos") and rules_var != null:
			var cp_arr_chk: Array = _loaded_world_snapshot["car_pos"] as Array
			var chk_pos: Vector3 = Vector3(float(cp_arr_chk[0]), float(cp_arr_chk[1]), float(cp_arr_chk[2]))
			if cur_scene.has_method("force_stream_around"):
				cur_scene.call("force_stream_around", chk_pos)
			var ci: int = int(rules_var.call("get_chunk_index_near", chk_pos))
			var ch: Dictionary = rules_var.call("get_chunk", ci) as Dictionary
			if not ch.is_empty() and ch.has("curve"):
				var cv: Curve3D = ch["curve"] as Curve3D
				var near_pt: Vector3 = cv.get_closest_point(chk_pos)
				var horiz_d: float = Vector2(chk_pos.x - near_pt.x, chk_pos.z - near_pt.z).length()
				if horiz_d > 45.0:
					apply_transforms = false

	if apply_transforms and _loaded_world_snapshot.has("car_pos"):
		var saved_spec_id: String = str(_loaded_world_snapshot.get("car_spec_id", ""))
		if saved_spec_id.is_empty():
			saved_spec_id = "wagon"
		var car_node: Node = null
		for cn: Node in tree.get_nodes_in_group("player_vehicle"):
			if cn is CarController and (cn as CarController).car_spec_id == saved_spec_id:
				car_node = cn
				break
		if car_node == null:
			car_node = get_active_vehicle()
		if car_node is CarController:
			set_active_vehicle(car_node)
			var cp_arr: Array = _loaded_world_snapshot["car_pos"] as Array
			var cr_arr: Array = _loaded_world_snapshot.get("car_rot", [0.0, 0.0, 0.0]) as Array
			restored_car_pos = Vector3(float(cp_arr[0]), float(cp_arr[1]), float(cp_arr[2]))
			var car_rot: Vector3 = Vector3(float(cr_arr[0]), float(cr_arr[1]), float(cr_arr[2]))
			has_valid_car_pos = true
			applied_any_transform = true
			(car_node as CarController).apply_saved_transform(
				restored_car_pos,
				car_rot,
				bool(_loaded_world_snapshot.get("car_parking_brake", false)),
				bool(_loaded_world_snapshot.get("car_headlights", false)),
				int(_loaded_world_snapshot.get("car_drive_type", 0))
			)

	if apply_transforms and _loaded_world_snapshot.has("player_pos"):
		var player_node: Node = tree.get_first_node_in_group("player")
		if player_node is CharacterBody3D:
			var pp_arr: Array = _loaded_world_snapshot["player_pos"] as Array
			var pn: CharacterBody3D = player_node as CharacterBody3D
			var target_p: Vector3 = Vector3(float(pp_arr[0]), float(pp_arr[1]), float(pp_arr[2]))
			if has_valid_car_pos and target_p.distance_to(restored_car_pos) > 45.0:
				var car_ref: Node3D = get_active_vehicle() as Node3D
				if car_ref != null:
					target_p = car_ref.global_transform * Vector3(3.4, 0.4, 1.5)
			pn.global_position = target_p
			pn.rotation.y = float(_loaded_world_snapshot.get("player_yaw", 0.0))
			pn.velocity = Vector3.ZERO
			pn.reset_physics_interpolation()
			applied_any_transform = true

	var atm: Node = tree.get_first_node_in_group("atmosphere_controller")
	if atm != null and atm.has_method("set_time_and_weather"):
		atm.call("set_time_and_weather", time_of_day, weather_mode)
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("reset_radio_off"):
		am.call("reset_radio_off")
	return applied_any_transform


func get_stage_name() -> String:
	match current_stage:
		2:
			return "Timber Pass"
		3:
			return "Harbor & Lighthouse"
		_:
			return "Aegean Peninsula"


func reset_all_upgrades_to_stock() -> void:
	var keys: Array[String] = ["engine", "radiator", "gearbox", "exhaust", "suspension", "tires", "headlights", "roof_rack"]
	for k: String in keys:
		installed_upgrades[k] = 1
		upgrade_installed.emit(k, 1)


func reset_all_progress(exp_id: String = "", new_seed: int = -1) -> void:
	reset_all_upgrades_to_stock()
	money = 99999 if (DEV_INFINITE_MONEY and not _is_audit_mode()) else 120
	delivered_count = 0
	trip_odometer_km = 0.0
	car_fuel = 38.0
	car_condition = 100.0
	car_dirt_level = 0.0
	car_paint_id = "teal"
	unlocked_paints = ["teal"]
	car_wheel_style = "steelie"
	unlocked_wheel_styles = ["steelie"]
	has_dashboard_charm = false
	has_fuzzy_dice = false
	has_sticker_pack = false
	jerrycan_fuel = 10.0
	has_flashlight = false
	has_thermos = false
	cigarette_count = 0
	drink_count = 0
	thermos_sips = 0
	buzz_level = 0.0
	fatigue_level = 0.0
	expedition_leg_index = 0
	expedition_completed_flag = false
	expedition_elapsed_sec = 0.0
	expedition_fuel_used_l = 0.0
	expedition_overheat_count = 0
	expedition_stuck_count = 0
	expedition_repairs_count = 0
	_last_tel_fuel = -1.0
	_was_overheating = false
	is_admin_panel_open = false
	time_frozen = false
	time_speed_scale = 1.0
	_loaded_world_snapshot = {}

	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("reset_radio_off"):
		am.call("reset_radio_off")

	var tree: SceneTree = get_tree()
	if tree != null:
		for cn: Node in tree.get_nodes_in_group("player_vehicle"):
			if is_instance_valid(cn) and cn.has_method("reset_upgrades_to_stock"):
				cn.call("reset_upgrades_to_stock")

	money_changed.emit(money)
	delivered_count_changed.emit(delivered_count)
	car_paint_changed.emit(car_paint_id)
	car_wheel_style_changed.emit(car_wheel_style)
	dashboard_charm_changed.emit(has_dashboard_charm)
	fuzzy_dice_changed.emit(has_fuzzy_dice)
	sticker_pack_changed.emit(has_sticker_pack)
	car_dirt_changed.emit(car_dirt_level)
	fatigue_changed.emit(fatigue_level)
	pocket_updated.emit()

	if not _is_audit_mode():
		save_game("", false)

	if not exp_id.is_empty():
		start_expedition(exp_id, new_seed if new_seed > 0 else world_seed)
	elif not _is_audit_mode():
		start_new_grand_tour(new_seed if new_seed > 0 else world_seed)


func start_expedition(exp_id: String, new_seed: int) -> void:
	if not _is_audit_mode():
		reset_all_upgrades_to_stock()
	expedition_id = exp_id
	expedition_leg_index = 0
	expedition_completed_flag = false
	expedition_elapsed_sec = 0.0
	expedition_fuel_used_l = 0.0
	expedition_overheat_count = 0
	expedition_stuck_count = 0
	expedition_repairs_count = 0
	_last_tel_fuel = -1.0
	_was_overheating = false
	is_admin_panel_open = false
	time_frozen = false
	time_speed_scale = 1.0
	start_new_grand_tour(new_seed)


func complete_expedition(finish_name: String, total_display_km: float) -> void:
	if expedition_completed_flag:
		return
	expedition_completed_flag = true
	var summary: Dictionary = {
		"expedition_id": expedition_id,
		"finish_name": finish_name,
		"world_seed": world_seed,
		"elapsed_sec": expedition_elapsed_sec,
		"display_km": total_display_km,
		"fuel_used_l": expedition_fuel_used_l,
		"deliveries": delivered_count,
		"engine_condition": car_condition,
		"overheats": expedition_overheat_count,
		"stuck_count": expedition_stuck_count,
		"repairs": expedition_repairs_count
	}
	if not _is_audit_mode():
		_auto_save()
	expedition_completed.emit(summary)


func start_new_grand_tour(new_seed: int) -> void:
	world_seed = new_seed
	trip_odometer_km = 0.0
	car_fuel = 38.0
	car_condition = 100.0
	fatigue_level = 0.0
	buzz_level = 0.0
	is_driving = false
	is_seated_on_bench = false
	is_admin_panel_open = false
	time_frozen = false
	time_speed_scale = 1.0
	_loaded_world_snapshot = {}
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("reset_radio_off"):
		am.call("reset_radio_off")
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/grand_tour.tscn")


func get_region_name_for_pos(world_pos: Vector3) -> String:
	var tree: SceneTree = get_tree()
	if tree != null and tree.current_scene != null and tree.current_scene.has_method("get_region_name_at"):
		return str(tree.current_scene.call("get_region_name_at", world_pos))
	if world_pos.distance_to(Vector3(0.0, world_pos.y, 0.0)) < 115.0:
		return "Cove Coast"
	if world_pos.distance_to(Vector3(-390.0, world_pos.y, -420.0)) < 140.0:
		return "Old Harbor"
	if world_pos.distance_to(Vector3(-220.0, world_pos.y, -1080.0)) < 170.0:
		return "Lighthouse Point"
	if world_pos.distance_to(Vector3(440.0, world_pos.y, -960.0)) < 180.0 or world_pos.y > 32.0:
		return "Timber Pass"
	if world_pos.distance_to(Vector3(420.0, world_pos.y, -480.0)) < 170.0:
		return "Pinecrest Ridge"
	return "Aegean Peninsula"


func get_weather_label() -> String:
	match weather_mode:
		"storm":
			return "Stormy"
		"rain":
			return "Rainy"
		"mist":
			return "Misty"
		"overcast":
			return "Overcast"
		_:
			return "Sunny"


func format_clock() -> String:
	var wrapped: float = fposmod(time_of_day, 24.0)
	var hours: int = int(floor(wrapped))
	var mins: int = int(floor((wrapped - float(hours)) * 60.0))
	return "%02d:%02d" % [hours, mins]


func set_active_vehicle(car: Node) -> void:
	if is_instance_valid(car) and car is CarController:
		var prev: Node = active_vehicle
		active_vehicle = car
		var c: CarController = car as CarController
		active_car_spec_id = c.car_spec_id
		car_fuel = c.fuel
		car_condition = c.engine_condition
		if prev != car:
			active_vehicle_changed.emit(car)


func get_active_vehicle(near_pos: Vector3 = Vector3.INF) -> CarController:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	var cars: Array[Node] = tree.get_nodes_in_group("player_vehicle")
	for cn: Node in cars:
		if is_instance_valid(cn) and cn is CarController and (cn as CarController).is_occupied:
			return cn as CarController
	if near_pos != Vector3.INF:
		var best: CarController = null
		var best_d: float = INF
		for cn2: Node in cars:
			if is_instance_valid(cn2) and cn2 is CarController:
				var c2: CarController = cn2 as CarController
				var d: float = c2.global_position.distance_to(near_pos)
				if d < best_d:
					best_d = d
					best = c2
		if best != null:
			return best
	if is_instance_valid(active_vehicle) and active_vehicle is CarController:
		return active_vehicle as CarController
	for cn3: Node in cars:
		if is_instance_valid(cn3) and cn3 is CarController:
			return cn3 as CarController
	return null
