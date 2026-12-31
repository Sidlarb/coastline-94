class_name PayphoneBooth
extends StaticBody3D

const CARGO_SCENE: PackedScene = preload("res://scenes/cargo/cargo_box.tscn")

const EERIE_MESSAGES: Array[String] = [
	"*static* ...Don't stop on the Pinecrest viaduct if the radio cuts out.",
	"*crackle* ...Room 4's TV is glowing again. Nobody checked in tonight.",
	"*whisper* ...The owls near Timber Pass aren't owls.",
	"*hum* ...Someone left the lighthouse lamp burning at 02:14.",
	"*static* ...Keep your headlights on past Old Harbor. Fog rolls in fast.",
	"*click* ...Have you seen a teal wagon? Looks just like yours..."
]

const DAYTIME_TIPS: Array[String] = [
	"Dial tone... Local line says Pinecrest Diner's coffee pot is fresh.",
	"Automated report: Watch for fog on Timber Pass after sunset.",
	"Busy signal... Check the station job board for daytime runs."
]

@export var booth_id: String = "korfez_payphone"
@export var contract_dest_id: String = "sahil_feneri"
@export var contract_dest_label: String = "Lighthouse Point"
@export var contract_item_name: String = "Spare Beacon Bulb"
@export var contract_item_type: String = "fragile"
@export var contract_payout: int = 195
@export var contract_weight: float = 16.0
@export var contract_color: Color = Color(0.95, 0.84, 0.42)

var is_ringing: bool = false
var last_eerie_message: String = ""
var last_contract_item: CargoItem = null

var _ring_cooldown: float = 8.0
var _ring_sfx_timer: float = 0.0
var _ring_audio_3d: AudioStreamPlayer3D = null
var _booth_light: OmniLight3D = null
var _call_counter: int = 0
var _eerie_idx: int = 0
var _day_idx: int = 0
var _pulse_t: float = 0.0
var _poll_timer: float = 0.0


func _ready() -> void:
	collision_layer = 17 # Layer 1 solid + Layer 5 interactable
	collision_mask = 0
	_build_booth_visuals()


func _get_listener_position() -> Vector3:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if is_instance_valid(cam):
		return cam.global_position
	if GameState.is_driving:
		var car: Node3D = GameState.get_active_vehicle(global_position) as Node3D
		if is_instance_valid(car):
			return car.global_position
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if is_instance_valid(player):
		return player.global_position
	return Vector3(9999.0, 0.0, 9999.0)


func _process(delta: float) -> void:
	if not is_ringing:
		_poll_timer += delta
		if _poll_timer < 0.5:
			return
		var dt_poll: float = _poll_timer
		_poll_timer = 0.0
		if _ring_cooldown > 0.0:
			_ring_cooldown = maxf(0.0, _ring_cooldown - dt_poll)
		var night: bool = is_night_window()
		var dist: float = _get_listener_position().distance_to(global_position)
		if not night or dist > 28.0:
			_ring_sfx_timer = 0.0
			if _ring_audio_3d != null and _ring_audio_3d.playing:
				_ring_audio_3d.stop()
			return
		if _ring_cooldown <= 0.0 and dist <= 24.0:
			is_ringing = true
			_ring_sfx_timer = 0.1
	else:
		var night_r: bool = is_night_window()
		var dist_r: float = _get_listener_position().distance_to(global_position)
		if not night_r or dist_r > 28.0:
			is_ringing = false
			_ring_sfx_timer = 0.0
			if _ring_audio_3d != null and _ring_audio_3d.playing:
				_ring_audio_3d.stop()
			return

	if is_ringing:
		_pulse_t += delta * 9.0
		if _booth_light != null:
			_booth_light.light_energy = 1.9 + 0.65 * maxf(0.0, sin(_pulse_t))
		_ring_sfx_timer -= delta
		if _ring_sfx_timer <= 0.0:
			if _ring_audio_3d != null:
				if _ring_audio_3d.stream == null:
					_ring_audio_3d.stream = AudioManager.get_sfx_stream("phone_ring")
				if _ring_audio_3d.stream != null:
					_ring_audio_3d.pitch_scale = randf_range(0.98, 1.03)
					_ring_audio_3d.play()
			_ring_sfx_timer = 3.2


func is_night_window() -> bool:
	var h: float = fposmod(GameState.time_of_day, 24.0)
	return h >= 19.0 or h < 5.0


func force_ring_for_audit() -> void:
	_ring_cooldown = 0.0
	_poll_timer = 0.5
	is_ringing = true
	_ring_sfx_timer = 0.25


func get_interaction_prompt() -> String:
	if is_ringing:
		return "[E] Answer Ringing Payphone"
	if is_night_window():
		return "[E] Pick Up Payphone"
	return "[E] Use Payphone (Daytime Line)"


func interact(_player: Node3D) -> void:
	AudioManager.play_sfx("radio_click", -7.5, 0.96)
	if is_ringing or is_night_window():
		is_ringing = false
		_ring_cooldown = 45.0
		if _ring_audio_3d != null and _ring_audio_3d.playing:
			_ring_audio_3d.stop()
		var contract_active: bool = is_instance_valid(last_contract_item) and not last_contract_item.is_delivered
		if (_call_counter % 2 == 0) and not contract_active:
			_spawn_night_contract()
		else:
			_play_eerie_message()
		_call_counter += 1
	else:
		AudioManager.play_sfx("phone_dial", -9.0, 1.0)
		var tip: String = DAYTIME_TIPS[_day_idx % DAYTIME_TIPS.size()]
		_day_idx += 1
		GameState.show_toast(tip)


