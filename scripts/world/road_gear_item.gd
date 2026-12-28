class_name RoadGearItem
extends RigidBody3D

const LAYER_WORLD: int = 1
const LAYER_VEHICLE: int = 4
const LAYER_CARGO: int = 8
const LAYER_INTERACTABLE: int = 16

const DEFAULT_COLLISION_LAYER: int = LAYER_CARGO | LAYER_INTERACTABLE
const DEFAULT_COLLISION_MASK: int = LAYER_WORLD | LAYER_VEHICLE | LAYER_CARGO

const MODEL_JERRYCAN: PackedScene = preload("res://assets/models/jerrycan.glb")
const MODEL_TOOLBOX: PackedScene = preload("res://assets/models/toolbox.glb")
const MODEL_THERMOS: PackedScene = preload("res://assets/models/thermos_cup.glb")
const MODEL_FLASHLIGHT: PackedScene = preload("res://assets/models/flashlight_90s.glb")
const MODEL_CIGARETTES: PackedScene = preload("res://assets/models/cigarette_pack.glb")
const MODEL_DRINK: PackedScene = preload("res://assets/models/drink_bottle.glb")

@export var gear_kind: String = "jerrycan" # "jerrycan", "toolbox", "thermos", "flashlight", "cigarettes", "drink"

var is_held: bool = false
var is_secured_in_trunk: bool = false
var weight_kg: float = 4.0

var _col_shape: CollisionShape3D = null
var _model_root: Node3D = null


func _ready() -> void:
	add_to_group("road_gear_items")
	collision_layer = DEFAULT_COLLISION_LAYER
	collision_mask = DEFAULT_COLLISION_MASK
	linear_damp = 0.25
	angular_damp = 0.45
	_build_gear_visuals()


func configure_kind(kind: String) -> void:
	gear_kind = kind
	if is_node_ready():
		_build_gear_visuals()


func _build_gear_visuals() -> void:
	if _model_root != null:
		_model_root.queue_free()
		_model_root = null
	if _col_shape != null:
		_col_shape.queue_free()
		_col_shape = null

	var scene: PackedScene = MODEL_JERRYCAN
	var box_size: Vector3 = Vector3(0.20, 0.44, 0.34)
	var center_y: float = 0.22
	weight_kg = 6.0

	match gear_kind:
		"toolbox":
			scene = MODEL_TOOLBOX
			box_size = Vector3(0.44, 0.24, 0.24)
			center_y = 0.12
			weight_kg = 5.5
		"thermos":
			scene = MODEL_THERMOS
			box_size = Vector3(0.26, 0.29, 0.16)
			center_y = 0.145
			weight_kg = 2.0
		"flashlight":
			scene = MODEL_FLASHLIGHT
			box_size = Vector3(0.14, 0.14, 0.24)
			center_y = 0.0
			weight_kg = 1.5
		"cigarettes":
			scene = MODEL_CIGARETTES
			box_size = Vector3(0.12, 0.14, 0.08)
			center_y = 0.07
			weight_kg = 0.5
		"drink":
			scene = MODEL_DRINK
			box_size = Vector3(0.12, 0.26, 0.12)
			center_y = 0.13
			weight_kg = 1.2
		_:
			scene = MODEL_JERRYCAN
			box_size = Vector3(0.20, 0.44, 0.34)
			center_y = 0.22
			weight_kg = 6.0

	mass = maxf(1.2, weight_kg * 0.45)

	_model_root = scene.instantiate() as Node3D
	_model_root.name = "GearModel"
	add_child(_model_root)

	_col_shape = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = box_size
	_col_shape.shape = bs
	_col_shape.position.y = center_y
	add_child(_col_shape)


func get_highlight_meshes() -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for n: Node in find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi != null:
			result.append(mi)
	return result


func is_pocket_item() -> bool:
	return (
		gear_kind == "flashlight"
		or gear_kind == "thermos"
		or gear_kind == "cigarettes"
		or gear_kind == "drink"
	)


func get_interaction_prompt() -> String:
	match gear_kind:
		"jerrycan":
			return "[E] Carry Spare Jerrycan (%.1f/10 L • Store in trunk)" % GameState.jerrycan_fuel
		"toolbox":
			return "[E] Carry Toolbox (Store in trunk • Under-hood repair)"
		"thermos":
			return "[E] Pocket Coffee Thermos ([J])"
		"flashlight":
			return "[E] Pocket Yellow Flashlight ([F])"
		"cigarettes":
			return "[E] Pocket Cigarette Pack (+12 • [G])"
		"drink":
			return "[E] Pocket Cold Bottles (+6 • [K])"
		_:
			return "[E] Pick Up Item"


func pickup(hold_point: Node3D) -> void:
	is_held = true
	is_secured_in_trunk = false
	freeze = true
	collision_layer = 0
	collision_mask = 0
	reparent(hold_point, false)
	position = Vector3.ZERO
	rotation = Vector3.ZERO


func drop(world_parent: Node3D, drop_xform: Transform3D, drop_vel: Vector3) -> void:
	is_held = false
	is_secured_in_trunk = false
	reparent(world_parent, true)
	global_transform = drop_xform
	collision_layer = DEFAULT_COLLISION_LAYER
	collision_mask = DEFAULT_COLLISION_MASK
	freeze = false
	linear_velocity = drop_vel
	angular_velocity = Vector3.ZERO


func secure_to_trunk(anchor: Node3D) -> void:
	if is_held or is_secured_in_trunk:
		return
	is_secured_in_trunk = true
	freeze = true
	collision_layer = LAYER_CARGO | LAYER_INTERACTABLE
	collision_mask = LAYER_CARGO
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reparent(anchor, true)


func release_from_trunk(world_parent: Node3D) -> void:
	if not is_secured_in_trunk:
		return
	is_secured_in_trunk = false
	reparent(world_parent, true)
	collision_layer = DEFAULT_COLLISION_LAYER
	collision_mask = DEFAULT_COLLISION_MASK
	freeze = false
