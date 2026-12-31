class_name LocalDriverVisual
extends Node3D

## Full-body 1st-person avatar for the local player (works in Singleplayer AND Online).
## - On foot: hides placeholder BodyMesh capsule, shows chosen 90s outfit torso/legs/arms
##   with walking swing, crouch drop, flashlight raise & cargo/nozzle carry pose (Head hidden).
## - Driving own car: shows full seated torso/legs/feet + seamless shoulder-to-wheel arms
##   gripping and turning SteeringWheelPivot (Head hidden).
## - Riding in a friend's remote car: shows seated body on driver or passenger seat (Head hidden).
## Zero edits to car_controller.gd or player_controller.gd.

const DRIVER_MODEL_PATHS: Dictionary = {
	"leather": "res://assets/models/driver_leather.glb",
	"denim": "res://assets/models/driver_denim.glb",
	"flannel": "res://assets/models/driver_flannel.glb",
	"windbreaker": "res://assets/models/driver_windbreaker.glb"
}
const PREFS_PATH: String = "user://coastline94_net.json"

var driver_style: String = "leather"

# In-vehicle rig (own car or remote car seat)
var _attached_vehicle: Node3D = null
var _attached_spec_id: String = ""
var _attached_seat_idx: int = 1
var _driver_root: Node3D = null
var _drv_head: Node3D = null
var _drv_torso: Node3D = null
var _drv_arm_l: Node3D = null
var _drv_arm_r: Node3D = null
var _drv_leg_l: Node3D = null
var _drv_leg_r: Node3D = null
var _arm_l_rest_pos: Vector3 = Vector3.ZERO
var _arm_r_rest_pos: Vector3 = Vector3.ZERO
var _smoothed_steer: float = 0.0

# On-foot rig
var _attached_player: CharacterBody3D = null
var _foot_root: Node3D = null
var _foot_head: Node3D = null
var _foot_torso: Node3D = null
var _foot_arm_l: Node3D = null
var _foot_arm_r: Node3D = null
var _foot_leg_l: Node3D = null
var _foot_leg_r: Node3D = null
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

	# Mode B: Driving own local vehicle
	if GameState.is_driving:
		var car: Node3D = GameState.get_active_vehicle() as Node3D
		if is_instance_valid(car):
			if is_instance_valid(_foot_root):
				_foot_root.visible = false
			var spec_id: String = str(car.get("car_spec_id"))
			if spec_id.is_empty():
				spec_id = "wagon"
			if car != _attached_vehicle or spec_id != _attached_spec_id or _attached_seat_idx != 1 or not is_instance_valid(_driver_root):
				_rebuild_on_vehicle(car, spec_id, 1)
			_update_vehicle_body(car, 1, delta)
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
	_foot_arm_r = null
	_foot_leg_l = null
	_foot_leg_r = null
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
			n3.visible = false
		elif nm.begins_with("Torso"):
			_foot_torso = n3
		elif nm.begins_with("ArmL"):
			_foot_arm_l = n3
		elif nm.begins_with("ArmR"):
			_foot_arm_r = n3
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
		_foot_head.visible = false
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
		if is_instance_valid(_foot_leg_r):
			_foot_leg_r.rotation.x = -leg_swing
		if not is_pushing:
			if is_instance_valid(_foot_arm_l):
				if flash_on:
					_foot_arm_l.rotation.x = lerpf(_foot_arm_l.rotation.x, 1.15, relax)
				elif holding_item:
					_foot_arm_l.rotation.x = lerpf(_foot_arm_l.rotation.x, 0.72, relax)
				else:
					_foot_arm_l.rotation.x = -arm_swing
			if is_instance_valid(_foot_arm_r):
				if holding_item:
					_foot_arm_r.rotation.x = lerpf(_foot_arm_r.rotation.x, 0.72, relax)
				else:
					_foot_arm_r.rotation.x = arm_swing
	else:
		if is_instance_valid(_foot_leg_l):
			_foot_leg_l.rotation.x = lerpf(_foot_leg_l.rotation.x, 0.0, relax)
		if is_instance_valid(_foot_leg_r):
			_foot_leg_r.rotation.x = lerpf(_foot_leg_r.rotation.x, 0.0, relax)
		if not is_pushing:
			if is_instance_valid(_foot_arm_l):
				var target_l: float = 1.15 if flash_on else (0.72 if holding_item else 0.0)
				_foot_arm_l.rotation.x = lerpf(_foot_arm_l.rotation.x, target_l, relax)
			if is_instance_valid(_foot_arm_r):
				var target_r: float = 0.72 if holding_item else 0.0
				_foot_arm_r.rotation.x = lerpf(_foot_arm_r.rotation.x, target_r, relax)


