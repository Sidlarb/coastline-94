class_name LocalDriverVisual
extends Node3D

## Full-body 1st-person avatar for the local player (works in Singleplayer AND Online).
## - On foot: hides placeholder BodyMesh capsule, shows chosen 90s outfit torso/legs/arms
##   with walking swing, crouch drop, flashlight raise & cargo/nozzle carry pose (Head on Layer 11).
## - Seated in own car (driver or passenger): articulated two-segment thighs/shins seated
##   ON TOP of the seat cushion, bent elbows gripping the steering wheel (or resting on lap),
##   handbrake lever pull/release reach, and casual left-arm window-sill rest.
## - Riding in a friend's remote car: same seated posture with bent elbows & knees.

const DRIVER_MODEL_PATHS: Dictionary = {
	"leather": "res://assets/models/driver_leather.glb",
	"denim": "res://assets/models/driver_denim.glb",
	"flannel": "res://assets/models/driver_flannel.glb",
	"windbreaker": "res://assets/models/driver_windbreaker.glb"
}
const PREFS_PATH: String = "user://coastline94_net.json"
const LOCAL_HEAD_LAYER_MASK: int = 1 << 10
const ARM_L1: float = 0.26
const ARM_L2: float = 0.255

var driver_style: String = "leather"

# In-vehicle rig (own car or remote car seat)
var _attached_vehicle: Node3D = null
var _attached_spec_id: String = ""
var _attached_seat_idx: int = 1
var _driver_root: Node3D = null
var _drv_model_root: Node3D = null
var _drv_head: Node3D = null
var _drv_torso: Node3D = null
var _drv_arm_l: Node3D = null
var _drv_forearm_l: Node3D = null
var _drv_arm_r: Node3D = null
var _drv_forearm_r: Node3D = null
var _drv_leg_l: Node3D = null
var _drv_shin_l: Node3D = null
var _drv_leg_r: Node3D = null
var _drv_shin_r: Node3D = null
var _arm_l_rest_pos: Vector3 = Vector3.ZERO
var _arm_r_rest_pos: Vector3 = Vector3.ZERO
var _smoothed_steer: float = 0.0
var _window_arm_blend: float = 0.0
var _pass_window_arm_blend: float = 0.0
var _handbrake_hold_blend: float = 0.0
var _vice_blend_l: float = 0.0
var _vice_blend_r: float = 0.0
var _last_vice_l_veh: Vector3 = Vector3.ZERO
var _last_vice_r_veh: Vector3 = Vector3.ZERO

# On-foot rig
var _attached_player: CharacterBody3D = null
var _foot_root: Node3D = null
var _foot_head: Node3D = null
var _foot_torso: Node3D = null
var _foot_arm_l: Node3D = null
var _foot_forearm_l: Node3D = null
var _foot_arm_r: Node3D = null
var _foot_forearm_r: Node3D = null
var _foot_leg_l: Node3D = null
var _foot_shin_l: Node3D = null
var _foot_leg_r: Node3D = null
var _foot_shin_r: Node3D = null
var _walk_phase: float = 0.0


func _ready() -> void:
	add_to_group("local_driver_visual")
	driver_style = _load_initial_style()


func _exit_tree() -> void:
	_clear_vehicle_node()
	_clear_foot_node()


func _load_initial_style() -> String:
	var cm: Node = get_tree().root.get_node_or_null("ConvoyNetManager")
	if cm != null and cm.has_method("get_local_driver_style"):
		return _sanitize_style(str(cm.call("get_local_driver_style")))
	if FileAccess.file_exists(PREFS_PATH):
		var raw_txt: String = FileAccess.get_file_as_string(PREFS_PATH)
		var parsed: Variant = JSON.parse_string(raw_txt)
		if parsed is Dictionary:
			return _sanitize_style(str((parsed as Dictionary).get("driver_style", "leather")))
	return "leather"


func _sanitize_style(raw_style: String) -> String:
	var clean: String = raw_style.strip_edges().to_lower()
	return clean if DRIVER_MODEL_PATHS.has(clean) else "leather"


func set_driver_style(style_id: String) -> void:
	var clean: String = _sanitize_style(style_id)
	if clean == driver_style and (is_instance_valid(_driver_root) or is_instance_valid(_foot_root)):
		return
	driver_style = clean
	if is_instance_valid(_attached_vehicle):
		var veh: Node3D = _attached_vehicle
		var spec_id: String = _attached_spec_id
		var seat_idx: int = _attached_seat_idx
		_rebuild_on_vehicle(veh, spec_id, seat_idx)
	if is_instance_valid(_attached_player):
		_rebuild_on_player(_attached_player)


