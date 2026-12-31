class_name StarterGarage
extends Node3D

## Retro 1990s 3-bay roll-up shutter starter garage placed at Cove Departure Station.
## Bays 1, 2, 3 hold the randomly shuffled Grand Tour trio (Wagon, Touring Sedan, Compact 4x4).
## Doors face local -Z (Godot forward). Rotate +PI/2 around Y to face world -X toward the road.

const SHELL_MODEL: PackedScene = preload("res://assets/models/starter_garage_shell.glb")
const SHUTTER_MODEL: PackedScene = preload("res://assets/models/starter_garage_shutter.glb")

const BAY_XS: Array[float] = [3.6, 0.0, -3.6] # Left-to-right 1 | 2 | 3 when facing openings (-Z local)
const BAY_OPEN_W: float = 3.04
const BAY_OPEN_H: float = 2.48
const SHUTTER_FRONT_Z: float = -3.10
const SHUTTER_OPEN_SPEED: float = 0.92 # ~1.09s full roll-up

var bay_open: Array[bool] = [false, false, false]
var bay_progress: Array[float] = [0.0, 0.0, 0.0]
var bay_cars: Array[CarController] = [null, null, null]
var bay_spec_ids: Array[String] = ["", "", ""]

var _shutters: Array[Node3D] = []
var _shutter_colliders: Array[CollisionShape3D] = []
var _interact_areas: Array[StaticBody3D] = []
var _dust_emitters: Array[GPUParticles3D] = []
var _bay_lights: Array[OmniLight3D] = []
var _rattle_players: Array[AudioStreamPlayer3D] = []
var _rattle_stream: AudioStreamWAV = null


func _ready() -> void:
	name = "StarterGarage"
	_rattle_stream = _gen_shutter_rattle_sfx()
	_build_shell_and_colliders()
	_build_bays()


func _process(delta: float) -> void:
	for i: int in range(3):
		var target: float = 1.0 if bay_open[i] else 0.0
		if absf(bay_progress[i] - target) > 0.001:
			bay_progress[i] = move_toward(bay_progress[i], target, SHUTTER_OPEN_SPEED * delta)
			var sy: float = lerpf(1.0, 0.06, bay_progress[i])
			_shutters[i].scale.y = sy
			_shutter_colliders[i].disabled = (bay_progress[i] > 0.55)
			if _bay_lights[i] != null:
				_bay_lights[i].light_energy = lerpf(0.25, 2.2, bay_progress[i])


func assign_car_to_bay(bay_index: int, car: CarController) -> void:
	if bay_index < 0 or bay_index >= 3 or car == null:
		return
	bay_cars[bay_index] = car
	bay_spec_ids[bay_index] = car.car_spec_id
	var spawn_xf: Transform3D = get_bay_spawn_transform(bay_index)
	car.global_transform = spawn_xf
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.parking_brake_engaged = true
	car.handbrake_on = true
	car.reset_physics_interpolation()


func get_bay_spawn_transform(bay_index: int) -> Transform3D:
	var bx: float = BAY_XS[clampi(bay_index, 0, 2)]
	var local_pos: Vector3 = Vector3(bx, 0.42, 0.15)
	var world_pos: Vector3 = global_transform * local_pos
	# Car faces -Z local, matching garage opening (-Z local)
	return Transform3D(global_basis, world_pos)


func toggle_bay(bay_index: int) -> void:
	if bay_index < 0 or bay_index >= 3:
		return
	var opening: bool = not bay_open[bay_index]
	bay_open[bay_index] = opening
	if _rattle_players[bay_index] != null:
		_rattle_players[bay_index].pitch_scale = 1.0 if opening else 0.88
		_rattle_players[bay_index].play()
	if opening and _dust_emitters[bay_index] != null:
		_dust_emitters[bay_index].restart()
		_dust_emitters[bay_index].emitting = true
	if opening and is_instance_valid(bay_cars[bay_index]):
		var car: CarController = bay_cars[bay_index]
		GameState.set_active_vehicle(car)
		var label: String = car.car_spec.display_name if car.car_spec != null else car.car_spec_id
		GameState.show_toast("Bay #%d Opened — %s!" % [bay_index + 1, label])
	elif not opening:
		GameState.show_toast("Bay #%d Closed." % (bay_index + 1))


func is_bay_open(bay_index: int) -> bool:
	if bay_index < 0 or bay_index >= 3:
		return false
	return bay_open[bay_index]


func is_point_inside_garage(world_pos: Vector3, margin: float = 0.55) -> bool:
	var lp: Vector3 = to_local(world_pos)
	return (
		absf(lp.x) <= (5.58 + margin)
		and lp.z >= (SHUTTER_FRONT_Z - margin)
		and lp.z <= (3.18 + margin)
		and lp.y >= -0.6
		and lp.y <= 3.8
	)


