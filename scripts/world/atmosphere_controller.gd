class_name AtmosphereController
extends Node3D

@export var hours_per_real_second: float = 1.0 / 150.0 # ~1 in-game hour per 2.5 real minutes

var _world_env: WorldEnvironment = null
var _sun_light: DirectionalLight3D = null
var _rain_particles: GPUParticles3D = null
var _leaf_particles: GPUParticles3D = null
var _parent_world: Node = null
var _hud_timer: float = 0.0
var _atm_timer: float = 0.0
var _lightning_timer: float = 9.0
var _lightning_flash: float = 0.0
var _thunder_delay: float = -1.0


func _ready() -> void:
	add_to_group("atmosphere_controller")
	_parent_world = get_parent()
	if _parent_world != null:
		_world_env = _parent_world.get_node_or_null("WorldEnvironment") as WorldEnvironment
		_sun_light = _parent_world.get_node_or_null("SunLight") as DirectionalLight3D
	_build_rain_particles()
	_build_leaf_particles()
	_apply_atmosphere()
	_emit_hud_update()


func _process(delta: float) -> void:
	GameState.time_of_day = fposmod(GameState.time_of_day + delta * hours_per_real_second, 24.0)
	if not GameState.is_map_editor_active:
		var h_cur: float = fposmod(GameState.time_of_day, 24.0)
		var is_late_night: bool = (h_cur >= 22.0 or h_cur < 5.0)
		GameState.add_fatigue(delta * (0.0038 if is_late_night else 0.0014))
	if _lightning_flash > 0.0:
		_lightning_flash = maxf(0.0, _lightning_flash - delta * 3.6)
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
	# Throttle group-scanning atmosphere updates to ~15 Hz to keep driving frame pacing silky
	_atm_timer += delta
	if _atm_timer >= 0.066 or _lightning_flash > 0.01:
		_atm_timer = 0.0
		_apply_atmosphere()
	AudioManager.update_weather_audio(GameState.weather_mode, GameState.is_driving)

	var active_cam: Camera3D = get_viewport().get_camera_3d()
	if active_cam != null:
		var autumn_w_amb: float = _get_autumn_weight_at(active_cam.global_position)
		AudioManager.update_biome_ambience(active_cam.global_position, GameState.time_of_day, GameState.weather_mode, autumn_w_amb)
		if _rain_particles != null:
			var is_wet: bool = GameState.weather_mode == "rain" or GameState.weather_mode == "storm"
			_rain_particles.global_position = active_cam.global_position + Vector3(0.0, 7.5, 0.0)
			_rain_particles.emitting = is_wet
			_rain_particles.amount_ratio = 1.0 if GameState.weather_mode == "storm" else 0.56
		if _leaf_particles != null:
			_leaf_particles.global_position = active_cam.global_position + Vector3(0.0, 3.8, 0.0)
			_leaf_particles.emitting = autumn_w_amb >= 0.45 and GameState.weather_mode != "rain" and GameState.weather_mode != "storm"

	_hud_timer += delta
	if _hud_timer >= 0.5:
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
	_apply_atmosphere()