func _process(delta: float) -> void:
	if GameState.is_map_editor_active:
		if is_instance_valid(_driver_root):
			_driver_root.visible = false
		if is_instance_valid(_foot_root):
			_foot_root.visible = false
		return

	var player: CharacterBody3D = get_tree().get_first_node_in_group("player") as CharacterBody3D
	var in_remote_veh: bool = is_instance_valid(player) and bool(player.get("is_in_remote_vehicle"))
	var active_car: Node3D = GameState.get_active_vehicle() as Node3D

	# Mode B: Driving own local vehicle (driver seat)
	if GameState.is_driving and is_instance_valid(active_car):
		if is_instance_valid(_foot_root):
			_foot_root.visible = false
		var spec_id: String = str(active_car.get("car_spec_id"))
		if spec_id.is_empty():
			spec_id = "wagon"
		if active_car != _attached_vehicle or spec_id != _attached_spec_id or _attached_seat_idx != 1 or not is_instance_valid(_driver_root):
			_rebuild_on_vehicle(active_car, spec_id, 1)
		_update_vehicle_body(active_car, 1, delta)
		return

	# Mode B2: Seated in own local vehicle's front passenger seat
	if is_instance_valid(active_car) and bool(active_car.get("is_passenger_occupied")):
		if is_instance_valid(_foot_root):
			_foot_root.visible = false
		var p_spec_id: String = str(active_car.get("car_spec_id"))
		if p_spec_id.is_empty():
			p_spec_id = "wagon"
		if active_car != _attached_vehicle or p_spec_id != _attached_spec_id or _attached_seat_idx != 2 or not is_instance_valid(_driver_root):
			_rebuild_on_vehicle(active_car, p_spec_id, 2)
		_update_vehicle_body(active_car, 2, delta)
		return

	# Mode C: Riding in a friend's remote vehicle (driver or passenger seat)
	if in_remote_veh:
		var remote_veh: Node3D = player.get("_remote_vehicle_proxy") as Node3D
		var seat_idx: int = int(player.get("remote_vehicle_seat_index"))
		if is_instance_valid(remote_veh) and (seat_idx == 1 or seat_idx == 2):
			if is_instance_valid(_foot_root):
				_foot_root.visible = false
			if remote_veh != _attached_vehicle or _attached_spec_id != "remote" or _attached_seat_idx != seat_idx or not is_instance_valid(_driver_root):
				_rebuild_on_vehicle(remote_veh, "remote", seat_idx)
			_update_vehicle_body(remote_veh, seat_idx, delta)
			return

	# Mode A: On-foot full-body 1st-person
	if is_instance_valid(_driver_root):
		_driver_root.visible = false
	_window_arm_blend = 0.0
	_pass_window_arm_blend = 0.0
	_handbrake_hold_blend = 0.0
	_vice_blend_l = 0.0
	_vice_blend_r = 0.0
	if is_instance_valid(player):
		if player != _attached_player or not is_instance_valid(_foot_root):
			_rebuild_on_player(player)
		_update_on_foot_body(player, delta)
	elif is_instance_valid(_foot_root):
		_foot_root.visible = false


# --- Mode A: On-Foot Full-Body 1st-Person ---

func _clear_foot_node() -> void:
	if is_instance_valid(_foot_root):
		_foot_root.queue_free()
	_foot_root = null
	_foot_head = null
	_foot_torso = null
	_foot_arm_l = null
	_foot_forearm_l = null
	_foot_arm_r = null
	_foot_forearm_r = null
	_foot_leg_l = null
	_foot_shin_l = null
	_foot_leg_r = null
	_foot_shin_r = null
	_attached_player = null


func _rebuild_on_player(player: CharacterBody3D) -> void:
	_clear_foot_node()
	if not is_instance_valid(player):
		return
	var inst: Node3D = _instantiate_driver_model()
	if inst == null:
		return

	_foot_root = Node3D.new()
	_foot_root.name = "LocalFirstPersonBody"
	_foot_root.position = Vector3(0.0, 0.0, 0.16)
	_foot_root.visible = false
	player.add_child(_foot_root)

	inst.scale = Vector3.ONE * 0.94
	_foot_root.add_child(inst)
	_bind_foot_limbs(inst)
	_attached_player = player


func _bind_foot_limbs(node: Node) -> void:
	if node is Node3D:
		var nm: String = node.name
		var n3: Node3D = node as Node3D
		if nm.begins_with("Head"):
			_foot_head = n3
			_set_mesh_layers_recursive(n3, LOCAL_HEAD_LAYER_MASK)
		elif nm.begins_with("Torso"):
			_foot_torso = n3
		elif nm.begins_with("ForearmL"):
			_foot_forearm_l = n3
		elif nm.begins_with("ForearmR"):
			_foot_forearm_r = n3
		elif nm.begins_with("ArmL"):
			_foot_arm_l = n3
		elif nm.begins_with("ArmR"):
			_foot_arm_r = n3
		elif nm.begins_with("ShinL"):
			_foot_shin_l = n3
		elif nm.begins_with("ShinR"):
			_foot_shin_r = n3
		elif nm.begins_with("LegL"):
			_foot_leg_l = n3
		elif nm.begins_with("LegR"):
			_foot_leg_r = n3
	for child: Node in node.get_children():
		_bind_foot_limbs(child)


