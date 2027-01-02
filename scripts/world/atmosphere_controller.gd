class_name AtmosphereController
extends Node3D

const COLOR_SCRIPT_LUT_SCRIPT: Script = preload("res://scripts/world/color_script_lut.gd")
const FIREWATCH_FOG_SHADER: Shader = preload("res://resources/shaders/firewatch_depth_fog.gdshader")

@export var hours_per_real_second: float = 1.0 / 150.0 # ~1 in-game hour per 2.5 real minutes

var _world_env: WorldEnvironment = null
var _sun_light: DirectionalLight3D = null
var _moon_light: DirectionalLight3D = null
var _cloud_drift: Vector2 = Vector2(0.16, 0.04)
var _is_sky3d_mat: bool = false
var _rain_particles: GPUParticles3D = null
var _leaf_particles: GPUParticles3D = null
var _depth_fog_mesh: MeshInstance3D = null
var _depth_fog_mat: ShaderMaterial = null
var _valley_fog_vol: FogVolume = null
var _valley_fog_mat: FogMaterial = null
var _valley_fog_noise: NoiseTexture3D = null
var _lut_tex: ImageTexture3D = null
var _cur_zone_blend: Dictionary = {}
var _last_zone_cam_pos: Vector3 = Vector3.ZERO
var _parent_world: Node = null
var _hud_timer: float = 0.0
var _atm_timer: float = 0.0
var _sky_update_timer: float = 1.0
var _last_sky_weather: String = ""
var _last_sky_hour: float = -99.0
var _day_lights_cleared: bool = false
var _day_lights_sync_timer: float = 0.0
var _last_road_wetness: float = -1.0
var _wet_sync_timer: float = 0.0
var _lightning_timer: float = 9.0
var _lightning_flash: float = 0.0
var _thunder_delay: float = -1.0
var _road_light_cull_m: float = 125.0
var _dusk_light_cull_m: float = 135.0
var _ssao_preset_enabled: bool = true
var _ssao_preset_scale: float = 1.0
var _ssil_preset_enabled: bool = false
var _vol_fog_preset_enabled: bool = true
var _valley_mist_preset_enabled: bool = true


func _ready() -> void:
	add_to_group("atmosphere_controller")
	_parent_world = get_parent()
	if _parent_world != null:
		_world_env = _parent_world.get_node_or_null("WorldEnvironment") as WorldEnvironment
		_sun_light = _parent_world.get_node_or_null("SunLight") as DirectionalLight3D
		_moon_light = _parent_world.get_node_or_null("MoonLight") as DirectionalLight3D
	if _world_env != null and _world_env.environment != null and _world_env.environment.sky != null:
		var sm: ShaderMaterial = _world_env.environment.sky.sky_material as ShaderMaterial
		if sm != null and sm.shader != null and sm.shader.resource_path.contains("sky_3d"):
			_is_sky3d_mat = true
	_build_lut_color_grading()
	_build_firewatch_depth_fog()
	_build_valley_fog_volume()
	_build_rain_particles()
	_build_leaf_particles()
	_apply_atmosphere()
	_emit_hud_update()


func _build_lut_color_grading() -> void:
	if _world_env == null or _world_env.environment == null:
		return
	_lut_tex = COLOR_SCRIPT_LUT_SCRIPT.call("build_kodachrome_94_lut") as ImageTexture3D
	if _lut_tex != null:
		_world_env.environment.adjustment_enabled = true
		_world_env.environment.adjustment_color_correction = _lut_tex


func _build_firewatch_depth_fog() -> void:
	_depth_fog_mesh = MeshInstance3D.new()
	_depth_fog_mesh.name = "FirewatchDepthFog"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_depth_fog_mesh.mesh = quad
	_depth_fog_mesh.extra_cull_margin = 16384.0
	_depth_fog_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_depth_fog_mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_depth_fog_mat = ShaderMaterial.new()
	_depth_fog_mat.shader = FIREWATCH_FOG_SHADER
	_depth_fog_mat.render_priority = -5
	_depth_fog_mesh.material_override = _depth_fog_mat
	add_child(_depth_fog_mesh)


func _build_valley_fog_volume() -> void:
	var fnl: FastNoiseLite = FastNoiseLite.new()
	fnl.noise_type = FastNoiseLite.TYPE_SIMPLEX
	fnl.frequency = 0.08
	fnl.fractal_octaves = 2
	_valley_fog_noise = NoiseTexture3D.new()
	_valley_fog_noise.width = 32
	_valley_fog_noise.height = 32
	_valley_fog_noise.depth = 32
	_valley_fog_noise.seamless = true
	_valley_fog_noise.noise = fnl

	_valley_fog_mat = FogMaterial.new()
	_valley_fog_mat.density = 0.014
	_valley_fog_mat.albedo = Color(0.86, 0.90, 0.94)
	_valley_fog_mat.emission = Color(0.0, 0.0, 0.0)
	_valley_fog_mat.height_falloff = 0.0
	_valley_fog_mat.edge_fade = 0.58
	_valley_fog_mat.density_texture = _valley_fog_noise

	_valley_fog_vol = FogVolume.new()
	_valley_fog_vol.name = "ValleyMistVolume"
	_valley_fog_vol.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	_valley_fog_vol.size = Vector3(240.0, 14.0, 240.0)
	_valley_fog_vol.material = _valley_fog_mat
	add_child(_valley_fog_vol)


func _make_color_script(
	sky_top: Color,
	sky_hor: Color,
	ground_bounce: Color,
	sun_tint: Color,
	fog_near: Color,
	fog_mid: Color,
	fog_far: Color,
	fog_strength: float,
	vol_density: float,
	vol_energy: float,
	height_top: float
) -> Dictionary:
	return {
		"sky_top": sky_top,
		"sky_hor": sky_hor,
		"ground_bounce": ground_bounce,
		"sun_tint": sun_tint,
		"fog_near": fog_near,
		"fog_mid": fog_mid,
		"fog_far": fog_far,
		"fog_strength": fog_strength,
		"vol_density": vol_density,
		"vol_energy": vol_energy,
		"height_top": height_top
	}