func set_time_and_weather(hour: float, weather: String) -> void:
	GameState.time_of_day = fposmod(hour, 24.0)
	GameState.weather_mode = weather
	if weather != "storm":
		_lightning_flash = 0.0
		_thunder_delay = -1.0
	_apply_atmosphere()
	if _rain_particles != null:
		_rain_particles.emitting = weather == "rain" or weather == "storm"
		_rain_particles.amount_ratio = 1.0 if weather == "storm" else 0.56
	_emit_hud_update()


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
	drop_mesh.size = Vector3(0.025, 0.72, 0.025)
	var drop_mat: StandardMaterial3D = StandardMaterial3D.new()
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mat.albedo_color = Color(0.76, 0.88, 0.96, 0.42)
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
	leaf_mat.albedo_color = Color(0.86, 0.44, 0.18)
	leaf_mat.emission_enabled = true
	leaf_mat.emission = Color(0.86, 0.42, 0.16)
	leaf_mat.emission_energy_multiplier = 0.22
	leaf_mat.roughness = 0.85
	leaf_mat.render_priority = 1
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
	elif GameState.weather_mode == "mist":
		weather_dim = 0.78

	var cam: Camera3D = get_viewport().get_camera_3d()
	var alt: float = maxf(0.0, cam.global_position.y) if cam != null else 0.0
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

	if _sun_light != null:
		var is_night_moon: bool = elev < -0.10
		if is_night_moon:
			# Preserve twilight blue, then drop sharply to near pitch-black after late dusk
			_sun_light.rotation_degrees = Vector3(-42.0, -34.0, 0.0)
			_sun_light.light_color = Color(0.36, 0.50, 0.80).lerp(Color(0.86, 0.93, 1.0), _lightning_flash * 0.85)
			_sun_light.light_energy = lerpf(0.28, 0.035, deep_night) * weather_dim + _lightning_flash * 2.2
		else:
			var pitch_deg: float = lerpf(-14.0, -60.0, sun_up)
			# Sunrise east inland (+78) -> Sunset west-northwest over Aegean cove (-108)
			var yaw_deg: float = lerpf(78.0, -108.0, clampf((h - 6.0) / 12.0, 0.0, 1.0))
			_sun_light.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)
			var noon_col: Color = Color(1.0, 0.94, 0.80)
			var sunset_col: Color = Color(1.0, 0.64, 0.32)
			var dawn_moon: Color = Color(0.56, 0.68, 0.92)
			var light_col: Color = dawn_moon.lerp(noon_col, sun_up).lerp(sunset_col, golden * 0.82)
			if highland_t > 0.01:
				light_col = light_col.lerp(Color(0.92, 0.88, 0.76), highland_t * 0.25)
			if GameState.weather_mode == "rain":
				light_col = light_col.lerp(Color(0.58, 0.68, 0.78), 0.42)
			elif GameState.weather_mode == "storm":
				light_col = light_col.lerp(Color(0.46, 0.58, 0.74), 0.62)
			if _lightning_flash > 0.01:
				light_col = light_col.lerp(Color(0.88, 0.94, 1.0), _lightning_flash * 0.8)
			_sun_light.light_color = light_col
			_sun_light.light_energy = lerpf(0.62, 1.24, sun_up) * weather_dim + _lightning_flash * 2.2

	# Smoothly scale dusk/night streetlamps, station lights & visible lighthouse beams
	for lnode: Node in get_tree().get_nodes_in_group("dusk_lights"):
		var omni: Light3D = lnode as Light3D
		if omni != null:
			var base_e: float = float(omni.get_meta("base_energy", 2.6))
			omni.light_energy = base_e * lerpf(0.14, 1.0, night_factor)
	for bnode: Node in get_tree().get_nodes_in_group("lighthouse_beams"):
		var bmi: MeshInstance3D = bnode as MeshInstance3D
		if bmi != null and bmi.material_override is ShaderMaterial:
			var bmat: ShaderMaterial = bmi.material_override as ShaderMaterial
			var alpha: float = lerpf(0.06, 0.36, night_factor)
			if GameState.weather_mode == "mist" or GameState.weather_mode == "rain" or GameState.weather_mode == "storm":
				alpha = minf(0.52, alpha + 0.12)
			bmat.set_shader_parameter("beam_color", Color(1.0, 0.86, 0.46, alpha))

	# Smoothly modulate wetness on all coastline_road ShaderMaterials (and legacy StandardMaterial3D fallback)
	if _parent_world != null:
		var target_wet: float = 0.0
		if GameState.weather_mode == "storm":
			target_wet = 1.0
		elif GameState.weather_mode == "rain":
			target_wet = 0.78
		elif GameState.weather_mode == "mist":
			target_wet = 0.24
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

	# Warm Aegean Postcard (coast) <-> Soft Twin Peaks Haze (highlands & night)
	var coast_top: Color = Color(0.10, 0.34, 0.70)
	var pine_top: Color = Color(0.16, 0.28, 0.40)
	var coast_hor: Color = Color(0.76, 0.81, 0.86)
	var pine_hor: Color = Color(0.62, 0.69, 0.70)
	var gold_hor: Color = Color(0.95, 0.62, 0.36)
	var night_top: Color = Color(0.055, 0.088, 0.18).lerp(Color(0.006, 0.009, 0.020), deep_night)
	var night_hor: Color = Color(0.11, 0.16, 0.28).lerp(Color(0.012, 0.018, 0.032), deep_night)

	var day_top: Color = coast_top.lerp(pine_top, highland_t * 0.78)
	var day_hor: Color = coast_hor.lerp(pine_hor, highland_t * 0.72).lerp(gold_hor, golden * lerpf(0.46, 0.36, highland_t))
	# Pack 11A 6-Climate atmosphere grading
	if clim_canyon > 0.02:
		day_top = day_top.lerp(Color(0.24, 0.48, 0.78), clim_canyon * 0.65)
		day_hor = day_hor.lerp(Color(0.96, 0.70, 0.48), clim_canyon * 0.72)
	if clim_lagoon > 0.02:
		day_top = day_top.lerp(Color(0.20, 0.56, 0.82), clim_lagoon * 0.70)
		day_hor = day_hor.lerp(Color(0.86, 0.91, 0.90), clim_lagoon * 0.55)
	if clim_elev > 0.62:
		var alp_t: float = smoothstep(0.62, 0.88, clim_elev)
		day_top = day_top.lerp(Color(0.18, 0.38, 0.68), alp_t * 0.65)
		day_hor = day_hor.lerp(Color(0.78, 0.80, 0.88), alp_t * 0.55)
	var top_col: Color = night_top.lerp(day_top, sun_up)
	var hor_col: Color = night_hor.lerp(day_hor, sun_up)
	if GameState.weather_mode == "storm":
		top_col = top_col.lerp(Color(0.11, 0.16, 0.24), 0.72)
		hor_col = hor_col.lerp(Color(0.26, 0.32, 0.42), 0.68)
	elif GameState.weather_mode == "rain":
		top_col = top_col.lerp(Color(0.22, 0.29, 0.38), 0.50)
		hor_col = hor_col.lerp(Color(0.42, 0.48, 0.56), 0.52)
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
	elif GameState.weather_mode == "rain":
		cloud_cov = 0.80
	elif GameState.weather_mode == "storm":
		cloud_cov = 0.92
	if clim_canyon > 0.2:
		cloud_cov = lerpf(cloud_cov, 0.28, clim_canyon * 0.65)

	if sky_shader_mat != null:
		sky_shader_mat.set_shader_parameter("sky_top_color", top_col)
		sky_shader_mat.set_shader_parameter("sky_horizon_color", hor_col)
		sky_shader_mat.set_shader_parameter("ground_bottom_color", night_top.lerp(Color(0.14, 0.26, 0.38), sun_up))
		sky_shader_mat.set_shader_parameter("ground_horizon_color", hor_col.darkened(0.06))
		sky_shader_mat.set_shader_parameter("sun_dir", sun_vec)
		sky_shader_mat.set_shader_parameter("sun_color", sun_col_eff)
		sky_shader_mat.set_shader_parameter("cloud_coverage", clampf(cloud_cov, 0.0, 1.0))
		sky_shader_mat.set_shader_parameter("cloud_warmth", lerpf(0.28, 0.85, golden) * (1.0 - night_factor * 0.85))
		sky_shader_mat.set_shader_parameter("star_intensity", smoothstep(0.45, 0.95, night_factor) * (1.0 - (0.75 if GameState.weather_mode in ["rain", "storm"] else 0.0)))
		sky_shader_mat.set_shader_parameter("haze_strength", lerpf(0.36, 0.62, maxf(highland_t, 0.65 if GameState.weather_mode == "mist" else 0.0)))
	elif sky_mat != null:
		sky_mat.sky_top_color = top_col
		sky_mat.sky_horizon_color = hor_col
		sky_mat.ground_bottom_color = night_top.lerp(Color(0.14, 0.26, 0.38), sun_up)
		sky_mat.ground_horizon_color = hor_col.darkened(0.06)

	# Lifted sky-bounce ambient in day/twilight; near pitch-black at deep night so headlights shine!
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = lerpf(lerpf(0.30, 0.36, sun_up), 0.08, deep_night)
	env.ambient_light_color = Color(0.20, 0.30, 0.48).lerp(Color(0.015, 0.022, 0.042), deep_night).lerp(Color(0.68, 0.76, 0.90), sun_up)
	env.ambient_light_energy = lerpf(lerpf(0.42, 0.54, sun_up), 0.035, deep_night) * lerpf(0.80, 1.0, weather_dim) + _lightning_flash * 0.90

	# Balanced 1990s Kodachrome film tone (rich colors, deep blacks at night, no blown highlights)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = lerpf(lerpf(0.96, 0.90, sun_up), 0.88, deep_night)
	env.adjustment_enabled = true
	env.adjustment_saturation = lerpf(1.18, 1.06, highland_t * 0.75) * (0.86 if GameState.weather_mode == "storm" else (0.90 if GameState.weather_mode == "rain" else 1.0))
	env.adjustment_contrast = lerpf(1.05, 1.08, highland_t)
	env.adjustment_brightness = lerpf(1.00, 0.98, night_factor * 0.40)

	# 6-Climate aerial perspective & exponential fog (crisp Aegean depth, misty Twin Peaks, dusty canyon)
	var base_fog: float = lerpf(0.00088, 0.00185, highland_t)
	if clim_lagoon > 0.02:
		base_fog = lerpf(base_fog, 0.00072, clim_lagoon)
	if clim_canyon > 0.02:
		base_fog = lerpf(base_fog, 0.00105, clim_canyon)
	if clim_elev > 0.62:
		base_fog = lerpf(base_fog, 0.00125, smoothstep(0.62, 0.88, clim_elev))
	if GameState.weather_mode == "mist":
		base_fog += 0.0036
	elif GameState.weather_mode == "rain":
		base_fog += 0.0038
	elif GameState.weather_mode == "storm":
		base_fog += 0.0048

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_aerial_perspective = lerpf(0.68, 0.84, highland_t)
	env.fog_sky_affect = 0.34
	env.fog_height = lerpf(-1.0, 18.0, highland_t)
	env.fog_height_density = lerpf(0.011, 0.022, highland_t) * (1.0 - clim_canyon * 0.80) * (1.0 if GameState.weather_mode != "mist" else 1.45)
	var fog_tint: Color = hor_col.lerp(Color(0.50, 0.62, 0.68), highland_t * 0.28 * (1.0 - clim_canyon * 0.8))
	if clim_canyon > 0.02:
		fog_tint = fog_tint.lerp(Color(0.84, 0.58, 0.42), clim_canyon * 0.40)
	fog_tint = fog_tint.lerp(Color(0.008, 0.012, 0.022), deep_night)
	env.fog_light_color = fog_tint
	env.fog_density = base_fog
	env.fog_sun_scatter = lerpf(0.34, 0.18, highland_t) * (1.0 - night_factor * 0.85)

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
					hsm.set_shader_parameter("horizon_color", fog_tint.lerp(hor_col, 0.55))
					hsm.set_shader_parameter("ridge_color", ridge_tint.darkened(0.08 * float(maxi(0, 2 - hi))))
					hsm.set_shader_parameter("sun_color", sun_col_eff)
					hsm.set_shader_parameter("sun_dir", sun_vec)
					hsm.set_shader_parameter("haze_mix", clampf(0.32 + float(hi) * 0.22 + (0.18 if GameState.weather_mode == "mist" else 0.0), 0.18, 0.88))
				elif hm_var is StandardMaterial3D:
					var hmat: StandardMaterial3D = hm_var as StandardMaterial3D
					hmat.albedo_color = hor_col.lerp(top_col, 0.35 + float(hi) * 0.12)

	# Sync glassy sunset ocean reflection & golden sun shimmer path with live sky/sun
	for onode: Node in get_tree().get_nodes_in_group("ocean_surface"):
		var omi: MeshInstance3D = onode as MeshInstance3D
		if omi != null and omi.material_override is ShaderMaterial:
			var omat: ShaderMaterial = omi.material_override as ShaderMaterial
			omat.set_shader_parameter("sun_dir", sun_vec)
			omat.set_shader_parameter("sun_color", sun_col_eff)
			omat.set_shader_parameter("sky_horizon_color", fog_tint.lerp(hor_col, 0.65))
			omat.set_shader_parameter("sky_zenith_color", top_col)