func _update_on_foot_body(player: CharacterBody3D, delta: float) -> void:
	var bm: Node3D = player.get_node_or_null("BodyMesh") as Node3D
	if bm != null:
		bm.visible = false
	if not is_instance_valid(_foot_root):
		return
	_foot_root.visible = true

	if is_instance_valid(_foot_head):
		_foot_head.visible = true
	if is_instance_valid(_foot_torso):
		_foot_torso.visible = true
	if is_instance_valid(_foot_leg_l):
		_foot_leg_l.visible = true
	if is_instance_valid(_foot_leg_r):
		_foot_leg_r.visible = true

	var cam: Camera3D = player.get_node_or_null("Camera3D") as Camera3D
	var crouch_drop: float = maxf(0.0, 1.54 - cam.position.y) if cam != null else 0.0
	_foot_root.position = Vector3(0.0, -crouch_drop * 0.55, 0.16)

	var vel: Vector3 = player.velocity
	var horiz_speed: float = Vector2(vel.x, vel.z).length()
	var is_pushing: bool = bool(player.get("is_pushing_car"))
	var rv: Node = get_tree().get_first_node_in_group("road_vices")
	var flash_on: bool = rv != null and bool(rv.get("flashlight_on"))
	var holding_item: bool = (player.get("_held_item") != null) or (not str(player.get("active_nozzle_kind")).is_empty())

	if is_instance_valid(_foot_arm_l):
		_foot_arm_l.visible = not is_pushing
	if is_instance_valid(_foot_arm_r):
		_foot_arm_r.visible = not is_pushing

	var relax: float = clampf(delta * 9.0, 0.0, 1.0)
	if horiz_speed > 0.25:
		_walk_phase += delta * clampf(horiz_speed * 2.4, 5.0, 11.5)
		var leg_swing: float = sin(_walk_phase) * 0.48
		var arm_swing: float = sin(_walk_phase) * 0.36
		if is_instance_valid(_foot_leg_l):
			_foot_leg_l.rotation.x = leg_swing
		if is_instance_valid(_foot_shin_l):
			_foot_shin_l.rotation.x = -maxf(0.0, sin(_walk_phase + 0.5)) * 0.42
		if is_instance_valid(_foot_leg_r):
			_foot_leg_r.rotation.x = -leg_swing
		if is_instance_valid(_foot_shin_r):
			_foot_shin_r.rotation.x = -maxf(0.0, sin(-_walk_phase + 0.5)) * 0.42
		if not is_pushing:
			if is_instance_valid(_foot_arm_l):
				if flash_on:
					_foot_arm_l.rotation.x = lerpf(_foot_arm_l.rotation.x, 0.78, relax)
				elif holding_item:
					_foot_arm_l.rotation.x = lerpf(_foot_arm_l.rotation.x, 0.42, relax)
				else:
					_foot_arm_l.rotation.x = -arm_swing
			if is_instance_valid(_foot_forearm_l):
				var fa_l: float = 0.52 if (flash_on or holding_item) else 0.14
				_foot_forearm_l.rotation.x = lerpf(_foot_forearm_l.rotation.x, fa_l, relax)
			if is_instance_valid(_foot_arm_r):
				if holding_item:
					_foot_arm_r.rotation.x = lerpf(_foot_arm_r.rotation.x, 0.42, relax)
				else:
					_foot_arm_r.rotation.x = arm_swing
			if is_instance_valid(_foot_forearm_r):
				var fa_r: float = 0.52 if holding_item else 0.14
				_foot_forearm_r.rotation.x = lerpf(_foot_forearm_r.rotation.x, fa_r, relax)
	else:
		if is_instance_valid(_foot_leg_l):
			_foot_leg_l.rotation.x = lerpf(_foot_leg_l.rotation.x, 0.0, relax)
		if is_instance_valid(_foot_shin_l):
			_foot_shin_l.rotation.x = lerpf(_foot_shin_l.rotation.x, 0.0, relax)
		if is_instance_valid(_foot_leg_r):
			_foot_leg_r.rotation.x = lerpf(_foot_leg_r.rotation.x, 0.0, relax)
		if is_instance_valid(_foot_shin_r):
			_foot_shin_r.rotation.x = lerpf(_foot_shin_r.rotation.x, 0.0, relax)
		if not is_pushing:
			if is_instance_valid(_foot_arm_l):
				var target_l: float = 0.78 if flash_on else (0.42 if holding_item else 0.0)
				_foot_arm_l.rotation.x = lerpf(_foot_arm_l.rotation.x, target_l, relax)
			if is_instance_valid(_foot_forearm_l):
				var target_fal: float = 0.52 if (flash_on or holding_item) else 0.08
				_foot_forearm_l.rotation.x = lerpf(_foot_forearm_l.rotation.x, target_fal, relax)
			if is_instance_valid(_foot_arm_r):
				var target_r: float = 0.42 if holding_item else 0.0
				_foot_arm_r.rotation.x = lerpf(_foot_arm_r.rotation.x, target_r, relax)
			if is_instance_valid(_foot_forearm_r):
				var target_far: float = 0.52 if holding_item else 0.08
				_foot_forearm_r.rotation.x = lerpf(_foot_forearm_r.rotation.x, target_far, relax)


