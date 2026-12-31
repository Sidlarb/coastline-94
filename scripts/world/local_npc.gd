class_name LocalNpc
extends StaticBody3D

@export var npc_id: String = "mechanic"
@export var npc_name: String = "Artie"
@export var npc_role: String = "Mechanic"
@export var model_path: String = "res://assets/models/npc_mechanic.glb"
@export var dialogue_lines: PackedStringArray = PackedStringArray()

var _line_idx: int = 0
var _visual: Node3D = null
var _base_yaw: float = 0.0
var _bob_t: float = 0.0
var _cached_player: Node3D = null
var _scan_timer: float = 0.0
var _near_player: bool = false


func _ready() -> void:
	add_to_group("local_npcs")
	collision_layer = 1 | 16
	collision_mask = 0
	_base_yaw = rotation.y
	_bob_t = float(npc_id.hash() % 100) * 0.06

	var col: CollisionShape3D = CollisionShape3D.new()
	var cs: BoxShape3D = BoxShape3D.new()
	cs.size = Vector3(0.62, 1.78, 0.56)
	col.shape = cs
	col.position.y = 0.89
	add_child(col)

	if not model_path.is_empty() and ResourceLoader.exists(model_path):
		var scene: PackedScene = load(model_path) as PackedScene
		if scene != null:
			_visual = scene.instantiate() as Node3D
			_visual.name = "NpcVisual"
			# Blender +Y front -> Godot -Z front
			add_child(_visual)


func _process(delta: float) -> void:
	if _visual == null:
		return
	_scan_timer += delta
	if _scan_timer >= 0.25:
		_scan_timer = 0.0
		if not is_instance_valid(_cached_player):
			_cached_player = get_tree().get_first_node_in_group("player") as Node3D
		if is_instance_valid(_cached_player):
			var d_sq: float = _cached_player.global_position.distance_squared_to(global_position)
			_near_player = d_sq <= 625.0
		else:
			_near_player = false
	if not _near_player:
		return

	_bob_t += delta * 1.9
	_visual.position.y = sin(_bob_t) * 0.012

	if is_instance_valid(_cached_player):
		var to_p: Vector3 = _cached_player.global_position - global_position
		to_p.y = 0.0
		var dist_sq: float = to_p.length_squared()
		if dist_sq < 25.0 and dist_sq > 0.25:
			var target_yaw: float = atan2(-to_p.x, -to_p.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 2.4, 0.0, 1.0))
		else:
			rotation.y = lerp_angle(rotation.y, _base_yaw, clampf(delta * 1.2, 0.0, 1.0))


func get_interaction_prompt() -> String:
	return "[E] Talk to %s (%s)" % [npc_name, npc_role]


func interact(_player: Node3D) -> void:
	var line: String = _pick_line()
	AudioManager.play_sfx("radio_click", -10.0, 0.88)
	GameState.show_toast("%s: \"%s\"" % [npc_name, line])


func _pick_line() -> String:
	if GameState.buzz_level > 0.35 and _line_idx % 2 == 0:
		_line_idx += 1
		if npc_id == "mechanic":
			return "Easy on the bottle, kid. Volvo's straighter than you are right now."
		if npc_id == "diner_host":
			return "Sit down on a red stool. Coffee's free before you hit the pines."
		if npc_id == "fisherman":
			return "Steady legs on land first, sailor."
		return "Don't haul timber swaying like that. Take a coffee."

	if GameState.weather_mode == "rain" and _line_idx % 3 == 0:
		_line_idx += 1
		if npc_id == "diner_host":
			return "Rain always rolls over the ridge before midnight. Stay dry inside."
		if npc_id == "fisherman":
			return "Good weather for fish, terrible weather for bald tires."

	if dialogue_lines.is_empty():
		return "Safe roads out there."
	var picked: String = dialogue_lines[_line_idx % dialogue_lines.size()]
	_line_idx += 1
	return picked
