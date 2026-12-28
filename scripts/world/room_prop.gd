class_name RoomProp
extends StaticBody3D

@export var prop_id: String = ""
var owner_room: Node = null


func _ready() -> void:
	if collision_layer == 0:
		collision_layer = 16 # Layer 5: Interactable
	collision_mask = 0


func get_interaction_prompt() -> String:
	if owner_room != null and owner_room.has_method("get_prop_prompt"):
		return str(owner_room.call("get_prop_prompt", prop_id))
	return "[E] Interact"


func interact(player: Node3D) -> void:
	if owner_room != null and owner_room.has_method("interact_prop"):
		owner_room.call("interact_prop", prop_id, player)
