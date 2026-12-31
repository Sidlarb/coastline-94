class_name RemotePlayerProxy
extends Node3D

## Lightweight avatar representing a remote convoy friend walking on foot OR seated inside any vehicle.
## Never hides when seated — switches seamlessly between walking npc_mechanic.glb and SeatedAvatarRig.

const NPC_MODEL_PATH: String = "res://assets/models/npc_mechanic.glb"
const INTERP_TAU: float = 0.075
const SNAP_DISTANCE: float = 25.0

var peer_id: int = 0
var display_name: String = "Driver"

var _target_pos: Vector3 = Vector3.ZERO
var _target_yaw: float = 0.0
var _target_head_yaw: float = 0.0
var _target_steer: float = 0.0
var _flashlight_on: bool = false
var _has_snapshot: bool = false
var _walk_bob_t: float = 0.0
var _attached_vehicle: Node3D = null
var _attached_seat_index: int = 0

var _visual_root: Node3D = null
var _seated_rig: Node3D = null
var _seated_head_pivot: Node3D = null
var _seated_arms_driver: Node3D = null
var _seated_arms_passenger: Node3D = null
var _flashlight_spot: SpotLight3D = null
var _nametag: Label3D = null


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false
	_build_visual()
	_build_seated_rig()
	_build_flashlight()
	_build_nametag()


func _build_visual() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "AvatarVisual"
	add_child(_visual_root)

	if ResourceLoader.exists(NPC_MODEL_PATH):
		var packed: PackedScene = load(NPC_MODEL_PATH) as PackedScene
		if packed != null:
			var inst: Node3D = packed.instantiate() as Node3D
			if inst != null:
				inst.name = "NpcAvatarModel"
				_disable_shadows_recursive(inst)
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


func _make_part_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_seated_rig() -> void:
	# Matches npc_mechanic.glb aesthetic (navy overalls, slate jacket, charcoal cap brim, skin-silhouette head/arms)
	_seated_rig = Node3D.new()
	_seated_rig.name = "SeatedAvatarRig"
	_seated_rig.visible = false
	add_child(_seated_rig)

	var mat_navy: StandardMaterial3D = StandardMaterial3D.new()
	mat_navy.albedo_color = Color(0.16, 0.24, 0.36)
	mat_navy.roughness = 0.88
	var mat_slate: StandardMaterial3D = StandardMaterial3D.new()
	mat_slate.albedo_color = Color(0.32, 0.38, 0.44)
	mat_slate.roughness = 0.86
	var mat_charcoal: StandardMaterial3D = StandardMaterial3D.new()
	mat_charcoal.albedo_color = Color(0.14, 0.14, 0.16)
	mat_charcoal.roughness = 0.88
	var mat_skin: StandardMaterial3D = StandardMaterial3D.new()
	mat_skin.albedo_color = Color(0.80, 0.64, 0.52)
	mat_skin.roughness = 0.78

	# Pelvis & thighs resting on seat cushion (origin = bottom of pelvis / cushion top)
	_make_part_box(_seated_rig, Vector3(0.36, 0.14, 0.26), Vector3(0.0, 0.07, 0.0), mat_navy)
	_make_part_box(_seated_rig, Vector3(0.38, 0.04, 0.27), Vector3(0.0, 0.12, 0.0), mat_charcoal)
	for sx: float in [-1.0, 1.0]:
		# Thigh forward (-Z) and lower leg tucked cleanly inside footwell
		_make_part_box(_seated_rig, Vector3(0.14, 0.13, 0.32), Vector3(sx * 0.10, 0.08, -0.22), mat_navy, Vector3(8.0, 0.0, 0.0))
		_make_part_box(_seated_rig, Vector3(0.12, 0.26, 0.12), Vector3(sx * 0.10, -0.05, -0.35), mat_navy, Vector3(-18.0, 0.0, 0.0))

	# Slightly reclined torso (~8 deg backward matching seat backrests!)
	var torso_pivot: Node3D = Node3D.new()
	torso_pivot.position = Vector3(0.0, 0.14, 0.02)
	torso_pivot.rotation_degrees = Vector3(8.0, 0.0, 0.0)
	_seated_rig.add_child(torso_pivot)

	_make_part_box(torso_pivot, Vector3(0.38, 0.40, 0.22), Vector3(0.0, 0.20, 0.0), mat_slate)
	_make_part_box(torso_pivot, Vector3(0.24, 0.28, 0.05), Vector3(0.0, 0.18, -0.115), mat_navy)

	# Head pivot (rotates with remote player's cockpit look yaw)
	_seated_head_pivot = Node3D.new()
	_seated_head_pivot.name = "HeadPivot"
	_seated_head_pivot.position = Vector3(0.0, 0.43, -0.01)
	torso_pivot.add_child(_seated_head_pivot)
	_make_part_box(_seated_head_pivot, Vector3(0.19, 0.20, 0.19), Vector3(0.0, 0.10, 0.0), mat_skin)
	var cap_mi: MeshInstance3D = MeshInstance3D.new()
	var cap_cm: CylinderMesh = CylinderMesh.new()
	cap_cm.top_radius = 0.105
	cap_cm.bottom_radius = 0.120
	cap_cm.height = 0.085
	cap_cm.radial_segments = 8
	cap_mi.mesh = cap_cm
	cap_mi.position = Vector3(0.0, 0.20, 0.01)
	cap_mi.rotation_degrees = Vector3(6.0, 0.0, 0.0)
	cap_mi.material_override = mat_navy
	cap_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seated_head_pivot.add_child(cap_mi)
	_make_part_box(_seated_head_pivot, Vector3(0.17, 0.02, 0.13), Vector3(0.0, 0.17, -0.12), mat_charcoal, Vector3(-8.0, 0.0, 0.0))

	# Driver arms reaching forward toward steering wheel
	_seated_arms_driver = Node3D.new()
	_seated_arms_driver.name = "ArmsDriver"
	_seated_arms_driver.position = Vector3(0.0, 0.34, -0.04)
	torso_pivot.add_child(_seated_arms_driver)
	for sx: float in [-1.0, 1.0]:
		_make_part_box(_seated_arms_driver, Vector3(0.10, 0.10, 0.28), Vector3(sx * 0.22, -0.04, -0.12), mat_slate, Vector3(-18.0, sx * 10.0, 0.0))
		_make_part_box(_seated_arms_driver, Vector3(0.08, 0.08, 0.22), Vector3(sx * 0.17, -0.08, -0.28), mat_skin, Vector3(-6.0, sx * 14.0, 0.0))

	# Passenger arms resting comfortably on lap
	_seated_arms_passenger = Node3D.new()
	_seated_arms_passenger.name = "ArmsPassenger"
	_seated_arms_passenger.position = Vector3(0.0, 0.34, -0.02)
	_seated_arms_passenger.visible = false
	torso_pivot.add_child(_seated_arms_passenger)
	for sx: float in [-1.0, 1.0]:
		_make_part_box(_seated_arms_passenger, Vector3(0.10, 0.24, 0.11), Vector3(sx * 0.22, -0.11, -0.02), mat_slate, Vector3(10.0, 0.0, 0.0))
		_make_part_box(_seated_arms_passenger, Vector3(0.08, 0.08, 0.22), Vector3(sx * 0.16, -0.22, -0.14), mat_skin, Vector3(-12.0, -sx * 16.0, 0.0))


