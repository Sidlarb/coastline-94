class_name DinerStool
extends StaticBody3D

@export var seat_offset: Vector3 = Vector3(0.0, -0.10, 0.0)
@export var view_yaw_offset: float = 0.0


func _ready() -> void:
	add_to_group("diner_stools")
	collision_layer = 16
	collision_mask = 0

	var col: CollisionShape3D = CollisionShape3D.new()
	var cs: CylinderShape3D = CylinderShape3D.new()
	cs.radius = 0.32
	cs.height = 0.90
	col.shape = cs
	col.position.y = 0.45
	add_child(col)


func get_interaction_prompt() -> String:
	return "[E] Sit at Pinecrest Diner Counter (Coffee & Sober Up)"


func interact(player: Node3D) -> void:
	if player != null and player.has_method("sit_on_bench"):
		var seat_pos: Vector3 = global_transform * seat_offset
		var look_yaw: float = global_rotation.y + view_yaw_offset
		player.call("sit_on_bench", seat_pos, look_yaw)
		GameState.buzz_level = maxf(0.0, GameState.buzz_level - 0.55)
		GameState.reduce_fatigue(0.25)
		if GameState.has_thermos:
			GameState.thermos_sips = mini(5, GameState.thermos_sips + 2)
		GameState.pocket_updated.emit()
		AudioManager.play_sfx("glug", -7.5, 1.05)
		GameState.show_toast("You take a stool at Pinecrest Diner. Hot coffee clears your head. ([Space] to stand)")
