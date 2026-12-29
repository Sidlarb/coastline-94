extends Node

const SAMPLE_RATE: int = 44100
const CASSETTE_SAMPLE_RATE: int = 22050
const AUDIO_PREFS_PATH: String = "user://coastline94_audio.json"
const CUSTOM_MUSIC_DIR: String = "user://music"
const AUDIO_OVERRIDE_RES_DIR: String = "res://assets/audio"
const AUDIO_OVERRIDE_USER_DIR: String = "user://audio_overrides"
const CUSTOM_TAPE_BASE_ID: int = 100
const MIXTAPE94_TRACK_ID: int = 10
const MIXTAPE94_TRACKS: Array[Dictionary] = [
	{"path": "res://assets/audio/radio_custom/custom_01.mp3", "title": "Dönsen Bile - Ferdi Özbeğen"},
	{"path": "res://assets/audio/radio_custom/custom_02.mp3", "title": "Küllenen Aşk - Cengiz Kurtoğlu"},
	{"path": "res://assets/audio/radio_custom/custom_03.mp3", "title": "Müslüm Gürses - Seni Yazdım"}
]

signal radio_changed(label: String)

const DEFAULT_BUS_VOLUMES: Dictionary = {
	"master": 0.85,
	"vehicle": 0.85,
	"radio": 0.80,
	"ambience": 0.85,
	"sfx": 0.90
}

var streams_ready: bool = false
var radio_track: int = 0 # 0 = Off, 1..5 = built-in tapes, 100+ = custom user://music/ tapes

var _bus_volumes: Dictionary = {
	"master": 0.85,
	"vehicle": 0.85,
	"radio": 0.80,
	"ambience": 0.85,
	"sfx": 0.90
}

var _sfx_streams: Dictionary = {}
var _radio_streams: Array[AudioStream] = []
var _custom_tapes: Array[Dictionary] = [] # {"name": String, "stream": AudioStream}
var mixtape94_index: int = 0
var _mixtape94_streams: Array[Dictionary] = [] # {"title": String, "stream": AudioStream}
var _suppress_radio_finished: bool = false

# Engine multi-layer continuous players (Vehicle bus)
var _engine_idle_player: AudioStreamPlayer
var _engine_mid_player: AudioStreamPlayer
var _engine_high_player: AudioStreamPlayer
var _engine_decel_player: AudioStreamPlayer
var _engine_idle_stream: AudioStream

# Road surface & tire continuous players (Vehicle bus)
var _road_asphalt_player: AudioStreamPlayer
var _road_gravel_player: AudioStreamPlayer
var _road_wet_player: AudioStreamPlayer
var _skid_player: AudioStreamPlayer

# Weather & biome continuous players (Ambience bus -> sends to Exterior)
var _wind_player: AudioStreamPlayer
var _rain_player: AudioStreamPlayer
var _amb_ocean_player: AudioStreamPlayer
var _amb_pine_wind_player: AudioStreamPlayer
var _amb_crickets_player: AudioStreamPlayer

# Radio & SFX players
var _radio_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _amb_oneshot_players: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _amb_oneshot_idx: int = 0

# Diegetic 3D players attached to player vehicle
var _car_radio_3d: AudioStreamPlayer3D = null
var _car_engine_3d: AudioStreamPlayer3D = null
var _last_radio_occupied: bool = true

# Bus indices & acoustic low-pass filters
var _exterior_bus_idx: int = -1
var _vehicle_bus_idx: int = -1
var _radio_bus_idx: int = -1
var _ambience_bus_idx: int = -1
var _sfx_bus_idx: int = -1
var _exterior_lpf: AudioEffectLowPassFilter = null
var _radio_lpf: AudioEffectLowPassFilter = null

# Smoothed targets
var _target_idle_db: float = -80.0
var _target_idle_pitch: float = 0.85
var _target_mid_db: float = -80.0
var _target_mid_pitch: float = 0.80
var _target_high_db: float = -80.0
var _target_high_pitch: float = 0.78
var _target_decel_db: float = -80.0
var _target_decel_pitch: float = 0.90
var _target_asphalt_db: float = -80.0
var _target_gravel_db: float = -80.0
var _target_wet_db: float = -80.0
var _target_skid_db: float = -80.0
var _target_wind_db: float = -80.0
var _target_rain_db: float = -80.0
var _target_ocean_db: float = -80.0
var _target_pine_wind_db: float = -80.0
var _target_crickets_db: float = -80.0
var _target_radio_db: float = -8.5
var _target_ext_cutoff: float = 18000.0
var _target_ext_bus_db: float = 0.0
var _target_radio_cutoff: float = 18000.0
var _target_radio_bus_offset_db: float = 0.0
var _storm_wind_floor_db: float = -80.0

# Cooldown timers
var _storm_static_timer: float = 4.0
var _misfire_timer: float = 3.2
var _belt_chirp_timer: float = 8.0
var _exhaust_pop_timer: float = 0.0
var _prev_throttle_audio: float = 0.0
var _seagull_timer: float = 12.0
var _owl_timer: float = 16.0
var _foghorn_timer: float = 20.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_audio_buses()
	if not _is_audit_mode():
		load_audio_settings()
	_apply_all_bus_volumes()

	_engine_idle_player = _make_player(-80.0, "Vehicle")
	_engine_mid_player = _make_player(-80.0, "Vehicle")
	_engine_high_player = _make_player(-80.0, "Vehicle")
	_engine_decel_player = _make_player(-80.0, "Vehicle")

	_road_asphalt_player = _make_player(-80.0, "Vehicle")
	_road_gravel_player = _make_player(-80.0, "Vehicle")
	_road_wet_player = _make_player(-80.0, "Vehicle")
	_skid_player = _make_player(-80.0, "Vehicle")

	_wind_player = _make_player(-80.0, "Ambience")
	_rain_player = _make_player(-80.0, "Ambience")
	_amb_ocean_player = _make_player(-80.0, "Ambience")
	_amb_pine_wind_player = _make_player(-80.0, "Ambience")
	_amb_crickets_player = _make_player(-80.0, "Ambience")

	_radio_player = _make_player(_target_radio_db, "Radio")
	_radio_player.finished.connect(_on_radio_stream_finished)

	for _i: int in range(8):
		_sfx_players.append(_make_player(-6.0, "SFX"))
	for _i: int in range(3):
		_amb_oneshot_players.append(_make_player(-14.0, "Ambience"))

	_build_all_streams()
	_load_mixtape94_tracks()
	reload_custom_tapes()
	streams_ready = true


func _is_audit_mode() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--audit="):
			return true
	return false


func _ensure_bus(bus_name: String, send_to: String) -> int:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		idx = AudioServer.get_bus_count()
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, bus_name)
	if not send_to.is_empty():
		AudioServer.set_bus_send(idx, send_to)
	return idx


func _ensure_bus_lpf(bus_idx: int, initial_cutoff: float) -> AudioEffectLowPassFilter:
	for ei: int in range(AudioServer.get_bus_effect_count(bus_idx)):
		var fx: AudioEffect = AudioServer.get_bus_effect(bus_idx, ei)
		if fx is AudioEffectLowPassFilter:
			return fx as AudioEffectLowPassFilter
	var lpf: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
	lpf.cutoff_hz = initial_cutoff
	lpf.resonance = 0.45
	AudioServer.add_bus_effect(bus_idx, lpf)
	return lpf


func _setup_audio_buses() -> void:
	_exterior_bus_idx = _ensure_bus("Exterior", "Master")
	_vehicle_bus_idx = _ensure_bus("Vehicle", "Master")
	_radio_bus_idx = _ensure_bus("Radio", "Master")
	_ambience_bus_idx = _ensure_bus("Ambience", "Exterior")
	_sfx_bus_idx = _ensure_bus("SFX", "Master")
	_exterior_lpf = _ensure_bus_lpf(_exterior_bus_idx, 18000.0)
	_radio_lpf = _ensure_bus_lpf(_radio_bus_idx, 18000.0)


func _linear_to_bus_db(val: float) -> float:
	var v: float = clampf(val, 0.0, 1.0)
	if v <= 0.005:
		return -80.0
	return linear_to_db(v)


func _apply_all_bus_volumes() -> void:
	AudioServer.set_bus_volume_db(0, _linear_to_bus_db(float(_bus_volumes.get("master", 0.85))))
	if _vehicle_bus_idx >= 0:
		AudioServer.set_bus_volume_db(_vehicle_bus_idx, _linear_to_bus_db(float(_bus_volumes.get("vehicle", 0.85))))
	if _ambience_bus_idx >= 0:
		AudioServer.set_bus_volume_db(_ambience_bus_idx, _linear_to_bus_db(float(_bus_volumes.get("ambience", 0.85))))
	if _sfx_bus_idx >= 0:
		AudioServer.set_bus_volume_db(_sfx_bus_idx, _linear_to_bus_db(float(_bus_volumes.get("sfx", 0.90))))
	_apply_radio_bus_volume()


func _apply_radio_bus_volume() -> void:
	if _radio_bus_idx >= 0:
		var base_db: float = _linear_to_bus_db(float(_bus_volumes.get("radio", 0.80)))
		AudioServer.set_bus_volume_db(_radio_bus_idx, base_db + _target_radio_bus_offset_db if base_db > -79.0 else -80.0)


func set_bus_volume(key: String, linear_val: float, save_now: bool = true) -> void:
	if not _bus_volumes.has(key):
		return
	_bus_volumes[key] = clampf(linear_val, 0.0, 1.0)
	_apply_all_bus_volumes()
	if save_now and not _is_audit_mode():
		save_audio_settings()


func get_bus_volume(key: String) -> float:
	return float(_bus_volumes.get(key, float(DEFAULT_BUS_VOLUMES.get(key, 0.85))))


func reset_audio_defaults() -> void:
	for k: String in DEFAULT_BUS_VOLUMES.keys():
		_bus_volumes[k] = float(DEFAULT_BUS_VOLUMES[k])
	_apply_all_bus_volumes()
	if not _is_audit_mode():
		save_audio_settings()


func save_audio_settings(custom_path: String = "") -> bool:
	if custom_path.is_empty() and _is_audit_mode():
		return false
	var path: String = AUDIO_PREFS_PATH if custom_path.is_empty() else custom_path
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(_bus_volumes, "\t"))
	file.close()
	return true