func _spawn_night_contract() -> void:
	var world_parent: Node = get_tree().current_scene
	if world_parent == null:
		world_parent = get_parent()
	var item: CargoItem = CARGO_SCENE.instantiate() as CargoItem
	world_parent.add_child(item)
	item.configure(
		contract_item_name,
		contract_item_type,
		contract_weight,
		contract_payout,
		contract_dest_id,
		Vector3(0.46, 0.36, 0.42),
		contract_color
	)
	item.origin_board_id = booth_id
	item.global_position = global_transform * Vector3(0.0, 0.45, 1.35)
	last_contract_item = item
	AudioManager.play_sfx("cash", -9.5, 0.86)
	GameState.show_toast("NIGHT CONTRACT: Deliver '%s' to %s ($%d) — dropped by booth!" % [
		contract_item_name,
		contract_dest_label,
		contract_payout
	])


func _play_eerie_message() -> void:
	AudioManager.play_sfx("static_crackle", -8.0, 0.78)
	last_eerie_message = EERIE_MESSAGES[_eerie_idx % EERIE_MESSAGES.size()]
	_eerie_idx += 1
	GameState.show_toast(last_eerie_message)


func _make_mat(col: Color, rough: float = 0.70, metal: float = 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _add_box(pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _build_booth_visuals() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cs: BoxShape3D = BoxShape3D.new()
	cs.size = Vector3(1.10, 2.35, 1.10)
	col.shape = cs
	col.position = Vector3(0.0, 1.175, 0.0)
	add_child(col)

	var metal_mat: StandardMaterial3D = _make_mat(Color(0.58, 0.62, 0.66), 0.42, 0.45)
	var dark_mat: StandardMaterial3D = _make_mat(Color(0.18, 0.20, 0.24), 0.78)
	var header_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.68, 0.26), 0.42)
	header_mat.emission_enabled = true
	header_mat.emission = Color(1.0, 0.64, 0.24)
	header_mat.emission_energy_multiplier = 1.45

	# Base & roof cap
	_add_box(Vector3(0.0, 0.06, 0.0), Vector3(1.08, 0.12, 1.08), dark_mat)
	_add_box(Vector3(0.0, 2.28, 0.0), Vector3(1.14, 0.20, 1.14), dark_mat)
	_add_box(Vector3(0.0, 2.28, 0.58), Vector3(0.86, 0.14, 0.04), header_mat)

	# Four aluminum corner posts
	for sx: float in [-0.48, 0.48]:
		for sz: float in [-0.48, 0.48]:
			_add_box(Vector3(sx, 1.16, sz), Vector3(0.07, 2.16, 0.07), metal_mat)

	# Tinted transparent glass panes on back & sides (render_priority = 2)
	var glass_mat: StandardMaterial3D = StandardMaterial3D.new()
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.albedo_color = Color(0.66, 0.80, 0.86, 0.24)
	glass_mat.roughness = 0.16
	glass_mat.render_priority = 2
	_add_box(Vector3(0.0, 1.18, -0.48), Vector3(0.90, 1.98, 0.03), glass_mat)
	_add_box(Vector3(-0.48, 1.18, 0.0), Vector3(0.03, 1.98, 0.90), glass_mat)
	_add_box(Vector3(0.48, 1.18, 0.0), Vector3(0.03, 1.98, 0.90), glass_mat)

	# Silver coin-op telephone box + handset + cord
	_add_box(Vector3(0.0, 1.32, -0.34), Vector3(0.32, 0.46, 0.20), _make_mat(Color(0.74, 0.76, 0.80), 0.35, 0.50))
	_add_box(Vector3(-0.18, 1.34, -0.26), Vector3(0.08, 0.24, 0.08), dark_mat)
	_add_box(Vector3(-0.14, 1.06, -0.28), Vector3(0.025, 0.36, 0.025), dark_mat)

	var sign_lbl: Label3D = Label3D.new()
	sign_lbl.text = "PHONE"
	sign_lbl.font_size = 34
	sign_lbl.position = Vector3(0.0, 2.52, 0.0)
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_lbl.modulate = Color(1.0, 0.84, 0.42)
	add_child(sign_lbl)

	_booth_light = OmniLight3D.new()
	_booth_light.name = "PayphoneWarmLight"
	_booth_light.position = Vector3(0.0, 2.02, 0.05)
	_booth_light.light_color = Color(1.0, 0.64, 0.26)
	_booth_light.light_energy = 1.9
	_booth_light.omni_range = 8.5
	_booth_light.shadow_enabled = false
	_booth_light.set_meta("base_energy", 1.9)
	_booth_light.add_to_group("dusk_lights")
	add_child(_booth_light)

	_ring_audio_3d = AudioStreamPlayer3D.new()
	_ring_audio_3d.name = "PayphoneRingAudio3D"
	_ring_audio_3d.position = Vector3(0.0, 1.45, -0.20)
	_ring_audio_3d.bus = "Exterior"
	_ring_audio_3d.unit_size = 5.5
	_ring_audio_3d.max_distance = 28.0
	_ring_audio_3d.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
	_ring_audio_3d.volume_db = -3.0
	_ring_audio_3d.stream = AudioManager.get_sfx_stream("phone_ring")
	add_child(_ring_audio_3d)
