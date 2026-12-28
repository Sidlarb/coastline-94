class_name CharmPickup
extends StaticBody3D


func _ready() -> void:
	if GameState.has_dashboard_charm:
		queue_free()
		return
	collision_layer = 16 # Layer 5: Interactable
	collision_mask = 0


func get_interaction_prompt() -> String:
	return "[E] Take Dashboard Charm (Pine Air Freshener)"


func interact(_player: Node3D) -> void:
	if GameState.unlock_dashboard_charm():
		AudioManager.play_sfx("cash", -5.0, 1.18)
		GameState.show_toast("Pine air freshener hung from your rearview mirror!")
	queue_free()
