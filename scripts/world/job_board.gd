class_name JobBoard
extends StaticBody3D

const CARGO_SCENE: PackedScene = preload("res://scenes/cargo/cargo_box.tscn")

@export var board_id: String = "korfez_board"
@export var destination_id: String = "pinecrest_motel"
@export var destination_label: String = "Pinecrest Diner"
@export var pallet_offset: Vector3 = Vector3(0.0, 0.55, 1.9)

var _spawned_items: Array[CargoItem] = []


func _ready() -> void:
	collision_layer = 16 # Layer 5: Interactable
	collision_mask = 0


func get_interaction_prompt() -> String:
	_prune_items()
	if _spawned_items.size() > 0:
		return "[E] %s Load Ready (%d waiting)" % [destination_label, _spawned_items.size()]
	return "[E] Job Board: Take Cargo for %s (3 items)" % destination_label


func interact(_player: Node3D) -> void:
	_prune_items()
	if _spawned_items.size() > 0:
		GameState.show_toast("Load or deliver the crates on the pallet first (%d left)." % _spawned_items.size())
		return

	var jobs: Array[Dictionary] = _get_job_definitions()
	var world_parent: Node = get_tree().current_scene
	if world_parent == null:
		world_parent = get_parent()

	var base_pos: Vector3 = global_transform * pallet_offset
	for i: int in range(jobs.size()):
		var spec: Dictionary = jobs[i]
		var item: CargoItem = CARGO_SCENE.instantiate() as CargoItem
		world_parent.add_child(item)
		item.configure(
			str(spec["name"]),
			str(spec["type"]),
			float(spec["weight"]),
			int(spec["payout"]),
			destination_id,
			spec["size"] as Vector3,
			spec["color"] as Color
		)
		item.origin_board_id = board_id
		var x_offset: float = (float(i) - 1.0) * 0.78
		item.global_position = base_pos + global_basis.x * x_offset + Vector3(0.0, 0.30, 0.0)
		_spawned_items.append(item)

	GameState.show_toast("3 items dropped on pallet → Destination: %s" % destination_label)


func _prune_items() -> void:
	var active: Array[CargoItem] = []
	for item: CargoItem in _spawned_items:
		if is_instance_valid(item) and not item.is_delivered:
			active.append(item)
	_spawned_items = active


func _get_job_definitions() -> Array[Dictionary]:
	if destination_id == "sahil_feneri":
		return [
			{
				"name": "Bundled Pine Timber",
				"type": "timber",
				"weight": 55.0,
				"payout": 135,
				"size": Vector3(0.35, 0.24, 1.76),
				"color": Color(0.74, 0.56, 0.34)
			},
			{
				"name": "Lighthouse Optic Lens",
				"type": "fragile",
				"weight": 18.0,
				"payout": 150,
				"size": Vector3(0.46, 0.44, 0.44),
				"color": Color(0.92, 0.88, 0.68)
			},
			{
				"name": "Generator Diesel Drum",
				"type": "heavy",
				"weight": 80.0,
				"payout": 125,
				"size": Vector3(0.60, 0.46, 0.48),
				"color": Color(0.62, 0.24, 0.20)
			}
		]
	if destination_id == "eski_liman":
		return [
			{
				"name": "Coastal Charts & Glassware",
				"type": "fragile",
				"weight": 16.0,
				"payout": 135,
				"size": Vector3(0.46, 0.36, 0.42),
				"color": Color(0.84, 0.86, 0.80)
			},
			{
				"name": "Old Beacon Batteries",
				"type": "heavy",
				"weight": 78.0,
				"payout": 115,
				"size": Vector3(0.60, 0.42, 0.46),
				"color": Color(0.28, 0.32, 0.36)
			},
			{
				"name": "Retro Coastal Surfboard",
				"type": "surfboard",
				"weight": 14.0,
				"payout": 110,
				"size": Vector3(0.50, 0.14, 1.88),
				"color": Color(0.86, 0.82, 0.72)
			}
		]
	if destination_id == "kereste_deposu":
		return [
			{
				"name": "Mountain Generator",
				"type": "heavy",
				"weight": 85.0,
				"payout": 115,
				"size": Vector3(0.64, 0.44, 0.48),
				"color": Color(0.68, 0.32, 0.20)
			},
			{
				"name": "Vintage Lantern Box",
				"type": "fragile",
				"weight": 20.0,
				"payout": 135,
				"size": Vector3(0.46, 0.42, 0.42),
				"color": Color(0.84, 0.86, 0.72)
			},
			{
				"name": "Mill Supply Crate",
				"type": "standard",
				"weight": 35.0,
				"payout": 85,
				"size": Vector3(0.56, 0.36, 0.44),
				"color": Color(0.52, 0.38, 0.24)
			}
		]
	if destination_id == "pinecrest_outpost":
		return [
			{
				"name": "Pine Resin Barrels",
				"type": "heavy",
				"weight": 75.0,
				"payout": 95,
				"size": Vector3(0.58, 0.44, 0.46),
				"color": Color(0.42, 0.30, 0.18)
			},
			{
				"name": "Antique Clock Parts",
				"type": "fragile",
				"weight": 16.0,
				"payout": 120,
				"size": Vector3(0.46, 0.34, 0.40),
				"color": Color(0.76, 0.80, 0.72)
			},
			{
				"name": "Mountain Mail Sack",
				"type": "standard",
				"weight": 28.0,
				"payout": 70,
				"size": Vector3(0.50, 0.34, 0.40),
				"color": Color(0.68, 0.56, 0.38)
			}
		]
	if destination_id == "korfez_station":
		return [
			{
				"name": "Iced Fresh Fish Crate",
				"type": "fish",
				"weight": 38.0,
				"payout": 120,
				"size": Vector3(0.58, 0.32, 0.42),
				"color": Color(0.18, 0.40, 0.68)
			},
			{
				"name": "Wicker Olive Oil Carboy",
				"type": "carboy",
				"weight": 22.0,
				"payout": 125,
				"size": Vector3(0.44, 0.56, 0.44),
				"color": Color(0.70, 0.54, 0.30)
			},
			{
				"name": "Harbor Mail Chest",
				"type": "standard",
				"weight": 26.0,
				"payout": 80,
				"size": Vector3(0.50, 0.34, 0.40),
				"color": Color(0.68, 0.52, 0.34)
			}
		]

	# Default: Cove Gas & Garage -> Pinecrest Motel & Diner
	return [
		{
			"name": "Olive Oil Crate",
			"type": "heavy",
			"weight": 65.0,
			"payout": 65,
			"size": Vector3(0.60, 0.42, 0.46),
			"color": Color(0.48, 0.36, 0.22)
		},
		{
			"name": "Wicker Olive Oil Carboy",
			"type": "carboy",
			"weight": 22.0,
			"payout": 115,
			"size": Vector3(0.44, 0.56, 0.44),
			"color": Color(0.70, 0.54, 0.30)
		},
		{
			"name": "Retro Coastal Surfboard",
			"type": "surfboard",
			"weight": 14.0,
			"payout": 105,
			"size": Vector3(0.50, 0.14, 1.88),
			"color": Color(0.86, 0.82, 0.72)
		}
	]
