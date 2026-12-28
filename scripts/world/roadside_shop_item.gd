class_name RoadsideShopItem
extends StaticBody3D

const MODEL_CIGARETTES: PackedScene = preload("res://assets/models/cigarette_pack.glb")
const MODEL_DRINK: PackedScene = preload("res://assets/models/drink_bottle.glb")
const MODEL_THERMOS: PackedScene = preload("res://assets/models/thermos_cup.glb")

@export var item_kind: String = "cigarettes" # "cigarettes", "drink", "coffee_refill", "duct_tape"
@export var price: int = 8
@export var item_label: String = "Cigarette Pack"


func _ready() -> void:
	add_to_group("roadside_shop_items")
	collision_layer = 16
	collision_mask = 0

	var col: CollisionShape3D = CollisionShape3D.new()
	var cs: BoxShape3D = BoxShape3D.new()
	cs.size = Vector3(0.36, 0.34, 0.36)
	col.shape = cs
	col.position.y = 0.14
	add_child(col)

	_build_visual()


func _build_visual() -> void:
	var vis: Node3D = null
	match item_kind:
		"cigarettes":
			vis = MODEL_CIGARETTES.instantiate() as Node3D
		"drink":
			vis = MODEL_DRINK.instantiate() as Node3D
		"coffee_refill":
			vis = MODEL_THERMOS.instantiate() as Node3D
		"duct_tape":
			var tape_mi: MeshInstance3D = MeshInstance3D.new()
			var cyl: CylinderMesh = CylinderMesh.new()
			cyl.top_radius = 0.085
			cyl.bottom_radius = 0.085
			cyl.height = 0.065
			cyl.radial_segments = 12
			tape_mi.mesh = cyl
			tape_mi.position.y = 0.035
			var mat: StandardMaterial3D = StandardMaterial3D.new()
			mat.albedo_color = Color(0.72, 0.74, 0.76)
			mat.metallic = 0.25
			mat.roughness = 0.45
			tape_mi.material_override = mat
			add_child(tape_mi)
			return
		"snack":
			var bag_mi: MeshInstance3D = MeshInstance3D.new()
			var bm: BoxMesh = BoxMesh.new()
			bm.size = Vector3(0.16, 0.22, 0.07)
			bag_mi.mesh = bm
			bag_mi.position.y = 0.11
			var bmat: StandardMaterial3D = StandardMaterial3D.new()
			bmat.albedo_color = Color(0.86, 0.34, 0.18)
			bmat.roughness = 0.52
			bag_mi.material_override = bmat
			add_child(bag_mi)
			var stripe: MeshInstance3D = MeshInstance3D.new()
			var stm: BoxMesh = BoxMesh.new()
			stm.size = Vector3(0.166, 0.06, 0.074)
			stripe.mesh = stm
			stripe.position.y = 0.13
			var smat: StandardMaterial3D = StandardMaterial3D.new()
			smat.albedo_color = Color(0.96, 0.80, 0.30)
			smat.roughness = 0.58
			stripe.material_override = smat
			add_child(stripe)
			return
	if vis != null:
		add_child(vis)


func get_interaction_prompt() -> String:
	return "[E] Buy %s ($%d)" % [item_label, price]


func interact(_player: Node3D) -> void:
	if GameState.money < price:
		GameState.show_toast("Not enough cash ($%d needed)." % price)
		return

	match item_kind:
		"cigarettes":
			GameState.spend_money(price)
			GameState.cigarette_count += 12
			GameState.pocket_updated.emit()
			GameState.show_toast("Bought Cigarette Pack (+12). Press [G] anytime.")
		"drink":
			GameState.spend_money(price)
			GameState.drink_count += 6
			GameState.pocket_updated.emit()
			GameState.show_toast("Bought Cold Bottle Pack (+6). Press [K] anytime.")
		"coffee_refill":
			GameState.spend_money(price)
			GameState.has_thermos = true
			GameState.thermos_sips = 5
			GameState.buzz_level = maxf(0.0, GameState.buzz_level - 0.35)
			GameState.reduce_fatigue(0.22)
			GameState.pocket_updated.emit()
			GameState.show_toast("Thermos refilled hot (5/5). Fatigue eased! Press [J] to sip.")
		"snack":
			GameState.spend_money(price)
			GameState.reduce_fatigue(0.15)
			GameState.reduce_buzz(0.12)
			AudioManager.play_sfx("sip", -7.0, 1.18)
			GameState.show_toast("Crunchy salty road pretzels! Keeps you awake a bit longer.")
		"duct_tape":
			var car: CarController = get_tree().get_first_node_in_group("player_vehicle") as CarController
			if is_instance_valid(car) and car.engine_condition >= 98.5:
				GameState.show_toast("Engine is already in great shape.")
				return
			GameState.spend_money(price)
			if is_instance_valid(car):
				car.engine_condition = minf(100.0, car.engine_condition + 22.0)
				GameState.car_condition = car.engine_condition
			GameState.show_toast("Quick duct-tape patch applied (+22% engine condition).")

	AudioManager.play_sfx("cash", -5.5, 1.04)
	GameState.save_game()
