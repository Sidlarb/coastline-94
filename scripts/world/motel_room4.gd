class_name MotelRoom4
extends Node3D

const ROOM_PROP_SCRIPT: Script = preload("res://scripts/world/room_prop.gd")

@export var room_price: int = 15

var room_paid: bool = false
var is_door_open: bool = false
var is_lamp_on: bool = true
var is_tv_on: bool = false

var _door_pivot: Node3D = null
var _lamp_light: OmniLight3D = null
var _lamp_shade_mat: StandardMaterial3D = null
var _tv_light: OmniLight3D = null
var _tv_screen_mat: StandardMaterial3D = null
var _tv_flicker_t: float = 0.0
var _tv_crackle_cd: float = 4.0


func _ready() -> void:
	_build_room_geometry()
	_apply_lamp_state()
	_apply_tv_state()
	set_process(is_tv_on)


func _process(delta: float) -> void:
	var door_moving: bool = false
	if _door_pivot != null:
		# Hinge at (-2.80, 0.0, 1.95), leaf along -Z: -1.52 rad swings cleanly inward toward south wall
		var target_y: float = -1.52 if is_door_open else 0.0
		_door_pivot.rotation.y = lerpf(_door_pivot.rotation.y, target_y, clampf(delta * 6.5, 0.0, 1.0))
		if absf(_door_pivot.rotation.y - target_y) < 0.002:
			_door_pivot.rotation.y = target_y
		else:
			door_moving = true

	if is_tv_on and _tv_screen_mat != null and _tv_light != null:
		_tv_flicker_t += delta * 19.0
		var flick: float = 0.80 + 0.20 * sin(_tv_flicker_t) + 0.14 * sin(_tv_flicker_t * 3.7)
		_tv_screen_mat.emission_energy_multiplier = 1.6 * flick
		_tv_light.light_energy = 1.05 * flick
		_tv_crackle_cd -= delta
		if _tv_crackle_cd <= 0.0:
			var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
			if player != null and player.global_position.distance_to(global_position) < 9.5:
				AudioManager.play_sfx("static_crackle", -22.0, randf_range(0.84, 1.18))
			_tv_crackle_cd = randf_range(3.8, 7.2)
	elif not door_moving:
		set_process(false)


func get_prop_prompt(prop_id: String) -> String:
	match prop_id:
		"door":
			if not room_paid and not is_door_open:
				return "[E] Check In Room 4 ($%d)" % room_price
			return "[E] Close Room 4 Door" if is_door_open else "[E] Open Room 4 Door"
		"bed":
			return "[E] Sleep Until Morning (07:30 • Full Rest)"
		"lamp":
			return "[E] Turn Bedside Lamp Off" if is_lamp_on else "[E] Turn Bedside Lamp On"
		"tv":
			return "[E] Turn CRT TV Off" if is_tv_on else "[E] Turn CRT TV On (Late Night Broadcast)"
		"sink":
			return "[E] Splash Cold Water (Freshen Up)"
		_:
			return "[E] Interact"


func interact_prop(prop_id: String, _player: Node3D) -> void:
	match prop_id:
		"door":
			if not room_paid and not is_door_open:
				if not GameState.spend_money(room_price):
					GameState.show_toast("Not enough cash! ($%d needed for Room 4)" % room_price)
					return
				room_paid = true
				is_door_open = true
				set_process(true)
				AudioManager.play_sfx("cash", -7.0, 1.02)
				AudioManager.play_sfx("door", -6.5, 0.96)
				GameState.show_toast("Checked into Room 4! Make yourself at home.")
			else:
				is_door_open = not is_door_open
				set_process(true)
				AudioManager.play_sfx("door", -7.0, 1.02 if is_door_open else 0.88)
		"bed":
			var cm_bed: Node = get_tree().root.get_node_or_null("ConvoyNetManager")
			if cm_bed != null and cm_bed.has_method("try_request_coop_sleep") and bool(cm_bed.call("try_request_coop_sleep", "motel", 0)):
				return
			GameState.reset_fatigue()
			GameState.buzz_level = 0.0
			GameState.buzz_changed.emit(0.0)
			GameState.request_nap_fade(1.1)
			var atm: AtmosphereController = get_tree().get_first_node_in_group("atmosphere_controller") as AtmosphereController
			if atm != null:
				atm.rest_until_morning()
			room_paid = false
			is_door_open = true
			set_process(true)
			AudioManager.play_sfx("box_drop", -12.0, 0.68)
			GameState.save_game()
			GameState.show_toast("Slept deeply in Room 4. A fresh morning begins (07:30 • %s)." % GameState.get_weather_label())
		"lamp":
			is_lamp_on = not is_lamp_on
			_apply_lamp_state()
			AudioManager.play_sfx("radio_click", -8.0, 1.12 if is_lamp_on else 0.84)
		"tv":
			is_tv_on = not is_tv_on
			_apply_tv_state()
			_tv_crackle_cd = 2.5
			set_process(true)
			if is_tv_on:
				AudioManager.play_sfx("tv_hum", -7.5, 1.0)
				GameState.show_toast("Late-night static flickers across the CRT screen...")
			else:
				AudioManager.play_sfx("radio_click", -8.0, 0.82)
		"sink":
			GameState.reduce_fatigue(0.32)
			GameState.reduce_buzz(0.50)
			AudioManager.play_sfx("water_splash", -6.5, randf_range(0.95, 1.08))
			GameState.show_toast("Cold water on your face — feeling much sharper.")


