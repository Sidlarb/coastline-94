class_name RemotePlayerProxy
extends Node3D

## Lightweight avatar representing a remote convoy friend walking on foot OR seated inside any vehicle.
## Renders the player's chosen stylized 90s Blender driver outfit in both standing and articulated
## seated modes (bent knees/elbows, steering wheel grip, window-sill arm rest, handbrake reach).

const DRIVER_MODEL_PATHS: Dictionary = {
	"leather": "res://assets/models/driver_leather.glb",
	"denim": "res://assets/models/driver_denim.glb",
	"flannel": "res://assets/models/driver_flannel.glb",
	"windbreaker": "res://assets/models/driver_windbreaker.glb"
}
const NPC_MODEL_PATH: String = "res://assets/models/npc_mechanic.glb"
const INTERP_TAU: float = 0.075
const SNAP_DISTANCE: float = 25.0
const ARM_L1: float = 0.26
const ARM_L2: float = 0.255

var peer_id: int = 0
var display_name: String = "Driver"
var driver_style: String = "leather"

var _target_pos: Vector3 = Vector3.ZERO
var _target_yaw: float = 0.0
var _target_head_yaw: float = 0.0
var _target_steer: float = 0.0
var _target_window_arm: bool = false
var _target_handbrake_anim: bool = false
var _window_arm_blend: float = 0.0
var _handbrake_blend: float = 0.0
var _flashlight_on: bool = false
var _has_snapshot: bool = false
var _walk_bob_t: float = 0.0
var _walk_phase: float = 0.0
var _attached_vehicle: Node3D = null
var _attached_seat_index: int = 0

var _visual_root: Node3D = null
var _walk_head: Node3D = null
var _walk_arm_l: Node3D = null
var _walk_forearm_l: Node3D = null
var _walk_arm_r: Node3D = null
var _walk_forearm_r: Node3D = null
var _walk_leg_l: Node3D = null
var _walk_shin_l: Node3D = null
var _walk_leg_r: Node3D = null
var _walk_shin_r: Node3D = null

var _seated_rig: Node3D = null
var _seated_model: Node3D = null
var _seated_head: Node3D = null
var _seated_torso: Node3D = null
var _seated_arm_l: Node3D = null
var _seated_forearm_l: Node3D = null
var _seated_arm_r: Node3D = null
var _seated_forearm_r: Node3D = null
var _seated_leg_l: Node3D = null
var _seated_shin_l: Node3D = null
var _seated_leg_r: Node3D = null
var _seated_shin_r: Node3D = null
var _seated_arm_l_rest: Vector3 = Vector3(-0.235, 1.28, 0.0)
var _seated_arm_r_rest: Vector3 = Vector3(0.235, 1.28, 0.0)

var _flashlight_spot: SpotLight3D = null
var _nametag: Label3D = null


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false
	_build_visual()
	_build_seated_rig()
	_build_flashlight()
	_build_nametag()


func _sanitize_style(raw_style: String) -> String:
	var clean: String = raw_style.strip_edges().to_lower()
	return clean if DRIVER_MODEL_PATHS.has(clean) else "leather"


func set_driver_style(style_id: String) -> void:
	var clean: String = _sanitize_style(style_id)
	if clean == driver_style and is_instance_valid(_visual_root) and is_instance_valid(_seated_rig):
		return
	var keep_vis: bool = visible
	var keep_walk_vis: bool = _visual_root.visible if _visual_root != null else true
	var keep_seat_vis: bool = _seated_rig.visible if _seated_rig != null else false
	driver_style = clean
	_clear_visual_nodes()
	_build_visual()
	_build_seated_rig()
	if _visual_root != null:
		_visual_root.visible = keep_walk_vis
	if _seated_rig != null:
		_seated_rig.visible = keep_seat_vis
	visible = keep_vis
	if _attached_seat_index > 0:
		_apply_seated_pose(1.0)


func _clear_visual_nodes() -> void:
	if is_instance_valid(_visual_root):
		_visual_root.queue_free()
	if is_instance_valid(_seated_rig):
		_seated_rig.queue_free()
	_visual_root = null
	_walk_head = null
	_walk_arm_l = null
	_walk_forearm_l = null
	_walk_arm_r = null
	_walk_forearm_r = null
	_walk_leg_l = null
	_walk_shin_l = null
	_walk_leg_r = null
	_walk_shin_r = null
	_seated_rig = null
	_seated_model = null
	_seated_head = null
	_seated_torso = null
	_seated_arm_l = null
	_seated_forearm_l = null
	_seated_arm_r = null
	_seated_forearm_r = null
	_seated_leg_l = null
	_seated_shin_l = null
	_seated_leg_r = null
	_seated_shin_r = null