func _get_sub_zone_color_script(cam_pos: Vector3) -> Dictionary:
	var sub_zone_id: String = ""
	var biome: String = "aegean_coast"
	if _parent_world != null:
		var pen: Variant = _parent_world.get("peninsula")
		if pen != null and pen.has_method("get_chunk_index_near") and pen.has_method("get_chunk"):
			var ci: int = int(pen.call("get_chunk_index_near", cam_pos))
			var ch: Dictionary = pen.call("get_chunk", ci) as Dictionary
			if not ch.is_empty():
				biome = str(ch.get("biome", biome))
				sub_zone_id = str(ch.get("sub_zone_id", ""))

	# 15 sub-zone specific Color Script entries (Coast to Cape) with 6-biome fallbacks (Endless)
	match sub_zone_id:
		"aegean_olive_villages":
			return _make_color_script(Color(0.05, 0.30, 0.78), Color(0.64, 0.78, 0.90), Color(0.42, 0.40, 0.28), Color(1.0, 0.93, 0.78), Color(0.84, 0.86, 0.78), Color(0.46, 0.66, 0.84), Color(0.28, 0.40, 0.64), 0.50, 0.0042, 2.4, 34.0)
		"aegean_cliff_balcony":
			return _make_color_script(Color(0.04, 0.28, 0.80), Color(0.58, 0.76, 0.92), Color(0.32, 0.42, 0.50), Color(1.0, 0.92, 0.76), Color(0.76, 0.84, 0.90), Color(0.38, 0.60, 0.84), Color(0.24, 0.36, 0.62), 0.54, 0.0046, 2.6, 38.0)
		"aegean_limestone_creek":
			return _make_color_script(Color(0.07, 0.32, 0.76), Color(0.74, 0.79, 0.82), Color(0.48, 0.44, 0.32), Color(1.0, 0.90, 0.72), Color(0.84, 0.80, 0.70), Color(0.54, 0.66, 0.78), Color(0.32, 0.40, 0.58), 0.52, 0.0048, 2.6, 42.0)
		"canyon_desert_flats":
			return _make_color_script(Color(0.10, 0.34, 0.76), Color(0.92, 0.72, 0.52), Color(0.60, 0.34, 0.20), Color(1.0, 0.86, 0.64), Color(0.90, 0.70, 0.50), Color(0.76, 0.52, 0.48), Color(0.42, 0.30, 0.48), 0.52, 0.0052, 2.8, 46.0)
		"canyon_slot_narrows":
			return _make_color_script(Color(0.08, 0.28, 0.72), Color(0.94, 0.66, 0.46), Color(0.62, 0.29, 0.17), Color(1.0, 0.80, 0.56), Color(0.88, 0.60, 0.42), Color(0.70, 0.42, 0.42), Color(0.38, 0.24, 0.44), 0.58, 0.0068, 3.2, 52.0)
		"canyon_red_wash":
			return _make_color_script(Color(0.12, 0.34, 0.72), Color(0.88, 0.72, 0.54), Color(0.54, 0.36, 0.24), Color(1.0, 0.88, 0.68), Color(0.86, 0.70, 0.54), Color(0.66, 0.54, 0.56), Color(0.38, 0.34, 0.52), 0.50, 0.0050, 2.7, 46.0)
		"woods_autumn_foothills":
			return _make_color_script(Color(0.10, 0.28, 0.56), Color(0.74, 0.74, 0.68), Color(0.46, 0.34, 0.20), Color(1.0, 0.86, 0.62), Color(0.76, 0.72, 0.60), Color(0.46, 0.52, 0.58), Color(0.26, 0.30, 0.46), 0.58, 0.0064, 3.1, 48.0)
		"woods_deep_redwoods":
			return _make_color_script(Color(0.06, 0.20, 0.38), Color(0.48, 0.58, 0.60), Color(0.18, 0.28, 0.19), Color(0.96, 0.88, 0.68), Color(0.52, 0.62, 0.58), Color(0.28, 0.40, 0.46), Color(0.16, 0.24, 0.36), 0.68, 0.0092, 3.8, 56.0)
		"woods_misty_creek_climb":
			return _make_color_script(Color(0.07, 0.22, 0.42), Color(0.54, 0.64, 0.68), Color(0.20, 0.30, 0.24), Color(0.95, 0.88, 0.72), Color(0.58, 0.68, 0.68), Color(0.32, 0.44, 0.52), Color(0.18, 0.26, 0.40), 0.70, 0.0096, 3.6, 62.0)
		"alpine_timberline_climb":
			return _make_color_script(Color(0.07, 0.26, 0.62), Color(0.66, 0.76, 0.84), Color(0.30, 0.34, 0.36), Color(0.96, 0.94, 0.88), Color(0.68, 0.76, 0.84), Color(0.38, 0.52, 0.70), Color(0.22, 0.30, 0.52), 0.54, 0.0052, 2.8, 72.0)
		"alpine_slate_summit":
			return _make_color_script(Color(0.05, 0.24, 0.66), Color(0.72, 0.80, 0.90), Color(0.36, 0.40, 0.48), Color(0.94, 0.95, 0.98), Color(0.74, 0.82, 0.90), Color(0.42, 0.56, 0.78), Color(0.24, 0.32, 0.56), 0.50, 0.0044, 2.6, 92.0)
		"alpine_descent_gorge":
			return _make_color_script(Color(0.08, 0.28, 0.62), Color(0.68, 0.76, 0.82), Color(0.28, 0.36, 0.38), Color(0.96, 0.92, 0.82), Color(0.66, 0.76, 0.82), Color(0.36, 0.52, 0.68), Color(0.20, 0.30, 0.50), 0.58, 0.0062, 3.0, 68.0)
		"lagoon_reed_estuary":
			return _make_color_script(Color(0.06, 0.36, 0.76), Color(0.72, 0.84, 0.86), Color(0.34, 0.42, 0.34), Color(1.0, 0.93, 0.80), Color(0.76, 0.86, 0.86), Color(0.42, 0.66, 0.78), Color(0.24, 0.40, 0.60), 0.54, 0.0048, 2.4, 26.0)
		"lagoon_timber_causeway":
			return _make_color_script(Color(0.06, 0.38, 0.80), Color(0.74, 0.86, 0.88), Color(0.24, 0.46, 0.52), Color(1.0, 0.94, 0.82), Color(0.74, 0.88, 0.90), Color(0.38, 0.64, 0.80), Color(0.22, 0.38, 0.62), 0.48, 0.0040, 2.3, 24.0)
		"lagoon_cape_headland":
			return _make_color_script(Color(0.05, 0.32, 0.78), Color(0.68, 0.80, 0.88), Color(0.30, 0.40, 0.46), Color(1.0, 0.90, 0.74), Color(0.74, 0.82, 0.88), Color(0.40, 0.60, 0.80), Color(0.24, 0.36, 0.58), 0.52, 0.0046, 2.6, 36.0)
		"timber_foothills":
			return _make_color_script(Color(0.08, 0.31, 0.68), Color(0.78, 0.77, 0.67), Color(0.46, 0.36, 0.21), Color(1.0, 0.89, 0.65), Color(0.80, 0.75, 0.60), Color(0.49, 0.55, 0.62), Color(0.27, 0.33, 0.49), 0.52, 0.0052, 2.9, 42.0)
		"timber_pine_climb":
			return _make_color_script(Color(0.07, 0.28, 0.62), Color(0.70, 0.74, 0.68), Color(0.36, 0.34, 0.22), Color(0.99, 0.89, 0.68), Color(0.72, 0.73, 0.62), Color(0.42, 0.52, 0.60), Color(0.23, 0.30, 0.48), 0.56, 0.0062, 3.1, 48.0)
		"mistwood_switchbacks":
			return _make_color_script(Color(0.06, 0.26, 0.62), Color(0.66, 0.75, 0.84), Color(0.28, 0.35, 0.38), Color(0.96, 0.93, 0.86), Color(0.68, 0.77, 0.84), Color(0.37, 0.51, 0.70), Color(0.21, 0.30, 0.50), 0.58, 0.0066, 3.0, 74.0)
		"mistwood_summit":
			return _make_color_script(Color(0.05, 0.24, 0.66), Color(0.70, 0.79, 0.88), Color(0.33, 0.38, 0.44), Color(0.95, 0.94, 0.92), Color(0.72, 0.80, 0.88), Color(0.40, 0.55, 0.76), Color(0.22, 0.31, 0.54), 0.54, 0.0058, 2.9, 88.0)
		"cedar_valley":
			return _make_color_script(Color(0.07, 0.24, 0.48), Color(0.62, 0.68, 0.62), Color(0.24, 0.34, 0.20), Color(0.98, 0.88, 0.66), Color(0.64, 0.68, 0.58), Color(0.36, 0.46, 0.50), Color(0.18, 0.26, 0.38), 0.60, 0.0074, 3.3, 52.0)
		"green_tree_tunnel":
			return _make_color_script(Color(0.06, 0.22, 0.42), Color(0.58, 0.68, 0.56), Color(0.24, 0.34, 0.16), Color(1.0, 0.86, 0.54), Color(0.64, 0.70, 0.50), Color(0.32, 0.46, 0.44), Color(0.17, 0.26, 0.36), 0.64, 0.0094, 4.1, 48.0)
		"riverbend_road":
			return _make_color_script(Color(0.07, 0.31, 0.66), Color(0.76, 0.78, 0.68), Color(0.40, 0.36, 0.22), Color(1.0, 0.90, 0.68), Color(0.78, 0.76, 0.62), Color(0.46, 0.57, 0.64), Color(0.25, 0.35, 0.51), 0.52, 0.0052, 2.8, 38.0)
		"riverbend_approach":
			return _make_color_script(Color(0.08, 0.33, 0.70), Color(0.82, 0.79, 0.66), Color(0.45, 0.36, 0.21), Color(1.0, 0.90, 0.64), Color(0.84, 0.77, 0.60), Color(0.52, 0.60, 0.64), Color(0.28, 0.37, 0.52), 0.48, 0.0046, 2.7, 34.0)

	# Fallback per biome for endless_highway mode
	match biome:
		"terracotta_canyon":
			return _make_color_script(Color(0.10, 0.34, 0.76), Color(0.92, 0.70, 0.50), Color(0.60, 0.32, 0.19), Color(1.0, 0.84, 0.60), Color(0.88, 0.68, 0.48), Color(0.74, 0.48, 0.46), Color(0.40, 0.28, 0.46), 0.54, 0.0056, 2.9, 48.0)
		"twin_peaks_woods":
			return _make_color_script(Color(0.06, 0.20, 0.38), Color(0.50, 0.60, 0.64), Color(0.19, 0.29, 0.20), Color(0.96, 0.88, 0.68), Color(0.54, 0.64, 0.60), Color(0.30, 0.42, 0.48), Color(0.16, 0.24, 0.38), 0.66, 0.0086, 3.6, 56.0)
		"autumn_orchard":
			return _make_color_script(Color(0.10, 0.28, 0.56), Color(0.76, 0.74, 0.66), Color(0.48, 0.34, 0.19), Color(1.0, 0.85, 0.60), Color(0.78, 0.72, 0.58), Color(0.48, 0.52, 0.58), Color(0.28, 0.30, 0.46), 0.58, 0.0064, 3.0, 46.0)
		"alpine_pass":
			return _make_color_script(Color(0.06, 0.25, 0.64), Color(0.70, 0.78, 0.88), Color(0.34, 0.38, 0.46), Color(0.95, 0.94, 0.96), Color(0.72, 0.80, 0.88), Color(0.40, 0.54, 0.76), Color(0.24, 0.32, 0.56), 0.52, 0.0048, 2.7, 84.0)
		"coastal_lagoon":
			return _make_color_script(Color(0.06, 0.36, 0.78), Color(0.74, 0.86, 0.88), Color(0.28, 0.44, 0.46), Color(1.0, 0.93, 0.80), Color(0.76, 0.88, 0.90), Color(0.40, 0.64, 0.80), Color(0.22, 0.38, 0.62), 0.50, 0.0044, 2.4, 26.0)
		_:
			return _make_color_script(Color(0.05, 0.28, 0.78), Color(0.62, 0.76, 0.90), Color(0.38, 0.40, 0.30), Color(1.0, 0.93, 0.78), Color(0.80, 0.85, 0.84), Color(0.42, 0.62, 0.84), Color(0.26, 0.38, 0.64), 0.52, 0.0044, 2.5, 36.0)


