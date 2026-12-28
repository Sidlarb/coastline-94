class_name GarageStyleItem
extends StaticBody3D

@export var style_kind: String = "wheel_alloy5" # "wheel_alloy5", "wheel_rally_black", "fuzzy_dice", "sticker_pack"
@export var display_name: String = "Alloy 5-Spoke Rims"
@export var price: int = 35


func _ready() -> void:
	collision_layer = 17 # Solid + Interactable
	collision_mask = 0


func get_interaction_prompt() -> String:
	match style_kind:
		"wheel_alloy5":
			if GameState.car_wheel_style == "alloy5":
				return "[E] Switch Back to Stock Steelies"
			if GameState.unlocked_wheel_styles.has("alloy5"):
				return "[E] Equip %s" % display_name
			return "[E] Buy %s ($%d)" % [display_name, price]
		"wheel_rally_black":
			if GameState.car_wheel_style == "rally_black":
				return "[E] Switch Back to Stock Steelies"
			if GameState.unlocked_wheel_styles.has("rally_black"):
				return "[E] Equip %s" % display_name
			return "[E] Buy %s ($%d)" % [display_name, price]
		"fuzzy_dice":
			if GameState.has_fuzzy_dice:
				return "[E] Toggle %s (Installed)" % display_name
			return "[E] Buy %s ($%d)" % [display_name, price]
		"sticker_pack":
			if GameState.has_sticker_pack:
				return "[E] Toggle %s (Installed)" % display_name
			return "[E] Buy %s ($%d)" % [display_name, price]
		_:
			return "[E] %s" % display_name


func interact(_player: Node3D) -> void:
	match style_kind:
		"wheel_alloy5":
			_handle_wheel("alloy5")
		"wheel_rally_black":
			_handle_wheel("rally_black")
		"fuzzy_dice":
			if GameState.has_fuzzy_dice:
				GameState.set_fuzzy_dice(false)
				AudioManager.play_sfx("box_pickup", -8.0, 0.92)
				GameState.show_toast("Removed fuzzy dice from mirror.")
			else:
				if not GameState.spend_money(price):
					GameState.show_toast("Not enough cash! ($%d needed)" % price)
					return
				GameState.set_fuzzy_dice(true)
				AudioManager.play_sfx("cash", -7.0, 1.05)
				GameState.show_toast("Hung vintage cream fuzzy dice!")
		"sticker_pack":
			if GameState.has_sticker_pack:
				GameState.set_sticker_pack(false)
				AudioManager.play_sfx("box_pickup", -8.0, 0.95)
				GameState.show_toast("Peeled tailgate stickers off.")
			else:
				if not GameState.spend_money(price):
					GameState.show_toast("Not enough cash! ($%d needed)" % price)
					return
				GameState.set_sticker_pack(true)
				AudioManager.play_sfx("cash", -7.0, 1.1)
				GameState.show_toast("Applied retro Coastline '94 tailgate stickers!")


func _handle_wheel(target_style: String) -> void:
	if GameState.car_wheel_style == target_style:
		GameState.set_wheel_style("steelie")
		AudioManager.play_sfx("wrench", -5.5, 0.95)
		GameState.show_toast("Swapped back to Stock Volvo Steelies.")
		return
	if GameState.unlocked_wheel_styles.has(target_style):
		GameState.set_wheel_style(target_style)
		AudioManager.play_sfx("wrench", -5.0, 1.04)
		GameState.show_toast("Equipped: %s" % display_name)
		return
	if not GameState.spend_money(price):
		GameState.show_toast("Not enough cash! ($%d needed)" % price)
		return
	GameState.unlock_and_equip_wheel_style(target_style)
	AudioManager.play_sfx("wrench", -4.5, 1.06)
	GameState.show_toast("Installed: %s (-$%d)" % [display_name, price])
