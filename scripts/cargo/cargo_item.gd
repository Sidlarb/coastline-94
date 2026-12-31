class_name CargoItem
extends RigidBody3D

const LAYER_WORLD: int = 1
const LAYER_VEHICLE: int = 4
const LAYER_CARGO: int = 8
const LAYER_INTERACTABLE: int = 16

const CRATE_STD_SCENE: PackedScene = preload("res://assets/models/cargo_crate_standard.glb")
const CRATE_HEAVY_SCENE: PackedScene = preload("res://assets/models/cargo_crate_heavy.glb")
const CRATE_FRAGILE_SCENE: PackedScene = preload("res://assets/models/cargo_crate_fragile.glb")
const CRATE_CARBOY_SCENE: PackedScene = preload("res://assets/models/cargo_carboy_olive.glb")
const CRATE_FISH_SCENE: PackedScene = preload("res://assets/models/cargo_fish_crate.glb")
const CRATE_TIMBER_SCENE: PackedScene = preload("res://assets/models/cargo_roof_timber.glb")
const CRATE_SURF_SCENE: PackedScene = preload("res://assets/models/cargo_surfboard.glb")

const DEFAULT_COLLISION_LAYER: int = LAYER_CARGO | LAYER_INTERACTABLE
const DEFAULT_COLLISION_MASK: int = LAYER_WORLD | LAYER_VEHICLE | LAYER_CARGO

@export var cargo_name: String = "Standard Cargo"
@export var cargo_type: String = "standard" # "standard", "heavy", "fragile", "carboy", "fish", "timber", "surfboard"
@export var weight_kg: float = 25.0
@export var base_payout: int = 50
@export var destination_id: String = "pinecrest_motel"
@export var box_size: Vector3 = Vector3(0.55, 0.4, 0.45)
@export var box_color: Color = Color(0.76, 0.58, 0.36)
@export var net_cargo_id: String = ""

var net_owner_peer_id: int = 0
var integrity: float = 100.0
var freshness_left: float = 180.0
var is_held: bool = false
var is_secured_in_trunk: bool = false
var is_delivered: bool = false
var origin_board_id: String = ""

var _prev_linear_velocity: Vector3 = Vector3.ZERO
var _impact_cooldown: float = 0.0
var _soft_settle_timer: float = 0.0

@onready var _mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var _collision_shape: CollisionShape3D = $CollisionShape3D
@onready var _tape_mesh: MeshInstance3D = $TapeMesh


func _ready() -> void:
	add_to_group("cargo_items")
	contact_monitor = true
	max_contacts_reported = 2
	collision_layer = DEFAULT_COLLISION_LAYER
	collision_mask = DEFAULT_COLLISION_MASK
	linear_damp = 0.25
	angular_damp = 0.45
	_apply_visuals_and_physics()


func _physics_process(delta: float) -> void:
	if _impact_cooldown > 0.0:
		_impact_cooldown = maxf(0.0, _impact_cooldown - delta)
	if _soft_settle_timer > 0.0:
		_soft_settle_timer = maxf(0.0, _soft_settle_timer - delta)
		if not is_held and not is_secured_in_trunk:
			if linear_velocity.length() > 1.6:
				linear_velocity = linear_velocity.normalized() * 1.6
			if angular_velocity.length() > 2.5:
				angular_velocity = angular_velocity.normalized() * 2.5
		if _soft_settle_timer <= 0.0 and not is_held and not is_secured_in_trunk:
			linear_damp = 0.25
			angular_damp = 0.45

	if cargo_type == "fish" and not is_delivered and freshness_left > 0.0:
		freshness_left = maxf(0.0, freshness_left - delta)

	if is_held or is_secured_in_trunk or is_delivered:
		_prev_linear_velocity = linear_velocity
		return

	if (cargo_type == "fragile" or cargo_type == "carboy") and get_contact_count() > 0:
		var delta_v: float = (linear_velocity - _prev_linear_velocity).length()
		var threshold: float = 3.6 if cargo_type == "carboy" else 4.2
		if delta_v > threshold and _impact_cooldown <= 0.0:
			var mult: float = 8.0 if cargo_type == "carboy" else 6.5
			var damage: float = (delta_v - (threshold - 1.0)) * mult
			apply_jolt(damage)
			_impact_cooldown = 0.45

	_prev_linear_velocity = linear_velocity


func configure(
	p_name: String,
	p_type: String,
	p_weight: float,
	p_payout: int,
	p_dest: String,
	p_size: Vector3,
	p_color: Color
) -> void:
	cargo_name = p_name
	cargo_type = p_type
	weight_kg = p_weight
	base_payout = p_payout
	destination_id = p_dest
	box_size = p_size
	box_color = p_color
	integrity = 100.0
	freshness_left = 180.0
	if is_node_ready():
		_apply_visuals_and_physics()