func get_bay_index_containing(world_pos: Vector3) -> int:
	var lp: Vector3 = to_local(world_pos)
	if lp.z < (SHUTTER_FRONT_Z - 1.4) or lp.z > 3.8 or absf(lp.x) > 5.8:
		return -1
	if lp.x > 1.8:
		return 0
	elif lp.x < -1.8:
		return 2
	return 1


func get_forecourt_player_spawn() -> Dictionary:
	var world_pos: Vector3 = global_transform * Vector3(0.0, 0.25, -9.5)
	var to_garage: Vector3 = global_position - world_pos
	to_garage.y = 0.0
	var face_yaw: float = atan2(-to_garage.x, -to_garage.z)
	return {"pos": world_pos, "yaw": face_yaw}


func close_all_bays_instant() -> void:
	for i: int in range(3):
		bay_open[i] = false
		bay_progress[i] = 0.0
		if i < _shutters.size() and is_instance_valid(_shutters[i]):
			_shutters[i].scale.y = 1.0
		if i < _shutter_colliders.size() and is_instance_valid(_shutter_colliders[i]):
			_shutter_colliders[i].disabled = false
		if i < _bay_lights.size() and is_instance_valid(_bay_lights[i]):
			_bay_lights[i].light_energy = 0.25


func _build_shell_and_colliders() -> void:
	var shell: Node3D = SHELL_MODEL.instantiate() as Node3D
	shell.name = "GarageShell"
	add_child(shell)

	var body: StaticBody3D = StaticBody3D.new()
	body.name = "GarageWallColliders"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)

	# Concrete slab floor (top y = 0.02)
	_add_box_col(body, Vector3(0.0, -0.08, 0.0), Vector3(11.6, 0.20, 6.8))
	# Back wall (Blender y=-3.18 -> Godot z=+3.18)
	_add_box_col(body, Vector3(0.0, 1.56, 3.18), Vector3(11.4, 3.12, 0.24))
	# Side walls
	_add_box_col(body, Vector3(-5.58, 1.66, 0.0), Vector3(0.24, 3.32, 6.6))
	_add_box_col(body, Vector3(5.58, 1.66, 0.0), Vector3(0.24, 3.32, 6.6))
	# Interior divider pillars
	for dx: float in [-1.8, 1.8]:
		_add_box_col(body, Vector3(dx, 1.32, -2.95), Vector3(0.56, 2.64, 0.42))
		_add_box_col(body, Vector3(dx, 1.44, 0.50), Vector3(0.18, 2.88, 5.2))
	# Outer front piers
	for sx: float in [-5.42, 5.42]:
		_add_box_col(body, Vector3(sx, 1.32, -2.95), Vector3(0.56, 2.64, 0.42))
	# Header lintel above openings
	_add_box_col(body, Vector3(0.0, 2.94, -3.06), Vector3(11.4, 0.92, 0.40))

	# Fascia title sign facing outward (-Z local), cleanly clear in front of plaque backing
	var sign_lbl: Label3D = Label3D.new()
	sign_lbl.text = "GRAND TOUR GARAGE"
	sign_lbl.font_size = 44
	sign_lbl.position = Vector3(0.0, 3.12, -3.37)
	sign_lbl.rotation.y = PI
	sign_lbl.modulate = Color(1.0, 0.90, 0.62)
	sign_lbl.outline_size = 6
	add_child(sign_lbl)