func _instantiate_driver_model() -> Node3D:
	var path: String = str(DRIVER_MODEL_PATHS.get(driver_style, DRIVER_MODEL_PATHS["leather"]))
	if ResourceLoader.exists(path):
		var packed: PackedScene = load(path) as PackedScene
		if packed != null:
			var inst: Node3D = packed.instantiate() as Node3D
			if inst != null:
				_prepare_driver_materials(inst)
				return inst
	if ResourceLoader.exists(NPC_MODEL_PATH):
		var fallback_packed: PackedScene = load(NPC_MODEL_PATH) as PackedScene
		if fallback_packed != null:
			var fallback_inst: Node3D = fallback_packed.instantiate() as Node3D
			if fallback_inst != null:
				_disable_shadows_recursive(fallback_inst)
				return fallback_inst
	return null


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


func _bind_limbs(node: Node, is_seated: bool) -> void:
	if node is Node3D:
		var nm: String = node.name
		var n3: Node3D = node as Node3D
		if is_seated:
			if nm.begins_with("Head"):
				_seated_head = n3
			elif nm.begins_with("Torso"):
				_seated_torso = n3
				n3.rotation.x = 0.14
			elif nm.begins_with("ForearmL"):
				_seated_forearm_l = n3
			elif nm.begins_with("ForearmR"):
				_seated_forearm_r = n3
			elif nm.begins_with("ArmL"):
				_seated_arm_l = n3
				_seated_arm_l_rest = n3.position
			elif nm.begins_with("ArmR"):
				_seated_arm_r = n3
				_seated_arm_r_rest = n3.position
			elif nm.begins_with("ShinL"):
				_seated_shin_l = n3
				n3.rotation = Vector3(-1.42, 0.0, 0.0)
				n3.scale = Vector3.ONE
			elif nm.begins_with("ShinR"):
				_seated_shin_r = n3
				n3.rotation = Vector3(-1.42, 0.0, 0.0)
				n3.scale = Vector3.ONE
			elif nm.begins_with("LegL"):
				_seated_leg_l = n3
				n3.rotation = Vector3(1.60, 0.0, 0.06)
				n3.scale = Vector3.ONE
			elif nm.begins_with("LegR"):
				_seated_leg_r = n3
				n3.rotation = Vector3(1.60, 0.0, -0.06)
				n3.scale = Vector3.ONE
		else:
			if nm.begins_with("Head"):
				_walk_head = n3
			elif nm.begins_with("ForearmL"):
				_walk_forearm_l = n3
			elif nm.begins_with("ForearmR"):
				_walk_forearm_r = n3
			elif nm.begins_with("ArmL"):
				_walk_arm_l = n3
			elif nm.begins_with("ArmR"):
				_walk_arm_r = n3
			elif nm.begins_with("ShinL"):
				_walk_shin_l = n3
			elif nm.begins_with("ShinR"):
				_walk_shin_r = n3
			elif nm.begins_with("LegL"):
				_walk_leg_l = n3
			elif nm.begins_with("LegR"):
				_walk_leg_r = n3
	for child: Node in node.get_children():
		_bind_limbs(child, is_seated)


func _build_visual() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "AvatarVisual"
	add_child(_visual_root)

	var inst: Node3D = _instantiate_driver_model()
	if inst != null:
		inst.name = "DriverAvatarModel"
		_bind_limbs(inst, false)
		_visual_root.add_child(inst)
		return

	# Safe fallback capsule if GLB is unavailable
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.28
	cap.height = 1.68
	mi.mesh = cap
	mi.position.y = 0.84
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.84, 0.56, 0.28)
	mat.roughness = 0.72
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(mi)