# --- Modes B & C: Seated Full-Body 1st-Person (Own Car & Remote Car Seat) ---

func _clear_vehicle_node() -> void:
	if is_instance_valid(_driver_root):
		_driver_root.queue_free()
	_driver_root = null
	_drv_head = null
	_drv_torso = null
	_drv_arm_l = null
	_drv_arm_r = null
	_drv_leg_l = null
	_drv_leg_r = null
	_arm_l_rest_pos = Vector3.ZERO
	_arm_r_rest_pos = Vector3.ZERO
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

	var hip_pos: Vector3 = Vector3(-0.36, 0.18, 0.10)
	var sc: float = 0.85
	if spec_id == "remote":
		var base_anchor: Vector3 = Vector3(-0.36, 0.21, 0.04) if seat_idx == 1 else Vector3(0.36, 0.21, 0.04)
		if veh.has_method("get_seat_anchor_local"):
			base_anchor = veh.call("get_seat_anchor_local", seat_idx) as Vector3
		hip_pos = base_anchor + Vector3(0.0, -0.03, 0.06)
		sc = 0.83
	elif spec_id == "touring_sedan":
		hip_pos = Vector3(-0.35, 0.12, 0.10)
		sc = 0.79
	elif spec_id == "compact_4x4":
		hip_pos = Vector3(-0.33, 0.27, 0.17)
		sc = 0.83

	_driver_root = Node3D.new()
	_driver_root.name = "LocalSeatedDriver"
	_driver_root.position = hip_pos
	_driver_root.visible = false
	veh.add_child(_driver_root)

	inst.scale = Vector3.ONE * sc
	inst.position = Vector3(0.0, -0.82 * sc, 0.0)
	_driver_root.add_child(inst)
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
			n3.visible = false
		elif nm.begins_with("Torso"):
			_drv_torso = n3
			n3.rotation.x = 0.14 # Recline ~8 deg backward (+X curls +Y -> +Z)
		elif nm.begins_with("ArmL"):
			_drv_arm_l = n3
			_arm_l_rest_pos = n3.position
		elif nm.begins_with("ArmR"):
			_drv_arm_r = n3
			_arm_r_rest_pos = n3.position
		elif nm.begins_with("LegL"):
			_drv_leg_l = n3
			n3.rotation = Vector3(1.48, 0.0, 0.07)
			n3.scale = Vector3(1.0, 0.76, 1.0)
		elif nm.begins_with("LegR"):
			_drv_leg_r = n3
			n3.rotation = Vector3(1.48, 0.0, -0.07)
			n3.scale = Vector3(1.0, 0.76, 1.0)
	for child: Node in node.get_children():
		_bind_vehicle_limbs(child)


