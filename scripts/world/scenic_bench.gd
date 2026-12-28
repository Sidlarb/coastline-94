class_name ScenicBench
extends StaticBody3D

@export var seat_offset: Vector3 = Vector3(0.0, 0.92, 0.0)
@export var view_yaw_offset: float = 0.0


func _ready() -> void:
	collision_layer = 1 | 16 # World + Interactable
	collision_mask = 0


func get_interaction_prompt() -> String:
	return "[E] Sit on Bench & Enjoy the View"


func interact(player: Node3D) -> void:
	if player != null and player.has_method("sit_on_bench"):
		var seat_pos: Vector3 = global_transform * seat_offset
		var look_yaw: float = global_rotation.y + view_yaw_offset
		player.call("sit_on_bench", seat_pos, look_yaw)
