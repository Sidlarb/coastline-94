class_name MotelDoor
extends StaticBody3D

@export var rest_cost: int = 15


func _ready() -> void:
	collision_layer = 16 # Layer 5: Interactable
	collision_mask = 0


func get_interaction_prompt() -> String:
	return "[E] Motel Office (Quick Check-In $%d • Or Walk Into Room 4)" % rest_cost


func interact(_player: Node3D) -> void:
	var cm_door: Node = get_tree().root.get_node_or_null("ConvoyNetManager")
	if cm_door != null and cm_door.has_method("try_request_coop_sleep") and bool(cm_door.call("try_request_coop_sleep", "motel", rest_cost)):
		return
	if not GameState.spend_money(rest_cost):
		GameState.show_toast("Not enough cash! ($%d needed)" % rest_cost)
		return
	GameState.reset_fatigue()
	GameState.buzz_level = 0.0
	GameState.buzz_changed.emit(0.0)
	GameState.request_nap_fade(1.0)
	AudioManager.play_sfx("door", -6.0, 0.92)
	var atm: AtmosphereController = get_tree().get_first_node_in_group("atmosphere_controller") as AtmosphereController
	if atm != null:
		atm.rest_until_morning()
	GameState.save_game()
	GameState.show_toast("Well rested! A new morning begins (07:30 • %s)." % GameState.get_weather_label())
