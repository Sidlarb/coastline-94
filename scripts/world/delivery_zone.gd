class_name DeliveryZone
extends Area3D

@export var zone_id: String = "pinecrest_motel"
@export var zone_label: String = "Pinecrest Diner"


func _ready() -> void:
	collision_layer = 0
	collision_mask = 8 # Layer 4: Cargo
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	var item: CargoItem = body as CargoItem
	if item == null:
		return
	if item.is_held or item.is_secured_in_trunk or item.is_delivered:
		return
	if item.destination_id != zone_id:
		GameState.show_toast("Wrong stop for this cargo.")
		return

	item.is_delivered = true
	var payout: int = item.get_payout()
	GameState.add_money(payout)
	GameState.register_delivery()
	AudioManager.play_sfx("cash", -5.0, 1.0)

	var note: String = ""
	if item.cargo_type == "fragile" or item.cargo_type == "carboy":
		note = " (Integrity %d%%)" % roundi(item.integrity)
	elif item.has_fresh_bonus():
		note = " (Fresh Bonus!)"
	GameState.show_toast("Delivered: %s (+$%d)%s" % [item.cargo_name, payout, note])

	var timer: SceneTreeTimer = get_tree().create_timer(0.35)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(item):
			item.queue_free()
	)
