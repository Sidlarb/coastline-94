class_name RemotePlayerProxy
extends Node3D

## Lightweight avatar representing a remote convoy friend walking on foot.
## Visible ONLY when that peer's on_foot flag is true (while their RemoteCarProxy stays parked).

const NPC_MODEL_PATH: String = "res://assets/models/npc_mechanic.glb"
const INTERP_TAU: float = 0.085
const SNAP_DISTANCE: float = 25.0

var peer_id: int = 0
var display_name: String = "Driver"

var _target_pos: Vector3 = Vector3.ZERO
var _target_yaw: float = 0.0
var _flashlight_on: bool = false
var _has_snapshot: bool = false
var _walk_bob_t: float = 0.0

var _visual_root: Node3D = null
var _flashlight_spot: SpotLight3D = null
var _nametag: Label3D = null


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false
	_build_visual()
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


func _process(delta: float) -> void:
	if not visible or not _has_snapshot:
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
