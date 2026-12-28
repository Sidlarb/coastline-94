class_name CoffeeStand
extends StaticBody3D

@export var coffee_cost: int = 5


func _ready() -> void:
	collision_layer = 16 # Layer 5: Interactable
	collision_mask = 0


func get_interaction_prompt() -> String:
	return "[E] Hot Roadside Coffee ($%d)" % coffee_cost


func interact(_player: Node3D) -> void:
	if not GameState.spend_money(coffee_cost):
		GameState.show_toast("Not enough cash! ($%d needed)" % coffee_cost)
		return
	AudioManager.play_sfx("sip", -5.5, 1.0)
	if GameState.has_thermos:
		GameState.thermos_sips = 5
		GameState.pocket_updated.emit()
		GameState.save_game()
		GameState.show_toast("Hot coffee hits the spot — thermos refilled (5/5)!")
	else:
		GameState.show_toast("Hot coffee hits the spot — enjoy the bay view.")