func apply_snapshot(on_foot: bool, world_pos: Vector3, yaw: float, flashlight: bool) -> void:
	apply_convoy_state(on_foot, world_pos, yaw, flashlight, null, 0, 0.0, 0.0, false)


func apply_convoy_state(
	on_foot: bool,
	world_pos: Vector3,
	yaw: float,
	flashlight: bool,
	seated_vehicle: Node3D,
	seat_index: int,
	head_yaw: float,
	steer_angle: float,
	hide_nametag: bool
) -> void:
	var is_seated: bool = (not on_foot) and (seat_index == 1 or seat_index == 2) and is_instance_valid(seated_vehicle)
	if is_seated:
		visible = true
		_attached_vehicle = seated_vehicle
		_attached_seat_index = seat_index
		_target_head_yaw = head_yaw
		_target_steer = steer_angle
		if _visual_root != null:
			_visual_root.visible = false
		if _seated_rig != null:
			_seated_rig.visible = true
		if _seated_arms_driver != null:
			_seated_arms_driver.visible = (seat_index == 1)
		if _seated_arms_passenger != null:
			_seated_arms_passenger.visible = (seat_index == 2)
		if _flashlight_spot != null:
			_flashlight_spot.visible = false
		if _nametag != null:
			_nametag.visible = not hide_nametag
			_nametag.position = Vector3(0.0, 1.05, 0.0)
		_sync_seated_transform(1.0)
		return

	_attached_vehicle = null
	_attached_seat_index = 0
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


func _sync_seated_transform(blend: float) -> void:
	if not is_instance_valid(_attached_vehicle) or _attached_seat_index <= 0:
		return
	var veh_xform: Transform3D = _attached_vehicle.global_transform
	if _attached_vehicle is RigidBody3D:
		veh_xform = (_attached_vehicle as RigidBody3D).get_global_transform_interpolated()
	var seat_local: Vector3 = Vector3(-0.36, 0.22, 0.04) if _attached_seat_index == 1 else Vector3(0.36, 0.22, 0.04)
	if _attached_vehicle.has_method("get_seat_anchor_local"):
		seat_local = _attached_vehicle.call("get_seat_anchor_local", _attached_seat_index) as Vector3
	global_transform = veh_xform * Transform3D(Basis.IDENTITY, seat_local)
	if _seated_head_pivot != null:
		_seated_head_pivot.rotation.y = lerp_angle(_seated_head_pivot.rotation.y, clampf(_target_head_yaw, -1.15, 1.15), blend)
	if _seated_arms_driver != null and _seated_arms_driver.visible:
		_seated_arms_driver.rotation.z = lerpf(_seated_arms_driver.rotation.z, _target_steer * 0.45, blend)


func _process(delta: float) -> void:
	if not visible:
		return
	if _attached_seat_index > 0:
		if not is_instance_valid(_attached_vehicle):
			_attached_vehicle = null
			_attached_seat_index = 0
			visible = false
			return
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
			_walk_bob_t += delta * clampf(horiz_speed * 2.8, 5.5, 11.5)
			_visual_root.position.y = absf(sin(_walk_bob_t)) * 0.045
		else:
			_walk_bob_t += delta * 1.9
			_visual_root.position.y = lerpf(_visual_root.position.y, sin(_walk_bob_t) * 0.008, clampf(delta * 6.0, 0.0, 1.0))


func _disable_shadows_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in node.get_children():
		_disable_shadows_recursive(child)
