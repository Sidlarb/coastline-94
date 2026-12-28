class_name StageGate
extends StaticBody3D

@export var target_stage: int = 2
@export var gate_label: String = "Timber Pass"


func _ready() -> void:
	collision_layer = 16 # Layer 5: Interactable
	collision_mask = 0


func get_interaction_prompt() -> String:
	return "[E] Continue → %s" % gate_label


func interact(_player: Node3D) -> void:
	var car: CarController = get_tree().get_first_node_in_group("player_vehicle") as CarController
	if car != null:
		GameState.car_fuel = car.fuel
		GameState.car_condition = car.engine_condition
	GameState.current_stage = target_stage
	GameState.save_game()
	GameState.set_driving_state(false)
	GameState.show_toast("Heading to %s..." % gate_label)
	AudioManager.play_sfx("door", -6.0, 1.0)
	get_tree().change_scene_to_file("res://scenes/test_road.tscn")