func _build_seated_rig() -> void:
	_seated_rig = Node3D.new()
	_seated_rig.name = "SeatedAvatarRig"
	_seated_rig.visible = false
	add_child(_seated_rig)

	var inst: Node3D = _instantiate_driver_model()
	if inst != null:
		var sc: float = 0.83
		inst.name = "SeatedDriverModel"
		inst.scale = Vector3.ONE * sc
		inst.position = Vector3(0.0, -0.82 * sc, 0.0)
		_bind_limbs(inst, true)
		_seated_rig.add_child(inst)
		_seated_model = inst
		_apply_seated_pose(1.0)
		return

	# Safe fallback box if GLB is unavailable
	var mat_slate: StandardMaterial3D = StandardMaterial3D.new()
	mat_slate.albedo_color = Color(0.32, 0.38, 0.44)
	mat_slate.roughness = 0.86
	var fallback: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.38, 0.62, 0.24)
	fallback.mesh = bm
	fallback.position = Vector3(0.0, 0.31, 0.0)
	fallback.material_override = mat_slate
	fallback.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seated_rig.add_child(fallback)


func _build_flashlight() -> void:
	_flashlight_spot = SpotLight3D.new()
	_flashlight_spot.name = "RemoteFlashlight"
	_flashlight_spot.position = Vector3(-0.22, 1.32, -0.35)
	_flashlight_spot.light_color = Color(1.0, 0.68, 0.32)
	_flashlight_spot.light_energy = 3.2
	_flashlight_spot.spot_range = 28.0
	_flashlight_spot.spot_angle = 36.0
	_flashlight_spot.shadow_enabled = false
	_flashlight_spot.visible = false
	add_child(_flashlight_spot)


func _build_nametag() -> void:
	_nametag = Label3D.new()
	_nametag.name = "Nametag"
	_nametag.position = Vector3(0.0, 2.15, 0.0)
	_nametag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_nametag.no_depth_test = true
	_nametag.fixed_size = false
	_nametag.pixel_size = 0.0080
	_nametag.font_size = 36
	_nametag.outline_size = 8
	_nametag.modulate = Color(1.0, 0.90, 0.68, 0.96)
	_nametag.outline_modulate = Color(0.06, 0.08, 0.11, 0.92)
	_nametag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nametag.render_priority = 2
	_nametag.text = display_name
	add_child(_nametag)


func set_display_name(new_name: String) -> void:
	var clean: String = new_name.strip_edges()
	display_name = clean if not clean.is_empty() else "Driver"
	if _nametag != null:
		_nametag.text = display_name


func apply_snapshot(on_foot: bool, world_pos: Vector3, yaw: float, flashlight: bool) -> void:
	apply_convoy_state(on_foot, world_pos, yaw, flashlight, null, 0, 0.0, 0.0, false, false, false)


func apply_convoy_state(
	on_foot: bool,
	world_pos: Vector3,
	yaw: float,
	flashlight: bool,
	seated_vehicle: Node3D,
	seat_index: int,
	head_yaw: float,
	steer_angle: float,
	hide_nametag: bool,
	window_arm: bool = false,
	handbrake_anim: bool = false
) -> void:
	var is_seated: bool = (not on_foot) and (seat_index == 1 or seat_index == 2) and is_instance_valid(seated_vehicle)
	if is_seated:
		visible = true
		_attached_vehicle = seated_vehicle
		_attached_seat_index = seat_index
		_target_head_yaw = head_yaw
		_target_steer = steer_angle
		_target_window_arm = window_arm
		_target_handbrake_anim = handbrake_anim
		if _visual_root != null:
			_visual_root.visible = false
		if _seated_rig != null:
			_seated_rig.visible = true
		if _flashlight_spot != null:
			_flashlight_spot.visible = false
		if _nametag != null:
			_nametag.visible = not hide_nametag
			_nametag.position = Vector3(0.0, 1.05, 0.0)
		_sync_seated_transform(1.0)
		return

	_attached_vehicle = null
	_attached_seat_index = 0
	_target_window_arm = false
	_target_handbrake_anim = false
	if _seated_rig != null:
		_seated_rig.visible = false
	if _visual_root != null:
		_visual_root.visible = true
	if _nametag != null:
		_nametag.visible = on_foot
		_nametag.position = Vector3(0.0, 2.15, 0.0)

	visible = on_foot
	_flashlight_on = on_foot and flashlight
	if _flashlight_spot != null:
		_flashlight_spot.visible = _flashlight_on
	if not on_foot:
		return

	_target_pos = world_pos
	_target_yaw = yaw
	if not _has_snapshot or global_position.distance_to(world_pos) > SNAP_DISTANCE:
		global_position = world_pos
		rotation.y = yaw
		_has_snapshot = true


func is_seated_visible() -> bool:
	return visible and _seated_rig != null and _seated_rig.visible and _attached_seat_index > 0