func _blend_color_script(target: Dictionary, instant: bool) -> Dictionary:
	if _cur_zone_blend.is_empty() or instant:
		_cur_zone_blend = target.duplicate()
		return _cur_zone_blend
	var w: float = 0.14
	for k: String in target.keys():
		var tv: Variant = target[k]
		if tv is Color:
			var cv: Color = _cur_zone_blend.get(k, tv) as Color
			_cur_zone_blend[k] = cv.lerp(tv as Color, w)
		elif tv is float:
			var fv: float = float(_cur_zone_blend.get(k, tv))
			_cur_zone_blend[k] = lerpf(fv, float(tv), w)
	return _cur_zone_blend


func _process(delta: float) -> void:
	if not GameState.time_frozen:
		var speed_mult: float = clampf(GameState.time_speed_scale, 0.0, 50.0)
		GameState.time_of_day = fposmod(GameState.time_of_day + delta * hours_per_real_second * speed_mult, 24.0)
	if not GameState.is_map_editor_active:
		var h_cur: float = fposmod(GameState.time_of_day, 24.0)
		var is_late_night: bool = (h_cur >= 22.0 or h_cur < 5.0)
		GameState.add_fatigue(delta * (0.0038 if is_late_night else 0.0014))
	if _lightning_flash > 0.0:
		_lightning_flash = maxf(0.0, _lightning_flash - delta * 3.6)
	_cloud_drift += Vector2(delta * 0.0022, delta * 0.0009)
	if _thunder_delay >= 0.0:
		_thunder_delay -= delta
		if _thunder_delay <= 0.0:
			_thunder_delay = -1.0
			AudioManager.play_sfx("thunder", -4.0, randf_range(0.86, 1.08))
	if GameState.weather_mode == "storm":
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			trigger_lightning_flash(randf_range(0.55, 1.45))
			_lightning_timer = randf_range(7.5, 14.0)
	# Throttle group-scanning atmosphere updates to ~8.3 Hz to keep driving frame pacing silky
	_sky_update_timer += delta
	_day_lights_sync_timer += delta
	_wet_sync_timer += delta
	_atm_timer += delta
	if _atm_timer >= 0.12 or _lightning_flash > 0.01:
		_atm_timer = 0.0
		_apply_atmosphere()
	AudioManager.update_weather_audio(GameState.weather_mode, GameState.is_driving)

	var active_cam: Camera3D = get_viewport().get_camera_3d()
	if active_cam != null:
		var autumn_w_amb: float = _get_autumn_weight_at(active_cam.global_position)
		AudioManager.update_biome_ambience(active_cam.global_position, GameState.time_of_day, GameState.weather_mode, autumn_w_amb)
		if _valley_fog_vol != null:
			_valley_fog_vol.global_position = Vector3(active_cam.global_position.x, active_cam.global_position.y - 8.0, active_cam.global_position.z)
		if _rain_particles != null:
			var is_wet: bool = GameState.weather_mode == "rain" or GameState.weather_mode == "storm"
			_rain_particles.global_position = active_cam.global_position + Vector3(0.0, 7.5, 0.0)
			_rain_particles.emitting = is_wet
			_rain_particles.amount_ratio = 1.0 if GameState.weather_mode == "storm" else 0.56
		if _leaf_particles != null:
			var has_living_nature: bool = (_parent_world != null and _parent_world.get("_living_nature") != null)
			if has_living_nature:
				_leaf_particles.emitting = false
				_leaf_particles.visible = false
			else:
				_leaf_particles.visible = true
				_leaf_particles.global_position = active_cam.global_position + Vector3(0.0, 3.8, 0.0)
				_leaf_particles.emitting = autumn_w_amb >= 0.45 and GameState.weather_mode != "rain" and GameState.weather_mode != "storm"

	_hud_timer += delta
	var hud_interval: float = 0.2 if (not GameState.time_frozen and GameState.time_speed_scale > 1.5) else 0.5
	if _hud_timer >= hud_interval:
		_hud_timer = 0.0
		_emit_hud_update()


func _get_autumn_weight_at(world_pos: Vector3) -> float:
	if _parent_world != null:
		var pen: Variant = _parent_world.get("peninsula")
		if pen != null and pen.has_method("get_autumn_weight"):
			return float(pen.call("get_autumn_weight", world_pos))
	return smoothstep(10.0, 24.0, maxf(0.0, world_pos.y))


func trigger_lightning_flash(thunder_wait: float = 0.85) -> void:
	_lightning_flash = 1.0
	_thunder_delay = thunder_wait
	_sky_update_timer = 1.0
	_day_lights_cleared = false
	_apply_atmosphere()


func set_time_and_weather(hour: float, weather: String) -> void:
	GameState.time_of_day = fposmod(hour, 24.0)
	GameState.weather_mode = weather
	if weather != "storm":
		_lightning_flash = 0.0
		_thunder_delay = -1.0
	_sky_update_timer = 1.0
	_day_lights_cleared = false
	_apply_atmosphere()
	if _rain_particles != null:
		_rain_particles.emitting = weather == "rain" or weather == "storm"
		_rain_particles.amount_ratio = 1.0 if weather == "storm" else 0.56
	AudioManager.update_weather_audio(GameState.weather_mode, GameState.is_driving)
	for car: Node in get_tree().get_nodes_in_group("player_vehicle"):
		if is_instance_valid(car) and car.has_method("refresh_headlight_intensity_now"):
			car.call("refresh_headlight_intensity_now")
	_emit_hud_update()
	GameState.admin_world_state_changed.emit()