func load_audio_settings(custom_path: String = "") -> bool:
	var path: String = AUDIO_PREFS_PATH if custom_path.is_empty() else custom_path
	if not FileAccess.file_exists(path):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		return false
	var data: Dictionary = parsed as Dictionary
	for k: String in DEFAULT_BUS_VOLUMES.keys():
		if data.has(k):
			_bus_volumes[k] = clampf(float(data[k]), 0.0, 1.0)
	_apply_all_bus_volumes()
	return true


func _process(delta: float) -> void:
	if not streams_ready:
		return
	var k: float = clampf(delta * 8.5, 0.0, 1.0)
	var k_slow: float = clampf(delta * 3.0, 0.0, 1.0)

	_engine_idle_player.volume_db = lerpf(_engine_idle_player.volume_db, _target_idle_db, k)
	_engine_idle_player.pitch_scale = lerpf(_engine_idle_player.pitch_scale, _target_idle_pitch, k)
	_engine_mid_player.volume_db = lerpf(_engine_mid_player.volume_db, _target_mid_db, k)
	_engine_mid_player.pitch_scale = lerpf(_engine_mid_player.pitch_scale, _target_mid_pitch, k)
	_engine_high_player.volume_db = lerpf(_engine_high_player.volume_db, _target_high_db, k)
	_engine_high_player.pitch_scale = lerpf(_engine_high_player.pitch_scale, _target_high_pitch, k)
	_engine_decel_player.volume_db = lerpf(_engine_decel_player.volume_db, _target_decel_db, k)
	_engine_decel_player.pitch_scale = lerpf(_engine_decel_player.pitch_scale, _target_decel_pitch, k)

	_road_asphalt_player.volume_db = lerpf(_road_asphalt_player.volume_db, _target_asphalt_db, k)
	_road_gravel_player.volume_db = lerpf(_road_gravel_player.volume_db, _target_gravel_db, k)
	_road_wet_player.volume_db = lerpf(_road_wet_player.volume_db, _target_wet_db, k)
	_skid_player.volume_db = lerpf(_skid_player.volume_db, _target_skid_db, k)

	_wind_player.volume_db = lerpf(_wind_player.volume_db, maxf(_target_wind_db, _storm_wind_floor_db), k)
	_rain_player.volume_db = lerpf(_rain_player.volume_db, _target_rain_db, k)
	_amb_ocean_player.volume_db = lerpf(_amb_ocean_player.volume_db, _target_ocean_db, k_slow)
	_amb_pine_wind_player.volume_db = lerpf(_amb_pine_wind_player.volume_db, _target_pine_wind_db, k_slow)
	_amb_crickets_player.volume_db = lerpf(_amb_crickets_player.volume_db, _target_crickets_db, k_slow)

	if _radio_player.playing:
		_radio_player.volume_db = lerpf(_radio_player.volume_db, _target_radio_db, k)
		if not get_tree().paused and GameState.weather_mode == "storm":
			_storm_static_timer -= delta
			if _storm_static_timer <= 0.0:
				play_sfx("static_crackle", -22.0, randf_range(0.88, 1.15))
				_storm_static_timer = randf_range(3.5, 7.5)

	if _exterior_bus_idx >= 0:
		var cur_db: float = AudioServer.get_bus_volume_db(_exterior_bus_idx)
		AudioServer.set_bus_volume_db(_exterior_bus_idx, lerpf(cur_db, _target_ext_bus_db, k))
	if _exterior_lpf != null:
		_exterior_lpf.cutoff_hz = lerpf(_exterior_lpf.cutoff_hz, _target_ext_cutoff, clampf(delta * 10.5, 0.0, 1.0))
	if _radio_lpf != null:
		_radio_lpf.cutoff_hz = lerpf(_radio_lpf.cutoff_hz, _target_radio_cutoff, clampf(delta * 10.0, 0.0, 1.0))


func _make_player(initial_db: float, bus_name: String = "Master") -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.volume_db = initial_db
	p.bus = bus_name
	add_child(p)
	return p


func _load_external_audio_file(full_path: String) -> AudioStream:
	var lower: String = full_path.to_lower()
	if lower.ends_with(".ogg"):
		var ogg: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_file(full_path)
		if ogg != null:
			ogg.loop = true
			return ogg
	elif lower.ends_with(".mp3"):
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(full_path)
		if not bytes.is_empty():
			var mp3: AudioStreamMP3 = AudioStreamMP3.new()
			mp3.data = bytes
			mp3.loop = true
			return mp3
	elif lower.ends_with(".wav"):
		var wav: AudioStreamWAV = AudioStreamWAV.load_from_file(full_path)
		if wav != null:
			return wav
	return null


func _load_or_gen(override_name: String, fallback: AudioStream) -> AudioStream:
	for ext: String in [".ogg", ".wav", ".mp3"]:
		var res_path: String = AUDIO_OVERRIDE_RES_DIR.path_join(override_name + ext)
		if ResourceLoader.exists(res_path):
			var loaded: Resource = ResourceLoader.load(res_path)
			if loaded is AudioStream:
				return loaded as AudioStream
		var user_path: String = AUDIO_OVERRIDE_USER_DIR.path_join(override_name + ext)
		if FileAccess.file_exists(user_path):
			var ext_stream: AudioStream = _load_external_audio_file(user_path)
			if ext_stream != null:
				return ext_stream
	return fallback


func get_custom_music_dir() -> String:
	var abs_path: String = ProjectSettings.globalize_path(CUSTOM_MUSIC_DIR)
	if not DirAccess.dir_exists_absolute(abs_path):
		DirAccess.make_dir_recursive_absolute(abs_path)
	return abs_path


func reload_custom_tapes() -> int:
	_custom_tapes.clear()
	var dir_path: String = get_custom_music_dir()
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return 0
	var files: PackedStringArray = dir.get_files()
	var sorted_files: Array[String] = []
	for fname: String in files:
		var lower: String = fname.to_lower()
		if lower.ends_with(".ogg") or lower.ends_with(".mp3") or lower.ends_with(".wav"):
			sorted_files.append(fname)
	sorted_files.sort()
	for fname: String in sorted_files:
		var full_path: String = dir_path.path_join(fname)
		var stream: AudioStream = _load_external_audio_file(full_path)
		if stream != null:
			if stream is AudioStreamWAV:
				var wav_s: AudioStreamWAV = stream as AudioStreamWAV
				wav_s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			var clean_name: String = fname.get_basename().replace("_", " ").replace("-", " ")
			_custom_tapes.append({"name": clean_name, "stream": stream})
	return _custom_tapes.size()


func get_custom_tape_count() -> int:
	return _custom_tapes.size()


func _build_all_streams() -> void:
	_engine_idle_stream = _load_or_gen("engine_idle", _gen_engine_idle_loop())
	_engine_idle_player.stream = _engine_idle_stream
	_engine_mid_player.stream = _load_or_gen("engine_mid", _gen_engine_mid_loop())
	_engine_high_player.stream = _load_or_gen("engine_high", _gen_engine_high_loop())
	_engine_decel_player.stream = _load_or_gen("engine_decel", _gen_engine_decel_loop())

	_road_asphalt_player.stream = _load_or_gen("road_asphalt", _gen_road_asphalt_loop())
	_road_gravel_player.stream = _load_or_gen("road_gravel", _gen_road_gravel_loop())
	_road_wet_player.stream = _load_or_gen("road_wet", _gen_road_wet_loop())
	_skid_player.stream = _load_or_gen("skid", _gen_skid_loop())

	_wind_player.stream = _load_or_gen("wind", _gen_wind_loop())
	_rain_player.stream = _load_or_gen("rain", _gen_rain_loop())
	_amb_ocean_player.stream = _load_or_gen("amb_ocean", _gen_ocean_loop())
	_amb_pine_wind_player.stream = _load_or_gen("amb_pine_wind", _gen_pine_wind_loop())
	_amb_crickets_player.stream = _load_or_gen("amb_crickets", _gen_crickets_loop())

	_engine_idle_player.play()
	_engine_mid_player.play()
	_engine_high_player.play()
	_engine_decel_player.play()
	_road_asphalt_player.play()
	_road_gravel_player.play()
	_road_wet_player.play()
	_skid_player.play()
	_wind_player.play()
	_rain_player.play()
	_amb_ocean_player.play()
	_amb_pine_wind_player.play()
	_amb_crickets_player.play()

	_radio_streams = [
		_load_or_gen("tape_aegean", _gen_cassette_aegean()),
		_load_or_gen("tape_pinecrest", _gen_cassette_pinecrest()),
		_load_or_gen("tape_highway94", _gen_cassette_highway94()),
		_load_or_gen("tape_harbor", _gen_cassette_harbor()),
		_load_or_gen("tape_midnight", _gen_cassette_midnight_static())
	]

	_sfx_streams = {
		"door": _load_or_gen("door", _gen_door_latch_sfx()),
		"ignition": _load_or_gen("ignition", _gen_ignition_sfx()),
		"gear_shift": _load_or_gen("gear_shift", _gen_gear_shift_sfx()),
		"box_pickup": _load_or_gen("box_pickup", _gen_thud_sfx(0.11, 195.0, 108.0, 0.18)),
		"box_drop": _load_or_gen("box_drop", _gen_thud_sfx(0.15, 148.0, 58.0, 0.28)),
		"cash": _load_or_gen("cash", _gen_chime_sfx([659.25, 880.0, 1174.66], 0.085)),
		"wrench": _load_or_gen("wrench", _gen_chime_sfx([920.0, 1380.0], 0.065)),
		"bump": _load_or_gen("bump", _gen_thud_sfx(0.24, 98.0, 30.0, 0.46)),
		"radio_click": _load_or_gen("radio_click", _gen_click_sfx(0.045, 780.0, 340.0)),
		"wiper": _load_or_gen("wiper", _gen_click_sfx(0.08, 220.0, 140.0)),
		"sip": _load_or_gen("sip", _gen_chime_sfx([440.0, 554.37], 0.07)),
		"lighter": _load_or_gen("lighter", _gen_lighter_sfx()),
		"puff": _load_or_gen("puff", _gen_noise_burst_sfx(0.28, 0.80, 0.22)),
		"glug": _load_or_gen("glug", _gen_glug_sfx()),
		"blinker": _load_or_gen("blinker", _gen_click_sfx(0.032, 920.0, 520.0)),
		"sputter": _load_or_gen("sputter", _gen_sputter_sfx()),
		"thunder": _load_or_gen("thunder", _gen_thunder_sfx()),
		"wash_spray": _load_or_gen("wash_spray", _gen_noise_burst_sfx(0.52, 0.44, 0.28)),
		"static_crackle": _load_or_gen("static_crackle", _gen_noise_burst_sfx(0.18, 0.16, 0.18)),
		"phone_ring": _load_or_gen("phone_ring", _gen_phone_ring_sfx()),
		"phone_dial": _load_or_gen("phone_dial", _gen_phone_dial_sfx()),
		"water_splash": _load_or_gen("water_splash", _gen_noise_burst_sfx(0.36, 0.60, 0.34)),
		"tv_hum": _load_or_gen("tv_hum", _gen_tv_hum_sfx()),
		"horn_short": _load_or_gen("horn_short", _gen_horn_sfx(0.28)),
		"horn_long": _load_or_gen("horn_long", _gen_horn_sfx(0.95)),
		"handbrake_pull": _load_or_gen("handbrake_pull", _gen_handbrake_pull_sfx()),
		"handbrake_release": _load_or_gen("handbrake_release", _gen_handbrake_release_sfx()),
		# Pack 8 additions
		"suspension_thump": _load_or_gen("suspension_thump", _gen_suspension_thump_sfx()),
		"belt_chirp": _load_or_gen("belt_chirp", _gen_belt_chirp_sfx()),
		"cassette_insert": _load_or_gen("cassette_insert", _gen_cassette_insert_sfx()),
		"cassette_eject": _load_or_gen("cassette_eject", _gen_cassette_eject_sfx()),
		"radio_tune_static": _load_or_gen("radio_tune_static", _gen_radio_tune_static_sfx()),
		"step_asphalt": _load_or_gen("step_asphalt", _gen_footstep_sfx("asphalt")),
		"step_dirt": _load_or_gen("step_dirt", _gen_footstep_sfx("dirt")),
		"step_wood": _load_or_gen("step_wood", _gen_footstep_sfx("wood")),
		"seagull": _load_or_gen("seagull", _gen_seagull_sfx()),
		"owl": _load_or_gen("owl", _gen_owl_sfx()),
		"foghorn": _load_or_gen("foghorn", _gen_foghorn_sfx()),
		"hum_fluorescent": _load_or_gen("hum_fluorescent", _gen_hum_fluorescent_loop()),
		"hum_cooler": _load_or_gen("hum_cooler", _gen_hum_cooler_loop()),
		"diner_ambience": _load_or_gen("diner_ambience", _gen_diner_ambience_loop()),
		"dock_water": _load_or_gen("dock_water", _gen_dock_water_loop())
	}