func update_distance_label(local_ref_pos: Vector3) -> void:
	if _nametag == null or not visible or not _nametag.visible:
		return
	var dist_m: int = int(round(global_position.distance_to(local_ref_pos)))
	_nametag.text = "%s • %d m" % [display_name, dist_m]


func _apply_seated_pose(blend: float) -> void:
	if is_instance_valid(_seated_head):
		_seated_head.rotation.y = lerp_angle(_seated_head.rotation.y, clampf(_target_head_yaw, -1.15, 1.15), blend)
	if is_instance_valid(_seated_torso):
		_seated_torso.rotation.x = 0.14
	if is_instance_valid(_seated_leg_l):
		_seated_leg_l.rotation = Vector3(1.60, 0.0, 0.06)
		_seated_leg_l.scale = Vector3.ONE
	if is_instance_valid(_seated_shin_l):
		_seated_shin_l.rotation = Vector3(-1.42, 0.0, 0.0)
	if is_instance_valid(_seated_leg_r):
		_seated_leg_r.rotation = Vector3(1.60, 0.0, -0.06)
		_seated_leg_r.scale = Vector3.ONE
	if is_instance_valid(_seated_shin_r):
		_seated_shin_r.rotation = Vector3(-1.42, 0.0, 0.0)

	if not is_instance_valid(_seated_model):
		return
	var sc: float = _seated_model.scale.x if _seated_model.scale.x > 0.01 else 0.83
	var inv_sc: float = 1.0 / sc
	var sh_l: Vector3 = _seated_arm_l_rest + Vector3(0.0, -0.005, 0.064)
	var sh_r: Vector3 = _seated_arm_r_rest + Vector3(0.0, -0.005, 0.064)
	var hip_origin: Vector3 = Vector3(0.0, 0.82, 0.0)

	if _attached_seat_index == 2:
		var lap_l: Vector3 = hip_origin + Vector3(-0.11, 0.075, -0.28) * inv_sc
		var lap_r: Vector3 = hip_origin + Vector3(0.11, 0.075, -0.28) * inv_sc
		var pole_pl: Vector3 = hip_origin + Vector3(-0.30, 0.14, -0.06) * inv_sc
		var pole_pr: Vector3 = hip_origin + Vector3(0.30, 0.14, -0.06) * inv_sc
		if _window_arm_blend > 0.001:
			var p_sill_h: Vector3 = hip_origin + Vector3(0.39, 0.265, -0.28) * inv_sc
			var p_sill_e: Vector3 = hip_origin + Vector3(0.52, 0.260, -0.02) * inv_sc
			lap_r = lap_r.lerp(p_sill_h, _window_arm_blend)
			pole_pr = pole_pr.lerp(p_sill_e, _window_arm_blend)
		if _handbrake_blend > 0.001:
			var hb_l: Vector3 = hip_origin + Vector3(-0.34, 0.06, -0.24) * inv_sc
			lap_l = lap_l.lerp(hb_l, _handbrake_blend)
			pole_pl = pole_pl.lerp(hb_l + Vector3(0.08, 0.22, 0.14) * inv_sc, _handbrake_blend)
		_solve_two_bone_arm(_seated_arm_l, _seated_forearm_l, sh_l, lap_l, pole_pl, ARM_L1, ARM_L2)
		_solve_two_bone_arm(_seated_arm_r, _seated_forearm_r, sh_r, lap_r, pole_pr, ARM_L1, ARM_L2)
		return

	# Driver seat: full 1:1 steering rim rotation (matches SteeringWheelPivot _target_steer * 2.4)
	var wheel_rz: float = _target_steer * 2.4
	var rim_r: float = 0.155
	var cos_w: float = cos(wheel_rz)
	var sin_w: float = sin(wheel_rz)
	var w_center: Vector3 = hip_origin + Vector3(0.0, 0.255, -0.40) * inv_sc
	var grip_l: Vector3 = w_center + Vector3(-rim_r * cos_w, -rim_r * sin_w + 0.015, 0.0) * inv_sc
	var grip_r: Vector3 = w_center + Vector3(rim_r * cos_w, rim_r * sin_w + 0.015, 0.0) * inv_sc
	var lock_b: float = absf(sin_w)
	var pole_l: Vector3 = hip_origin + Vector3(-0.34 - lock_b * 0.08, 0.12 + lock_b * 0.06, -0.14) * inv_sc
	var pole_r: Vector3 = hip_origin + Vector3(0.34 + lock_b * 0.08, 0.12 + lock_b * 0.06, -0.14) * inv_sc

	if _window_arm_blend > 0.001:
		var sill_h: Vector3 = hip_origin + Vector3(-0.37, 0.30, -0.31) * inv_sc
		var sill_e: Vector3 = hip_origin + Vector3(-0.52, 0.32, -0.05) * inv_sc
		grip_l = grip_l.lerp(sill_h, _window_arm_blend)
		pole_l = pole_l.lerp(sill_e, _window_arm_blend)

	if _handbrake_blend > 0.001:
		var hb_r: Vector3 = hip_origin + Vector3(0.34, 0.06, -0.24) * inv_sc
		grip_r = grip_r.lerp(hb_r, _handbrake_blend)
		pole_r = pole_r.lerp(hb_r + Vector3(0.08, 0.22, 0.14) * inv_sc, _handbrake_blend)

	_solve_two_bone_arm(_seated_arm_l, _seated_forearm_l, sh_l, grip_l, pole_l, ARM_L1, ARM_L2)
	_solve_two_bone_arm(_seated_arm_r, _seated_forearm_r, sh_r, grip_r, pole_r, ARM_L1, ARM_L2)