func _apply_lamp_state() -> void:
	if _lamp_light != null:
		_lamp_light.visible = is_lamp_on
	if _lamp_shade_mat != null:
		_lamp_shade_mat.emission_enabled = is_lamp_on
		_lamp_shade_mat.emission = Color(1.0, 0.64, 0.26)
		_lamp_shade_mat.emission_energy_multiplier = 2.0 if is_lamp_on else 0.0


func _apply_tv_state() -> void:
	if _tv_light != null:
		_tv_light.visible = is_tv_on
	if _tv_screen_mat != null:
		_tv_screen_mat.albedo_color = Color(0.58, 0.74, 0.92) if is_tv_on else Color(0.10, 0.12, 0.14)
		_tv_screen_mat.emission_enabled = is_tv_on
		_tv_screen_mat.emission = Color(0.58, 0.74, 0.92)
		_tv_screen_mat.emission_energy_multiplier = 1.6 if is_tv_on else 0.0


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


func _make_prop(prop_name: String, prop_id: String, pos: Vector3, col_size: Vector3, col_layer: int = 17, parent_node: Node3D = null) -> StaticBody3D:
	var rp: StaticBody3D = ROOM_PROP_SCRIPT.new() as StaticBody3D
	rp.name = prop_name
	rp.set("prop_id", prop_id)
	rp.set("owner_room", self)
	rp.collision_layer = col_layer
	rp.position = pos
	var cs: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = col_size
	cs.shape = bs
	rp.add_child(cs)
	if parent_node != null:
		parent_node.add_child(rp)
	else:
		add_child(rp)
	return rp


