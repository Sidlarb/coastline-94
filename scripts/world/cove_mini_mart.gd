class_name CoveMiniMart
extends Node3D

const ROOM_PROP_SCRIPT: Script = preload("res://scripts/world/room_prop.gd")
const ROADSIDE_SHOP_ITEM_SCRIPT: Script = preload("res://scripts/world/roadside_shop_item.gd")

var is_door_open: bool = false
var _door_pivot: Node3D = null


func _ready() -> void:
	_build_mart_geometry()
	set_process(false)


func _process(delta: float) -> void:
	if _door_pivot != null:
		# Hinge at (-2.60, 0.0, 1.85), leaf along -Z: -1.52 rad swings cleanly inward
		var target_y: float = -1.52 if is_door_open else 0.0
		_door_pivot.rotation.y = lerpf(_door_pivot.rotation.y, target_y, clampf(delta * 6.5, 0.0, 1.0))
		if absf(_door_pivot.rotation.y - target_y) < 0.002:
			_door_pivot.rotation.y = target_y
			set_process(false)
	else:
		set_process(false)


func get_prop_prompt(prop_id: String) -> String:
	if prop_id == "door":
		return "[E] Close Mini-Mart Door" if is_door_open else "[E] Open Mini-Mart Door"
	return "[E] Interact"


func interact_prop(prop_id: String, _player: Node3D) -> void:
	if prop_id == "door":
		is_door_open = not is_door_open
		set_process(true)
		AudioManager.play_sfx("door", -7.5, 1.08 if is_door_open else 0.90)


