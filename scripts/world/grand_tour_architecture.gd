class_name GrandTourArchitecture
extends RefCounted

# Pack 11B-2 -> Pack 13: Parametric Shape-Grammar Regional Architecture with weathered world-space shaders
# 5 distinct regional homesteads with deep foundation plinths, shutters, sills & ground-contact AO.
# All meshes use cast_shadow = SHADOW_CASTING_SETTING_OFF for Forward+ 120–144 FPS stability.

const ARCH_SHADER: Shader = preload("res://resources/shaders/coastline_arch.gdshader")

var _mat_whitewash: Material
var _mat_cream: Material
var _mat_aegean_blue: Material
var _mat_turquoise: Material
var _mat_terracotta: Material
var _mat_ochre_adobe: Material
var _mat_cedar_dark: Material
var _mat_cedar_mid: Material
var _mat_pine_log: Material
var _mat_barn_red: Material
var _mat_sage: Material
var _mat_slate_roof: Material
var _mat_granite: Material
var _mat_brick: Material
var _mat_win_glow: StandardMaterial3D
var _mat_bougainvillea: Material
var _mat_awning_stripe: Material
var _arch_shader_mats: Array[ShaderMaterial] = []
var _initialized: bool = false


func init_materials() -> void:
	if _initialized:
		return
	_initialized = true
	_mat_whitewash = _make_arch_mat(0, Color(0.93, 0.91, 0.85), Color(0.79, 0.75, 0.67), 0.24, 0.90)
	_mat_cream = _make_arch_mat(0, Color(0.90, 0.85, 0.74), Color(0.74, 0.68, 0.56), 0.26, 0.90)
	_mat_aegean_blue = _make_arch_mat(4, Color(0.16, 0.44, 0.72), Color(0.12, 0.34, 0.56), 0.14, 0.72)
	_mat_turquoise = _make_arch_mat(4, Color(0.18, 0.60, 0.62), Color(0.13, 0.46, 0.48), 0.14, 0.74)
	_mat_terracotta = _make_arch_mat(5, Color(0.66, 0.33, 0.20), Color(0.46, 0.22, 0.14), 0.26, 0.93)
	_mat_ochre_adobe = _make_arch_mat(0, Color(0.76, 0.55, 0.35), Color(0.59, 0.40, 0.25), 0.26, 0.94)
	_mat_cedar_dark = _make_arch_mat(1, Color(0.28, 0.19, 0.12), Color(0.18, 0.12, 0.08), 0.24, 0.92)
	_mat_cedar_mid = _make_arch_mat(1, Color(0.48, 0.32, 0.20), Color(0.32, 0.21, 0.13), 0.22, 0.90)
	_mat_pine_log = _make_arch_mat(1, Color(0.40, 0.27, 0.16), Color(0.26, 0.17, 0.10), 0.26, 0.92)
	_mat_barn_red = _make_arch_mat(1, Color(0.58, 0.20, 0.15), Color(0.40, 0.13, 0.10), 0.24, 0.88)
	_mat_sage = _make_arch_mat(0, Color(0.46, 0.52, 0.43), Color(0.34, 0.40, 0.32), 0.22, 0.89)
	_mat_slate_roof = _make_arch_mat(2, Color(0.26, 0.28, 0.32), Color(0.18, 0.19, 0.23), 0.12, 0.90)
	_mat_granite = _make_arch_mat(2, Color(0.52, 0.52, 0.53), Color(0.36, 0.36, 0.38), 0.28, 0.94)
	_mat_brick = _make_arch_mat(2, Color(0.54, 0.26, 0.19), Color(0.38, 0.18, 0.14), 0.24, 0.92)
	_mat_bougainvillea = _make_mat(Color(0.84, 0.22, 0.48), 0.86)
	_mat_awning_stripe = _make_arch_mat(4, Color(0.82, 0.46, 0.22), Color(0.66, 0.34, 0.16), 0.10, 0.86)

	_mat_win_glow = StandardMaterial3D.new()
	_mat_win_glow.albedo_color = Color(1.0, 0.84, 0.48)
	_mat_win_glow.emission_enabled = true
	_mat_win_glow.emission = Color(1.0, 0.72, 0.28)
	_mat_win_glow.emission_energy_multiplier = 2.4