func _solve_two_bone_arm(arm: Node3D, forearm: Node3D, sh_p: Vector3, target_p: Vector3, pole_p: Vector3, l1: float, l2: float) -> void:
	if not is_instance_valid(arm):
		return
	var to_t: Vector3 = target_p - sh_p
	var raw_d: float = to_t.length()
	if raw_d < 0.001:
		return
	var fwd_dir: Vector3 = to_t / raw_d
	var d: float = clampf(raw_d, 0.08, (l1 + l2) * 0.992)

	var pole_vec: Vector3 = pole_p - sh_p
	var bend_dir: Vector3 = pole_vec - fwd_dir * pole_vec.dot(fwd_dir)
	if bend_dir.length_squared() < 0.0001:
		bend_dir = Vector3.DOWN - fwd_dir * Vector3.DOWN.dot(fwd_dir)
	if bend_dir.length_squared() < 0.0001:
		bend_dir = Vector3.RIGHT
	bend_dir = bend_dir.normalized()

	var cos_a: float = clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var sin_a: float = sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var upper_dir: Vector3 = (fwd_dir * cos_a + bend_dir * sin_a).normalized()
	var elbow_p: Vector3 = sh_p + upper_dir * l1

	var u_y: Vector3 = -upper_dir
	var u_x: Vector3 = bend_dir.cross(u_y)
	if u_x.length_squared() < 0.0001:
		u_x = Vector3.RIGHT
	u_x = u_x.normalized()
	var u_z: Vector3 = u_x.cross(u_y).normalized()
	arm.position = sh_p
	arm.basis = Basis(u_x, u_y, u_z)

	if is_instance_valid(forearm):
		var clamped_target: Vector3 = sh_p + fwd_dir * d
		var fore_dir: Vector3 = (clamped_target - elbow_p).normalized()
		var f_y_p: Vector3 = -fore_dir
		var f_z_p: Vector3 = u_x.cross(f_y_p)
		if f_z_p.length_squared() < 0.0001:
			f_z_p = Vector3.BACK
		f_z_p = f_z_p.normalized()
		var f_x_p: Vector3 = f_y_p.cross(f_z_p).normalized()
		forearm.position = Vector3(0.0, -l1, 0.0)
		forearm.basis = arm.basis.transposed() * Basis(f_x_p, f_y_p, f_z_p)


func _sync_seated_transform(blend: float) -> void:
	if not is_instance_valid(_attached_vehicle) or _attached_seat_index <= 0:
		return
	var veh_xform: Transform3D = _attached_vehicle.global_transform
	if _attached_vehicle is RigidBody3D:
		veh_xform = (_attached_vehicle as RigidBody3D).get_global_transform_interpolated()
	var seat_local: Vector3 = Vector3(-0.35, 0.315, 0.08) if _attached_seat_index == 1 else Vector3(0.35, 0.315, 0.08)
	if _attached_vehicle.has_method("get_seat_anchor_local"):
		seat_local = _attached_vehicle.call("get_seat_anchor_local", _attached_seat_index) as Vector3
	global_transform = veh_xform * Transform3D(Basis.IDENTITY, seat_local)
	_apply_seated_pose(blend)