func set_admin_world_state(hour: float, weather: String, frozen: bool, speed_scale: float, sync_wipers: bool = true) -> void:
	var prev_weather: String = GameState.weather_mode
	GameState.time_frozen = frozen
	GameState.time_speed_scale = clampf(speed_scale, 0.0, 50.0)
	set_time_and_weather(hour, weather)
	if sync_wipers and weather != prev_weather:
		for car: Node in get_tree().get_nodes_in_group("player_vehicle"):
			if is_instance_valid(car) and car.has_method("sync_wipers_for_weather_change"):
				var is_occ: bool = bool(car.get("is_occupied")) or bool(car.get("is_passenger_occupied"))
				if is_occ:
					car.call("sync_wipers_for_weather_change", weather)


func rest_until_morning() -> void:
	var next_weather: String = "sunny"
	match GameState.weather_mode:
		"sunny":
			next_weather = "mist"
		"mist":
			next_weather = "rain"
		"rain":
			next_weather = "storm"
		_:
			next_weather = "sunny"
	set_time_and_weather(7.5, next_weather)
	for tc: Node in get_tree().get_nodes_in_group("traffic_cars"):
		if is_instance_valid(tc) and tc.has_method("reset_to_cruise"):
			tc.call("reset_to_cruise")


func advance_hours(hours: float) -> void:
	GameState.time_of_day = fposmod(GameState.time_of_day + hours, 24.0)
	_sky_update_timer = 1.0
	_day_lights_cleared = false
	_apply_atmosphere()
	_emit_hud_update()


func _emit_hud_update() -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	var region_lbl: String = GameState.get_region_name_for_pos(cam.global_position) if cam != null else "Körfez Kıyısı"
	GameState.atmosphere_updated.emit(
		GameState.format_clock(),
		GameState.get_weather_label(),
		region_lbl
	)


func _build_rain_particles() -> void:
	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "RainParticles"
	_rain_particles.amount = 480
	_rain_particles.lifetime = 0.75
	_rain_particles.emitting = GameState.weather_mode == "rain" or GameState.weather_mode == "storm"
	_rain_particles.amount_ratio = 1.0 if GameState.weather_mode == "storm" else 0.56
	_rain_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain_particles.visibility_aabb = AABB(Vector3(-22.0, -18.0, -22.0), Vector3(44.0, 26.0, 44.0))

	var proc_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc_mat.emission_box_extents = Vector3(16.0, 1.5, 16.0)
	proc_mat.direction = Vector3(0.08, -1.0, 0.05)
	proc_mat.spread = 4.0
	proc_mat.initial_velocity_min = 18.0
	proc_mat.initial_velocity_max = 22.0
	proc_mat.gravity = Vector3(0.0, -6.0, 0.0)
	_rain_particles.process_material = proc_mat

	var drop_mesh: BoxMesh = BoxMesh.new()
	drop_mesh.size = Vector3(0.016, 0.62, 0.016)
	var drop_mat: StandardMaterial3D = StandardMaterial3D.new()
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mat.albedo_color = Color(0.76, 0.86, 0.94, 0.34)
	drop_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	drop_mat.distance_fade_min_distance = 1.50
	drop_mat.distance_fade_max_distance = 2.80
	drop_mat.render_priority = 1
	drop_mesh.material = drop_mat
	_rain_particles.draw_pass_1 = drop_mesh
	add_child(_rain_particles)


func _build_leaf_particles() -> void:
	_leaf_particles = GPUParticles3D.new()
	_leaf_particles.name = "AutumnLeafParticles"
	_leaf_particles.amount = 36
	_leaf_particles.lifetime = 3.8
	_leaf_particles.emitting = false
	_leaf_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_leaf_particles.visibility_aabb = AABB(Vector3(-24.0, -14.0, -24.0), Vector3(48.0, 22.0, 48.0))

	var proc_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc_mat.emission_box_extents = Vector3(16.0, 2.0, 16.0)
	proc_mat.direction = Vector3(0.45, -0.85, 0.25)
	proc_mat.spread = 35.0
	proc_mat.initial_velocity_min = 1.4
	proc_mat.initial_velocity_max = 2.6
	proc_mat.gravity = Vector3(0.15, -0.50, 0.08)
	proc_mat.angular_velocity_min = -100.0
	proc_mat.angular_velocity_max = 100.0
	proc_mat.angle_min = 0.0
	proc_mat.angle_max = 360.0
	_leaf_particles.process_material = proc_mat

	var leaf_mesh: BoxMesh = BoxMesh.new()
	leaf_mesh.size = Vector3(0.10, 0.01, 0.07)
	var leaf_mat: StandardMaterial3D = StandardMaterial3D.new()
	leaf_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	leaf_mat.albedo_color = Color(0.86, 0.44, 0.18)
	leaf_mat.emission_enabled = true
	leaf_mat.emission = Color(0.86, 0.42, 0.16)
	leaf_mat.emission_energy_multiplier = 0.22
	leaf_mat.roughness = 0.85
	leaf_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	leaf_mat.distance_fade_min_distance = 1.50
	leaf_mat.distance_fade_max_distance = 2.80
	leaf_mat.render_priority = 2
	leaf_mesh.material = leaf_mat
	_leaf_particles.draw_pass_1 = leaf_mesh
	add_child(_leaf_particles)


