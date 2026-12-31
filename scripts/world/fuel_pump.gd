class_name FuelPump
extends StaticBody3D

@export var price_per_liter: float = 1.2
@export var pump_rate_lps: float = 5.0
@export var max_car_distance: float = 8.5

var _pending_cost: float = 0.0
var _toast_cooldown: float = 0.0
var _sfx_cooldown: float = 0.0
var _in_use_by: Node3D = null
var _click_played: bool = false


func _ready() -> void:
	collision_layer = 16 # Layer 5: Interactable
	collision_mask = 0
	set_process(false)


func _process(delta: float) -> void:
	if _toast_cooldown > 0.0:
		_toast_cooldown = maxf(0.0, _toast_cooldown - delta)
	if _sfx_cooldown > 0.0:
		_sfx_cooldown = maxf(0.0, _sfx_cooldown - delta)
	if _toast_cooldown <= 0.0 and _sfx_cooldown <= 0.0:
		set_process(false)


func _get_nearby_car() -> CarController:
	var best: CarController = null
	var best_d: float = max_car_distance
	for node: Node in get_tree().get_nodes_in_group("player_vehicle"):
		if node is CarController:
			var c: CarController = node as CarController
			var d: float = c.global_position.distance_to(global_position)
			if d <= best_d:
				best_d = d
				best = c
	return best


func get_interaction_prompt() -> String:
	if _in_use_by != null:
		return "[E] Return Fuel Nozzle"
	return "[E] Grab Fuel Nozzle ($%.1f/L)" % price_per_liter


func interact(player: Node3D) -> void:
	if _in_use_by != null:
		if player != null and player.has_method("release_nozzle"):
			player.call("release_nozzle", true)
		else:
			on_nozzle_returned()
		return
	if player != null and player.has_method("grab_nozzle"):
		var grabbed: bool = bool(player.call("grab_nozzle", "fuel", self, Vector3(0.46, 1.25, 0.0), 8.2))
		if grabbed:
			_in_use_by = player
			_click_played = false
			_pending_cost = 0.0
			AudioManager.play_sfx("radio_click", -8.0, 0.92)
			GameState.show_toast("Fuel nozzle grabbed — aim at fuel cap (right rear) and hold [Left Click].")


func on_nozzle_returned() -> void:
	_in_use_by = null
	_click_played = false
	_pending_cost = 0.0


func apply_handheld_fuel(car: CarController, delta: float) -> bool:
	if car == null:
		return false
	if car.fuel >= car.max_fuel - 0.05:
		if not _click_played:
			_click_played = true
			AudioManager.play_sfx("radio_click", -4.5, 1.38)
			GameState.show_toast("CLICK! Tank is full (%.0f/%.0f L)." % [car.fuel, car.max_fuel])
		return false

	_click_played = false
	var added: float = car.add_fuel(pump_rate_lps * delta)
	if added <= 0.0:
		return false
	_pending_cost += added * price_per_liter
	if _pending_cost >= 1.0:
		var whole: int = int(floor(_pending_cost))
		if GameState.spend_money(whole):
			_pending_cost -= float(whole)
		else:
			# Refund fuel if out of money
			car.fuel = maxf(0.0, car.fuel - added)
			_pending_cost = 0.0
			if _toast_cooldown <= 0.0:
				GameState.show_toast("Not enough cash!")
				_toast_cooldown = 2.0
				set_process(true)
			return false
	if _sfx_cooldown <= 0.0:
		AudioManager.play_sfx("glug", -7.5, randf_range(0.96, 1.08))
		_sfx_cooldown = 0.36
		set_process(true)
	return true


func apply_handheld_jerrycan(delta: float) -> bool:
	var room: float = maxf(0.0, 10.0 - GameState.jerrycan_fuel)
	if room <= 0.05:
		if not _click_played:
			_click_played = true
			AudioManager.play_sfx("radio_click", -4.5, 1.38)
			GameState.show_toast("CLICK! Jerrycan is full (10.0 L).")
		return false

	_click_played = false
	var added: float = minf(room, pump_rate_lps * delta)
	_pending_cost += added * price_per_liter
	if _pending_cost >= 1.0:
		var whole: int = int(floor(_pending_cost))
		if GameState.spend_money(whole):
			_pending_cost -= float(whole)
		else:
			_pending_cost = 0.0
			if _toast_cooldown <= 0.0:
				GameState.show_toast("Not enough cash!")
				_toast_cooldown = 2.0
			return false
	GameState.jerrycan_fuel = minf(10.0, GameState.jerrycan_fuel + added)
	if _sfx_cooldown <= 0.0:
		AudioManager.play_sfx("glug", -7.5, randf_range(1.00, 1.12))
		_sfx_cooldown = 0.34
	return true