func _build_bays() -> void:
	for i: int in range(3):
		var bx: float = BAY_XS[i]

		# Animated corrugated roll-up shutter hanging from top drum (y = BAY_OPEN_H)
		var shutter: Node3D = SHUTTER_MODEL.instantiate() as Node3D
		shutter.name = "Shutter_%d" % (i + 1)
		shutter.position = Vector3(bx, BAY_OPEN_H, SHUTTER_FRONT_Z)
		add_child(shutter)
		_shutters.append(shutter)

		# Solid door collider when closed (layer 1) + interactable trigger (layer 16)
		var inter: StaticBody3D = _ShutterInteractBody.new()
		inter.name = "ShutterDoorInteract_%d" % (i + 1)
		inter.garage = self
		inter.bay_index = i
		inter.position = Vector3(bx, BAY_OPEN_H * 0.5, SHUTTER_FRONT_Z)
		inter.collision_layer = 17 # Solid + Interactable
		inter.collision_mask = 0
		var cs: CollisionShape3D = CollisionShape3D.new()
		var bs: BoxShape3D = BoxShape3D.new()
		bs.size = Vector3(BAY_OPEN_W, BAY_OPEN_H, 0.16)
		cs.shape = bs
		inter.add_child(cs)
		add_child(inter)
		_interact_areas.append(inter)
		_shutter_colliders.append(cs)

		# Retro bay number centered on the dark shutter header box (zero overlap with title sign!)
		var num_lbl: Label3D = Label3D.new()
		num_lbl.text = str(i + 1)
		num_lbl.font_size = 54
		num_lbl.position = Vector3(bx, 2.58, -3.28)
		num_lbl.rotation.y = PI
		num_lbl.modulate = Color(1.0, 0.84, 0.34)
		num_lbl.outline_size = 8
		add_child(num_lbl)

		# Overhead warm bay interior light (dims up cleanly as shutter opens)
		var light: OmniLight3D = OmniLight3D.new()
		light.name = "BayLight_%d" % (i + 1)
		light.position = Vector3(bx, 2.55, -0.40)
		light.light_color = Color(1.0, 0.84, 0.58)
		light.light_energy = 0.25
		light.omni_range = 7.5
		light.shadow_enabled = false
		add_child(light)
		_bay_lights.append(light)

		# Light dust puff on shutter opening (render_priority >= 1 per project rule)
		var dust: GPUParticles3D = GPUParticles3D.new()
		dust.name = "BayDust_%d" % (i + 1)
		dust.amount = 18
		dust.lifetime = 0.95
		dust.one_shot = true
		dust.explosiveness = 0.82
		dust.emitting = false
		dust.position = Vector3(bx, 0.18, SHUTTER_FRONT_Z - 0.20)
		dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
		proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		proc.emission_box_extents = Vector3(1.35, 0.08, 0.18)
		proc.direction = Vector3(0.0, 0.45, -1.0)
		proc.spread = 38.0
		proc.initial_velocity_min = 0.8
		proc.initial_velocity_max = 1.9
		proc.gravity = Vector3(0.0, -0.35, 0.0)
		dust.process_material = proc
		var puff: SphereMesh = SphereMesh.new()
		puff.radius = 0.18
		puff.height = 0.36
		puff.radial_segments = 6
		puff.rings = 3
		var pmat: StandardMaterial3D = StandardMaterial3D.new()
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pmat.albedo_color = Color(0.84, 0.78, 0.68, 0.32)
		pmat.render_priority = 2
		puff.material = pmat
		dust.draw_pass_1 = puff
		add_child(dust)
		_dust_emitters.append(dust)

		# 3D metallic shutter rattle audio
		var p3d: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		p3d.name = "ShutterRattle_%d" % (i + 1)
		p3d.position = Vector3(bx, 1.8, SHUTTER_FRONT_Z)
		p3d.unit_size = 4.0
		p3d.max_distance = 22.0
		p3d.volume_db = -8.0
		p3d.stream = _rattle_stream
		if AudioServer.get_bus_index("SFX") != -1:
			p3d.bus = "SFX"
		add_child(p3d)
		_rattle_players.append(p3d)


func _add_box_col(parent: StaticBody3D, pos: Vector3, sz: Vector3) -> void:
	var cs: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	cs.position = pos
	parent.add_child(cs)


func _gen_shutter_rattle_sfx() -> AudioStreamWAV:
	var mix_rate: int = 22050
	var num_samples: int = 24255 # 1.1 s
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples * 2)
	var lp: float = 0.0
	for i: int in range(num_samples):
		var t: float = float(i) / float(mix_rate)
		var env: float = clampf(t / 0.06, 0.0, 1.0) * clampf((1.1 - t) / 0.14, 0.0, 1.0)
		var clatter: float = 0.55 + 0.45 * sin(t * TAU * 15.5)
		var n: float = sin(float(i) * 17.131) * 43758.5453
		n = n - floor(n)
		var white: float = n * 2.0 - 1.0
		lp = lp * 0.58 + white * 0.42
		var clang: float = sin(t * TAU * 112.0) * 0.18 + sin(t * TAU * 288.0) * 0.08
		var s: float = clampf((lp * 0.46 + clang) * clatter * env * 0.58, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = data
	return wav


class _ShutterInteractBody extends StaticBody3D:
	var garage: StarterGarage = null
	var bay_index: int = 0

	func get_interaction_prompt() -> String:
		if garage != null and garage.is_bay_open(bay_index):
			return "[E] Close Garage Bay #%d" % (bay_index + 1)
		return "[E] Open Garage Bay #%d" % (bay_index + 1)

	func interact(_player: Node3D) -> void:
		if garage != null:
			garage.toggle_bay(bay_index)