func _apply_atmosphere() -> void:
	var h: float = fposmod(GameState.time_of_day, 24.0)
	# Smooth sun elevation curve: peaks at 12:00, horizon at 06:00 and 18:00
	var day_angle: float = ((h - 6.0) / 12.0) * PI
	var elev: float = sin(day_angle) # -1 (midnight) .. +1 (noon)
	# Keep afternoon (16:00–17:45) brightly sunlit with warm golden light instead of dim twilight!
	var sun_up: float = smoothstep(-0.10, 0.24, elev)
	var golden: float = clampf(1.0 - absf(elev - 0.20) / 0.38, 0.0, 1.0)
	var night_factor: float = clampf(1.0 - smoothstep(-0.12, 0.16, elev), 0.0, 1.0)
	var deep_night: float = smoothstep(-0.22, -0.58, elev)

	var weather_dim: float = 1.0
	if GameState.weather_mode == "storm":
		weather_dim = 0.42
	elif GameState.weather_mode == "rain":
		weather_dim = 0.58
	elif GameState.weather_mode == "overcast":
		weather_dim = 0.72
	elif GameState.weather_mode == "mist":
		weather_dim = 0.78

	var cam: Camera3D = get_viewport().get_camera_3d()
	var cam_pos: Vector3 = cam.global_position if cam != null else Vector3.ZERO
	var alt: float = maxf(0.0, cam_pos.y)
	var teleported: bool = _cur_zone_blend.is_empty() or cam_pos.distance_squared_to(_last_zone_cam_pos) > 14400.0
	_last_zone_cam_pos = cam_pos
	var cs: Dictionary = _blend_color_script(_get_sub_zone_color_script(cam_pos), teleported)

	var highland_t: float = smoothstep(14.0, 36.0, alt)
	var clim_elev: float = highland_t
	var clim_arid: float = 0.45
	var clim_lagoon: float = 0.0
	var clim_canyon: float = 0.0
	if _parent_world != null and cam != null:
		var pen_clim: Variant = _parent_world.get("peninsula")
		if pen_clim != null and pen_clim.has_method("get_climate_at"):
			var clim: Dictionary = pen_clim.call("get_climate_at", cam.global_position) as Dictionary
			clim_elev = float(clim.get("elevation", highland_t))
			clim_arid = float(clim.get("aridity", 0.45))
			clim_lagoon = float(clim.get("lagoon", 0.0))
			clim_canyon = float(clim.get("canyon", 0.0))
			highland_t = smoothstep(0.26, 0.72, clim_elev)

	var zone_sun_tint: Color = cs["sun_tint"] as Color
	var zone_vol_density: float = float(cs["vol_density"])
	var zone_vol_energy: float = float(cs["vol_energy"])

	var is_night_moon: bool = elev < -0.10
	if _sun_light != null:
		if is_night_moon:
			# Rotate SunLight below horizon so Sky3D switches seamlessly to Milky Way & Moon!
			var night_pitch: float = lerpf(6.0, 42.0, clampf((-elev - 0.10) / 0.85, 0.0, 1.0))
			_sun_light.rotation_degrees = Vector3(night_pitch, -108.0, 0.0)
			_sun_light.light_energy = 0.0 if _moon_light != null else (lerpf(0.28, 0.035, deep_night) * weather_dim + _lightning_flash * 2.2)
			_sun_light.light_volumetric_fog_energy = 0.0
			_sun_light.shadow_enabled = false
		else:
			var pitch_deg: float = lerpf(-14.0, -60.0, sun_up)
			# Sunrise east inland (+78) -> Sunset west-northwest over Aegean cove (-108)
			var yaw_deg: float = lerpf(78.0, -108.0, clampf((h - 6.0) / 12.0, 0.0, 1.0))
			_sun_light.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)
			var sunset_col: Color = Color(1.0, 0.60, 0.28)
			var dawn_moon: Color = Color(0.56, 0.68, 0.92)
			var light_col: Color = dawn_moon.lerp(zone_sun_tint, sun_up).lerp(sunset_col, golden * 0.82)
			if GameState.weather_mode == "rain":
				light_col = light_col.lerp(Color(0.58, 0.68, 0.78), 0.42)
			elif GameState.weather_mode == "overcast":
				light_col = light_col.lerp(Color(0.76, 0.80, 0.85), 0.38)
			elif GameState.weather_mode == "storm":
				light_col = light_col.lerp(Color(0.46, 0.58, 0.74), 0.62)
			if _lightning_flash > 0.01:
				light_col = light_col.lerp(Color(0.88, 0.94, 1.0), _lightning_flash * 0.8)
			_sun_light.light_color = light_col
			_sun_light.light_energy = lerpf(0.88, 1.82, sun_up) * weather_dim + _lightning_flash * 2.2
			_sun_light.light_volumetric_fog_energy = (zone_vol_energy * 0.62 + golden * 0.72) * weather_dim
			_sun_light.shadow_enabled = true
			if GameState.weather_mode == "storm":
				_sun_light.shadow_opacity = 0.18
				_sun_light.shadow_blur = 3.2
			elif GameState.weather_mode == "rain":
				_sun_light.shadow_opacity = 0.34
				_sun_light.shadow_blur = 2.8
			elif GameState.weather_mode == "overcast":
				_sun_light.shadow_opacity = 0.48
				_sun_light.shadow_blur = 2.4
			elif GameState.weather_mode == "mist":
				_sun_light.shadow_opacity = 0.62
				_sun_light.shadow_blur = 2.1
			else:
				_sun_light.shadow_opacity = 0.92
				_sun_light.shadow_blur = 1.35

	if _moon_light != null:
		_moon_light.rotation_degrees = Vector3(-36.0, -34.0, 0.0)
		if is_night_moon:
			_moon_light.light_color = Color(0.38, 0.52, 0.82).lerp(Color(0.86, 0.93, 1.0), _lightning_flash * 0.85)
			_moon_light.light_energy = lerpf(0.28, 0.035, deep_night) * weather_dim + _lightning_flash * 2.2
			_moon_light.light_volumetric_fog_energy = lerpf(0.85, 0.08, deep_night)
		else:
			_moon_light.light_energy = 0.0
			_moon_light.light_volumetric_fog_energy = 0.0

	# Smoothly scale dusk/night streetlamps, station lights, town windows & visible lighthouse beams
	var lamp_t: float = smoothstep(0.12, 0.72, night_factor)
	var need_light_scan: bool = (lamp_t > 0.01) or (not _day_lights_cleared) or (_day_lights_sync_timer >= 2.5)
	if need_light_scan:
		var dusk_cull_sq: float = _dusk_light_cull_m * _dusk_light_cull_m
		var dusk_fade_lo: float = maxf(0.0, _dusk_light_cull_m - 50.0)
		for lnode: Node in get_tree().get_nodes_in_group("dusk_lights"):
			var omni: Light3D = lnode as Light3D
			if omni == null:
				continue
			if lamp_t <= 0.01:
				omni.visible = false
				omni.light_energy = 0.0
				continue
			var dd_sq: float = cam_pos.distance_squared_to(omni.global_position)
			if dd_sq > dusk_cull_sq:
				omni.visible = false
				omni.light_energy = 0.0
				continue
			var dd_fade: float = 1.0 - smoothstep(dusk_fade_lo, _dusk_light_cull_m, sqrt(dd_sq))
			var base_e: float = float(omni.get_meta("base_energy", 2.6))
			omni.visible = true
			omni.light_energy = base_e * lerpf(0.0, 1.15, lamp_t) * dd_fade
	if _parent_world != null and _parent_world.has_method("set_night_window_factor"):
		_parent_world.call("set_night_window_factor", night_factor)
	if _parent_world != null and _parent_world.has_method("set_road_lamp_factor"):
		var mist_boost: float = 1.35 if (GameState.weather_mode in ["mist", "rain", "storm"]) else 1.0
		_parent_world.call("set_road_lamp_factor", lamp_t, mist_boost)
	if need_light_scan:
		var t_now_s: float = float(Time.get_ticks_msec()) * 0.001
		var road_cull_sq: float = _road_light_cull_m * _road_light_cull_m
		var road_fade_lo: float = maxf(0.0, _road_light_cull_m - 50.0)
		for rnode: Node in get_tree().get_nodes_in_group("road_spot_lights"):
			var sl: SpotLight3D = rnode as SpotLight3D
			if sl == null:
				continue
			if lamp_t <= 0.01:
				sl.visible = false
				sl.light_energy = 0.0
				continue
			var d_sq: float = cam_pos.distance_squared_to(sl.global_position)
			if d_sq > road_cull_sq:
				sl.visible = false
				sl.light_energy = 0.0
				continue
			var d_fade: float = 1.0 - smoothstep(road_fade_lo, _road_light_cull_m, sqrt(d_sq))
			var base_se: float = float(sl.get_meta("base_energy", 5.8))
			var flk: float = 1.0
			if sl.has_meta("flicker_seed"):
				var fs: float = float(sl.get_meta("flicker_seed", 0.0))
				flk = 0.88 + 0.12 * sin(t_now_s * 6.8 + fs) * cos(t_now_s * 17.3 + fs * 1.7)
			sl.visible = true
			sl.light_energy = base_se * lamp_t * d_fade * flk
		if lamp_t <= 0.01:
			_day_lights_cleared = true
			_day_lights_sync_timer = 0.0
		else:
			_day_lights_cleared = false
	if get_tree().get_node_count_in_group("lighthouse_beams") > 0:
		for bnode: Node in get_tree().get_nodes_in_group("lighthouse_beams"):
			var bmi: MeshInstance3D = bnode as MeshInstance3D
			if bmi != null and bmi.material_override is ShaderMaterial:
				var bmat: ShaderMaterial = bmi.material_override as ShaderMaterial
				var alpha: float = lerpf(0.06, 0.36, night_factor)
				if GameState.weather_mode == "mist" or GameState.weather_mode == "rain" or GameState.weather_mode == "storm":
					alpha = minf(0.52, alpha + 0.12)
				bmat.set_shader_parameter("beam_color", Color(1.0, 0.86, 0.46, alpha))

	# Smoothly modulate wetness on coastline_road ShaderMaterials (only when changed or periodic chunk sync)
	if _parent_world != null:
		var target_wet: float = 0.0
		if GameState.weather_mode == "storm":
			target_wet = 1.0
		elif GameState.weather_mode == "rain":
			target_wet = 0.78
		elif GameState.weather_mode == "mist":
			target_wet = 0.24
		# Regional shaded/misty road moisture floor so forest asphalt catches golden & lamp specular
		var pen_wet: Variant = _parent_world.get("peninsula")
		if pen_wet != null and pen_wet.has_method("get_chunk_index_near") and pen_wet.has_method("get_chunk"):
			var wci: int = int(pen_wet.call("get_chunk_index_near", cam_pos))
			var wch: Dictionary = pen_wet.call("get_chunk", wci) as Dictionary
			var wsz: String = str(wch.get("sub_zone_id", ""))
			var forest_damp: float = 0.0
			if wsz == "green_tree_tunnel":
				forest_damp = 0.26
			elif wsz in ["mistwood_switchbacks", "mistwood_summit"]:
				forest_damp = 0.18
			elif wsz in ["cedar_valley", "riverbend_road"]:
				forest_damp = 0.10
			target_wet = maxf(target_wet, forest_damp)
		if absf(target_wet - _last_road_wetness) > 0.005 or _wet_sync_timer >= 2.5:
			_last_road_wetness = target_wet
			_wet_sync_timer = 0.0
			var r_mats_var: Variant = _parent_world.get("_road_mats")
			if r_mats_var is Dictionary:
				var r_mats: Dictionary = r_mats_var as Dictionary
				for rk: Variant in r_mats.keys():
					var rm: Variant = r_mats[rk]
					if rm is ShaderMaterial:
						(rm as ShaderMaterial).set_shader_parameter("wetness", target_wet)
			var sh_mats_var: Variant = _parent_world.get("_shoulder_mats")
			if sh_mats_var is Dictionary:
				var sh_mats: Dictionary = sh_mats_var as Dictionary
				for sk: Variant in sh_mats.keys():
					var sm_i: Variant = sh_mats[sk]
					if sm_i is ShaderMaterial:
						(sm_i as ShaderMaterial).set_shader_parameter("wetness", target_wet * 0.75)
			var lot_mat: Variant = _parent_world.get("_mat_parking_lot")
			if lot_mat is ShaderMaterial:
				(lot_mat as ShaderMaterial).set_shader_parameter("wetness", target_wet)
			var road_mat: Variant = _parent_world.get("_mat_asphalt")
			if road_mat is ShaderMaterial:
				(road_mat as ShaderMaterial).set_shader_parameter("wetness", target_wet)
			elif road_mat is StandardMaterial3D:
				var rm_std: StandardMaterial3D = road_mat as StandardMaterial3D
				rm_std.roughness = lerpf(lerpf(0.88, 0.68, night_factor), 0.26, target_wet)
				rm_std.metallic_specular = lerpf(0.50, 0.78, target_wet)

	if _world_env == null or _world_env.environment == null:
		return
	var env: Environment = _world_env.environment
	var sky: Sky = env.sky
	var sky_shader_mat: ShaderMaterial = sky.sky_material as ShaderMaterial if sky != null else null
	var sky_mat: ProceduralSkyMaterial = sky.sky_material as ProceduralSkyMaterial if sky != null else null

	# Pack 16B: 15 Sub-Zone Color Script blended smoothly across biomes & time of day
	var gold_hor: Color = Color(0.98, 0.54, 0.22)
	var night_top: Color = Color(0.055, 0.088, 0.18).lerp(Color(0.006, 0.009, 0.020), deep_night)
	var night_hor: Color = Color(0.11, 0.16, 0.28).lerp(Color(0.012, 0.018, 0.032), deep_night)

	var day_top: Color = cs["sky_top"] as Color
	var day_hor: Color = (cs["sky_hor"] as Color).lerp(gold_hor, golden * lerpf(0.50, 0.38, highland_t))
	var ground_bounce: Color = cs["ground_bounce"] as Color
	var top_col: Color = night_top.lerp(day_top, sun_up)
	var hor_col: Color = night_hor.lerp(day_hor, sun_up)
	if GameState.weather_mode == "storm":
		top_col = top_col.lerp(Color(0.11, 0.16, 0.24), 0.72)
		hor_col = hor_col.lerp(Color(0.26, 0.32, 0.42), 0.68)
	elif GameState.weather_mode == "rain":
		top_col = top_col.lerp(Color(0.22, 0.29, 0.38), 0.50)
		hor_col = hor_col.lerp(Color(0.42, 0.48, 0.56), 0.52)
	elif GameState.weather_mode == "overcast":
		top_col = top_col.lerp(Color(0.46, 0.52, 0.58), 0.48)
		hor_col = hor_col.lerp(Color(0.62, 0.66, 0.70), 0.52)
	elif GameState.weather_mode == "mist":
		hor_col = hor_col.lerp(Color(0.66, 0.73, 0.72), 0.44)
	if _lightning_flash > 0.01:
		top_col = top_col.lerp(Color(0.68, 0.78, 0.96), _lightning_flash * 0.62)
		hor_col = hor_col.lerp(Color(0.82, 0.88, 1.0), _lightning_flash * 0.70)

	var sun_vec: Vector3 = _sun_light.global_basis.z.normalized() if _sun_light != null else Vector3(-0.55, 0.32, -0.76)
	var sun_col_eff: Color = _sun_light.light_color if _sun_light != null else Color(1.0, 0.88, 0.64)
	var cloud_cov: float = 0.42 + highland_t * 0.14
	if GameState.weather_mode == "mist":
		cloud_cov = 0.68
	elif GameState.weather_mode == "overcast":
		cloud_cov = 0.86
	elif GameState.weather_mode == "rain":
		cloud_cov = 0.80
	elif GameState.weather_mode == "storm":
		cloud_cov = 0.92
	if clim_canyon > 0.2:
		cloud_cov = lerpf(cloud_cov, 0.28, clim_canyon * 0.65)

	if sky_shader_mat != null and _is_sky3d_mat:
		# Throttle Sky3D uniform pushes (~3.5 Hz; instant on weather/time/lightning/teleport)
		var need_sky_push: bool = (
			(_sky_update_timer >= 0.28)
			or (GameState.weather_mode != _last_sky_weather)
			or (absf(h - _last_sky_hour) > 0.04)
			or (_lightning_flash > 0.01)
			or teleported
		)
		if need_sky_push:
			_sky_update_timer = 0.0
			_last_sky_weather = GameState.weather_mode
			_last_sky_hour = h
			# Hybrid Sky3D volumetric cumulus/cirrus + Milky Way + Moon synced to Coastline '94 Color Script
			var day_tint: Color = Color(0.72, 0.86, 1.0).lerp(day_top.lightened(0.35), 0.45)
			if GameState.weather_mode == "storm":
				day_tint = day_tint.lerp(Color(0.20, 0.26, 0.34), 0.86)
			elif GameState.weather_mode == "rain":
				day_tint = day_tint.lerp(Color(0.36, 0.43, 0.52), 0.76)
			elif GameState.weather_mode == "overcast":
				day_tint = day_tint.lerp(Color(0.54, 0.59, 0.66), 0.65)
			var hor_tint: Color = hor_col.lerp(Color(1.0, 0.56, 0.30), golden * 0.72)
			var dusk_cloud_dim: float = smoothstep(0.10, 0.85, night_factor)
			sky_shader_mat.set_shader_parameter("atm_day_tint", day_tint)
			sky_shader_mat.set_shader_parameter("atm_horizon_light_tint", hor_tint)
			sky_shader_mat.set_shader_parameter("atm_night_tint", Color(0.045, 0.062, 0.11, 0.34).lerp(Color(0.008, 0.012, 0.022, 0.12), deep_night))
			sky_shader_mat.set_shader_parameter("atm_darkness", lerpf(0.46, 0.72, deep_night))
			sky_shader_mat.set_shader_parameter("sun_light_color", sun_col_eff)
			sky_shader_mat.set_shader_parameter("ground_color", night_top.lerp(ground_bounce, sun_up))
			sky_shader_mat.set_shader_parameter("cumulus_coverage", clampf(lerpf(0.36, 0.88, cloud_cov) * lerpf(1.0, 0.58, dusk_cloud_dim), 0.22, 0.90))
			sky_shader_mat.set_shader_parameter("cumulus_intensity", lerpf(0.56, 0.24, clampf(1.0 - weather_dim, 0.0, 1.0)) * lerpf(1.0, 0.08, dusk_cloud_dim))
			sky_shader_mat.set_shader_parameter("cumulus_position", _cloud_drift)
			sky_shader_mat.set_shader_parameter("cirrus_coverage", clampf(cloud_cov * 0.78, 0.18, 0.72))
			sky_shader_mat.set_shader_parameter("cirrus_intensity", lerpf(1.8, 0.14, dusk_cloud_dim))
			sky_shader_mat.set_shader_parameter("cirrus_position1", _cloud_drift * 0.35)
			sky_shader_mat.set_shader_parameter("cirrus_position2", _cloud_drift * 0.22 + Vector2(0.18, 0.09))
			sky_shader_mat.set_shader_parameter("clouds_night_color", Color(0.055, 0.068, 0.115).lerp(Color(0.008, 0.012, 0.022), dusk_cloud_dim))
			sky_shader_mat.set_shader_parameter("starmap_color", Color(0.84, 0.88, 1.0, lerpf(0.95, 0.18, 1.0 - weather_dim)))
			sky_shader_mat.set_shader_parameter("star_field_color", Color(1.0, 1.0, 1.0, lerpf(1.0, 0.22, 1.0 - weather_dim)))
			sky_shader_mat.set_shader_parameter("star_scintillation_offset", fposmod(_cloud_drift.x * 4.0, 100.0))
			sky_shader_mat.set_shader_parameter("starmap_matrix", Basis.from_euler(Vector3(2.6555, -0.23935 + h * 0.08, 0.4505)))
			if _moon_light != null:
				sky_shader_mat.set_shader_parameter("moon_matrix", _moon_light.global_basis.inverse())
	elif sky_mat != null:
		sky_mat.sky_top_color = top_col
		sky_mat.sky_horizon_color = hor_col
		sky_mat.ground_bottom_color = night_top.lerp(ground_bounce, sun_up)
		sky_mat.ground_horizon_color = hor_col.darkened(0.06)

	# Lifted cool sky-bounce ambient in day/twilight (crisp Firewatch shadow contrast); near pitch-black at deep night!
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = lerpf(lerpf(0.38, 0.56, sun_up), 0.08, deep_night)
	env.ambient_light_color = Color(0.20, 0.30, 0.48).lerp(Color(0.015, 0.022, 0.042), deep_night).lerp(Color(0.54, 0.70, 0.94), sun_up)
	env.ambient_light_energy = lerpf(lerpf(0.32, 0.36, sun_up), 0.035, deep_night) * lerpf(0.80, 1.0, weather_dim) + _lightning_flash * 0.90

	# Pack 16A/16B: Stylized 90s postcard AgX tonemap + 3D Kodachrome LUT
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = lerpf(lerpf(1.06, 1.02, sun_up), 0.90, deep_night)
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_saturation = lerpf(1.22, 1.12, highland_t * 0.75) * (0.86 if GameState.weather_mode == "storm" else (0.90 if GameState.weather_mode == "rain" else (0.94 if GameState.weather_mode == "overcast" else 1.0)))
	env.adjustment_contrast = lerpf(1.06, 1.09, highland_t)
	env.adjustment_brightness = lerpf(1.00, 0.98, night_factor * 0.40)
	env.ssao_enabled = _ssao_preset_enabled
	if env.ssao_enabled:
		env.ssao_intensity = lerpf(1.45, 0.65, deep_night) * _ssao_preset_scale
	env.ssil_enabled = _ssil_preset_enabled
	if env.ssil_enabled:
		env.ssil_intensity = lerpf(0.42, 0.10, deep_night)

	# Synchronized drifting cloud shadows across terrain, road, architecture & foliage
	var cloud_sh_str: float = clampf(sun_up * weather_dim * sin(clampf(cloud_cov, 0.0, 1.0) * PI), 0.0, 1.0) * 0.36 * (1.0 - night_factor)
	if _parent_world != null and _parent_world.has_method("set_cloud_shadow_params"):
		var cloud_sh_tint: Color = Color(0.72, 0.82, 0.98).lerp(Color(0.84, 0.78, 0.86), golden * 0.55)
		var sun_back_scale: float = clampf(sun_up * (1.0 - night_factor), 0.0, 1.0)
		_parent_world.call("set_cloud_shadow_params", cloud_sh_str, cloud_cov, cloud_sh_tint, sun_back_scale)
	if _parent_world != null and _parent_world.has_method("update_living_nature"):
		_parent_world.call("update_living_nature", cam_pos, h, GameState.weather_mode, lamp_t, cloud_cov, cloud_sh_str)

	# Base exponential fog dialed low so Aerial Perspective V2 owns depth cleanly
	# (Keep fog_aerial_perspective >= 0.48 per project contract!)
	var base_fog: float = lerpf(0.00018, 0.00038, highland_t)
	if clim_lagoon > 0.02:
		base_fog = lerpf(base_fog, 0.00016, clim_lagoon)
	if clim_canyon > 0.02:
		base_fog = lerpf(base_fog, 0.00024, clim_canyon)
	if clim_elev > 0.62:
		base_fog = lerpf(base_fog, 0.00026, smoothstep(0.62, 0.88, clim_elev))
	if GameState.weather_mode == "mist":
		base_fog += 0.0014
	elif GameState.weather_mode == "overcast":
		base_fog += 0.0005
	elif GameState.weather_mode == "rain":
		base_fog += 0.0016
	elif GameState.weather_mode == "storm":
		base_fog += 0.0022

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_aerial_perspective = lerpf(0.62, 0.78, highland_t)
	env.fog_sky_affect = 0.08
	env.fog_height = 0.0
	env.fog_height_density = 0.0
	var fog_tint: Color = hor_col.lerp(Color(0.50, 0.62, 0.68), highland_t * 0.28 * (1.0 - clim_canyon * 0.8))
	if clim_canyon > 0.02:
		fog_tint = fog_tint.lerp(Color(0.84, 0.58, 0.42), clim_canyon * 0.40)
	fog_tint = fog_tint.lerp(Color(0.008, 0.012, 0.022), deep_night)
	env.fog_light_color = fog_tint
	env.fog_density = base_fog
	env.fog_sun_scatter = lerpf(0.24, 0.14, highland_t) * (1.0 - night_factor * 0.90)

	# Forward+ Volumetric Fog God Rays (subtle shafts only; no orange soup!)
	env.volumetric_fog_enabled = _vol_fog_preset_enabled
	if env.volumetric_fog_enabled:
		var vol_w_mult: float = 1.0
		if GameState.weather_mode == "mist":
			vol_w_mult = 1.55
		elif GameState.weather_mode == "rain":
			vol_w_mult = 1.30
		elif GameState.weather_mode == "storm":
			vol_w_mult = 1.45
		env.volumetric_fog_density = lerpf(zone_vol_density * 0.46 * vol_w_mult, 0.0010, deep_night)
		env.volumetric_fog_albedo = Color(0.92, 0.94, 0.97).lerp(cs["fog_near"] as Color, 0.35).lerp(sun_col_eff, golden * 0.22).lerp(Color(0.26, 0.32, 0.44), night_factor * 0.65)
		env.volumetric_fog_anisotropy = lerpf(0.72, 0.84, golden)
		env.volumetric_fog_sky_affect = 0.0

	# Low-valley 3D-noise FogVolume hugging ditches/valleys below road eye level
	if _valley_fog_vol != null:
		_valley_fog_vol.visible = _valley_mist_preset_enabled
	if _valley_fog_mat != null:
		var v_dens: float = 0.0
		if _valley_mist_preset_enabled and deep_night <= 0.85:
			v_dens = lerpf(0.012, 0.028, highland_t) * (1.0 - clim_canyon * 0.85) * (1.55 if GameState.weather_mode == "mist" else 1.0) * (1.0 - deep_night)
		_valley_fog_mat.density = v_dens
		_valley_fog_mat.albedo = hor_col.lerp(Color(0.94, 0.96, 0.98), 0.35)

	# Sis V2 (Paket A): Firewatch/BotW Aerial Perspective with Sky3D horizon sync & road-relative height pooling
	if _depth_fog_mat != null:
		var f_near: Color = (cs["fog_near"] as Color).lerp(Color(0.98, 0.72, 0.48), golden * 0.34)
		var f_mid: Color = (cs["fog_mid"] as Color).lerp(Color(0.84, 0.50, 0.48), golden * 0.34)
		var f_far: Color = (cs["fog_far"] as Color).lerp(Color(0.24, 0.20, 0.44), golden * 0.52)
		var sky_h_col: Color = hor_col.lerp(Color(1.0, 0.62, 0.38), golden * 0.55)
		if GameState.weather_mode == "mist":
			f_near = f_near.lerp(Color(0.70, 0.77, 0.76), 0.50)
			f_mid = f_mid.lerp(Color(0.54, 0.64, 0.66), 0.50)
		elif GameState.weather_mode == "overcast":
			f_near = f_near.lerp(Color(0.62, 0.66, 0.70), 0.35)
			f_mid = f_mid.lerp(Color(0.48, 0.54, 0.60), 0.35)
		elif GameState.weather_mode == "rain":
			f_near = f_near.lerp(Color(0.42, 0.48, 0.56), 0.55)
			f_mid = f_mid.lerp(Color(0.28, 0.36, 0.46), 0.55)
			f_far = f_far.lerp(Color(0.18, 0.24, 0.34), 0.55)
		elif GameState.weather_mode == "storm":
			f_near = f_near.lerp(Color(0.26, 0.32, 0.42), 0.65)
			f_mid = f_mid.lerp(Color(0.18, 0.24, 0.34), 0.65)
			f_far = f_far.lerp(Color(0.10, 0.14, 0.24), 0.65)
		var is_mist: bool = GameState.weather_mode == "mist"
		var f_str: float = float(cs["fog_strength"]) * 0.82 * (1.0 - deep_night) * (1.22 if is_mist else 1.0)
		_depth_fog_mat.set_shader_parameter("fog_near_color", f_near)
		_depth_fog_mat.set_shader_parameter("fog_mid_color", f_mid)
		_depth_fog_mat.set_shader_parameter("fog_far_color", f_far)
		_depth_fog_mat.set_shader_parameter("sky_horizon_color", sky_h_col)
		_depth_fog_mat.set_shader_parameter("sun_color", sun_col_eff)
		_depth_fog_mat.set_shader_parameter("sun_dir", sun_vec)
		_depth_fog_mat.set_shader_parameter("fog_start", 30.0 if is_mist else 62.0)
		_depth_fog_mat.set_shader_parameter("fog_end", 620.0 if is_mist else 1100.0)
		_depth_fog_mat.set_shader_parameter("fog_strength", clampf(f_str, 0.0, 0.72))
		_depth_fog_mat.set_shader_parameter("base_y", cam_pos.y - 3.0)
		_depth_fog_mat.set_shader_parameter("height_top", float(cs["height_top"]))
		_depth_fog_mat.set_shader_parameter("height_falloff", 0.55)
		_depth_fog_mat.set_shader_parameter("valley_strength", (0.65 if is_mist else 0.48) * (1.0 - clim_canyon * 0.70))
		_depth_fog_mat.set_shader_parameter("sky_feather", 0.32 if is_mist else 0.58)
		_depth_fog_mat.set_shader_parameter("sun_scatter", lerpf(0.28, 0.44, golden) * (1.0 - night_factor * 0.90))

	# Harmonize layered distant mountain silhouette ranges with live sky/horizon shader palette
	if _parent_world != null and "_horizon_mats" in _parent_world:
		var h_mats_var: Variant = _parent_world.get("_horizon_mats")
		if h_mats_var is Array:
			var h_mats: Array = h_mats_var as Array
			for hi: int in range(h_mats.size()):
				var hm_var: Variant = h_mats[hi]
				if hm_var is ShaderMaterial:
					var hsm: ShaderMaterial = hm_var as ShaderMaterial
					var ridge_tint: Color = hor_col.lerp(top_col, 0.26 + float(hi) * 0.10)
					var h_col_eff: Color = fog_tint.lerp(hor_col, 0.55).lerp(Color(0.003, 0.005, 0.011), deep_night)
					var r_col_eff: Color = ridge_tint.darkened(0.08 * float(maxi(0, 2 - hi))).lerp(Color(0.005, 0.008, 0.017), deep_night)
					hsm.set_shader_parameter("horizon_color", h_col_eff)
					hsm.set_shader_parameter("ridge_color", r_col_eff)
					hsm.set_shader_parameter("sun_color", sun_col_eff)
					hsm.set_shader_parameter("sun_dir", sun_vec)
					hsm.set_shader_parameter("haze_mix", clampf(0.32 + float(hi) * 0.22 + (0.18 if GameState.weather_mode == "mist" else 0.0), 0.18, 0.88))
				elif hm_var is StandardMaterial3D:
					var hmat: StandardMaterial3D = hm_var as StandardMaterial3D
					hmat.albedo_color = hor_col.lerp(top_col, 0.35 + float(hi) * 0.12)

	# Sync glassy sunset ocean reflection & golden sun shimmer path with live sky/sun
	for onode: Node in get_tree().get_nodes_in_group("ocean_surface"):
		var omi: MeshInstance3D = onode as MeshInstance3D
		if omi != null and omi.visible and omi.material_override is ShaderMaterial:
			var omat: ShaderMaterial = omi.material_override as ShaderMaterial
			omat.set_shader_parameter("sun_dir", sun_vec)
			omat.set_shader_parameter("sun_color", sun_col_eff)
			omat.set_shader_parameter("sky_horizon_color", fog_tint.lerp(hor_col, 0.65))
			omat.set_shader_parameter("sky_zenith_color", top_col)