func _make_arch_mat(style: int, col: Color, alt: Color, ao: float, rough: float) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = ARCH_SHADER
	m.set_shader_parameter("mat_style", style)
	m.set_shader_parameter("base_color", col)
	m.set_shader_parameter("alt_color", alt)
	m.set_shader_parameter("ao_strength", ao)
	m.set_shader_parameter("rough_base", rough)
	_arch_shader_mats.append(m)
	return m


func set_cloud_shadow(strength: float, coverage: float, tint: Color) -> void:
	for sm: ShaderMaterial in _arch_shader_mats:
		if sm != null:
			sm.set_shader_parameter("cloud_shadow_strength", strength)
			sm.set_shader_parameter("cloud_coverage", coverage)
			sm.set_shader_parameter("cloud_shadow_tint", tint)


func set_night_window_factor(night_t: float) -> void:
	if _mat_win_glow == null:
		return
	var t: float = smoothstep(0.18, 0.72, night_t)
	_mat_win_glow.albedo_color = Color(0.20, 0.30, 0.42).lerp(Color(1.0, 0.86, 0.52), t)
	_mat_win_glow.roughness = lerpf(0.22, 0.55, t)
	_mat_win_glow.emission_energy_multiplier = lerpf(0.04, 3.2, t)


func _make_mat(col: Color, rough: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node3D, top_r: float, bot_r: float, h: float, segs: int, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_lamp(parent: Node3D, pos: Vector3, col: Color = Color(1.0, 0.70, 0.30), energy: float = 2.4, rng_m: float = 16.0) -> void:
	var omni: OmniLight3D = OmniLight3D.new()
	omni.position = pos
	omni.light_color = col
	omni.light_energy = energy
	omni.omni_range = rng_m
	omni.shadow_enabled = false
	omni.set_meta("base_energy", energy + 0.3)
	omni.add_to_group("dusk_lights")
	parent.add_child(omni)


func is_slope_safe(
	pen: GrandTourRules,
	wp: Vector3,
	road_y: float,
	radius: float = 4.2,
	max_span: float = 4.2,
	max_road_dy: float = 8.5
) -> bool:
	var cy: float = float(pen.sample_world_terrain(wp.x, wp.z)["y"])
	if cy < GrandTourRules.OCEAN_Y + 0.8:
		return false
	if absf(cy - road_y) > max_road_dy:
		return false
	var min_y: float = cy
	var max_y: float = cy
	var offsets: Array[Vector2] = [
		Vector2(radius, 0.0),
		Vector2(-radius, 0.0),
		Vector2(0.0, radius),
		Vector2(0.0, -radius)
	]
	for off: Vector2 in offsets:
		var sy: float = float(pen.sample_world_terrain(wp.x + off.x, wp.z + off.y)["y"])
		min_y = minf(min_y, sy)
		max_y = maxf(max_y, sy)
	return (max_y - min_y) <= max_span


func build_regional_homestead(
	parent: Node3D,
	biome: String,
	pos: Vector3,
	yaw: float,
	rng: RandomNumberGenerator,
	_pen: GrandTourRules
) -> Node3D:
	init_materials()
	var root: Node3D = Node3D.new()
	root.name = "Homestead_" + biome
	root.add_to_group("gt_parametric_arch")
	root.add_to_group("gt_micro_landmarks")
	root.set_meta("arch_biome", biome)
	root.position = pos
	root.rotation.y = yaw
	parent.add_child(root)

	match biome:
		"aegean_coast", "coastal_lagoon":
			_build_aegean_terrace_villa(root, rng)
		"twin_peaks_woods":
			_build_nw_cabin(root, rng)
		"autumn_orchard":
			_build_autumn_farmhouse(root, rng)
		"alpine_pass":
			_build_alpine_chalet(root, rng)
		"terracotta_canyon":
			_build_canyon_adobe_outpost(root, rng)
		_:
			_build_autumn_farmhouse(root, rng)
	return root


func _build_aegean_terrace_villa(root: Node3D, rng: RandomNumberGenerator) -> void:
	var trim_choices: Array[Material] = [_mat_aegean_blue, _mat_turquoise, _mat_terracotta]
	var trim_mat: Material = trim_choices[rng.randi_range(0, trim_choices.size() - 1)]
	var bw: float = rng.randf_range(6.4, 7.8)
	var bd: float = rng.randf_range(5.4, 6.6)
	var bh: float = rng.randf_range(3.6, 4.2)

	# Deep limestone foundation plinth (4.2m deep so zero corners float)
	_add_box(root, Vector3(bw + 1.8, 4.2, bd + 2.4), Vector3(0.0, -2.05, 0.5), _mat_cream)
	# Main whitewashed cube
	_add_box(root, Vector3(bw, bh, bd), Vector3(0.0, bh * 0.5, 0.0), _mat_whitewash)
	_add_box(root, Vector3(bw + 0.35, 0.34, bd + 0.35), Vector3(0.0, bh + 0.14, 0.0), trim_mat)

	# Optional offset 2nd-story studio wing
	if rng.randf() < 0.72:
		var uw: float = bw * 0.52
		var ud: float = bd * 0.68
		var ux: float = rng.randf_range(-0.9, 0.9)
		_add_box(root, Vector3(uw, 2.7, ud), Vector3(ux, bh + 1.35, -0.4), _mat_whitewash)
		_add_box(root, Vector3(uw + 0.3, 0.28, ud + 0.3), Vector3(ux, bh + 2.82, -0.4), trim_mat)
		_add_box(root, Vector3(0.92, 0.95, 0.14), Vector3(ux, bh + 1.4, -0.4 + ud * 0.5 + 0.04), _mat_win_glow)

	# Recessed door, warm glowing windows + side facade windows & sill so house looks lived-in from every angle
	_add_box(root, Vector3(1.18, 2.15, 0.18), Vector3(-1.2, 1.08, bd * 0.5 + 0.04), trim_mat)
	_add_box(root, Vector3(1.48, 0.14, 0.42), Vector3(-1.2, 0.07, bd * 0.5 + 0.16), _mat_granite)
	_add_box(root, Vector3(1.05, 1.05, 0.14), Vector3(1.4, 2.1, bd * 0.5 + 0.04), _mat_win_glow)
	_add_box(root, Vector3(1.22, 0.12, 0.24), Vector3(1.4, 1.52, bd * 0.5 + 0.08), _mat_cream)
	_add_box(root, Vector3(0.22, 1.12, 0.18), Vector3(0.76, 2.1, bd * 0.5 + 0.05), trim_mat)
	_add_box(root, Vector3(0.22, 1.12, 0.18), Vector3(2.04, 2.1, bd * 0.5 + 0.05), trim_mat)
	for side_x: float in [-1.0, 1.0]:
		_add_box(root, Vector3(0.14, 0.96, 0.92), Vector3(side_x * (bw * 0.5 + 0.04), 2.1, 0.0), _mat_win_glow)
		_add_box(root, Vector3(0.20, 1.06, 0.20), Vector3(side_x * (bw * 0.5 + 0.05), 2.1, -0.56), trim_mat)
		_add_box(root, Vector3(0.20, 1.06, 0.20), Vector3(side_x * (bw * 0.5 + 0.05), 2.1, 0.56), trim_mat)

	# Timber terrace pergola & bougainvillea blossom clusters
	var pz: float = bd * 0.5 + 1.65
	_add_box(root, Vector3(0.20, 2.9, 0.20), Vector3(-bw * 0.40, 1.45, pz), _mat_cedar_mid)
	_add_box(root, Vector3(0.20, 2.9, 0.20), Vector3(bw * 0.40, 1.45, pz), _mat_cedar_mid)
	for bi: int in range(5):
		var bx: float = lerpf(-bw * 0.42, bw * 0.42, float(bi) / 4.0)
		_add_box(root, Vector3(0.14, 0.16, 2.9), Vector3(bx, 2.95, bd * 0.5 + 1.05), _mat_cedar_mid)
	_add_box(root, Vector3(bw * 0.90, 0.18, 0.22), Vector3(0.0, 2.86, pz), _mat_cedar_dark)
	_add_box(root, Vector3(1.4, 0.82, 0.92), Vector3(-bw * 0.34, 3.12, pz - 0.25), _mat_bougainvillea, Vector3(0.1, 0.3, -0.1))
	_add_box(root, Vector3(1.2, 0.72, 0.85), Vector3(bw * 0.28, 3.08, pz - 0.35), _mat_bougainvillea, Vector3(-0.08, -0.2, 0.12))

	# Rooftop chimney
	_add_cyl(root, 0.34, 0.42, 1.6, 7, Vector3(bw * 0.30, bh + 0.8, -bd * 0.24), _mat_whitewash)
	_add_cyl(root, 0.48, 0.48, 0.22, 7, Vector3(bw * 0.30, bh + 1.62, -bd * 0.24), _mat_terracotta)

	# Low courtyard stone wall
	_add_box(root, Vector3(bw + 2.0, 0.85, 0.42), Vector3(0.0, 0.42, bd * 0.5 + 2.65), _mat_cream)
	_add_lamp(root, Vector3(-0.8, 2.75, bd * 0.5 + 1.1), Color(1.0, 0.72, 0.34), 2.5, 16.0)


func _build_nw_cabin(root: Node3D, rng: RandomNumberGenerator) -> void:
	var is_aframe: bool = rng.randf() < 0.58
	# Deep foundation plinth / timber deck
	_add_box(root, Vector3(7.4, 4.2, 8.2), Vector3(0.0, -2.05, 0.2), _mat_granite)
	_add_box(root, Vector3(7.8, 0.28, 8.6), Vector3(0.0, 0.14, 0.2), _mat_cedar_mid)

	if is_aframe:
		# Steep triangular A-frame pitched shingle roof panels
		var depth: float = rng.randf_range(6.8, 8.0)
		_add_box(root, Vector3(0.42, 7.6, depth), Vector3(-1.82, 3.35, -0.2), _mat_slate_roof, Vector3(0.0, 0.0, -0.49))
		_add_box(root, Vector3(0.42, 7.6, depth), Vector3(1.82, 3.35, -0.2), _mat_slate_roof, Vector3(0.0, 0.0, 0.49))
		# Dark recessed front/back walls
		_add_box(root, Vector3(5.6, 3.2, depth - 0.55), Vector3(0.0, 1.75, -0.2), _mat_cedar_dark)
		_add_box(root, Vector3(3.2, 2.2, depth - 0.55), Vector3(0.0, 4.05, -0.2), _mat_cedar_dark)
		# Large glowing amber panoramic gable windows
		_add_box(root, Vector3(3.9, 2.5, 0.16), Vector3(0.0, 1.72, (depth - 0.55) * 0.5 - 0.14), _mat_win_glow)
		_add_box(root, Vector3(1.9, 1.8, 0.16), Vector3(0.0, 4.18, (depth - 0.55) * 0.5 - 0.14), _mat_win_glow)
		# Window timber mullions
		_add_box(root, Vector3(0.18, 5.2, 0.22), Vector3(0.0, 2.85, (depth - 0.55) * 0.5 - 0.10), _mat_cedar_dark)
		_add_box(root, Vector3(4.1, 0.18, 0.22), Vector3(0.0, 3.05, (depth - 0.55) * 0.5 - 0.10), _mat_cedar_dark)
		# Front porch rail
		_add_box(root, Vector3(6.8, 0.14, 0.16), Vector3(0.0, 1.05, 4.25), _mat_cedar_mid)
	else:
		# Pacific NW pitched-gable log cabin
		_add_box(root, Vector3(6.8, 3.2, 5.8), Vector3(0.0, 1.75, -0.4), _mat_pine_log)
		_add_box(root, Vector3(7.8, 0.36, 4.2), Vector3(0.0, 4.15, -1.8), _mat_slate_roof, Vector3(-0.48, 0.0, 0.0))
		_add_box(root, Vector3(7.8, 0.36, 4.2), Vector3(0.0, 4.15, 1.0), _mat_slate_roof, Vector3(0.48, 0.0, 0.0))
		_add_box(root, Vector3(1.1, 2.1, 0.16), Vector3(-1.4, 1.2, 2.54), _mat_cedar_dark)
		_add_box(root, Vector3(1.5, 1.2, 0.16), Vector3(1.4, 1.85, 2.54), _mat_win_glow)
		# Porch overhang posts
		for sx: float in [-2.8, 2.8]:
			_add_box(root, Vector3(0.20, 2.7, 0.20), Vector3(sx, 1.45, 3.65), _mat_cedar_dark)
		_add_box(root, Vector3(6.8, 0.22, 1.8), Vector3(0.0, 2.85, 3.05), _mat_slate_roof, Vector3(-0.22, 0.0, 0.0))

	# River-stone chimney + stacked firewood
	_add_box(root, Vector3(1.1, 7.2, 1.1), Vector3(2.55, 3.6, -1.8), _mat_granite)
	_add_box(root, Vector3(1.8, 0.72, 0.65), Vector3(-2.6, 0.60, 2.8), _mat_cedar_mid)
	_add_lamp(root, Vector3(0.0, 2.7, 3.8), Color(1.0, 0.68, 0.26), 2.8, 18.0)


func _build_autumn_farmhouse(root: Node3D, rng: RandomNumberGenerator) -> void:
	var wall_choices: Array[Material] = [_mat_cream, _mat_sage, _mat_barn_red]
	var wall_mat: Material = wall_choices[rng.randi_range(0, wall_choices.size() - 1)]
	var stories: int = 2 if rng.randf() < 0.65 else 1
	var bh: float = 5.4 if stories == 2 else 3.5
	var bw: float = rng.randf_range(7.2, 8.6)
	var bd: float = rng.randf_range(5.6, 6.4)

	# Deep stone foundation plinth
	_add_box(root, Vector3(bw + 0.8, 4.2, bd + 2.4), Vector3(0.0, -2.05, 0.8), _mat_granite)
	_add_box(root, Vector3(bw, bh, bd), Vector3(0.0, bh * 0.5, 0.0), wall_mat)

	# Gabled slate roof
	var roof_y: float = bh + 1.05
	_add_box(root, Vector3(bw + 0.9, 0.36, bd * 0.66), Vector3(0.0, roof_y + 0.25, -bd * 0.25), _mat_slate_roof, Vector3(-0.46, 0.0, 0.0))
	_add_box(root, Vector3(bw + 0.9, 0.36, bd * 0.66), Vector3(0.0, roof_y + 0.25, bd * 0.25), _mat_slate_roof, Vector3(0.46, 0.0, 0.0))

	# Brick chimney
	_add_box(root, Vector3(0.92, bh + 2.9, 0.92), Vector3(-bw * 0.32, (bh + 2.9) * 0.5, -bd * 0.20), _mat_brick)

	# Front covered veranda with slender white posts
	var vz: float = bd * 0.5 + 1.75
	_add_box(root, Vector3(bw + 0.2, 0.22, 2.0), Vector3(0.0, 0.11, bd * 0.5 + 0.95), _mat_cedar_mid)
	_add_box(root, Vector3(bw + 0.5, 0.20, 2.3), Vector3(0.0, 2.85, bd * 0.5 + 1.05), _mat_slate_roof, Vector3(-0.18, 0.0, 0.0))
	for pi: int in range(4):
		var px: float = lerpf(-bw * 0.44, bw * 0.44, float(pi) / 3.0)
		_add_box(root, Vector3(0.16, 2.65, 0.16), Vector3(px, 1.42, vz), _mat_whitewash)

	# Door & warm lit window grid
	_add_box(root, Vector3(1.12, 2.15, 0.16), Vector3(0.0, 1.15, bd * 0.5 + 0.04), _mat_cedar_dark)
	_add_box(root, Vector3(1.05, 1.10, 0.14), Vector3(-bw * 0.28, 1.75, bd * 0.5 + 0.04), _mat_win_glow)
	_add_box(root, Vector3(1.05, 1.10, 0.14), Vector3(bw * 0.28, 1.75, bd * 0.5 + 0.04), _mat_win_glow)
	if stories == 2:
		for wx: float in [-bw * 0.28, 0.0, bw * 0.28]:
			_add_box(root, Vector3(0.95, 1.05, 0.14), Vector3(wx, 4.15, bd * 0.5 + 0.04), _mat_win_glow)

	# Optional small timber side shed
	if rng.randf() < 0.65:
		_add_box(root, Vector3(3.0, 2.3, 3.2), Vector3(bw * 0.5 + 2.2, 1.15, -0.6), _mat_cedar_mid)
		_add_box(root, Vector3(3.4, 0.26, 3.6), Vector3(bw * 0.5 + 2.2, 2.48, -0.6), _mat_slate_roof, Vector3(0.0, 0.0, -0.22))
	_add_lamp(root, Vector3(0.0, 2.55, bd * 0.5 + 1.2), Color(1.0, 0.72, 0.34), 2.5, 17.0)


func _build_alpine_chalet(root: Node3D, rng: RandomNumberGenerator) -> void:
	var bw: float = rng.randf_range(7.2, 8.6)
	var bd: float = rng.randf_range(6.0, 7.0)
	# Deep cut-granite foundation plinth + ground floor
	_add_box(root, Vector3(bw + 0.4, 4.2, bd + 0.4), Vector3(0.0, -2.05, 0.0), _mat_granite)
	_add_box(root, Vector3(bw, 2.75, bd), Vector3(0.0, 1.38, 0.0), _mat_granite)
	# Overhanging dark-timber upper floor
	_add_box(root, Vector3(bw + 0.9, 2.65, bd + 1.1), Vector3(0.0, 4.08, 0.15), _mat_cedar_dark)

	# Wrap-around wooden balcony rail
	var bal_z: float = bd * 0.5 + 1.25
	_add_box(root, Vector3(bw + 1.6, 0.22, 1.3), Vector3(0.0, 2.82, bd * 0.5 + 0.78), _mat_cedar_mid)
	_add_box(root, Vector3(bw + 1.6, 0.14, 0.14), Vector3(0.0, 3.68, bal_z), _mat_cedar_mid)
	for bi: int in range(5):
		var bx: float = lerpf(-(bw + 1.2) * 0.5, (bw + 1.2) * 0.5, float(bi) / 4.0)
		_add_box(root, Vector3(0.12, 0.85, 0.12), Vector3(bx, 3.25, bal_z), _mat_cedar_mid)

	# Wide low-pitch snow-shedding slate roof with overhanging eaves beams
	_add_box(root, Vector3(bw + 2.5, 0.42, bd * 0.76), Vector3(0.0, 6.28, -bd * 0.24), _mat_slate_roof, Vector3(-0.40, 0.0, 0.0))
	_add_box(root, Vector3(bw + 2.5, 0.42, bd * 0.76), Vector3(0.0, 6.28, bd * 0.24), _mat_slate_roof, Vector3(0.40, 0.0, 0.0))
	for sx: float in [-bw * 0.38, 0.0, bw * 0.38]:
		_add_box(root, Vector3(0.24, 0.28, bd + 2.2), Vector3(sx, 5.25, 0.0), _mat_cedar_mid)

	# Glowing alpine hearth windows & stone chimney
	_add_box(root, Vector3(1.15, 2.05, 0.16), Vector3(0.0, 1.05, bd * 0.5 + 0.04), _mat_cedar_dark)
	_add_box(root, Vector3(1.25, 1.05, 0.14), Vector3(-2.1, 4.15, bd * 0.5 + 0.72), _mat_win_glow)
	_add_box(root, Vector3(1.25, 1.05, 0.14), Vector3(2.1, 4.15, bd * 0.5 + 0.72), _mat_win_glow)
	_add_box(root, Vector3(1.05, 7.6, 1.05), Vector3(bw * 0.32, 3.8, -bd * 0.25), _mat_granite)

	# Compact side woodshed
	_add_box(root, Vector3(2.2, 1.6, 2.4), Vector3(-bw * 0.5 - 1.25, 0.8, -0.4), _mat_cedar_mid)
	_add_lamp(root, Vector3(0.0, 2.75, bd * 0.5 + 1.0), Color(1.0, 0.72, 0.32), 2.8, 18.0)


func _build_canyon_adobe_outpost(root: Node3D, rng: RandomNumberGenerator) -> void:
	var adobe_mat: Material = _mat_ochre_adobe if rng.randf() < 0.6 else _mat_terracotta
	var bw: float = rng.randf_range(6.4, 8.0)
	var bd: float = rng.randf_range(5.2, 6.2)

	# Deep sandstone foundation plinth
	_add_box(root, Vector3(bw + 1.4, 4.2, bd + 1.6), Vector3(0.0, -2.05, 0.2), _mat_terracotta)
	# Stepped flat-roof adobe main block + upper tower block
	_add_box(root, Vector3(bw, 3.4, bd), Vector3(0.0, 1.7, 0.0), adobe_mat)
	_add_box(root, Vector3(bw * 0.48, 2.1, bd * 0.62), Vector3(-bw * 0.20, 4.35, -0.5), _mat_ochre_adobe if adobe_mat == _mat_terracotta else _mat_terracotta)

	# Protruding dark-cedar roof vigas
	for vi: int in range(5):
		var vx: float = lerpf(-bw * 0.42, bw * 0.42, float(vi) / 4.0)
		_add_cyl(root, 0.11, 0.12, bd + 0.9, 6, Vector3(vx, 3.12, 0.0), _mat_cedar_dark, Vector3(PI * 0.5, 0.0, 0.0))

	# Recessed doorway & warm windows + striped sun awning
	_add_box(root, Vector3(1.18, 2.25, 0.22), Vector3(0.6, 1.12, bd * 0.5 + 0.02), _mat_cedar_dark)
	_add_box(root, Vector3(1.05, 0.95, 0.16), Vector3(-1.8, 1.85, bd * 0.5 + 0.04), _mat_win_glow)
	_add_box(root, Vector3(3.8, 0.16, 1.9), Vector3(0.6, 2.68, bd * 0.5 + 0.95), _mat_awning_stripe, Vector3(0.24, 0.0, 0.0))
	for sx: float in [-1.1, 2.3]:
		_add_cyl(root, 0.07, 0.08, 2.45, 6, Vector3(sx, 1.22, bd * 0.5 + 1.75), _mat_cedar_dark)

	# Low sandstone courtyard ruin wall
	_add_box(root, Vector3(bw + 2.2, 0.92, 0.48), Vector3(0.0, 0.46, bd * 0.5 + 2.4), _mat_terracotta)
	_add_lamp(root, Vector3(0.6, 2.45, bd * 0.5 + 0.9), Color(1.0, 0.68, 0.28), 2.6, 16.0)
