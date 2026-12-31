class_name RemotePlayerProxy
extends Node3D

## Animated stylized avatar representing a remote convoy friend walking on foot.
## Visible ONLY when that peer's on_foot flag is true (while their RemoteCarProxy stays parked).

const DRIVER_MODEL_PATHS: Dictionary = {
	"leather": "res://assets/models/driver_leather.glb",
	"denim": "res://assets/models/driver_denim.glb",
	"flannel": "res://assets/models/driver_flannel.glb",
	"windbreaker": "res://assets/models/driver_windbreaker.glb"
}
const NPC_FALLBACK_PATH: String = "res://assets/models/npc_mechanic.glb"
const INTERP_TAU: float = 0.075
const SNAP_DISTANCE: float = 25.0

var peer_id: int = 0
var display_name: String = "Driver"
var driver_style: String = "leather"

var _target_pos: Vector3 = Vector3.ZERO
var _target_yaw: float = 0.0
var _flashlight_on: bool = false
var _has_snapshot: bool = false
var _walk_bob_t: float = 0.0

var _visual_root: Node3D = null
var _limb_torso: Node3D = null
var _limb_head: Node3D = null
var _limb_arm_l: Node3D = null
var _limb_arm_r: Node3D = null
var _limb_leg_l: Node3D = null
var _limb_leg_r: Node3D = null
var _flashlight_spot: SpotLight3D = null
var _nametag: Label3D = null


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false
	_build_visual()
	_build_flashlight()
	_build_nametag()


func set_driver_style(style_id: String) -> void:
	var clean: String = style_id.strip_edges().to_lower()
	if not DRIVER_MODEL_PATHS.has(clean):
		clean = "leather"
	if clean == driver_style and _visual_root != null:
		return
	driver_style = clean
	if is_node_ready():
		_build_visual()


func _build_visual() -> void:
	if _visual_root != null and is_instance_valid(_visual_root):
		_visual_root.queue_free()
		_visual_root = null
	_limb_torso = null
	_limb_head = null
	_limb_arm_l = null
	_limb_arm_r = null
	_limb_leg_l = null
	_limb_leg_r = null

	_visual_root = Node3D.new()
	_visual_root.name = "AvatarVisual"
	add_child(_visual_root)

	var model_path: String = str(DRIVER_MODEL_PATHS.get(driver_style, DRIVER_MODEL_PATHS["leather"]))
	if not ResourceLoader.exists(model_path):
		model_path = NPC_FALLBACK_PATH
	if ResourceLoader.exists(model_path):
		var packed: PackedScene = load(model_path) as PackedScene
		if packed != null:
			var inst: Node3D = packed.instantiate() as Node3D
			if inst != null:
				inst.name = "DriverAvatarModel"
				_prepare_driver_meshes_recursive(inst)
				_visual_root.add_child(inst)
				_cache_limbs_recursive(inst)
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


func _cache_limbs_recursive(node: Node) -> void:
	if node is Node3D:
		var nm: String = node.name
		if nm.begins_with("Torso"):
			_limb_torso = node as Node3D
		elif nm.begins_with("Head"):
			_limb_head = node as Node3D
		elif nm.begins_with("ArmL"):
			_limb_arm_l = node as Node3D
		elif nm.begins_with("ArmR"):
			_limb_arm_r = node as Node3D
		elif nm.begins_with("LegL"):
			_limb_leg_l = node as Node3D
		elif nm.begins_with("LegR"):
			_limb_leg_r = node as Node3D
	for child: Node in node.get_children():
		_cache_limbs_recursive(child)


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


func update_distance_label(local_ref_pos: Vector3) -> void:
	if _nametag == null or not visible:
		return
	var dist_m: int = int(round(global_position.distance_to(local_ref_pos)))
	_nametag.text = "%s • %d m" % [display_name, dist_m]


func set_debug_walk_pose(phase: float, flashlight: bool = false) -> void:
	_flashlight_on = flashlight
	if _flashlight_spot != null:
		_flashlight_spot.visible = flashlight
	_apply_limb_pose(phase, 1.0)


func _apply_limb_pose(phase: float, stride_blend: float) -> void:
	var swing_leg: float = sin(phase) * 0.52 * stride_blend
	var swing_arm: float = sin(phase) * 0.42 * stride_blend
	if _limb_leg_l != null:
		_limb_leg_l.rotation.x = swing_leg
	if _limb_leg_r != null:
		_limb_leg_r.rotation.x = -swing_leg
	if _limb_arm_r != null:
		_limb_arm_r.rotation.x = swing_arm
	if _limb_arm_l != null:
		_limb_arm_l.rotation.x = 0.85 if _flashlight_on else -swing_arm
	if _limb_torso != null:
		_limb_torso.rotation.y = sin(phase) * 0.06 * stride_blend
	if _limb_head != null:
		_limb_head.rotation.y = -sin(phase) * 0.04 * stride_blend


func _process(delta: float) -> void:
	if not visible or not _has_snapshot:
		return
	var prev_pos: Vector3 = global_position
	var alpha: float = 1.0 - exp(-delta / INTERP_TAU)
	global_position = global_position.lerp(_target_pos, alpha)
	rotation.y = lerp_angle(rotation.y, _target_yaw, alpha)

	var horiz_speed: float = Vector2(global_position.x - prev_pos.x, global_position.z - prev_pos.z).length() / maxf(delta, 0.001)
	if _visual_root != null:
		if horiz_speed > 0.30:
			_walk_bob_t += delta * clampf(horiz_speed * 2.9, 5.5, 11.5)
			_visual_root.position.y = absf(sin(_walk_bob_t)) * 0.04
			_apply_limb_pose(_walk_bob_t, clampf(horiz_speed / 2.2, 0.35, 1.0))
		else:
			_walk_bob_t += delta * 1.9
			_visual_root.position.y = lerpf(_visual_root.position.y, sin(_walk_bob_t) * 0.008, clampf(delta * 6.0, 0.0, 1.0))
			var relax: float = clampf(delta * 9.0, 0.0, 1.0)
			if _limb_leg_l != null:
				_limb_leg_l.rotation.x = lerpf(_limb_leg_l.rotation.x, 0.0, relax)
			if _limb_leg_r != null:
				_limb_leg_r.rotation.x = lerpf(_limb_leg_r.rotation.x, 0.0, relax)
			if _limb_arm_r != null:
				_limb_arm_r.rotation.x = lerpf(_limb_arm_r.rotation.x, 0.0, relax)
			if _limb_arm_l != null:
				_limb_arm_l.rotation.x = lerpf(_limb_arm_l.rotation.x, 0.85 if _flashlight_on else 0.0, relax)
			if _limb_torso != null:
				_limb_torso.rotation.y = lerpf(_limb_torso.rotation.y, 0.0, relax)
			if _limb_head != null:
				_limb_head.rotation.y = lerpf(_limb_head.rotation.y, 0.0, relax)


func _prepare_driver_meshes_recursive(node: Node) -> void:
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
		_prepare_driver_meshes_recursive(child)
