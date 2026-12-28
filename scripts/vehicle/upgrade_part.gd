class_name UpgradePart
extends RigidBody3D

const LAYER_WORLD: int = 1
const LAYER_VEHICLE: int = 4
const LAYER_CARGO: int = 8
const LAYER_INTERACTABLE: int = 16

const DEFAULT_COLLISION_LAYER: int = LAYER_CARGO | LAYER_INTERACTABLE
const DEFAULT_COLLISION_MASK: int = LAYER_WORLD | LAYER_VEHICLE | LAYER_CARGO

const MODEL_TURBO: PackedScene = preload("res://assets/models/part_turbo_manifold.glb")
const MODEL_RADIATOR: PackedScene = preload("res://assets/models/part_alu_radiator.glb")
const MODEL_GEARBOX: PackedScene = preload("res://assets/models/part_gearbox_5spd.glb")
const MODEL_EXHAUST: PackedScene = preload("res://assets/models/part_sport_exhaust.glb")

@export var upgrade_id: String = "headlights"
@export var upgrade_name: String = "Rally Fog Lights"
@export var part_color: Color = Color(0.95, 0.78, 0.28)

var is_held: bool = false

var _mesh_instance: MeshInstance3D
var _model_node: Node3D
var _collision_shape: CollisionShape3D


func _ready() -> void:
	add_to_group("upgrade_parts")
	collision_layer = DEFAULT_COLLISION_LAYER
	collision_mask = DEFAULT_COLLISION_MASK
	mass = 8.0
	linear_damp = 0.25
	angular_damp = 0.45
	_ensure_nodes()
	_apply_visuals()


func _ensure_nodes() -> void:
	if _mesh_instance == null:
		_mesh_instance = MeshInstance3D.new()
		add_child(_mesh_instance)
	if _collision_shape == null:
		_collision_shape = CollisionShape3D.new()
		add_child(_collision_shape)


func configure(p_id: String, p_name: String, p_color: Color) -> void:
	upgrade_id = p_id
	upgrade_name = p_name
	part_color = p_color
	_ensure_nodes()
	_apply_visuals()


func get_required_slot_action() -> String:
	return "install_exhaust" if upgrade_id == "exhaust" else "install_upgrade"


func _apply_visuals() -> void:
	if _model_node != null and is_instance_valid(_model_node):
		_model_node.queue_free()
		_model_node = null

	var scene: PackedScene = null
	var model_scale: float = 1.0
	var col_size: Vector3 = Vector3(0.42, 0.26, 0.34)

	match upgrade_id:
		"engine":
			scene = MODEL_TURBO
			model_scale = 0.78
			col_size = Vector3(0.44, 0.16, 0.48)
		"radiator":
			scene = MODEL_RADIATOR
			model_scale = 0.58
			col_size = Vector3(0.58, 0.22, 0.14)
		"gearbox":
			scene = MODEL_GEARBOX
			model_scale = 0.86
			col_size = Vector3(0.32, 0.26, 0.48)
		"exhaust":
			scene = MODEL_EXHAUST
			model_scale = 0.85
			col_size = Vector3(0.28, 0.18, 0.58)

	if scene != null:
		_model_node = scene.instantiate() as Node3D
		if _model_node != null:
			_model_node.scale = Vector3.ONE * model_scale
			add_child(_model_node)
		_mesh_instance.visible = false
	else:
		_mesh_instance.visible = true
		var box_mesh: BoxMesh = BoxMesh.new()
		box_mesh.size = col_size
		_mesh_instance.mesh = box_mesh

		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = part_color
		mat.roughness = 0.45
		mat.metallic = 0.25
		_mesh_instance.material_override = mat

	var box_shape: BoxShape3D = BoxShape3D.new()
	box_shape.size = col_size
	_collision_shape.shape = box_shape


func get_interaction_prompt() -> String:
	if upgrade_id == "exhaust":
		return "[E] Pick Up: %s (Install under rear bumper)" % upgrade_name
	return "[E] Pick Up: %s (Open hood & install in engine bay)" % upgrade_name


func pickup(hold_parent: Node3D) -> void:
	is_held = true
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0
	reparent(hold_parent, false)
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	reset_physics_interpolation()


func drop(world_parent: Node3D, drop_transform: Transform3D, throw_velocity: Vector3) -> void:
	is_held = false
	reparent(world_parent, true)
	global_transform = drop_transform
	collision_layer = DEFAULT_COLLISION_LAYER
	collision_mask = DEFAULT_COLLISION_MASK
	freeze = false
	sleeping = false
	linear_velocity = throw_velocity
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()