func register_car_radio_player(p3d: AudioStreamPlayer3D) -> void:
	if _car_radio_3d == p3d:
		return
	if _car_radio_3d != null and is_instance_valid(_car_radio_3d):
		if _car_radio_3d.finished.is_connected(_on_radio_stream_finished):
			_car_radio_3d.finished.disconnect(_on_radio_stream_finished)
		if _car_radio_3d.playing:
			_suppress_radio_finished = true
			_car_radio_3d.stop()
			_suppress_radio_finished = false
	_car_radio_3d = p3d
	if _car_radio_3d != null:
		_car_radio_3d.bus = "Radio"
		if not _car_radio_3d.finished.is_connected(_on_radio_stream_finished):
			_car_radio_3d.finished.connect(_on_radio_stream_finished)


func register_car_engine_player(p3d: AudioStreamPlayer3D) -> void:
	_car_engine_3d = p3d
	if _car_engine_3d != null:
		_car_engine_3d.bus = "Vehicle"
		if streams_ready and _engine_idle_stream != null:
			_car_engine_3d.stream = _engine_idle_stream


func update_vehicle_audio(
	is_occupied: bool,
	speed_kmh: float,
	throttle: float,
	_gear: int,
	slip_intensity: float,
	on_dirt: bool,
	engine_rpm: float = 850.0,
	redline_rpm: float = 6000.0,
	engine_condition: float = 100.0,
	is_wet: bool = false,
	has_fuel: bool = true,
	exhaust_level: int = 1
) -> void:
	if not streams_ready:
		return

	var has_sport_exhaust: bool = exhaust_level >= 2

	if not is_occupied:
		_target_idle_db = -80.0
		_target_mid_db = -80.0
		_target_high_db = -80.0
		_target_decel_db = -80.0
		_target_asphalt_db = -80.0
		_target_gravel_db = -80.0
		_target_wet_db = -80.0
		_target_skid_db = -80.0
		_target_wind_db = -80.0
		_target_radio_db = -7.0 if radio_track == MIXTAPE94_TRACK_ID else -8.5
		if _car_engine_3d != null and is_instance_valid(_car_engine_3d):
			if has_fuel:
				if _car_engine_3d.stream == null:
					_car_engine_3d.stream = _engine_idle_stream
				if not _car_engine_3d.playing:
					_car_engine_3d.play()
				_car_engine_3d.volume_db = -15.5 if has_sport_exhaust else -17.5
				_car_engine_3d.pitch_scale = 0.82 if has_sport_exhaust else 0.88
			elif _car_engine_3d.playing:
				_car_engine_3d.stop()
		_prev_throttle_audio = 0.0
		return

	if _car_engine_3d != null and is_instance_valid(_car_engine_3d) and _car_engine_3d.playing:
		_car_engine_3d.stop()

	_target_radio_db = -7.0 if radio_track == MIXTAPE94_TRACK_ID else -8.5

	if _exhaust_pop_timer > 0.0:
		_exhaust_pop_timer = maxf(0.0, _exhaust_pop_timer - get_process_delta_time())

	if not has_fuel:
		_target_idle_db = -80.0
		_target_mid_db = -80.0
		_target_high_db = -80.0
		_target_decel_db = -80.0
		_prev_throttle_audio = 0.0
	else:
		var rpm: float = clampf(engine_rpm, 780.0, maxf(redline_rpm, 4000.0))
		var rpm_norm: float = clampf((rpm - 850.0) / maxf(redline_rpm - 850.0, 1000.0), 0.0, 1.0)
		var load_abs: float = absf(throttle)

		# Smooth 4-band crossfade: warm 90s estate wagon character (throatier with sport exhaust)
		var w_idle: float = clampf(1.0 - smoothstep(1350.0, 2650.0, rpm), 0.0, 1.0)
		var w_mid: float = smoothstep(1150.0, 2150.0, rpm) * (1.0 - smoothstep(3850.0, 5200.0, rpm))
		var w_high: float = smoothstep(3100.0, 4950.0, rpm)
		var decel_rpm_min: float = 1750.0 if has_sport_exhaust else 2100.0
		var decel_spd_min: float = 14.0 if has_sport_exhaust else 18.0
		var is_decel: bool = load_abs < 0.12 and rpm > decel_rpm_min and speed_kmh > decel_spd_min
		var w_decel: float = clampf((rpm - (decel_rpm_min - 100.0)) / 2200.0, 0.0, 1.0) if is_decel else 0.0

		_target_idle_pitch = clampf(0.84 + (rpm - 850.0) / 2800.0, 0.78, 1.48) * (0.94 if has_sport_exhaust else 1.0)
		_target_mid_pitch = clampf(0.68 + rpm_norm * 0.96, 0.64, 1.72) * (0.96 if has_sport_exhaust else 1.0)
		_target_high_pitch = clampf(0.68 + rpm_norm * 0.88, 0.64, 1.62) * (0.97 if has_sport_exhaust else 1.0)
		_target_decel_pitch = clampf(0.76 + rpm_norm * 0.62, 0.72, 1.45)

		_target_idle_db = lerpf(-80.0, -14.5 + load_abs * 2.5 + (1.8 if has_sport_exhaust else 0.0), w_idle) if w_idle > 0.02 else -80.0
		_target_mid_db = lerpf(-80.0, -13.0 + load_abs * 5.2 + (2.8 if has_sport_exhaust else 0.0), w_mid) if w_mid > 0.02 else -80.0
		_target_high_db = lerpf(-80.0, -13.5 + load_abs * 5.8 + (3.6 if has_sport_exhaust else 0.0), w_high) if w_high > 0.02 else -80.0
		_target_decel_db = lerpf(-28.0, -12.0 + (3.8 if has_sport_exhaust else 0.0), w_decel) if w_decel > 0.02 else -80.0

		if has_sport_exhaust and not get_tree().paused and _prev_throttle_audio > 0.45 and load_abs < 0.12 and rpm > 2600.0 and _exhaust_pop_timer <= 0.0:
			play_sfx("sputter", -16.5, randf_range(0.66, 0.78))
			_exhaust_pop_timer = 2.4
		_prev_throttle_audio = load_abs

		# Worn engine cough & subtle fan-belt chirp when condition < 45%
		if not get_tree().paused and engine_condition < 45.0:
			var wear_t: float = clampf((45.0 - engine_condition) / 35.0, 0.0, 1.0)
			_misfire_timer -= get_process_delta_time()
			if _misfire_timer <= 0.0:
				play_sfx("sputter", lerpf(-16.0, -9.5, wear_t), randf_range(0.86, 1.12))
				_misfire_timer = lerpf(7.5, 2.8, wear_t) + randf_range(-0.6, 1.1)
			if speed_kmh > 8.0:
				_belt_chirp_timer -= get_process_delta_time()
				if _belt_chirp_timer <= 0.0:
					play_sfx("belt_chirp", lerpf(-22.0, -15.0, wear_t), randf_range(0.92, 1.16))
					_belt_chirp_timer = lerpf(16.0, 6.5, wear_t) + randf_range(-1.0, 2.0)

	# Road surface layers
	var speed_norm_road: float = clampf((speed_kmh - 10.0) / 88.0, 0.0, 1.0)
	if not on_dirt and speed_kmh > 8.0:
		_target_asphalt_db = lerpf(-34.0, -14.0, speed_norm_road)
	else:
		_target_asphalt_db = -80.0

	if on_dirt and speed_kmh > 5.0:
		_target_gravel_db = lerpf(-32.0, -12.0, clampf(speed_kmh / 58.0, 0.0, 1.0))
	else:
		_target_gravel_db = -80.0

	if is_wet and speed_kmh > 10.0:
		_target_wet_db = lerpf(-33.0, -14.5, clampf((speed_kmh - 10.0) / 72.0, 0.0, 1.0))
	else:
		_target_wet_db = -80.0

	var wind_factor: float = clampf((speed_kmh - 14.0) / 86.0, 0.0, 1.0)
	_target_wind_db = lerpf(-50.0, -14.0, wind_factor) if wind_factor > 0.01 else -80.0

	var skid_level: float = clampf(slip_intensity, 0.0, 1.0)
	_target_skid_db = lerpf(-40.0, -13.0, skid_level) if skid_level > 0.06 else -80.0