func _process(delta: float) -> void:
	if not visible:
		return
	if _attached_seat_index > 0:
		if not is_instance_valid(_attached_vehicle):
			_attached_vehicle = null
			_attached_seat_index = 0
			visible = false
			return
		var want_win_arm: bool = _target_window_arm and not (_attached_seat_index == 1 and _target_handbrake_anim)
		var win_rate: float = 11.0 if (_attached_seat_index == 1 and _target_handbrake_anim) else 4.5
		_window_arm_blend = move_toward(_window_arm_blend, 1.0 if want_win_arm else 0.0, delta * win_rate)
		_handbrake_blend = move_toward(_handbrake_blend, 1.0 if _target_handbrake_anim else 0.0, delta * 6.5)
		_sync_seated_transform(clampf(delta * 14.0, 0.0, 1.0))
		return
	if not _has_snapshot:
		return
	var prev_pos: Vector3 = global_position
	var alpha: float = 1.0 - exp(-delta / INTERP_TAU)
	global_position = global_position.lerp(_target_pos, alpha)
	rotation.y = lerp_angle(rotation.y, _target_yaw, alpha)

	var horiz_speed: float = Vector2(global_position.x - prev_pos.x, global_position.z - prev_pos.z).length() / maxf(delta, 0.001)
	if _visual_root != null:
		if horiz_speed > 0.35:
			var step_rate: float = clampf(horiz_speed * 2.8, 5.5, 11.5)
			_walk_bob_t += delta * step_rate
			_walk_phase += delta * step_rate * 0.5
			_visual_root.position.y = absf(sin(_walk_bob_t)) * 0.045
			var swing: float = sin(_walk_phase) * 0.42
			if is_instance_valid(_walk_leg_l):
				_walk_leg_l.rotation.x = swing
			if is_instance_valid(_walk_shin_l):
				_walk_shin_l.rotation.x = -maxf(0.0, sin(_walk_phase + 0.5)) * 0.38
			if is_instance_valid(_walk_leg_r):
				_walk_leg_r.rotation.x = -swing
			if is_instance_valid(_walk_shin_r):
				_walk_shin_r.rotation.x = -maxf(0.0, sin(-_walk_phase + 0.5)) * 0.38
			if is_instance_valid(_walk_arm_l):
				_walk_arm_l.rotation.x = 0.85 if _flashlight_on else -swing * 0.72
			if is_instance_valid(_walk_forearm_l):
				_walk_forearm_l.rotation.x = 0.55 if _flashlight_on else 0.14
			if is_instance_valid(_walk_arm_r):
				_walk_arm_r.rotation.x = swing * 0.72
			if is_instance_valid(_walk_forearm_r):
				_walk_forearm_r.rotation.x = 0.14
		else:
			_walk_bob_t += delta * 1.9
			_visual_root.position.y = lerpf(_visual_root.position.y, sin(_walk_bob_t) * 0.008, clampf(delta * 6.0, 0.0, 1.0))
			var relax: float = clampf(delta * 8.0, 0.0, 1.0)
			if is_instance_valid(_walk_leg_l):
				_walk_leg_l.rotation.x = lerpf(_walk_leg_l.rotation.x, 0.0, relax)
			if is_instance_valid(_walk_shin_l):
				_walk_shin_l.rotation.x = lerpf(_walk_shin_l.rotation.x, 0.0, relax)
			if is_instance_valid(_walk_leg_r):
				_walk_leg_r.rotation.x = lerpf(_walk_leg_r.rotation.x, 0.0, relax)
			if is_instance_valid(_walk_shin_r):
				_walk_shin_r.rotation.x = lerpf(_walk_shin_r.rotation.x, 0.0, relax)
			if is_instance_valid(_walk_arm_l):
				_walk_arm_l.rotation.x = lerpf(_walk_arm_l.rotation.x, 0.85 if _flashlight_on else 0.0, relax)
			if is_instance_valid(_walk_forearm_l):
				_walk_forearm_l.rotation.x = lerpf(_walk_forearm_l.rotation.x, 0.55 if _flashlight_on else 0.08, relax)
			if is_instance_valid(_walk_arm_r):
				_walk_arm_r.rotation.x = lerpf(_walk_arm_r.rotation.x, 0.0, relax)
			if is_instance_valid(_walk_forearm_r):
				_walk_forearm_r.rotation.x = lerpf(_walk_forearm_r.rotation.x, 0.08, relax)


func _disable_shadows_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in node.get_children():
		_disable_shadows_recursive(child)