# --- Modes B & C: Seated Full-Body 1st-Person (Own Car & Remote Car Seat) ---

func _clear_vehicle_node() -> void:
	if is_instance_valid(_driver_root):
		_driver_root.queue_free()
	_driver_root = null
	_drv_model_root = null
	_drv_head = null
	_drv_torso = null
	_drv_arm_l = null
	_drv_forearm_l = null
	_drv_arm_r = null
	_drv_forearm_r = null
	_drv_leg_l = null
	_drv_shin_l = null
	_drv_leg_r = null
	_drv_shin_r = null
	_arm_l_rest_pos = Vector3.ZERO
	_arm_r_rest_pos = Vector3.ZERO
	_handbrake_hold_blend = 0.0
	_attached_vehicle = null
	_attached_spec_id = ""
	_attached_seat_idx = 1


func _rebuild_on_vehicle(veh: Node3D, spec_id: String, seat_idx: int) -> void:
	_clear_vehicle_node()
	if not is_instance_valid(veh):
		return
	var inst: Node3D = _instantiate_driver_model()
	if inst == null:
		return

	var hip_pos: Vector3 = Vector3(-0.35, 0.315, 0.08)
	var sc: float = 0.84
	if veh.has_method("get_seat_anchor_local"):
		hip_pos = veh.call("get_seat_anchor_local", seat_idx) as Vector3
	var spec: Variant = veh.get("car_spec")
	if spec != null and spec.get("seat_avatar_scale") != null:
		sc = float(spec.get("seat_avatar_scale"))
	elif spec_id == "touring_sedan":
		sc = 0.80
	elif spec_id == "compact_4x4":
		sc = 0.83

	_driver_root = Node3D.new()
	_driver_root.name = "LocalSeatedDriver"
	_driver_root.position = hip_pos
	_driver_root.visible = false
	veh.add_child(_driver_root)

	inst.scale = Vector3.ONE * sc
	inst.position = Vector3(0.0, -0.82 * sc, 0.0)
	_driver_root.add_child(inst)
	_drv_model_root = inst
	_bind_vehicle_limbs(inst)
	_attached_vehicle = veh
	_attached_spec_id = spec_id
	_attached_seat_idx = seat_idx


func _bind_vehicle_limbs(node: Node) -> void:
	if node is Node3D:
		var nm: String = node.name
		var n3: Node3D = node as Node3D
		if nm.begins_with("Head"):
			_drv_head = n3
			_set_mesh_layers_recursive(n3, LOCAL_HEAD_LAYER_MASK)
		elif nm.begins_with("Torso"):
			_drv_torso = n3
			n3.rotation.x = 0.14 # Recline ~8 deg backward against backrest
		elif nm.begins_with("ForearmL"):
			_drv_forearm_l = n3
		elif nm.begins_with("ForearmR"):
			_drv_forearm_r = n3
		elif nm.begins_with("ArmL"):
			_drv_arm_l = n3
			_arm_l_rest_pos = n3.position
		elif nm.begins_with("ArmR"):
			_drv_arm_r = n3
			_arm_r_rest_pos = n3.position
		elif nm.begins_with("ShinL"):
			_drv_shin_l = n3
			n3.rotation = Vector3(-1.08, 0.0, 0.0)
			n3.scale = Vector3.ONE
		elif nm.begins_with("ShinR"):
			_drv_shin_r = n3
			n3.rotation = Vector3(-1.08, 0.0, 0.0)
			n3.scale = Vector3.ONE
		elif nm.begins_with("LegL"):
			_drv_leg_l = n3
			n3.rotation = Vector3(1.76, -0.06, 0.03)
			n3.scale = Vector3.ONE
		elif nm.begins_with("LegR"):
			_drv_leg_r = n3
			n3.rotation = Vector3(1.76, 0.02, -0.03)
			n3.scale = Vector3.ONE
	for child: Node in node.get_children():
		_bind_vehicle_limbs(child)