func update_biome_ambience(listener_pos: Vector3, time_of_day: float, weather_mode: String, autumn_weight: float) -> void:
	if not streams_ready:
		return
	var h: float = fposmod(time_of_day, 24.0)
	var is_night: bool = (h >= 19.5 or h < 5.5)
	var is_day: bool = (h >= 6.5 and h < 18.5)
	var is_storm: bool = weather_mode == "storm"
	var is_rain: bool = weather_mode == "rain" or is_storm

	# Ocean surf: rich along Aegean shore, fades softly up Pinecrest ridge
	var coastal_t: float = 1.0 - smoothstep(12.0, 28.0, maxf(0.0, listener_pos.y))
	_target_ocean_db = lerpf(-80.0, -14.0 if not is_storm else -10.5, coastal_t) if coastal_t > 0.03 else -80.0

	# Pine needles & highland wind
	var highland_t: float = clampf(maxf(autumn_weight, smoothstep(10.0, 26.0, maxf(0.0, listener_pos.y))), 0.0, 1.0)
	var mist_boost: float = 3.5 if weather_mode == "mist" else (5.5 if is_storm else 0.0)
	_target_pine_wind_db = lerpf(-28.0, -15.5, highland_t) + mist_boost

	# Nighttime cricket chorus (softened when raining)
	if is_night:
		var night_target: float = -29.0 if is_rain else lerpf(-18.5, -21.5, highland_t * 0.4)
		_target_crickets_db = night_target
	else:
		_target_crickets_db = -80.0

	if get_tree().paused:
		return

	var dt: float = get_process_delta_time()
	# Seagulls: sunlit Aegean coast
	if is_day and coastal_t > 0.45 and not is_rain:
		_seagull_timer -= dt
		if _seagull_timer <= 0.0:
			play_amb_oneshot("seagull", randf_range(-20.0, -14.5), randf_range(0.90, 1.12))
			_seagull_timer = randf_range(14.0, 28.0)

	# Distant owl: Twin Peaks highland dusk & night
	if (h >= 20.5 or h < 5.0) and highland_t > 0.30 and not is_storm:
		_owl_timer -= dt
		if _owl_timer <= 0.0:
			play_amb_oneshot("owl", randf_range(-21.0, -15.5), randf_range(0.92, 1.08))
			_owl_timer = randf_range(18.0, 36.0)

	# Melancholic distant harbor foghorn
	var near_harbor: bool = listener_pos.distance_to(Vector3(-390.0, listener_pos.y, -420.0)) < 260.0
	var near_lighthouse: bool = listener_pos.distance_to(Vector3(-220.0, listener_pos.y, -1080.0)) < 260.0
	if near_harbor or near_lighthouse or (coastal_t > 0.55 and (weather_mode == "mist" or is_storm)):
		_foghorn_timer -= dt
		if _foghorn_timer <= 0.0:
			play_amb_oneshot("foghorn", randf_range(-22.0, -16.0), randf_range(0.94, 1.04))
			_foghorn_timer = randf_range(26.0, 48.0)


func update_radio_acoustics(is_occupied: bool, door_openness: float) -> void:
	var op: float = clampf(door_openness, 0.0, 1.0)
	if is_occupied:
		_target_radio_cutoff = 18000.0
		_target_radio_bus_offset_db = 0.0
	else:
		_target_radio_cutoff = lerpf(1250.0, 16500.0, op * op)
		_target_radio_bus_offset_db = lerpf(-6.0, 0.0, op)
	_apply_radio_bus_volume()

	if not streams_ready or radio_track == 0:
		if _car_radio_3d != null and is_instance_valid(_car_radio_3d) and _car_radio_3d.playing:
			_car_radio_3d.stop()
		_last_radio_occupied = is_occupied
		return

	var active_stream: AudioStream = _get_stream_for_track(radio_track)
	if active_stream == null:
		return

	if is_occupied != _last_radio_occupied:
		var pos_sec: float = 0.0
		_suppress_radio_finished = true
		if _last_radio_occupied and _radio_player.playing:
			pos_sec = _radio_player.get_playback_position()
			_radio_player.stop()
		elif not _last_radio_occupied and _car_radio_3d != null and is_instance_valid(_car_radio_3d) and _car_radio_3d.playing:
			pos_sec = _car_radio_3d.get_playback_position()
			_car_radio_3d.stop()
		_suppress_radio_finished = false
		_last_radio_occupied = is_occupied
		if is_occupied:
			_radio_player.stream = active_stream
			_radio_player.volume_db = _target_radio_db
			_radio_player.play(pos_sec)
		elif _car_radio_3d != null and is_instance_valid(_car_radio_3d):
			_car_radio_3d.stream = active_stream
			_car_radio_3d.volume_db = -3.0 if radio_track == MIXTAPE94_TRACK_ID else -3.5
			_car_radio_3d.play(pos_sec)
	else:
		if is_occupied:
			if not _radio_player.playing:
				_radio_player.stream = active_stream
				_radio_player.volume_db = _target_radio_db
				_radio_player.play()
		elif _car_radio_3d != null and is_instance_valid(_car_radio_3d) and not _car_radio_3d.playing:
			_car_radio_3d.stream = active_stream
			_car_radio_3d.volume_db = -3.0 if radio_track == MIXTAPE94_TRACK_ID else -3.5
			_car_radio_3d.play()