func apply_graphics_preset(cfg: Dictionary) -> void:
	_road_light_cull_m = float(cfg.get("road_light_cull", 125.0))
	_dusk_light_cull_m = float(cfg.get("dusk_light_cull", 135.0))
	_ssao_preset_enabled = bool(cfg.get("ssao", true))
	_ssao_preset_scale = clampf(float(cfg.get("ssao_scale", 1.0)), 0.0, 1.0)
	_ssil_preset_enabled = bool(cfg.get("ssil", false))
	_vol_fog_preset_enabled = bool(cfg.get("volumetric_fog", true))
	_valley_mist_preset_enabled = bool(cfg.get("valley_mist", true))
	if _sun_light != null:
		_sun_light.directional_shadow_mode = int(cfg.get("shadow_mode", DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)) as DirectionalLight3D.ShadowMode
		_sun_light.directional_shadow_max_distance = float(cfg.get("shadow_dist", 145.0))
	if _world_env != null and _world_env.environment != null:
		var env: Environment = _world_env.environment
		env.ssao_enabled = _ssao_preset_enabled
		env.ssil_enabled = _ssil_preset_enabled
		env.volumetric_fog_enabled = _vol_fog_preset_enabled
	if _valley_fog_vol != null:
		_valley_fog_vol.visible = _valley_mist_preset_enabled
	_sky_update_timer = 1.0
	_day_lights_cleared = false
	_apply_atmosphere()