func _update_vehicle_body(veh: Node3D, seat_idx: int, delta: float) -> void:
	if not is_instance_valid(_driver_root) or not is_instance_valid(_drv_model_root):
		return
	_driver_root.visible = true
	if veh.has_method("get_seat_anchor_local"):
		_driver_root.position = veh.call("get_seat_anchor_local", seat_idx) as Vector3

	if is_instance_valid(_drv_head):
		_drv_head.visible = true
	if is_instance_valid(_drv_torso):
		_drv_torso.visible = true
		_drv_torso.rotation.x = 0.14
	var gas_val: float = 0.0
	var brk_val: float = 0.0
	if seat_idx == 1 and _attached_spec_id != "remote":
		var gv: Variant = veh.get("pedal_gas_amount")
		var bv: Variant = veh.get("pedal_brake_amount")
		gas_val = clampf(float(gv), 0.0, 1.0) if (gv is float or gv is int) else 0.0
		brk_val = clampf(float(bv), 0.0, 1.0) if (bv is float or bv is int) else 0.0
	if seat_idx == 2:
		if is_instance_valid(_drv_leg_l):
			_drv_leg_l.visible = true
			_drv_leg_l.rotation = Vector3(1.64, 0.0, 0.06)
			_drv_leg_l.scale = Vector3.ONE
		if is_instance_valid(_drv_shin_l):
			_drv_shin_l.rotation = Vector3(-1.02, 0.0, 0.0)
		if is_instance_valid(_drv_leg_r):
			_drv_leg_r.visible = true
			_drv_leg_r.rotation = Vector3(1.64, 0.0, -0.06)
			_drv_leg_r.scale = Vector3.ONE
		if is_instance_valid(_drv_shin_r):
			_drv_shin_r.rotation = Vector3(-1.02, 0.0, 0.0)
	else:
		# Independent two-foot control: Left Foot = Brake (S), Right Foot = Gas (W)
		if is_instance_valid(_drv_leg_l):
			_drv_leg_l.visible = true
			_drv_leg_l.rotation = Vector3(lerpf(1.76, 1.62, brk_val), -0.06, 0.03)
			_drv_leg_l.scale = Vector3.ONE
		if is_instance_valid(_drv_shin_l):
			_drv_shin_l.rotation = Vector3(lerpf(-1.08, -0.72, brk_val), 0.0, 0.0)
		if is_instance_valid(_drv_leg_r):
			_drv_leg_r.visible = true
			_drv_leg_r.rotation = Vector3(lerpf(1.76, 1.62, gas_val), 0.02, -0.03)
			_drv_leg_r.scale = Vector3.ONE
		if is_instance_valid(_drv_shin_r):
			_drv_shin_r.rotation = Vector3(lerpf(-1.08, -0.70, gas_val), 0.0, 0.0)

	var steer_raw: Variant = veh.get("_steer_angle")
	if steer_raw == null:
		steer_raw = veh.get("_smoothed_steer")
	var target_steer: float = float(steer_raw) if (steer_raw is float or steer_raw is int) else 0.0
	_smoothed_steer = lerpf(_smoothed_steer, target_steer, clampf(delta * 10.0, 0.0, 1.0))

	if is_instance_valid(_drv_head):
		_drv_head.rotation.y = lerpf(_drv_head.rotation.y, clampf(_smoothed_steer * 0.55, -0.32, 0.32), clampf(delta * 7.0, 0.0, 1.0))

	# Compute smooth handbrake reach envelope (0..1): click toggle pulse + continuous keyboard hold
	var hb_timer: float = float(veh.get("handbrake_anim_timer")) if (_attached_spec_id != "remote" and veh.get("handbrake_anim_timer") != null) else 0.0
	var hb_seat: int = int(veh.get("handbrake_anim_seat")) if (_attached_spec_id != "remote" and veh.get("handbrake_anim_seat") != null) else 0
	var click_hb_blend: float = 0.0
	if hb_timer > 0.0 and hb_seat == seat_idx:
		var t_norm: float = clampf(1.0 - (hb_timer / 0.68), 0.0, 1.0)
		if t_norm < 0.24:
			click_hb_blend = smoothstep(0.0, 0.24, t_norm)
		elif t_norm < 0.66:
			click_hb_blend = 1.0
		else:
			click_hb_blend = 1.0 - smoothstep(0.66, 1.0, t_norm)
	var hb_key_held: bool = (seat_idx == 1) and (_attached_spec_id != "remote") and bool(veh.get("handbrake_key_held"))
	_handbrake_hold_blend = move_toward(_handbrake_hold_blend, 1.0 if hb_key_held else 0.0, delta * (8.5 if hb_key_held else 6.5))
	var hb_blend: float = maxf(click_hb_blend, _handbrake_hold_blend if seat_idx == 1 else 0.0)

	# Smoothly blend window-sill arm rest (fast retract when driver operates handbrake so wheel never steers hands-free)
	var want_win_arm: bool = (seat_idx == 1) and (_attached_spec_id != "remote") and bool(veh.get("window_arm_resting")) and (not hb_key_held) and not (hb_timer > 0.0 and hb_seat == 1)
	var win_rate: float = 12.0 if ((not want_win_arm) and (hb_blend > 0.01 or hb_key_held)) else 4.2
	_window_arm_blend = move_toward(_window_arm_blend, 1.0 if want_win_arm else 0.0, delta * win_rate)
	var want_pass_arm: bool = (seat_idx == 2) and (_attached_spec_id != "remote") and bool(veh.get("passenger_window_arm_resting"))
	_pass_window_arm_blend = move_toward(_pass_window_arm_blend, 1.0 if want_pass_arm else 0.0, delta * 4.2)

	# Compute active vice prop targets (cigarette/bottle on right hand, coffee mug on left hand)
	var vice_l: Dictionary = _get_vice_prop_target_veh(veh, false)
	var vice_r: Dictionary = _get_vice_prop_target_veh(veh, true)
	var active_l: bool = bool(vice_l["active"])
	var active_r: bool = bool(vice_r["active"])
	if active_l:
		_last_vice_l_veh = vice_l["veh_pos"] as Vector3
	if active_r:
		_last_vice_r_veh = vice_r["veh_pos"] as Vector3
	_vice_blend_l = move_toward(_vice_blend_l, 1.0 if active_l else 0.0, delta * 10.0)
	_vice_blend_r = move_toward(_vice_blend_r, 1.0 if active_r else 0.0, delta * 10.0)

	var sh_l: Vector3 = _arm_l_rest_pos + Vector3(0.0, -0.005, 0.064)
	var sh_r: Vector3 = _arm_r_rest_pos + Vector3(0.0, -0.005, 0.064)
	var spec: Variant = veh.get("car_spec")
	var hip_v: Vector3 = _driver_root.position

	if seat_idx == 2:
		# Passenger seat: relaxed bent arms resting naturally on lap/thighs (or open right window sill / vice / handbrake)
		var lap_l_v: Vector3 = hip_v + Vector3(-0.11, 0.075, -0.28)
		var lap_r_v: Vector3 = hip_v + Vector3(0.11, 0.075, -0.28)
		var pole_pl_v: Vector3 = hip_v + Vector3(-0.30, 0.14, -0.06)
		var pole_pr_v: Vector3 = hip_v + Vector3(0.30, 0.14, -0.06)
		if _pass_window_arm_blend > 0.001:
			var p_sill_h: Vector3 = Vector3(0.75, 0.580, -0.20)
			var p_sill_e: Vector3 = Vector3(0.88, 0.575, 0.06)
			if spec != null:
				var psh_var: Variant = spec.get("window_sill_hand_l_pos")
				var pse_var: Variant = spec.get("window_sill_elbow_l_pos")
				if psh_var is Vector3:
					var lh: Vector3 = psh_var as Vector3
					p_sill_h = Vector3(-lh.x, lh.y, lh.z)
				if pse_var is Vector3:
					var le: Vector3 = pse_var as Vector3
					p_sill_e = Vector3(-le.x, le.y, le.z)
			lap_r_v = lap_r_v.lerp(p_sill_h, _pass_window_arm_blend)
			pole_pr_v = pole_pr_v.lerp(p_sill_e, _pass_window_arm_blend)
		if _vice_blend_l > 0.001:
			lap_l_v = lap_l_v.lerp(_last_vice_l_veh, _vice_blend_l)
			pole_pl_v = pole_pl_v.lerp(hip_v + Vector3(-0.32, 0.04, -0.10), _vice_blend_l)
		if _vice_blend_r > 0.001:
			lap_r_v = lap_r_v.lerp(_last_vice_r_veh, _vice_blend_r)
			pole_pr_v = pole_pr_v.lerp(hip_v + Vector3(0.32, 0.04, -0.10), _vice_blend_r)
		if hb_blend > 0.001 and veh.has_method("get_handbrake_grip_local"):
			var hb_v: Vector3 = veh.call("get_handbrake_grip_local") as Vector3
			lap_l_v = lap_l_v.lerp(hb_v, hb_blend)
			pole_pl_v = pole_pl_v.lerp(hb_v + Vector3(0.06, 0.20, 0.14), hb_blend)
		_solve_arm_from_vehicle(veh, _drv_arm_l, _drv_forearm_l, sh_l, lap_l_v, pole_pl_v)
		_solve_arm_from_vehicle(veh, _drv_arm_r, _drv_forearm_r, sh_r, lap_r_v, pole_pr_v)
		return

	# Driver seat: full 1:1 steering rim tracking (all the way to full lock, zero clamp!)
	var wheel: Node3D = veh.find_child("SteeringWheelPivot", true, false) as Node3D
	var grip_l_v: Vector3 = hip_v + Vector3(-0.16, 0.26, -0.40)
	var grip_r_v: Vector3 = hip_v + Vector3(0.16, 0.26, -0.40)
	var lock_bias: float = 0.0
	if wheel != null:
		var wheel_local_xform: Transform3D = veh.global_transform.affine_inverse() * wheel.global_transform
		grip_l_v = wheel_local_xform * Vector3(-0.155, 0.015, 0.015)
		grip_r_v = wheel_local_xform * Vector3(0.155, 0.015, 0.015)
		lock_bias = absf(sin(wheel.rotation.z))

	var pole_l_v: Vector3 = hip_v + Vector3(-0.30 - lock_bias * 0.08, 0.06 + lock_bias * 0.06, -0.18)
	var pole_r_v: Vector3 = hip_v + Vector3(0.30 + lock_bias * 0.08, 0.06 + lock_bias * 0.06, -0.18)

	# Window-sill casual left-arm rest (right arm continues steering one-handed)
	if _window_arm_blend > 0.001:
		var sill_hand: Vector3 = Vector3(-0.75, 0.580, -0.20)
		var sill_elbow: Vector3 = Vector3(-0.88, 0.575, 0.06)
		if spec != null:
			var sh_var: Variant = spec.get("window_sill_hand_l_pos")
			var se_var: Variant = spec.get("window_sill_elbow_l_pos")
			if sh_var is Vector3:
				sill_hand = sh_var as Vector3
			if se_var is Vector3:
				sill_elbow = se_var as Vector3
		grip_l_v = grip_l_v.lerp(sill_hand, _window_arm_blend)
		pole_l_v = pole_l_v.lerp(sill_elbow, _window_arm_blend)

	# Active vice prop grip (cigarette/bottle on right hand, coffee mug on left hand)
	if _vice_blend_l > 0.001:
		grip_l_v = grip_l_v.lerp(_last_vice_l_veh, _vice_blend_l)
		pole_l_v = pole_l_v.lerp(hip_v + Vector3(-0.32, 0.02, -0.10), _vice_blend_l)
	if _vice_blend_r > 0.001:
		grip_r_v = grip_r_v.lerp(_last_vice_r_veh, _vice_blend_r)
		pole_r_v = pole_r_v.lerp(hip_v + Vector3(0.32, 0.02, -0.10), _vice_blend_r)

	# Handbrake lever pull/release animation (driver's right arm takes priority over vice prop)
	if hb_blend > 0.001 and veh.has_method("get_handbrake_grip_local"):
		var hb_grip_v: Vector3 = veh.call("get_handbrake_grip_local") as Vector3
		grip_r_v = grip_r_v.lerp(hb_grip_v, hb_blend)
		pole_r_v = pole_r_v.lerp(hb_grip_v + Vector3(0.08, 0.22, 0.16), hb_blend)

	_solve_arm_from_vehicle(veh, _drv_arm_l, _drv_forearm_l, sh_l, grip_l_v, pole_l_v)
	_solve_arm_from_vehicle(veh, _drv_arm_r, _drv_forearm_r, sh_r, grip_r_v, pole_r_v)