func play_sfx(sfx_name: String, volume_db: float = -6.0, pitch_scale: float = 1.0) -> void:
	if not streams_ready or not _sfx_streams.has(sfx_name):
		return
	var player: AudioStreamPlayer = _sfx_players[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	player.stream = _sfx_streams[sfx_name] as AudioStream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()


func play_amb_oneshot(sfx_name: String, volume_db: float = -16.0, pitch_scale: float = 1.0) -> void:
	if not streams_ready or not _sfx_streams.has(sfx_name):
		return
	var player: AudioStreamPlayer = _amb_oneshot_players[_amb_oneshot_idx]
	_amb_oneshot_idx = (_amb_oneshot_idx + 1) % _amb_oneshot_players.size()
	player.stream = _sfx_streams[sfx_name] as AudioStream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()


func get_sfx_stream(sfx_name: String) -> AudioStream:
	if not streams_ready or not _sfx_streams.has(sfx_name):
		return null
	return _sfx_streams[sfx_name] as AudioStream


func update_cabin_acoustics(openness: float) -> void:
	var op: float = clampf(openness, 0.0, 1.0)
	_target_ext_cutoff = lerpf(1150.0, 18000.0, op * op)
	_target_ext_bus_db = lerpf(-4.8, 0.0, op)


func get_exterior_cutoff_hz() -> float:
	if _exterior_lpf != null:
		return _exterior_lpf.cutoff_hz
	return 18000.0


func get_radio_cutoff_hz() -> float:
	if _radio_lpf != null:
		return _radio_lpf.cutoff_hz
	return 18000.0


func update_weather_audio(weather_or_raining: Variant, is_occupied: bool) -> void:
	if not streams_ready:
		return
	var mode: String = "sunny"
	if weather_or_raining is bool:
		mode = "rain" if bool(weather_or_raining) else "sunny"
	else:
		mode = str(weather_or_raining)
	match mode:
		"storm":
			_target_rain_db = -12.0 if is_occupied else -8.5
			_storm_wind_floor_db = -23.0 if is_occupied else -18.5
		"rain":
			_target_rain_db = -15.5 if is_occupied else -11.5
			_storm_wind_floor_db = -80.0
		_:
			_target_rain_db = -80.0
			_storm_wind_floor_db = -80.0


func _load_mixtape94_tracks() -> int:
	_mixtape94_streams.clear()
	for entry: Dictionary in MIXTAPE94_TRACKS:
		var path: String = str(entry["path"])
		if not ResourceLoader.exists(path):
			push_warning("Mixtape '94 track missing: %s" % path)
			continue
		var res: Resource = ResourceLoader.load(path)
		if res is AudioStream:
			var stream: AudioStream = (res as AudioStream).duplicate() as AudioStream
			if stream is AudioStreamMP3:
				(stream as AudioStreamMP3).loop = false
			elif stream is AudioStreamOggVorbis:
				(stream as AudioStreamOggVorbis).loop = false
			_mixtape94_streams.append({
				"title": str(entry["title"]),
				"path": path,
				"stream": stream
			})
	return _mixtape94_streams.size()


func is_mixtape94_active() -> bool:
	return radio_track == MIXTAPE94_TRACK_ID and not _mixtape94_streams.is_empty()


func get_mixtape94_track_count() -> int:
	return _mixtape94_streams.size()


func get_mixtape94_current_title() -> String:
	if _mixtape94_streams.is_empty():
		return ""
	var idx: int = clampi(mixtape94_index, 0, _mixtape94_streams.size() - 1)
	return str((_mixtape94_streams[idx] as Dictionary)["title"])


func _on_radio_stream_finished() -> void:
	if _suppress_radio_finished or radio_track != MIXTAPE94_TRACK_ID or _mixtape94_streams.is_empty():
		return
	advance_mixtape94_track(false)


func advance_mixtape94_track(play_click: bool = false) -> String:
	if _mixtape94_streams.is_empty():
		return get_current_radio_label()
	mixtape94_index = (mixtape94_index + 1) % _mixtape94_streams.size()
	if play_click:
		play_sfx("radio_click", -8.0, 1.06)
	var stream: AudioStream = _get_stream_for_track(MIXTAPE94_TRACK_ID)
	_suppress_radio_finished = true
	_radio_player.stop()
	if _car_radio_3d != null and is_instance_valid(_car_radio_3d):
		_car_radio_3d.stop()
	_suppress_radio_finished = false
	_target_radio_db = -7.0
	_last_radio_occupied = GameState.is_driving
	if GameState.is_driving or _car_radio_3d == null or not is_instance_valid(_car_radio_3d):
		_radio_player.stream = stream
		_radio_player.volume_db = _target_radio_db
		_radio_player.play()
	else:
		_car_radio_3d.stream = stream
		_car_radio_3d.volume_db = -3.0
		_car_radio_3d.play()
	var lbl: String = get_current_radio_label()
	radio_changed.emit(lbl)
	if not play_click:
		GameState.show_toast("♪ %s" % lbl)
	return lbl


func next_radio_track() -> String:
	if is_mixtape94_active():
		return advance_mixtape94_track(true)
	return cycle_radio()


func _get_playlist() -> Array[int]:
	var playlist: Array[int] = [0]
	if not _mixtape94_streams.is_empty() and not _is_audit_mode():
		playlist.append(MIXTAPE94_TRACK_ID)
	for t_id: int in GameState.unlocked_cassettes:
		if t_id >= 1 and t_id <= _radio_streams.size():
			playlist.append(t_id)
	for ci: int in range(_custom_tapes.size()):
		playlist.append(CUSTOM_TAPE_BASE_ID + ci)
	return playlist


func _get_stream_for_track(track_id: int) -> AudioStream:
	if track_id == MIXTAPE94_TRACK_ID:
		if _mixtape94_streams.is_empty():
			return null
		var idx: int = clampi(mixtape94_index, 0, _mixtape94_streams.size() - 1)
		return (_mixtape94_streams[idx] as Dictionary)["stream"] as AudioStream
	if track_id >= 1 and track_id <= _radio_streams.size():
		return _radio_streams[track_id - 1]
	var ci: int = track_id - CUSTOM_TAPE_BASE_ID
	if ci >= 0 and ci < _custom_tapes.size():
		return (_custom_tapes[ci] as Dictionary)["stream"] as AudioStream
	return null


func get_current_radio_label() -> String:
	if radio_track == 0:
		return "Off"
	if radio_track == MIXTAPE94_TRACK_ID:
		return "Mixtape '94 — %s" % get_mixtape94_current_title()
	match radio_track:
		1:
			return "Tape 1: Aegean Sunset"
		2:
			return "Tape 2: Pinecrest Mist"
		3:
			return "Tape 3: Highway '94"
		4:
			return "Tape 4: Harbor Twilight"
		5:
			return "Tape 5: Late Night Static"
		_:
			var ci: int = radio_track - CUSTOM_TAPE_BASE_ID
			if ci >= 0 and ci < _custom_tapes.size():
				return "Mixtape: %s" % str((_custom_tapes[ci] as Dictionary)["name"])
			return "Tape %d" % radio_track


func set_radio_track(track_id: int, play_sfx_clicks: bool = false) -> String:
	var prev_track: int = radio_track
	if track_id == 0 or _get_stream_for_track(track_id) == null:
		radio_track = 0
		_suppress_radio_finished = true
		_radio_player.stop()
		if _car_radio_3d != null and is_instance_valid(_car_radio_3d):
			_car_radio_3d.stop()
		_suppress_radio_finished = false
		if play_sfx_clicks and prev_track != 0:
			play_sfx("cassette_eject", -7.5, 1.0)
		radio_changed.emit("Off")
		return "Radio Off"

	radio_track = track_id
	_target_radio_db = -7.0 if radio_track == MIXTAPE94_TRACK_ID else -8.5
	var stream: AudioStream = _get_stream_for_track(radio_track)
	if play_sfx_clicks:
		play_sfx("cassette_insert", -7.5, 1.0)
		play_sfx("radio_tune_static", -12.0, randf_range(0.92, 1.08))

	_suppress_radio_finished = true
	_radio_player.stop()
	if _car_radio_3d != null and is_instance_valid(_car_radio_3d):
		_car_radio_3d.stop()
	_suppress_radio_finished = false

	_last_radio_occupied = GameState.is_driving
	if GameState.is_driving:
		_radio_player.stream = stream
		_radio_player.volume_db = _target_radio_db
		_radio_player.play()
	elif _car_radio_3d != null and is_instance_valid(_car_radio_3d):
		_car_radio_3d.stream = stream
		_car_radio_3d.volume_db = -3.0 if radio_track == MIXTAPE94_TRACK_ID else -3.5
		_car_radio_3d.play()
	else:
		_radio_player.stream = stream
		_radio_player.volume_db = _target_radio_db
		_radio_player.play()
	var lbl: String = get_current_radio_label()
	radio_changed.emit(lbl)
	return lbl


func cycle_radio() -> String:
	var playlist: Array[int] = _get_playlist()
	var cur_idx: int = playlist.find(radio_track)
	var next_idx: int = (cur_idx + 1) % playlist.size()
	var next_track: int = playlist[next_idx]
	return set_radio_track(next_track, true)


func get_audio_debug_state() -> Dictionary:
	var buses: Array[String] = []
	for bi: int in range(AudioServer.get_bus_count()):
		buses.append(AudioServer.get_bus_name(bi))
	return {
		"buses": buses,
		"radio_track": radio_track,
		"radio_3d_playing": _car_radio_3d != null and is_instance_valid(_car_radio_3d) and _car_radio_3d.playing,
		"radio_2d_playing": _radio_player != null and _radio_player.playing,
		"radio_lpf_hz": get_radio_cutoff_hz(),
		"exterior_lpf_hz": get_exterior_cutoff_hz(),
		"engine": {
			"idle_db": _target_idle_db,
			"mid_db": _target_mid_db,
			"high_db": _target_high_db,
			"decel_db": _target_decel_db
		},
		"road": {
			"asphalt_db": _target_asphalt_db,
			"gravel_db": _target_gravel_db,
			"wet_db": _target_wet_db,
			"skid_db": _target_skid_db
		},
		"biome": {
			"ocean_db": _target_ocean_db,
			"pine_wind_db": _target_pine_wind_db,
			"crickets_db": _target_crickets_db
		}
	}


func _pack_wav(samples: PackedFloat32Array, loop: bool, mix_rate: int = SAMPLE_RATE) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples.size() * 2)
	for i: int in range(samples.size()):
		var v: int = clampi(int(round(clampf(samples[i], -0.98, 0.98) * 32767.0)), -32768, 32767)
		data.encode_s16(i * 2, v)
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


# ==============================================================================
# 8A: 44.1 kHz Multi-Layer 90s Station Wagon Engine & Road Surface Loops
# ==============================================================================

func _gen_engine_idle_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2401
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f: float = 36.0
		var lope: float = 0.86 + 0.14 * sin(TAU * 9.0 * t)
		var body: float = 0.52 * sin(TAU * f * t) + 0.28 * sin(TAU * (f * 2.0) * t + 0.25) + 0.14 * sin(TAU * (f * 3.0) * t + 0.7)
		var valve_tick: float = maxf(0.0, sin(TAU * 18.0 * t)) * 0.06 * sin(TAU * 420.0 * t)
		lp = lp * 0.92 + rng.randf_range(-1.0, 1.0) * 0.08
		samples[i] = tanh((body * lope + valve_tick + lp * 0.14) * 1.25) * 0.44
	return _pack_wav(samples, true, SAMPLE_RATE)


func _gen_engine_mid_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2402
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f: float = 68.0
		var rumble: float = 0.88 + 0.12 * sin(TAU * 17.0 * t)
		var tone: float = 0.44 * sin(TAU * f * t) + 0.30 * sin(TAU * (f * 2.0) * t + 0.4) + 0.18 * sin(TAU * (f * 3.0) * t + 0.85) + 0.09 * sin(TAU * (f * 4.0) * t)
		lp = lp * 0.86 + rng.randf_range(-1.0, 1.0) * 0.14
		samples[i] = tanh((tone * rumble + lp * 0.22) * 1.38) * 0.46
	return _pack_wav(samples, true, SAMPLE_RATE)


func _gen_engine_high_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2403
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f: float = 110.0
		var bark: float = 0.40 * sin(TAU * f * t) + 0.32 * sin(TAU * (f * 2.0) * t + 0.3) + 0.22 * sin(TAU * (f * 3.0) * t + 1.0) + 0.10 * sin(TAU * (f * 5.0) * t)
		lp = lp * 0.78 + rng.randf_range(-1.0, 1.0) * 0.22
		samples[i] = tanh((bark + lp * 0.26) * 1.45) * 0.42
	return _pack_wav(samples, true, SAMPLE_RATE)


func _gen_engine_decel_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2404
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f: float = 52.0
		var burble: float = 0.68 + 0.32 * sin(TAU * 11.0 * t) * sin(TAU * 3.0 * t)
		var pop: float = 0.0
		if rng.randf() < 0.0018:
			pop = rng.randf_range(-0.32, 0.32)
		var tone: float = 0.48 * sin(TAU * f * t) + 0.24 * sin(TAU * (f * 1.5) * t + 0.5)
		lp = lp * 0.90 + rng.randf_range(-1.0, 1.0) * 0.10
		samples[i] = tanh((tone * burble + lp * 0.24 + pop) * 1.25) * 0.44
	return _pack_wav(samples, true, SAMPLE_RATE)


func _gen_road_asphalt_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE * 2
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3101
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.95 + w * 0.05
		var hum: float = sin(TAU * 72.0 * t) * 0.08 + sin(TAU * 144.0 * t) * 0.04
		var seam: float = 0.05 * sin(TAU * 2.5 * t) * sin(TAU * 58.0 * t)
		samples[i] = clampf(lp * 2.1 + hum + seam, -0.9, 0.9)
	return _pack_wav(samples, true, SAMPLE_RATE)


func _gen_road_gravel_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE * 2
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3102
	var lp: float = 0.0
	var grit: float = 0.0
	for i: int in range(count):
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.80 + w * 0.20
		if rng.randf() < 0.025:
			grit = rng.randf_range(-0.65, 0.65)
		else:
			grit *= 0.82
		samples[i] = clampf(lp * 0.95 + grit * 0.55, -0.92, 0.92)
	return _pack_wav(samples, true, SAMPLE_RATE)


func _gen_road_wet_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE * 2
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3103
	var lp: float = 0.0
	var hp_prev: float = 0.0
	for i: int in range(count):
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.55 + w * 0.45
		var hiss: float = lp - hp_prev * 0.48
		hp_prev = lp
		samples[i] = clampf(hiss * 0.95, -0.9, 0.9)
	return _pack_wav(samples, true, SAMPLE_RATE)


func _gen_wind_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE * 2
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1994
	var low: float = 0.0
	for i: int in range(count):
		var white: float = rng.randf_range(-1.0, 1.0)
		low = low * 0.978 + white * 0.022
		var swell: float = 0.82 + 0.18 * sin(TAU * float(i) / float(count))
		samples[i] = low * 3.1 * swell
	return _pack_wav(samples, true, SAMPLE_RATE)


func _gen_skid_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9494
	var lp: float = 0.0
	var prev: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.88 + white * 0.12
		var bp: float = lp - prev * 0.78
		prev = lp
		var howl: float = sin(TAU * (820.0 + sin(TAU * 7.0 * t) * 28.0) * t) * 0.12
		samples[i] = clampf(bp * 2.6 + howl, -0.88, 0.88)
	return _pack_wav(samples, true, SAMPLE_RATE)