func _update_vehicle_body(veh: Node3D, seat_idx: int, delta: float) -> void:
	if not is_instance_valid(_driver_root):
		return
	_driver_root.visible = true

	var is_3p: bool = (seat_idx == 1) and (_attached_spec_id != "remote") and GameState.is_third_person_camera
	if is_instance_valid(_drv_head):
		_drv_head.visible = is_3p
	if is_instance_valid(_drv_torso):
		_drv_torso.visible = true
		_drv_torso.rotation.x = 0.14
	if is_instance_valid(_drv_leg_l):
		_drv_leg_l.visible = true
	if is_instance_valid(_drv_leg_r):
		_drv_leg_r.visible = true
	if is_instance_valid(_drv_arm_l):
		_drv_arm_l.visible = true
	if is_instance_valid(_drv_arm_r):
		_drv_arm_r.visible = true

	var steer_raw: Variant = veh.get("_steer_angle")
	if steer_raw == null:
		steer_raw = veh.get("_smoothed_steer")
	var target_steer: float = float(steer_raw) if (steer_raw is float or steer_raw is int) else 0.0
	_smoothed_steer = lerpf(_smoothed_steer, target_steer, clampf(delta * 10.0, 0.0, 1.0))

	if is_3p:
		if is_instance_valid(_drv_head):
			_drv_head.rotation.y = lerpf(_drv_head.rotation.y, clampf(_smoothed_steer * 0.55, -0.32, 0.32), clampf(delta * 7.0, 0.0, 1.0))
		if is_instance_valid(_drv_arm_l):
			_drv_arm_l.position = _arm_l_rest_pos
			_drv_arm_l.scale = Vector3.ONE
			_drv_arm_l.rotation = Vector3(1.18 + clampf(_smoothed_steer * 0.18, -0.16, 0.16), 0.0, 0.14)
		if is_instance_valid(_drv_arm_r):
			_drv_arm_r.position = _arm_r_rest_pos
			_drv_arm_r.scale = Vector3.ONE
			_drv_arm_r.rotation = Vector3(1.18 - clampf(_smoothed_steer * 0.18, -0.16, 0.16), 0.0, -0.14)
		return

	if seat_idx == 2:
		if is_instance_valid(_drv_arm_l):
			_drv_arm_l.position = _arm_l_rest_pos + Vector3(0.0, -0.01, 0.055)
			_drv_arm_l.scale = Vector3.ONE
			_drv_arm_l.rotation = Vector3(0.55, 0.0, 0.08)
		if is_instance_valid(_drv_arm_r):
			_drv_arm_r.position = _arm_r_rest_pos + Vector3(0.0, -0.01, 0.055)
			_drv_arm_r.scale = Vector3.ONE
			_drv_arm_r.rotation = Vector3(0.55, 0.0, -0.08)
		return

	# Driver seat 1P: pin shoulders to reclined jacket torso and hands to SteeringWheelPivot rim
	var wheel: Node3D = veh.find_child("SteeringWheelPivot", true, false) as Node3D
	if wheel != null:
		_update_first_person_arms(veh, wheel)
	else:
		if is_instance_valid(_drv_arm_l):
			_drv_arm_l.position = _arm_l_rest_pos + Vector3(0.0, -0.01, 0.055)
			_drv_arm_l.scale = Vector3.ONE
			_drv_arm_l.rotation = Vector3(1.18 + clampf(_smoothed_steer * 0.18, -0.16, 0.16), 0.0, 0.14)
		if is_instance_valid(_drv_arm_r):
			_drv_arm_r.position = _arm_r_rest_pos + Vector3(0.0, -0.01, 0.055)
			_drv_arm_r.scale = Vector3.ONE
			_drv_arm_r.rotation = Vector3(1.18 - clampf(_smoothed_steer * 0.18, -0.16, 0.16), 0.0, -0.14)


func _update_first_person_arms(veh: Node3D, wheel: Node3D) -> void:
	var wheel_local_xform: Transform3D = veh.global_transform.affine_inverse() * wheel.global_transform
	var wheel_pos: Vector3 = wheel_local_xform.origin
	var wheel_eul: Vector3 = wheel_local_xform.basis.get_euler()
	var clamped_z: float = clampf(wheel.rotation.z, -0.45, 0.45)
	var wheel_basis: Basis = Basis.from_euler(Vector3(wheel_eul.x, wheel_eul.y, clamped_z))
	var grip_l_veh: Vector3 = wheel_pos + wheel_basis * Vector3(-0.158, 0.022, 0.014)
	var grip_r_veh: Vector3 = wheel_pos + wheel_basis * Vector3(0.158, 0.022, 0.014)

	if is_instance_valid(_drv_arm_l):
		_pin_arm_shoulder_to_grip(_drv_arm_l, _arm_l_rest_pos + Vector3(0.0, -0.01, 0.06), veh, grip_l_veh)
	if is_instance_valid(_drv_arm_r):
		_pin_arm_shoulder_to_grip(_drv_arm_r, _arm_r_rest_pos + Vector3(0.0, -0.01, 0.06), veh, grip_r_veh)


func _pin_arm_shoulder_to_grip(arm: Node3D, sh_p: Vector3, veh: Node3D, grip_veh: Vector3) -> void:
	var arm_parent: Node3D = arm.get_parent() as Node3D
	if arm_parent == null:
		return
	var grip_p: Vector3 = arm_parent.to_local(veh.to_global(grip_veh))
	var span: Vector3 = grip_p - sh_p
	var dist: float = span.length()
	if dist < 0.05:
		return
	var dir: Vector3 = span / dist
	var y_ax: Vector3 = -dir
	var x_ax: Vector3 = Vector3.UP.cross(y_ax)
	if x_ax.length_squared() < 0.0001:
		x_ax = Vector3.RIGHT
	x_ax = x_ax.normalized()
	var z_ax: Vector3 = x_ax.cross(y_ax).normalized()
	var len_scale: float = clampf(dist / 0.515, 0.85, 1.32)
	arm.basis = Basis(x_ax * 0.92, y_ax * len_scale, z_ax * 0.92)
	arm.position = sh_p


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
