class_name CassettePickup
extends StaticBody3D

@export var track_id: int = 3
@export var track_name: String = "Highway '94"


func _ready() -> void:
	if GameState.unlocked_cassettes.has(track_id):
		queue_free()
		return
	add_to_group("cassette_pickups")
	collision_layer = 16 # Layer 5: Interactable
	collision_mask = 0


func get_interaction_prompt() -> String:
	return "[E] Take Cassette: %s" % track_name


func interact(_player: Node3D) -> void:
	if GameState.unlock_cassette(track_id):
		AudioManager.play_sfx("cash", -5.0, 1.15)
		GameState.show_toast("Found cassette: %s! Press [M] in the car to play." % track_name)
	queue_free()