func _gen_rain_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE * 2
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2026
	var lp: float = 0.0
	for i: int in range(count):
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.80 + white * 0.20
		var patter: float = 0.0
		if rng.randf() < 0.008:
			patter = rng.randf_range(-0.34, 0.34)
		samples[i] = clampf(lp * 0.62 + patter, -0.9, 0.9)
	return _pack_wav(samples, true, SAMPLE_RATE)


# ==============================================================================
# 8B: Biome Ambience Loops & Landmark 3D Emitters
# ==============================================================================

func _gen_ocean_loop() -> AudioStreamWAV:
	# 6-second gentle Aegean surf rolling in and receding
	var count: int = SAMPLE_RATE * 6
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8010
	var lp: float = 0.0
	var lp2: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var swell: float = 0.24 + 0.76 * pow(0.5 + 0.5 * sin(TAU * t / 6.0), 1.6)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.965 + w * 0.035
		lp2 = lp2 * 0.88 + w * 0.12
		var foam: float = lp2 * 0.22 * pow(swell, 2.2)
		samples[i] = clampf((lp * 2.8 * swell) + foam, -0.92, 0.92)
	return _pack_wav(samples, true, SAMPLE_RATE)


func _gen_pine_wind_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE * 4
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8020
	var lp: float = 0.0
	var prev: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var gust: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(TAU * t / 4.0))
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.94 + w * 0.06
		var whoosh: float = lp - prev * 0.65
		prev = lp
		samples[i] = clampf(whoosh * 3.4 * gust, -0.9, 0.9)
	return _pack_wav(samples, true, SAMPLE_RATE)


func _gen_crickets_loop() -> AudioStreamWAV:
	# 3-second soft warm nocturnal cricket chorus
	var count: int = SAMPLE_RATE * 3
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var c1_env: float = pow(maxf(0.0, sin(TAU * 1.5 * t)), 10.0) * (0.5 + 0.5 * sin(TAU * 38.0 * t))
		var c2_env: float = pow(maxf(0.0, sin(TAU * 2.0 * t + 1.1)), 12.0) * (0.5 + 0.5 * sin(TAU * 42.0 * t))
		var v: float = sin(TAU * 4120.0 * t) * c1_env * 0.14 + sin(TAU * 4480.0 * t) * c2_env * 0.09
		samples[i] = clampf(v, -0.6, 0.6)
	return _pack_wav(samples, true, SAMPLE_RATE)


func _gen_hum_fluorescent_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE * 2
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8050
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var buzz: float = sin(TAU * 60.0 * t) * 0.24 + sin(TAU * 120.0 * t) * 0.20 + sin(TAU * 180.0 * t) * 0.12 + sin(TAU * 240.0 * t) * 0.06
		var flicker: float = 0.94 + 0.06 * sin(TAU * 4.5 * t)
		samples[i] = clampf(buzz * flicker + rng.randf_range(-0.02, 0.02), -0.8, 0.8)
	return _pack_wav(samples, true, SAMPLE_RATE)


func _gen_hum_cooler_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE * 2
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8051
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var motor: float = sin(TAU * 52.0 * t) * 0.30 + sin(TAU * 104.0 * t) * 0.18 + sin(TAU * 156.0 * t) * 0.09
		lp = lp * 0.92 + rng.randf_range(-1.0, 1.0) * 0.08
		samples[i] = clampf(motor + lp * 0.40, -0.85, 0.85)
	return _pack_wav(samples, true, SAMPLE_RATE)


func _gen_diner_ambience_loop() -> AudioStreamWAV:
	# Warm cozy diner bed: low fridge hum + soft distant sizzle + faint warm murmur
	var count: int = SAMPLE_RATE * 4
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8052
	var lp_warm: float = 0.0
	var lp_sizz: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp_warm = lp_warm * 0.97 + w * 0.03
		lp_sizz = lp_sizz * 0.65 + w * 0.35
		var sizz_env: float = 0.45 + 0.55 * sin(TAU * 0.75 * t) * sin(TAU * 0.25 * t)
		var hum: float = sin(TAU * 58.0 * t) * 0.14 + sin(TAU * 116.0 * t) * 0.06
		samples[i] = clampf(hum + lp_warm * 1.15 + lp_sizz * 0.09 * sizz_env, -0.85, 0.85)
	return _pack_wav(samples, true, SAMPLE_RATE)


func _gen_dock_water_loop() -> AudioStreamWAV:
	# Gentle harbor lapping water + soft distant timber creak
	var count: int = SAMPLE_RATE * 4
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8053
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var lap: float = pow(0.5 + 0.5 * sin(TAU * t / 2.0), 1.8)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.93 + w * 0.07
		var creak: float = 0.0
		if t > 2.4 and t < 2.85:
			var ct: float = t - 2.4
			creak = sin(TAU * (185.0 - ct * 80.0) * ct) * sin(PI * ct / 0.45) * 0.10
		samples[i] = clampf(lp * 2.1 * (0.28 + 0.72 * lap) + creak, -0.9, 0.9)
	return _pack_wav(samples, true, SAMPLE_RATE)


# ==============================================================================
# 8C: Richer 12-Second Lo-Fi Cassette Loops (22.05 kHz warm analog bandwidth)
# ==============================================================================