func _get_vice_prop_target_veh(veh: Node3D, is_right_hand: bool) -> Dictionary:
	var rv: Node = get_tree().get_first_node_in_group("road_vices")
	if rv == null or not is_instance_valid(veh):
		return {"active": false}
	if is_right_hand:
		if bool(rv.get("is_smoking")):
			var cig: Node3D = rv.get("_cig_root") as Node3D
			if is_instance_valid(cig) and cig.visible:
				var world_cig: Vector3 = cig.to_global(Vector3(0.032, -0.058, 0.048))
				return {"active": true, "veh_pos": _clamp_cockpit_hand_veh(veh.to_local(world_cig), true)}
		var bottle: Node3D = rv.get("_bottle_node") as Node3D
		if is_instance_valid(bottle) and bottle.visible:
			var world_btl: Vector3 = bottle.to_global(Vector3(0.028, -0.055, 0.040))
			return {"active": true, "veh_pos": _clamp_cockpit_hand_veh(veh.to_local(world_btl), true)}
	else:
		var mug: Node3D = rv.get("_mug_node") as Node3D
		if is_instance_valid(mug) and mug.visible:
			var world_mug: Vector3 = mug.to_global(Vector3(-0.028, -0.050, 0.040))
			return {"active": true, "veh_pos": _clamp_cockpit_hand_veh(veh.to_local(world_mug), false)}
	return {"active": false}