func _build_room_geometry() -> void:
	var wall_ext_mat: StandardMaterial3D = _make_mat(Color(0.32, 0.25, 0.20), 0.90)
	var wall_int_mat: StandardMaterial3D = _make_mat(Color(0.36, 0.22, 0.14), 0.88)
	var trim_mat: StandardMaterial3D = _make_mat(Color(0.20, 0.14, 0.10), 0.86)
	var carpet_mat: StandardMaterial3D = _make_mat(Color(0.32, 0.13, 0.14), 0.94)
	var roof_mat: StandardMaterial3D = _make_mat(Color(0.16, 0.14, 0.13), 0.88)
	var metal_mat: StandardMaterial3D = _make_mat(Color(0.56, 0.58, 0.60), 0.36, 0.45)

	# Floor, ceiling, and deep cabin overhang facing the parking lot (-X)
	_add_solid_box(self, Vector3(0.0, 0.04, 0.0), Vector3(5.6, 0.08, 5.2), carpet_mat, true)
	_add_solid_box(self, Vector3(-0.35, 3.08, 0.0), Vector3(6.4, 0.16, 5.5), roof_mat, true)
	_add_solid_box(self, Vector3(0.0, 2.98, 0.0), Vector3(5.4, 0.06, 5.0), trim_mat, false)

	# Solid back (+X), north (-Z), south (+Z) walls
	_add_solid_box(self, Vector3(2.74, 1.54, 0.0), Vector3(0.18, 3.0, 5.2), wall_int_mat, true)
	_add_solid_box(self, Vector3(0.0, 1.54, -2.54), Vector3(5.6, 3.0, 0.18), wall_int_mat, true)
	_add_solid_box(self, Vector3(0.0, 1.54, 2.54), Vector3(5.6, 3.0, 0.18), wall_int_mat, true)

	# Exterior cedar accent cladding on back/sides
	_add_solid_box(self, Vector3(2.85, 1.54, 0.0), Vector3(0.06, 3.0, 5.24), wall_ext_mat, false)
	_add_solid_box(self, Vector3(0.0, 1.54, -2.65), Vector3(5.64, 3.0, 0.06), wall_ext_mat, false)
	_add_solid_box(self, Vector3(0.0, 1.54, 2.65), Vector3(5.64, 3.0, 0.06), wall_ext_mat, false)

	# Front wall (-X = -2.74) with picture window (z: -1.75..+0.35, y: 0.85..2.25) and doorway (z: +0.75..+1.95, y: 0..2.20)
	_add_solid_box(self, Vector3(-2.74, 1.54, -2.18), Vector3(0.18, 3.0, 0.86), wall_ext_mat, true) # north corner
	_add_solid_box(self, Vector3(-2.74, 0.44, -0.70), Vector3(0.18, 0.82, 2.10), wall_ext_mat, true) # window sill
	_add_solid_box(self, Vector3(-2.74, 2.64, -0.70), Vector3(0.18, 0.78, 2.10), wall_ext_mat, true) # window header
	_add_solid_box(self, Vector3(-2.74, 1.54, 0.55), Vector3(0.18, 3.0, 0.40), wall_ext_mat, true) # pillar between win & door
	_add_solid_box(self, Vector3(-2.74, 2.62, 1.35), Vector3(0.18, 0.84, 1.20), wall_ext_mat, true) # door header
	_add_solid_box(self, Vector3(-2.74, 1.54, 2.28), Vector3(0.18, 3.0, 0.66), wall_ext_mat, true) # south jamb

	# Clear low-alpha tinted window glass (render_priority = 2)
	var glass_mat: StandardMaterial3D = StandardMaterial3D.new()
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.albedo_color = Color(0.56, 0.74, 0.84, 0.22)
	glass_mat.roughness = 0.14
	glass_mat.render_priority = 2
	var glass_mi: MeshInstance3D = MeshInstance3D.new()
	var gm: BoxMesh = BoxMesh.new()
	gm.size = Vector3(0.04, 1.40, 2.10)
	glass_mi.mesh = gm
	glass_mi.position = Vector3(-2.74, 1.55, -0.70)
	glass_mi.material_override = glass_mat
	glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass_mi)

	# Glowing amber Room 4 exterior sign
	var r_sign: Label3D = Label3D.new()
	r_sign.text = "ROOM 4\nVACANCY • $%d" % room_price
	r_sign.font_size = 38
	r_sign.position = Vector3(-2.90, 2.52, 1.35)
	r_sign.rotation.y = -PI * 0.5
	r_sign.modulate = Color(1.0, 0.78, 0.36)
	add_child(r_sign)

	var porch_light: OmniLight3D = OmniLight3D.new()
	porch_light.position = Vector3(-3.35, 2.55, 1.35)
	porch_light.light_color = Color(1.0, 0.62, 0.24)
	porch_light.light_energy = 1.65
	porch_light.omni_range = 8.0
	porch_light.shadow_enabled = false
	porch_light.set_meta("base_energy", 1.65)
	porch_light.add_to_group("dusk_lights")
	add_child(porch_light)

	# Hinged opening Room 4 front door
	_door_pivot = Node3D.new()
	_door_pivot.name = "Room4DoorPivot"
	_door_pivot.position = Vector3(-2.74, 0.0, 1.95)
	add_child(_door_pivot)

	var door_prop: StaticBody3D = _make_prop("Room4Door", "door", Vector3(0.0, 1.10, -0.60), Vector3(0.14, 2.18, 1.18), 17, _door_pivot)
	var d_mesh: MeshInstance3D = MeshInstance3D.new()
	var dm: BoxMesh = BoxMesh.new()
	dm.size = Vector3(0.10, 2.18, 1.18)
	d_mesh.mesh = dm
	d_mesh.material_override = _make_mat(Color(0.46, 0.20, 0.14), 0.78)
	d_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door_prop.add_child(d_mesh)

	var knob: MeshInstance3D = MeshInstance3D.new()
	var km: SphereMesh = SphereMesh.new()
	km.radius = 0.045
	km.height = 0.09
	knob.mesh = km
	knob.position = Vector3(-0.08, -0.05, -0.44)
	knob.material_override = _make_mat(Color(0.84, 0.68, 0.28), 0.32, 0.65)
	knob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door_prop.add_child(knob)

	# 1. Retro plaid Bed (MotelBed)
	var bed_prop: StaticBody3D = _make_prop("MotelBed", "bed", Vector3(1.18, 0.42, -0.95), Vector3(2.18, 0.76, 1.56), 17)
	_add_solid_box(bed_prop, Vector3(0.0, -0.10, 0.0), Vector3(2.12, 0.28, 1.52), trim_mat, false)
	_add_solid_box(bed_prop, Vector3(0.0, 0.12, 0.0), Vector3(2.04, 0.24, 1.44), _make_mat(Color(0.90, 0.86, 0.78), 0.90), false)
	_add_solid_box(bed_prop, Vector3(-0.22, 0.19, 0.0), Vector3(1.56, 0.14, 1.48), _make_mat(Color(0.56, 0.18, 0.18), 0.92), false)
	_add_solid_box(bed_prop, Vector3(-0.32, 0.265, 0.0), Vector3(0.28, 0.02, 1.49), _make_mat(Color(0.80, 0.62, 0.24), 0.90), false)
	_add_solid_box(bed_prop, Vector3(0.98, 0.36, 0.0), Vector3(0.14, 0.95, 1.56), trim_mat, false) # headboard
	for pz: float in [-0.36, 0.36]:
		_add_solid_box(bed_prop, Vector3(0.74, 0.29, pz), Vector3(0.36, 0.12, 0.56), _make_mat(Color(0.94, 0.90, 0.84), 0.90), false)

	# 2. Nightstand + Warm Amber Bedside Lamp (MotelLamp)
	var lamp_prop: StaticBody3D = _make_prop("MotelLamp", "lamp", Vector3(2.12, 0.58, 0.52), Vector3(0.56, 1.12, 0.56), 17)
	_add_solid_box(lamp_prop, Vector3(0.0, -0.28, 0.0), Vector3(0.54, 0.56, 0.54), trim_mat, false)
	_add_solid_box(lamp_prop, Vector3(0.0, 0.14, 0.0), Vector3(0.10, 0.28, 0.10), metal_mat, false)
	_lamp_shade_mat = _make_mat(Color(0.96, 0.78, 0.44), 0.72)
	var shade: MeshInstance3D = MeshInstance3D.new()
	var shm: CylinderMesh = CylinderMesh.new()
	shm.top_radius = 0.12
	shm.bottom_radius = 0.20
	shm.height = 0.24
	shm.radial_segments = 8
	shade.mesh = shm
	shade.position = Vector3(0.0, 0.34, 0.0)
	shade.material_override = _lamp_shade_mat
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp_prop.add_child(shade)

	_lamp_light = OmniLight3D.new()
	_lamp_light.name = "MotelLampLight"
	_lamp_light.position = Vector3(1.65, 1.65, 0.25)
	_lamp_light.light_color = Color(1.0, 0.64, 0.26)
	_lamp_light.light_energy = 1.95
	_lamp_light.omni_range = 8.5
	_lamp_light.shadow_enabled = false
	add_child(_lamp_light)

	# 3. Vintage Dresser + Boxy CRT TV (MotelTV)
	var tv_prop: StaticBody3D = _make_prop("MotelTV", "tv", Vector3(-0.35, 0.65, -2.02), Vector3(1.10, 1.24, 0.62), 17)
	_add_solid_box(tv_prop, Vector3(0.0, -0.28, 0.0), Vector3(1.06, 0.68, 0.56), trim_mat, false)
	_add_solid_box(tv_prop, Vector3(0.0, 0.32, 0.02), Vector3(0.62, 0.48, 0.46), _make_mat(Color(0.24, 0.20, 0.18), 0.72), false)
	_tv_screen_mat = _make_mat(Color(0.10, 0.12, 0.14), 0.30)
	_add_solid_box(tv_prop, Vector3(-0.04, 0.32, 0.255), Vector3(0.46, 0.34, 0.02), _tv_screen_mat, false)

	_tv_light = OmniLight3D.new()
	_tv_light.name = "MotelTVLight"
	_tv_light.position = Vector3(-0.35, 1.10, -1.35)
	_tv_light.light_color = Color(0.55, 0.72, 0.95)
	_tv_light.light_energy = 1.05
	_tv_light.omni_range = 5.5
	_tv_light.shadow_enabled = false
	add_child(_tv_light)

	# 4. Corner Bathroom Sink + Mirror (MotelSink)
	var sink_prop: StaticBody3D = _make_prop("MotelSink", "sink", Vector3(1.88, 0.62, 1.92), Vector3(0.95, 1.20, 0.72), 17)
	_add_solid_box(sink_prop, Vector3(0.0, -0.20, 0.0), Vector3(0.90, 0.78, 0.64), _make_mat(Color(0.84, 0.80, 0.74), 0.65), false)
	_add_solid_box(sink_prop, Vector3(0.0, 0.20, -0.02), Vector3(0.52, 0.10, 0.40), _make_mat(Color(0.68, 0.80, 0.84), 0.25), false) # basin
	_add_solid_box(sink_prop, Vector3(0.0, 0.32, -0.18), Vector3(0.05, 0.18, 0.14), metal_mat, false) # faucet
	_add_solid_box(sink_prop, Vector3(0.0, 0.88, -0.30), Vector3(0.72, 0.78, 0.04), _make_mat(Color(0.72, 0.80, 0.84), 0.12, 0.65), false) # mirror
