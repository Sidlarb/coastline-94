class_name RoadsideSalvage
extends StaticBody3D

@export var salvage_kind: String = "fuel_stash" # "fuel_stash", "cash_tin", "supply_crate", "repair_kit"

var is_collected: bool = false
var _col: CollisionShape3D = null
var _visual: Node3D = null


func _ready() -> void:
	add_to_group("roadside_salvage")
	collision_layer = 16 # Layer 5: Interactable
	collision_mask = 0
	_build_visuals()


func configure(kind: String) -> void:
	salvage_kind = kind
	if is_node_ready():
		_build_visuals()


func _make_mat(col: Color, rough: float = 0.65, metal: float = 0.15, emit: bool = false) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 0.45
	return m


func _build_visuals() -> void:
	if _visual != null:
		_visual.queue_free()
	if _col != null:
		_col.queue_free()

	_visual = Node3D.new()
	add_child(_visual)

	_col = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(0.66, 0.56, 0.66)
	_col.shape = bs
	_col.position = Vector3(0.0, 0.28, 0.0)
	add_child(_col)

	var body: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	match salvage_kind:
		"fuel_stash":
			bm.size = Vector3(0.26, 0.44, 0.36)
			body.position = Vector3(0.0, 0.22, 0.0)
			body.material_override = _make_mat(Color(0.84, 0.20, 0.16), 0.48, 0.25, true)
			var spout: MeshInstance3D = MeshInstance3D.new()
			var sm: CylinderMesh = CylinderMesh.new()
			sm.top_radius = 0.04
			sm.bottom_radius = 0.05
			sm.height = 0.14
			spout.mesh = sm
			spout.position = Vector3(0.0, 0.46, -0.09)
			spout.material_override = _make_mat(Color(0.76, 0.78, 0.80), 0.35, 0.65)
			_visual.add_child(spout)
		"cash_tin":
			bm.size = Vector3(0.32, 0.18, 0.24)
			body.position = Vector3(0.0, 0.09, 0.0)
			body.material_override = _make_mat(Color(0.86, 0.70, 0.26), 0.42, 0.45, true)
		"repair_kit":
			bm.size = Vector3(0.46, 0.26, 0.24)
			body.position = Vector3(0.0, 0.13, 0.0)
			body.material_override = _make_mat(Color(0.24, 0.46, 0.62), 0.50, 0.38, true)
		_:
			# supply_crate
			bm.size = Vector3(0.48, 0.34, 0.36)
			body.position = Vector3(0.0, 0.17, 0.0)
			body.material_override = _make_mat(Color(0.72, 0.56, 0.34), 0.82, 0.05, true)
	body.mesh = bm
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(body)


func get_interaction_prompt() -> String:
	if is_collected:
		return ""
	match salvage_kind:
		"fuel_stash":
			return "[E] Salvage Fuel Can (+6 L)"
		"cash_tin":
			return "[E] Pick Up Cash Tin"
		"repair_kit":
			return "[E] Grab Repair Kit (+30% Engine)"
		_:
			return "[E] Scavenge Road Supply Crate"


func interact(_player: Node3D) -> void:
	if is_collected:
		return
	is_collected = true
	if _col != null:
		_col.disabled = true
	collision_layer = 0
	if _visual != null:
		_visual.visible = false

	match salvage_kind:
		"fuel_stash":
			var room_can: float = maxf(0.0, 10.0 - GameState.jerrycan_fuel)
			if room_can >= 1.5:
				var add_can: float = minf(room_can, 6.0)
				GameState.jerrycan_fuel += add_can
				var rem: float = 6.0 - add_can
				if rem > 0.1:
					var car: CarController = get_tree().get_first_node_in_group("player_vehicle") as CarController
					if car != null:
						car.add_fuel(rem)
			else:
				var car2: CarController = get_tree().get_first_node_in_group("player_vehicle") as CarController
				if car2 != null:
					car2.add_fuel(6.0)
			AudioManager.play_sfx("glug", -5.5, 1.0)
			GameState.show_toast("Salvaged +6 L fuel!")
		"cash_tin":
			var amt: int = 25 + (int(absf(global_position.x * 7.0 + global_position.z * 3.0)) % 21)
			GameState.add_money(amt)
			AudioManager.play_sfx("cash", -5.0, 1.05)
			GameState.show_toast("Found hidden cash tin (+$%d)!" % amt)
		"repair_kit":
			var car3: CarController = get_tree().get_first_node_in_group("player_vehicle") as CarController
			if car3 != null:
				car3.engine_condition = minf(100.0, car3.engine_condition + 30.0)
				GameState.car_condition = car3.engine_condition
			AudioManager.play_sfx("wrench", -5.0, 1.0)
			GameState.show_toast("Roadside repair kit applied (+30% Engine)!")
		_:
			GameState.has_thermos = true
			GameState.thermos_sips = 5
			GameState.cigarette_count += 4
			GameState.drink_count += 2
			GameState.pocket_updated.emit()
			AudioManager.play_sfx("box_pickup", -6.0, 1.0)
			GameState.show_toast("Scavenged road supplies! (Coffee 5/5, +4 Cigs, +2 Drinks)")
