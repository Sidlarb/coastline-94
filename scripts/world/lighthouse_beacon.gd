class_name LighthouseBeacon
extends Node3D

@export var spin_speed: float = 0.65

var _spot_lights: Array[SpotLight3D] = []
var _glow_meshes: Array[MeshInstance3D] = []
var _last_boost: float = -1.0


func _ready() -> void:
	for node: Node in find_children("*", "SpotLight3D", true, false):
		var spot: SpotLight3D = node as SpotLight3D
		if spot != null:
			_spot_lights.append(spot)
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi != null and mi.material_override is StandardMaterial3D:
			var mat: StandardMaterial3D = mi.material_override as StandardMaterial3D
			if mat.emission_enabled:
				_glow_meshes.append(mi)


func _process(delta: float) -> void:
	rotation.y = fposmod(rotation.y + delta * spin_speed, TAU)
	var h: float = fposmod(GameState.time_of_day, 24.0)
	var is_dusk_or_night: bool = h < 7.2 or h > 17.4
	var is_low_vis: bool = GameState.weather_mode == "mist" or GameState.weather_mode == "rain"
	var boost: float = 1.0 if (is_dusk_or_night or is_low_vis) else 0.42
	if absf(boost - _last_boost) > 0.001:
		_last_boost = boost
		for spot: SpotLight3D in _spot_lights:
			spot.light_energy = 11.5 * boost
		for mi: MeshInstance3D in _glow_meshes:
			var mat: StandardMaterial3D = mi.material_override as StandardMaterial3D
			if mat != null:
				mat.emission_energy_multiplier = 4.2 * boost + 1.2