func _apply_visuals_and_physics() -> void:
	mass = maxf(2.0, weight_kg * 0.45)

	var box_shape: BoxShape3D = BoxShape3D.new()
	box_shape.size = box_size
	_collision_shape.shape = box_shape

	if _mesh_instance != null:
		_mesh_instance.visible = false
	if _tape_mesh != null:
		_tape_mesh.visible = false

	var old_model: Node = get_node_or_null("CrateModel")
	if old_model != null:
		old_model.queue_free()

	var crate_scene: PackedScene = CRATE_STD_SCENE
	var exact_scale: bool = false
	match cargo_type:
		"heavy":
			crate_scene = CRATE_HEAVY_SCENE
		"fragile":
			crate_scene = CRATE_FRAGILE_SCENE
		"carboy":
			crate_scene = CRATE_CARBOY_SCENE
			exact_scale = true
		"fish":
			crate_scene = CRATE_FISH_SCENE
			exact_scale = true
		"timber":
			crate_scene = CRATE_TIMBER_SCENE
			exact_scale = true
		"surfboard":
			crate_scene = CRATE_SURF_SCENE
			exact_scale = true

	var model_inst: Node3D = crate_scene.instantiate() as Node3D
	model_inst.name = "CrateModel"
	model_inst.scale = Vector3.ONE if exact_scale else box_size
	add_child(model_inst)


func requires_roof_rack() -> bool:
	return cargo_type == "timber" or cargo_type == "surfboard"


func has_fresh_bonus() -> bool:
	return cargo_type == "fish" and freshness_left > 0.0


func apply_jolt(damage_amount: float) -> void:
	if (cargo_type != "fragile" and cargo_type != "carboy") or is_delivered:
		return
	var previous: float = integrity
	integrity = maxf(10.0, integrity - damage_amount)
	if previous > integrity and _impact_cooldown <= 0.0:
		if cargo_type == "carboy":
			AudioManager.play_sfx("radio_click", -9.0, 2.2)
		_impact_cooldown = 0.5


func get_payout() -> int:
	var factor: float = clampf(integrity / 100.0, 0.25, 1.0)
	var amount: float = float(base_payout) * factor
	if has_fresh_bonus():
		amount *= 1.30
	return maxi(10, roundi(amount))


func get_interaction_prompt() -> String:
	var type_label: String = ""
	if cargo_type == "fragile" or cargo_type == "carboy":
		type_label = " • Fragile %d%%" % roundi(integrity)
	elif cargo_type == "heavy":
		type_label = " • Heavy"
	elif cargo_type == "fish":
		if freshness_left > 0.0:
			type_label = " • Fresh %ds (+30%%)" % ceili(freshness_left)
		else:
			type_label = " • Ice Melted"
	elif requires_roof_rack():
		type_label = " • Roof Rack"

	var action: String = "Pick Up"
	if is_secured_in_trunk:
		action = "Unload"
	return "[E] %s: %s (%d kg • $%d%s)" % [
		action,
		cargo_name,
		roundi(weight_kg),
		get_payout(),
		type_label
	]


func pickup(hold_parent: Node3D) -> void:
	if is_delivered:
		return
	is_secured_in_trunk = false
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
	if is_delivered:
		return
	is_held = false
	is_secured_in_trunk = false
	reparent(world_parent, true)
	global_transform = drop_transform
	collision_layer = DEFAULT_COLLISION_LAYER
	collision_mask = DEFAULT_COLLISION_MASK
	freeze = false
	sleeping = false
	reset_physics_interpolation()
	linear_velocity = throw_velocity
	angular_velocity = Vector3.ZERO
	_prev_linear_velocity = throw_velocity
	reset_physics_interpolation()


func secure_to_car(cargo_anchor: Node3D) -> void:
	if is_held or is_delivered or is_secured_in_trunk:
		return
	is_secured_in_trunk = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze = true
	collision_layer = DEFAULT_COLLISION_LAYER
	collision_mask = 0
	reparent(cargo_anchor, true)
	reset_physics_interpolation()


func unsecure_from_car(world_parent: Node3D) -> void:
	if not is_secured_in_trunk:
		return
	is_secured_in_trunk = false
	reparent(world_parent, true)
	collision_layer = DEFAULT_COLLISION_LAYER
	collision_mask = DEFAULT_COLLISION_MASK
	freeze = false
	sleeping = false
	reset_physics_interpolation()


func begin_soft_settle(duration: float = 0.55) -> void:
	_soft_settle_timer = duration
	linear_damp = 8.0
	angular_damp = 10.0
	if linear_velocity.length() > 1.6:
		linear_velocity = linear_velocity.normalized() * 1.6
	angular_velocity = Vector3.ZERO


func serialize_cargo_spec() -> Dictionary:
	return {
		"name": cargo_name,
		"type": cargo_type,
		"weight": weight_kg,
		"payout": base_payout,
		"dest": destination_id,
		"size": box_size,
		"color": box_color,
		"integrity": integrity,
		"freshness_left": freshness_left
	}