func _clamp_cockpit_hand_veh(raw_veh: Vector3, is_right_hand: bool) -> Vector3:
	var base: Vector3 = _driver_root.position if is_instance_valid(_driver_root) else Vector3.ZERO
	var rel: Vector3 = raw_veh - base
	rel.x = clampf(rel.x, -0.10, 0.55) if is_right_hand else clampf(rel.x, -0.55, 0.10)
	rel.y = clampf(rel.y, 0.18, 0.76)
	rel.z = clampf(rel.z, -0.68, -0.14)
	return base + rel


func _solve_arm_from_vehicle(veh: Node3D, arm: Node3D, forearm: Node3D, sh_p: Vector3, target_veh: Vector3, pole_veh: Vector3) -> void:
	if not is_instance_valid(arm) or not is_instance_valid(_drv_model_root):
		return
	var target_p: Vector3 = _drv_model_root.to_local(veh.to_global(target_veh))
	var pole_p: Vector3 = _drv_model_root.to_local(veh.to_global(pole_veh))
	_solve_two_bone_arm(arm, forearm, sh_p, target_p, pole_p, ARM_L1, ARM_L2)


func _solve_two_bone_arm(arm: Node3D, forearm: Node3D, sh_p: Vector3, target_p: Vector3, pole_p: Vector3, l1: float, l2: float) -> void:
	var to_t: Vector3 = target_p - sh_p
	var raw_d: float = to_t.length()
	if raw_d < 0.001:
		return
	var fwd_dir: Vector3 = to_t / raw_d
	var max_reach: float = (l1 + l2) * 0.992
	var eff_sh: Vector3 = sh_p
	var d: float = raw_d
	if raw_d > max_reach:
		# Subtle natural shoulder protraction so hands stay 1:1 glued to steering rim at full lock
		var pull: float = minf(raw_d - max_reach, 0.20)
		eff_sh = sh_p + fwd_dir * pull
		d = clampf((target_p - eff_sh).length(), 0.08, max_reach)
	else:
		d = clampf(raw_d, 0.08, max_reach)

	var pole_vec: Vector3 = pole_p - eff_sh
	var bend_dir: Vector3 = pole_vec - fwd_dir * pole_vec.dot(fwd_dir)
	if bend_dir.length_squared() < 0.0001:
		bend_dir = Vector3.DOWN - fwd_dir * Vector3.DOWN.dot(fwd_dir)
	if bend_dir.length_squared() < 0.0001:
		bend_dir = Vector3.RIGHT
	bend_dir = bend_dir.normalized()

	var cos_a: float = clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var sin_a: float = sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var upper_dir: Vector3 = (fwd_dir * cos_a + bend_dir * sin_a).normalized()
	var elbow_p: Vector3 = eff_sh + upper_dir * l1

	var u_y: Vector3 = -upper_dir
	var u_x: Vector3 = bend_dir.cross(u_y)
	if u_x.length_squared() < 0.0001:
		u_x = Vector3.RIGHT
	u_x = u_x.normalized()
	var u_z: Vector3 = u_x.cross(u_y).normalized()
	arm.position = eff_sh
	arm.basis = Basis(u_x, u_y, u_z)

	if is_instance_valid(forearm):
		var clamped_target: Vector3 = eff_sh + fwd_dir * d
		var fore_dir: Vector3 = (clamped_target - elbow_p).normalized()
		var f_y_p: Vector3 = -fore_dir
		var f_z_p: Vector3 = u_x.cross(f_y_p)
		if f_z_p.length_squared() < 0.0001:
			f_z_p = Vector3.BACK
		f_z_p = f_z_p.normalized()
		var f_x_p: Vector3 = f_y_p.cross(f_z_p).normalized()
		forearm.position = Vector3(0.0, -l1, 0.0)
		forearm.basis = arm.basis.transposed() * Basis(f_x_p, f_y_p, f_z_p)


# --- Shared Driver GLB Loader ---

func _instantiate_driver_model() -> Node3D:
	var model_path: String = str(DRIVER_MODEL_PATHS.get(driver_style, DRIVER_MODEL_PATHS["leather"]))
	if not ResourceLoader.exists(model_path):
		return null
	var packed: PackedScene = load(model_path) as PackedScene
	if packed == null:
		return null
	var inst: Node3D = packed.instantiate() as Node3D
	if inst == null:
		return null
	_prepare_driver_materials(inst)
	return inst


func _set_mesh_layers_recursive(node: Node, layer_mask: int) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = layer_mask
	for child: Node in node.get_children():
		_set_mesh_layers_recursive(child, layer_mask)


func _prepare_driver_materials(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			for si: int in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.get_surface_override_material(si)
				if mat == null:
					mat = mi.mesh.surface_get_material(si)
				if mat is StandardMaterial3D and mat.resource_name.begins_with("Mat_Driver"):
					var dup: StandardMaterial3D = mat.duplicate() as StandardMaterial3D
					dup.vertex_color_use_as_albedo = true
					dup.roughness = maxf(dup.roughness, 0.84)
					mi.set_surface_override_material(si, dup)
	for child: Node in node.get_children():
		_prepare_driver_materials(child)
