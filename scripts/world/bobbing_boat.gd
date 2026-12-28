class_name BobbingBoat
extends Node3D

@export var bob_amp: float = 0.14
@export var bob_speed: float = 1.35
@export var roll_amp: float = 0.045
@export var phase_offset: float = 0.0

var _base_y: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	add_to_group("harbor_boats")
	_base_y = position.y
	_time = phase_offset


func _process(delta: float) -> void:
	_time += delta * bob_speed
	position.y = _base_y + sin(_time) * bob_amp
	rotation.z = sin(_time * 0.85 + 0.6) * roll_amp
	rotation.x = cos(_time * 0.62) * (roll_amp * 0.55)