func _gen_cassette_aegean() -> AudioStreamWAV:
	var dur: float = 12.0
	var count: int = int(CASSETTE_SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var chords: Array = [
		[174.61, 220.00, 261.63, 329.63], # Fmaj7
		[146.83, 174.61, 220.00, 261.63], # Dm7
		[233.08, 293.66, 349.23, 440.00], # Bbmaj7
		[196.00, 246.94, 293.66, 349.23], # C/G7
		[174.61, 220.00, 261.63, 349.23], # Fmaj9
		[164.81, 196.00, 246.94, 293.66]  # Em7
	]
	var melody: Array[float] = [523.25, 440.0, 392.0, 349.23, 392.0, 440.0, 523.25, 440.0, 349.23, 329.63, 293.66, 329.63]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 77
	for i: int in range(count):
		var t: float = float(i) / float(CASSETTE_SAMPLE_RATE)
		var bar: int = clampi(int(t / 2.0), 0, chords.size() - 1)
		var lt: float = fmod(t, 2.0)
		var env: float = clampf(lt / 0.06, 0.0, 1.0) * exp(-lt * 0.55)
		var wobble: float = 1.0 + 0.0025 * sin(TAU * 0.55 * t)
		var notes: Array = chords[bar] as Array
		var v: float = 0.0
		for n_idx: int in range(notes.size()):
			var freq: float = float(notes[n_idx]) * wobble
			var delay: float = float(n_idx) * 0.03
			if lt >= delay:
				var dt: float = lt - delay
				v += sin(TAU * freq * t) * 0.19 * exp(-dt * 0.72)
				v += sin(TAU * freq * 2.0 * t) * 0.045 * exp(-dt * 2.2)
		var bass_freq: float = float(notes[0]) * 0.5
		v += sin(TAU * bass_freq * t) * 0.24 * clampf(lt / 0.04, 0.0, 1.0) * exp(-lt * 0.42)
		var mel_idx: int = clampi(int(t), 0, melody.size() - 1)
		var mt: float = fmod(t, 1.0)
		v += sin(TAU * melody[mel_idx] * wobble * t) * 0.08 * clampf(mt / 0.04, 0.0, 1.0) * exp(-mt * 2.8)
		var hiss: float = rng.randf_range(-0.010, 0.010)
		samples[i] = tanh((v * env * 0.72 + hiss) * 1.1) * 0.78
	return _pack_wav(samples, true, CASSETTE_SAMPLE_RATE)


func _gen_cassette_pinecrest() -> AudioStreamWAV:
	var dur: float = 12.0
	var count: int = int(CASSETTE_SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var chords: Array = [
		[110.00, 220.00, 261.63, 329.63],
		[87.31, 174.61, 220.00, 261.63],
		[146.83, 220.00, 261.63, 349.23],
		[82.41, 164.81, 207.65, 293.66],
		[110.00, 246.94, 261.63, 329.63],
		[98.00, 196.00, 246.94, 293.66]
	]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 91
	for i: int in range(count):
		var t: float = float(i) / float(CASSETTE_SAMPLE_RATE)
		var bar: int = clampi(int(t / 2.0), 0, chords.size() - 1)
		var lt: float = fmod(t, 2.0)
		var trem: float = 0.68 + 0.32 * sin(TAU * 4.4 * t)
		var env: float = clampf(lt / 0.16, 0.0, 1.0) * clampf((2.0 - lt) / 0.25, 0.0, 1.0)
		var wobble: float = 1.0 + 0.0032 * sin(TAU * 0.42 * t)
		var notes: Array = chords[bar] as Array
		var v: float = sin(TAU * float(notes[0]) * wobble * t) * 0.30
		for n_idx: int in range(1, notes.size()):
			var freq: float = float(notes[n_idx]) * wobble
			v += sin(TAU * freq * t) * 0.18 * trem
		var pluck_t: float = fmod(t, 0.5)
		var pluck_f: float = float(notes[1 + (int(t * 2.0) % 3)]) * 2.0
		v += sin(TAU * pluck_f * t) * 0.06 * exp(-pluck_t * 5.2)
		var tape_hiss: float = rng.randf_range(-0.013, 0.013)
		samples[i] = clampf(v * env * 0.60 + tape_hiss, -0.95, 0.95)
	return _pack_wav(samples, true, CASSETTE_SAMPLE_RATE)


func _gen_cassette_highway94() -> AudioStreamWAV:
	var dur: float = 12.0
	var count: int = int(CASSETTE_SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var chords: Array = [
		[130.81, 261.63, 329.63, 392.00],
		[98.00, 246.94, 293.66, 392.00],
		[110.00, 261.63, 329.63, 440.00],
		[87.31, 220.00, 261.63, 349.23],
		[130.81, 261.63, 329.63, 493.88],
		[98.00, 196.00, 246.94, 392.00]
	]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 94
	for i: int in range(count):
		var t: float = float(i) / float(CASSETTE_SAMPLE_RATE)
		var bar: int = clampi(int(t / 2.0), 0, chords.size() - 1)
		var lt: float = fmod(t, 2.0)
		var step: int = int(lt / 0.25) % 3
		var st: float = fmod(lt, 0.25)
		var beat_t: float = fmod(t, 0.5)
		var notes: Array = chords[bar] as Array
		var arp_freq: float = float(notes[step + 1])
		var bass_freq: float = float(notes[0])
		var arp: float = sin(TAU * arp_freq * t) * exp(-st * 6.0) * 0.25
		var pad: float = (sin(TAU * float(notes[1]) * t) + sin(TAU * float(notes[2]) * t)) * 0.08
		var bass: float = tanh(sin(TAU * bass_freq * t) * 1.35) * 0.20 * (0.82 + 0.18 * sin(TAU * 4.0 * t))
		var kick: float = sin(TAU * lerpf(98.0, 42.0, clampf(beat_t / 0.11, 0.0, 1.0)) * beat_t) * exp(-beat_t * 24.0) * 0.20
		var hiss: float = rng.randf_range(-0.008, 0.008)
		samples[i] = clampf(arp + pad + bass + kick + hiss, -0.95, 0.95)
	return _pack_wav(samples, true, CASSETTE_SAMPLE_RATE)


func _gen_cassette_harbor() -> AudioStreamWAV:
	var dur: float = 12.0
	var count: int = int(CASSETTE_SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var chords: Array = [
		[164.81, 196.00, 246.94, 293.66],
		[130.81, 196.00, 246.94, 329.63],
		[196.00, 246.94, 293.66, 369.99],
		[123.47, 185.00, 246.94, 293.66],
		[164.81, 220.00, 246.94, 329.63],
		[146.83, 196.00, 246.94, 329.63]
	]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4094
	var surf_lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(CASSETTE_SAMPLE_RATE)
		var bar: int = clampi(int(t / 2.0), 0, chords.size() - 1)
		var lt: float = fmod(t, 2.0)
		var env: float = clampf(lt / 0.06, 0.0, 1.0) * exp(-lt * 0.50)
		var notes: Array = chords[bar] as Array
		var v: float = 0.0
		for n_idx: int in range(notes.size()):
			var freq: float = float(notes[n_idx])
			var delay: float = float(n_idx) * 0.055
			if lt >= delay:
				var dt: float = lt - delay
				v += sin(TAU * freq * t) * 0.20 * exp(-dt * 0.85)
				v += sin(TAU * freq * 2.0 * t) * 0.04 * exp(-dt * 2.6)
		var bass_freq: float = float(notes[0]) * 0.5
		v += sin(TAU * bass_freq * t) * 0.24 * clampf(lt / 0.04, 0.0, 1.0) * exp(-lt * 0.45)
		var white: float = rng.randf_range(-1.0, 1.0)
		surf_lp = surf_lp * 0.94 + white * 0.06
		var wave_swell: float = 0.35 + 0.65 * (0.5 + 0.5 * sin(TAU * t / 12.0))
		var hiss: float = rng.randf_range(-0.008, 0.008)
		samples[i] = clampf(v * env * 0.60 + surf_lp * 0.12 * wave_swell + hiss, -0.95, 0.95)
	return _pack_wav(samples, true, CASSETTE_SAMPLE_RATE)


func _gen_cassette_midnight_static() -> AudioStreamWAV:
	var dur: float = 12.0
	var count: int = int(CASSETTE_SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var chords: Array = [
		[110.00, 164.81, 196.00, 246.94],
		[87.31, 130.81, 164.81, 220.00],
		[73.42, 110.00, 130.81, 164.81],
		[82.41, 123.47, 146.83, 196.00],
		[98.00, 146.83, 196.00, 246.94],
		[82.41, 123.47, 164.81, 207.65]
	]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 19945
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(CASSETTE_SAMPLE_RATE)
		var bar: int = clampi(int(t / 2.0), 0, chords.size() - 1)
		var local_t: float = fmod(t, 2.0)
		var chord: Array = chords[bar] as Array
		var env: float = clampf(local_t / 0.28, 0.0, 1.0) * clampf((2.0 - local_t) / 0.36, 0.0, 1.0)
		var pad: float = 0.0
		var wobble: float = 1.0 + 0.0045 * sin(TAU * 0.42 * t)
		for f_val: Variant in chord:
			var f: float = float(f_val) * wobble
			pad += sin(TAU * f * t) * 0.14 + sin(TAU * (f * 2.0) * t) * 0.04
		lp = lp * 0.90 + rng.randf_range(-1.0, 1.0) * 0.10
		var hiss: float = lp * 0.042
		samples[i] = tanh((pad * env + hiss) * 1.1) * 0.56
	return _pack_wav(samples, true, CASSETTE_SAMPLE_RATE)


# ==============================================================================
# One-Shot 44.1 kHz Foley, Vehicle & Wildlife SFX
# ==============================================================================

func _gen_door_latch_sfx() -> AudioStreamWAV:
	# Heavier 90s steel wagon door latch & solid body thud
	var dur: float = 0.24
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 6101
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var latch: float = sin(TAU * 1350.0 * t) * exp(-t * 95.0) * 0.26
		var thud_t: float = maxf(0.0, t - 0.018)
		var thud_f: float = lerpf(118.0, 38.0, clampf(thud_t / 0.18, 0.0, 1.0))
		var thud: float = (sin(TAU * thud_f * thud_t) * 0.85 + rng.randf_range(-0.22, 0.22)) * exp(-thud_t * 22.0)
		samples[i] = clampf((latch + thud) * 0.78, -0.95, 0.95)
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_gear_shift_sfx() -> AudioStreamWAV:
	# Tactile mechanical H-pattern linkage clunk
	var dur: float = 0.16
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var c1: float = sin(TAU * 420.0 * t) * exp(-t * 70.0) * 0.42
		var c2: float = 0.0
		if t >= 0.045:
			var dt: float = t - 0.045
			c2 = sin(TAU * lerpf(280.0, 110.0, clampf(dt / 0.09, 0.0, 1.0)) * dt) * exp(-dt * 42.0) * 0.58
		samples[i] = clampf(c1 + c2, -0.95, 0.95)
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_suspension_thump_sfx() -> AudioStreamWAV:
	var dur: float = 0.26
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 6102
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f: float = lerpf(82.0, 32.0, clampf(t / 0.22, 0.0, 1.0))
		lp = lp * 0.88 + rng.randf_range(-1.0, 1.0) * 0.12
		var env: float = clampf(t / 0.012, 0.0, 1.0) * exp(-t * 14.0)
		samples[i] = clampf((sin(TAU * f * t) * 0.78 + lp * 0.42) * env * 0.82, -0.95, 0.95)
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_belt_chirp_sfx() -> AudioStreamWAV:
	var dur: float = 0.22
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f: float = 2150.0 + sin(TAU * 22.0 * t) * 280.0
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0))
		samples[i] = clampf(sin(TAU * f * t) * env * 0.26, -0.7, 0.7)
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_cassette_insert_sfx() -> AudioStreamWAV:
	var dur: float = 0.28
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 6201
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var slide: float = rng.randf_range(-0.18, 0.18) * (1.0 if t < 0.14 else 0.0)
		var click1: float = sin(TAU * 980.0 * t) * exp(-t * 90.0) * 0.40
		var latch: float = 0.0
		if t >= 0.14:
			var dt: float = t - 0.14
			latch = (sin(TAU * 540.0 * dt) * 0.48 + sin(TAU * 220.0 * dt) * 0.35) * exp(-dt * 48.0)
		samples[i] = clampf(slide + click1 + latch, -0.9, 0.9)
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_cassette_eject_sfx() -> AudioStreamWAV:
	var dur: float = 0.20
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var spring: float = sin(TAU * lerpf(620.0, 1480.0, clampf(t / 0.06, 0.0, 1.0)) * t) * exp(-t * 38.0) * 0.44
		var pop: float = 0.0
		if t >= 0.055:
			var dt: float = t - 0.055
			pop = sin(TAU * 260.0 * dt) * exp(-dt * 42.0) * 0.50
		samples[i] = clampf(spring + pop, -0.9, 0.9)
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_radio_tune_static_sfx() -> AudioStreamWAV:
	var dur: float = 0.32
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 6202
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0))
		var sweep: float = sin(TAU * lerpf(580.0, 1850.0, t / dur) * t) * 0.08
		samples[i] = clampf((rng.randf_range(-0.42, 0.42) + sweep) * env, -0.85, 0.85)
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_footstep_sfx(surface: String) -> AudioStreamWAV:
	var dur: float = 0.14 if surface == "wood" else 0.12
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 6300 + surface.length() * 17
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		var sig: float = 0.0
		match surface:
			"dirt":
				lp = lp * 0.62 + w * 0.38
				sig = lp * exp(-t * 28.0) * 0.85
			"wood":
				var f: float = lerpf(168.0, 92.0, clampf(t / dur, 0.0, 1.0))
				sig = (sin(TAU * f * t) * 0.72 + sin(TAU * 320.0 * t) * 0.18 + w * 0.14) * exp(-t * 26.0)
			_:
				lp = lp * 0.80 + w * 0.20
				sig = (sin(TAU * lerpf(140.0, 68.0, clampf(t / 0.09, 0.0, 1.0)) * t) * 0.42 + lp * 0.56) * exp(-t * 36.0)
		samples[i] = clampf(sig * 0.72, -0.9, 0.9)
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_seagull_sfx() -> AudioStreamWAV:
	var dur: float = 1.15
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var cry1: float = 0.0
		if t < 0.46:
			var p1: float = t / 0.46
			var f1: float = lerpf(1850.0, 1320.0, p1) + sin(TAU * 18.0 * t) * 42.0
			phase += TAU * f1 / float(SAMPLE_RATE)
			cry1 = sin(phase) * sin(PI * p1) * 0.34
		elif t >= 0.58 and t < 1.02:
			var p2: float = (t - 0.58) / 0.44
			var f2: float = lerpf(1720.0, 1180.0, p2) + sin(TAU * 20.0 * t) * 38.0
			phase += TAU * f2 / float(SAMPLE_RATE)
			cry1 = sin(phase) * sin(PI * p2) * 0.26
		samples[i] = clampf(cry1, -0.75, 0.75)
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_owl_sfx() -> AudioStreamWAV:
	# Distant mellow Twin Peaks great horned owl: hoo-hoohoo-hoo
	var dur: float = 1.85
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var hoots: Array = [[0.05, 0.34, 342.0], [0.58, 0.22, 336.0], [0.88, 0.26, 330.0], [1.26, 0.48, 318.0]]
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var sig: float = 0.0
		for h_arr: Variant in hoots:
			var hs: Array = h_arr as Array
			var start_t: float = float(hs[0])
			var len_t: float = float(hs[1])
			var freq: float = float(hs[2])
			if t >= start_t and t < start_t + len_t:
				var p: float = (t - start_t) / len_t
				var env: float = sin(PI * p)
				sig += (sin(TAU * freq * t) * 0.85 + sin(TAU * (freq * 2.0) * t) * 0.12) * env
		samples[i] = clampf(sig * 0.42, -0.8, 0.8)
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_foghorn_sfx() -> AudioStreamWAV:
	# Deep melancholic coastal lighthouse foghorn (65.4 Hz C2 + 98 Hz G2)
	var dur: float = 3.2
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = clampf(t / 0.45, 0.0, 1.0) * clampf((dur - t) / 0.85, 0.0, 1.0)
		var s: float = sin(TAU * 65.4 * t) * 0.50 + sin(TAU * 98.0 * t) * 0.28 + sin(TAU * 130.8 * t) * 0.18 + sin(TAU * 196.0 * t) * 0.08
		samples[i] = tanh(s * 1.45) * env * 0.52
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_thud_sfx(dur: float, f_start: float, f_end: float, noise_amt: float) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(f_start * 13.0)
	var phase: float = 0.0
	for i: int in range(count):
		var p: float = float(i) / float(count)
		var freq: float = lerpf(f_start, f_end, p)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = exp(-p * 6.5)
		var body: float = sin(phase) * 0.75 + rng.randf_range(-noise_amt, noise_amt)
		samples[i] = body * env * 0.7
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_click_sfx(dur: float, f_start: float, f_end: float) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var p: float = float(i) / float(count)
		var freq: float = lerpf(f_start, f_end, p)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = exp(-p * 10.0)
		samples[i] = sin(phase) * env * 0.55
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_ignition_sfx() -> AudioStreamWAV:
	# Realistic 90s starter crank (chug-chug-chug) catching into warm idle
	var dur: float = 0.85
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 6401
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		if t < 0.52:
			var crank_mod: float = pow(maxf(0.0, sin(TAU * 6.5 * t)), 1.5)
			var freq: float = 48.0 + crank_mod * 22.0
			phase += TAU * freq / float(SAMPLE_RATE)
			var tone: float = tanh((sin(phase) + 0.55 * sin(phase * 2.0)) * 1.45)
			samples[i] = clampf((tone * 0.48 + rng.randf_range(-0.10, 0.10)) * (0.35 + 0.65 * crank_mod), -0.95, 0.95)
		else:
			var ct: float = t - 0.52
			var catch_p: float = ct / 0.33
			var freq: float = lerpf(118.0, 56.0, clampf(catch_p, 0.0, 1.0))
			phase += TAU * freq / float(SAMPLE_RATE)
			var env: float = clampf(ct / 0.04, 0.0, 1.0) * exp(-maxf(0.0, catch_p - 0.25) * 3.8)
			samples[i] = tanh((sin(phase) + 0.45 * sin(phase * 2.0)) * 1.35) * env * 0.64
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_chime_sfx(freqs: Array[float], note_dur: float) -> AudioStreamWAV:
	var total_dur: float = note_dur * float(freqs.size()) + 0.14
	var count: int = int(SAMPLE_RATE * total_dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var val: float = 0.0
		for n_idx: int in range(freqs.size()):
			var start_t: float = float(n_idx) * note_dur
			if t >= start_t:
				var lt: float = t - start_t
				val += sin(TAU * freqs[n_idx] * lt) * exp(-lt * 11.0) * 0.36
		samples[i] = val
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_noise_burst_sfx(dur: float, lp_alpha: float, gain: float) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5051
	var lp: float = 0.0
	for i: int in range(count):
		var p: float = float(i) / float(count)
		var env: float = clampf(p / 0.14, 0.0, 1.0) * exp(-maxf(0.0, p - 0.14) * 3.8)
		lp = lp * lp_alpha + rng.randf_range(-1.0, 1.0) * (1.0 - lp_alpha)
		samples[i] = lp * env * gain * 2.2
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_lighter_sfx() -> AudioStreamWAV:
	var dur: float = 0.24
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9402
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var val: float = 0.0
		if t < 0.032:
			val += sin(TAU * 2800.0 * t) * exp(-t * 140.0) * 0.42
			val += rng.randf_range(-0.35, 0.35) * exp(-t * 110.0)
		elif t >= 0.045:
			var lt: float = t - 0.045
			lp = lp * 0.72 + rng.randf_range(-1.0, 1.0) * 0.28
			val += lp * clampf(lt / 0.02, 0.0, 1.0) * exp(-lt * 14.0) * 0.55
		samples[i] = val
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_glug_sfx() -> AudioStreamWAV:
	var dur: float = 0.34
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var pulse: float = 0.0
		var freq: float = 240.0
		if t < 0.14:
			var lt: float = t
			freq = lerpf(190.0, 460.0, clampf(lt / 0.14, 0.0, 1.0))
			pulse = sin(PI * clampf(lt / 0.14, 0.0, 1.0))
		elif t > 0.16 and t < 0.32:
			var lt2: float = t - 0.16
			freq = lerpf(220.0, 520.0, clampf(lt2 / 0.16, 0.0, 1.0))
			pulse = sin(PI * clampf(lt2 / 0.16, 0.0, 1.0))
		phase += TAU * freq / float(SAMPLE_RATE)
		samples[i] = sin(phase) * pulse * 0.40
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_sputter_sfx() -> AudioStreamWAV:
	var dur: float = 0.46
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 404
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = t / dur
		var chug: float = maxf(0.0, sin(TAU * 9.5 * t))
		var freq: float = 54.0 + chug * 28.0 - p * 18.0
		phase += TAU * freq / float(SAMPLE_RATE)
		var tone: float = tanh((sin(phase) + 0.4 * sin(phase * 2.0)) * 1.5)
		var cough_n: float = rng.randf_range(-0.18, 0.18) * chug
		samples[i] = (tone * 0.42 + cough_n) * (1.0 - p * 0.5) * chug
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_thunder_sfx() -> AudioStreamWAV:
	var dur: float = 2.6
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7777
	var lp1: float = 0.0
	var lp2: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env1: float = clampf(t / 0.12, 0.0, 1.0) * exp(-maxf(0.0, t - 0.12) * 1.45)
		var crack: float = clampf((t - 0.35) / 0.05, 0.0, 1.0) * exp(-maxf(0.0, t - 0.40) * 3.1) if t > 0.35 else 0.0
		var w: float = rng.randf_range(-1.0, 1.0)
		lp1 = lp1 * 0.992 + w * 0.008
		lp2 = lp2 * 0.985 + lp1 * 0.015
		var sub: float = sin(TAU * 42.0 * t + sin(TAU * 3.0 * t) * 0.6) * 0.30
		samples[i] = clampf((lp2 * 26.0 + sub) * (env1 + crack * 0.65), -0.95, 0.95)
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_phone_ring_sfx() -> AudioStreamWAV:
	var dur: float = 0.85
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var burst: float = 0.0
		if t < 0.34:
			burst = clampf(t / 0.015, 0.0, 1.0) * clampf((0.34 - t) / 0.025, 0.0, 1.0)
		elif t >= 0.46 and t < 0.80:
			var bt: float = t - 0.46
			burst = clampf(bt / 0.015, 0.0, 1.0) * clampf((0.34 - bt) / 0.025, 0.0, 1.0)
		var mod: float = 0.55 + 0.45 * signf(sin(TAU * 20.0 * t))
		var bell: float = sin(TAU * 440.0 * t) * 0.5 + sin(TAU * 480.0 * t) * 0.5 + sin(TAU * 1320.0 * t) * 0.14
		samples[i] = clampf(bell * mod * burst * 0.62, -0.95, 0.95)
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_phone_dial_sfx() -> AudioStreamWAV:
	var dur: float = 0.45
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = clampf(t / 0.02, 0.0, 1.0) * clampf((dur - t) / 0.06, 0.0, 1.0)
		samples[i] = (sin(TAU * 350.0 * t) + sin(TAU * 440.0 * t)) * 0.25 * env
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_tv_hum_sfx() -> AudioStreamWAV:
	var dur: float = 0.45
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4004
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = t / dur
		var chime_freq: float = lerpf(160.0, 520.0, clampf(p * 1.6, 0.0, 1.0))
		var env: float = clampf(t / 0.015, 0.0, 1.0) * exp(-p * 2.6)
		lp = lp * 0.68 + rng.randf_range(-1.0, 1.0) * 0.32
		var sig: float = sin(TAU * chime_freq * t) * 0.22 + sin(TAU * 60.0 * t) * 0.14 + lp * 0.26
		samples[i] = clampf(sig * env * 0.72, -0.95, 0.95)
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_horn_sfx(dur: float) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = clampf(t / 0.018, 0.0, 1.0) * clampf((dur - t) / 0.045, 0.0, 1.0)
		var s1: float = sin(TAU * 392.0 * t) + 0.32 * sin(TAU * 784.0 * t)
		var s2: float = sin(TAU * 494.0 * t) + 0.28 * sin(TAU * 988.0 * t)
		samples[i] = tanh((s1 + s2) * 0.65) * env * 0.56
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_handbrake_pull_sfx() -> AudioStreamWAV:
	var dur: float = 0.28
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var tooth_times: Array[float] = [0.02, 0.08, 0.145, 0.21]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 24094
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var sig: float = 0.0
		for ti: int in range(tooth_times.size()):
			var dt: float = t - tooth_times[ti]
			if dt >= 0.0 and dt < 0.055:
				var f: float = 680.0 + float(ti) * 110.0
				var env: float = exp(-dt * 85.0)
				sig += (sin(TAU * f * dt) * 0.55 + rng.randf_range(-0.35, 0.35)) * env
		samples[i] = clampf(sig * 0.72, -0.95, 0.95)
	return _pack_wav(samples, false, SAMPLE_RATE)


func _gen_handbrake_release_sfx() -> AudioStreamWAV:
	var dur: float = 0.16
	var count: int = int(SAMPLE_RATE * dur)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var click: float = sin(TAU * 1240.0 * t) * exp(-t * 140.0) * 0.45
		var clunk: float = 0.0
		if t >= 0.035:
			var dt: float = t - 0.035
			clunk = sin(TAU * lerpf(210.0, 95.0, clampf(dt / 0.10, 0.0, 1.0)) * dt) * exp(-dt * 32.0) * 0.65
		samples[i] = clampf(click + clunk, -0.95, 0.95)
	return _pack_wav(samples, false, SAMPLE_RATE)
