class_name PartsShopItem
extends StaticBody3D

const UPGRADE_PART_SCRIPT: Script = preload("res://scripts/vehicle/upgrade_part.gd")

@export var upgrade_id: String = "headlights"
@export var part_name: String = "Fog Lights"
@export var price: int = 65
@export var part_color: Color = Color(0.95, 0.78, 0.28)


func _ready() -> void:
	add_to_group("parts_shop_items")
	collision_layer = 16 # Interactable
	collision_mask = 0


func _is_already_installed() -> bool:
	return upgrade_id != "repair" and GameState.get_upgrade_level(upgrade_id) >= 2


func get_interaction_prompt() -> String:
	if _is_already_installed():
		return "%s (Installed)" % part_name
	return "[E] Buy: %s ($%d)" % [part_name, price]


func interact(player: Node3D) -> void:
	if _is_already_installed():
		GameState.show_toast("%s is already installed on your car." % part_name)
		return
	if player.has_method("is_holding_item") and bool(player.call("is_holding_item")):
		GameState.show_toast("Drop what you're holding first!")
		return
	if not GameState.spend_money(price):
		GameState.show_toast("Not enough cash! ($%d needed)" % price)
		return

	AudioManager.play_sfx("cash", -5.0)
	var part: UpgradePart = UPGRADE_PART_SCRIPT.new() as UpgradePart
	var world_parent: Node = get_tree().current_scene
	if world_parent == null:
		world_parent = get_parent()
	world_parent.add_child(part)
	part.configure(upgrade_id, part_name, part_color)
	part.global_position = global_position + Vector3(0.0, 0.4, 0.0)
	if player.has_method("grab_upgrade_part"):
		player.call("grab_upgrade_part", part)
	if upgrade_id == "exhaust":
		GameState.show_toast("Bought %s! Walk to the rear bumper and press [E] on the exhaust slot to install." % part_name)
	else:
		GameState.show_toast("Bought %s! Open the hood and press [E] on the engine bay to install." % part_name)