func _make_mat(col: Color, rough: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _add_solid_box(parent: Node3D, pos: Vector3, size: Vector3, mat: StandardMaterial3D, with_col: bool = true) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if with_col:
		var sb: StaticBody3D = StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs: CollisionShape3D = CollisionShape3D.new()
		var bs: BoxShape3D = BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.position = pos
		sb.add_child(cs)
		parent.add_child(sb)
	return mi


func _build_mart_geometry() -> void:
	var plaster_mat: StandardMaterial3D = _make_mat(Color(0.88, 0.82, 0.72), 0.88)
	var floor_mat: StandardMaterial3D = _make_mat(Color(0.72, 0.68, 0.60), 0.78)
	var roof_mat: StandardMaterial3D = _make_mat(Color(0.68, 0.30, 0.22), 0.86)
	var wood_mat: StandardMaterial3D = _make_mat(Color(0.46, 0.30, 0.18), 0.84)
	var frame_mat: StandardMaterial3D = _make_mat(Color(0.22, 0.34, 0.38), 0.56, 0.25)

	# Floor & terracotta coastal roof overhang
	_add_solid_box(self, Vector3(0.0, 0.04, 0.0), Vector3(5.2, 0.08, 5.4), floor_mat, true)
	_add_solid_box(self, Vector3(-0.32, 3.06, 0.0), Vector3(6.0, 0.18, 5.8), roof_mat, true)
	_add_solid_box(self, Vector3(0.0, 2.94, 0.0), Vector3(5.0, 0.06, 5.2), plaster_mat, false)

	# Solid back (+X), north (-Z), south (+Z) walls
	_add_solid_box(self, Vector3(2.54, 1.52, 0.0), Vector3(0.18, 2.96, 5.4), plaster_mat, true)
	_add_solid_box(self, Vector3(0.0, 1.52, -2.64), Vector3(5.2, 2.96, 0.18), plaster_mat, true)
	_add_solid_box(self, Vector3(0.0, 1.52, 2.64), Vector3(5.2, 2.96, 0.18), plaster_mat, true)

	# Storefront wall (-X = -2.54) with glass window (z: -1.95..+0.35, y: 0.75..2.35) & doorway (z: +0.65..+1.85)
	_add_solid_box(self, Vector3(-2.54, 1.52, -2.30), Vector3(0.18, 2.96, 0.70), plaster_mat, true)
	_add_solid_box(self, Vector3(-2.54, 0.40, -0.80), Vector3(0.18, 0.74, 2.30), plaster_mat, true)
	_add_solid_box(self, Vector3(-2.54, 2.68, -0.80), Vector3(0.18, 0.66, 2.30), plaster_mat, true)
	_add_solid_box(self, Vector3(-2.54, 1.52, 0.50), Vector3(0.18, 2.96, 0.30), frame_mat, true)
	_add_solid_box(self, Vector3(-2.54, 2.60, 1.25), Vector3(0.18, 0.80, 1.20), plaster_mat, true)
	_add_solid_box(self, Vector3(-2.54, 1.52, 2.24), Vector3(0.18, 2.96, 0.78), plaster_mat, true)

	# Clear storefront glass window (render_priority = 2)
	var glass_mat: StandardMaterial3D = StandardMaterial3D.new()
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.albedo_color = Color(0.72, 0.88, 0.94, 0.18)
	glass_mat.roughness = 0.12
	glass_mat.render_priority = 2
	var win_mi: MeshInstance3D = MeshInstance3D.new()
	var wm: BoxMesh = BoxMesh.new()
	wm.size = Vector3(0.04, 1.60, 2.30)
	win_mi.mesh = wm
	win_mi.position = Vector3(-2.54, 1.55, -0.80)
	win_mi.material_override = glass_mat
	win_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(win_mi)

	# Sign & warm amber interior pendant lamp
	var sign_lbl: Label3D = Label3D.new()
	sign_lbl.text = "MINI-MART • 24H"
	sign_lbl.font_size = 44
	sign_lbl.position = Vector3(-2.72, 2.68, -0.15)
	sign_lbl.rotation.y = -PI * 0.5
	sign_lbl.modulate = Color(1.0, 0.82, 0.42)
	add_child(sign_lbl)

	var mart_light: OmniLight3D = OmniLight3D.new()
	mart_light.name = "MiniMartWarmLight"
	mart_light.position = Vector3(-0.20, 2.48, 0.15)
	mart_light.light_color = Color(1.0, 0.65, 0.28)
	mart_light.light_energy = 1.35
	mart_light.omni_range = 10.5
	mart_light.shadow_enabled = false
	mart_light.set_meta("base_energy", 1.35)
	mart_light.add_to_group("dusk_lights")
	add_child(mart_light)

	# Hinged glass entry door
	_door_pivot = Node3D.new()
	_door_pivot.name = "MartDoorPivot"
	_door_pivot.position = Vector3(-2.54, 0.0, 1.85)
	add_child(_door_pivot)

	var door_prop: StaticBody3D = ROOM_PROP_SCRIPT.new() as StaticBody3D
	door_prop.name = "MartDoor"
	door_prop.set("prop_id", "door")
	door_prop.set("owner_room", self)
	door_prop.collision_layer = 17
	door_prop.position = Vector3(0.0, 1.10, -0.60)
	var dcs: CollisionShape3D = CollisionShape3D.new()
	var dbs: BoxShape3D = BoxShape3D.new()
	dbs.size = Vector3(0.12, 2.18, 1.18)
	dcs.shape = dbs
	door_prop.add_child(dcs)
	_door_pivot.add_child(door_prop)

	_add_solid_box(door_prop, Vector3(0.0, 0.0, 0.0), Vector3(0.06, 2.16, 1.16), glass_mat, false)
	_add_solid_box(door_prop, Vector3(0.0, -0.92, 0.0), Vector3(0.09, 0.34, 1.18), frame_mat, false)
	_add_solid_box(door_prop, Vector3(0.0, 0.96, 0.0), Vector3(0.09, 0.24, 1.18), frame_mat, false)
	_add_solid_box(door_prop, Vector3(0.0, 0.0, 0.54), Vector3(0.09, 2.16, 0.10), frame_mat, false)
	_add_solid_box(door_prop, Vector3(0.0, 0.0, -0.54), Vector3(0.09, 2.16, 0.10), frame_mat, false)

	# Illuminated glass Beverage Cooler along north wall
	_add_solid_box(self, Vector3(-0.35, 1.05, -2.18), Vector3(2.35, 2.04, 0.72), _make_mat(Color(0.24, 0.28, 0.32), 0.55), true)
	var cooler_glow_mat: StandardMaterial3D = _make_mat(Color(0.28, 0.44, 0.54), 0.36)
	cooler_glow_mat.emission_enabled = true
	cooler_glow_mat.emission = Color(0.46, 0.72, 0.88)
	cooler_glow_mat.emission_energy_multiplier = 0.55
	_add_solid_box(self, Vector3(-0.35, 1.08, -1.80), Vector3(2.05, 1.62, 0.04), cooler_glow_mat, false)

	var can_colors: Array[Color] = [
		Color(0.86, 0.22, 0.20),
		Color(0.22, 0.58, 0.86),
		Color(0.26, 0.74, 0.42),
		Color(0.92, 0.68, 0.18)
	]
	for shelf_y: float in [0.58, 1.08, 1.56]:
		for ci: int in range(6):
			var cx: float = -1.10 + float(ci) * 0.30
			_add_solid_box(self, Vector3(cx, shelf_y, -1.75), Vector3(0.11, 0.20, 0.10), _make_mat(can_colors[(ci + int(shelf_y * 3.0)) % can_colors.size()], 0.42), false)

	var cooler_light: OmniLight3D = OmniLight3D.new()
	cooler_light.position = Vector3(-0.35, 1.35, -1.25)
	cooler_light.light_color = Color(0.68, 0.88, 1.0)
	cooler_light.light_energy = 0.65
	cooler_light.omni_range = 4.6
	cooler_light.shadow_enabled = false
	add_child(cooler_light)

	_spawn_shop_item("MartCoolerDrinks", "drink", "Cold Cooler Drinks", 6, Vector3(-0.35, 0.72, -1.62))

	# Wooden Checkout Counter along east (+X) wall + vintage beige cash register
	_add_solid_box(self, Vector3(1.48, 0.50, 0.25), Vector3(0.92, 0.96, 3.30), wood_mat, true)
	_add_solid_box(self, Vector3(1.48, 1.00, 0.25), Vector3(1.02, 0.06, 3.40), _make_mat(Color(0.84, 0.78, 0.68), 0.72), false)
	# Vintage cash register
	_add_solid_box(self, Vector3(1.52, 1.18, 1.25), Vector3(0.40, 0.32, 0.42), _make_mat(Color(0.82, 0.78, 0.66), 0.62), false)
	_add_solid_box(self, Vector3(1.36, 1.28, 1.25), Vector3(0.12, 0.16, 0.34), _make_mat(Color(0.20, 0.22, 0.24), 0.52), false)

	_spawn_shop_item("MartCounterCoffee", "coffee_refill", "Hot Counter Coffee & Thermos", 4, Vector3(1.34, 1.04, 0.55))
	_spawn_shop_item("MartCounterCigs", "cigarettes", "Cigarette Pack", 8, Vector3(1.34, 1.04, -0.20))
	_spawn_shop_item("MartCounterSnacks", "snack", "Salty Road Pretzels", 5, Vector3(1.34, 1.04, -0.95))

	# Low decorative center snack rack (keeps window sightline wide open!)
	_add_solid_box(self, Vector3(-0.62, 0.42, 0.38), Vector3(1.35, 0.76, 0.52), wood_mat, true)
	for bi: int in range(4):
		var bx: float = -1.08 + float(bi) * 0.30
		_add_solid_box(self, Vector3(bx, 0.90, 0.38), Vector3(0.18, 0.22, 0.14), _make_mat(can_colors[bi], 0.58), false)


func _spawn_shop_item(node_name: String, kind: String, label: String, item_price: int, pos: Vector3) -> void:
	var item: RoadsideShopItem = ROADSIDE_SHOP_ITEM_SCRIPT.new() as RoadsideShopItem
	item.name = node_name
	item.item_kind = kind
	item.item_label = label
	item.price = item_price
	item.position = pos
	add_child(item)
