class_name PaintCan
extends StaticBody3D

@export var paint_id: String = "sunset_red"
@export var paint_name: String = "Sunset Red"
@export var price: int = 25


func _ready() -> void:
	collision_layer = 16 # Layer 5: Interactable
	collision_mask = 0


func get_interaction_prompt() -> String:
	if GameState.car_paint_id == paint_id:
		return "[E] %s (Applied)" % paint_name
	if GameState.unlocked_paints.has(paint_id):
		return "[E] Paint Car: %s (Free)" % paint_name
	return "[E] Paint Car: %s ($%d)" % [paint_name, price]


func interact(_player: Node3D) -> void:
	if GameState.car_paint_id == paint_id:
		GameState.show_toast("Car is already painted %s." % paint_name)
		return
	if not GameState.unlocked_paints.has(paint_id):
		if not GameState.spend_money(price):
			GameState.show_toast("Not enough cash! ($%d needed for %s)" % [price, paint_name])
			return
	GameState.set_car_paint(paint_id)
	AudioManager.play_sfx("wrench", -5.0, 1.12)
	GameState.show_toast("Car painted: %s!" % paint_name)
