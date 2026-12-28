class_name GrandTourStamps
extends RefCounted

# Pack 14C: Handcrafted slope-verified roadside nature stamps for environmental storytelling.
# Zero heavy colliders, SHADOW_CASTING_SETTING_OFF on all decorative meshes.

const ARCH_SHADER: Shader = preload("res://resources/shaders/coastline_arch.gdshader")

var _mat_moss_log: StandardMaterial3D
var _mat_moss_cap: StandardMaterial3D
var _mat_sandstone: ShaderMaterial
var _mat_cairn_stone: StandardMaterial3D
var _initialized: bool = false


func init_materials() -> void:
	if _initialized:
		return
	_initialized = true
	_mat_moss_log = StandardMaterial3D.new()
	_mat_moss_log.albedo_color = Color(0.28, 0.19, 0.12)
	_mat_moss_log.roughness = 0.94

	_mat_moss_cap = StandardMaterial3D.new()
	_mat_moss_cap.albedo_color = Color(0.24, 0.38, 0.18)
	_mat_moss_cap.roughness = 0.96

	_mat_sandstone = ShaderMaterial.new()
	_mat_sandstone.shader = ARCH_SHADER
	_mat_sandstone.set_shader_parameter("mat_style", 5)
	_mat_sandstone.set_shader_parameter("base_color", Color(0.72, 0.38, 0.22))
	_mat_sandstone.set_shader_parameter("alt_color", Color(0.50, 0.25, 0.14))
	_mat_sandstone.set_shader_parameter("ao_strength", 0.25)
	_mat_sandstone.set_shader_parameter("rough_base", 0.94)

	_mat_cairn_stone = StandardMaterial3D.new()
	_mat_cairn_stone.albedo_color = Color(0.52, 0.53, 0.55)
	_mat_cairn_stone.roughness = 0.92


func _spawn_model(parent: Node3D, scene: PackedScene, pos: Vector3, yaw: float, scale_v: Vector3) -> void:
	if scene == null:
		return
	var inst: Node3D = scene.instantiate() as Node3D
	inst.position = pos
	inst.rotation.y = yaw
	inst.scale = scale_v
	for m: Node in inst.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if inst is MeshInstance3D:
		(inst as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)


func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, segs: int, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func populate_stamps(parent: Node3D, chunk: Dictionary, rules: GrandTourRules, models: Dictionary, mats: Dictionary) -> void:
	init_materials()
	if bool(chunk.get("is_bridge", false)) or bool(chunk.get("is_finish", false)):
		return
	if not (chunk.get("stop", {}) as Dictionary).is_empty():
		return
	if not str(chunk.get("set_piece_kind", "")).is_empty():
		return

	var idx: int = int(chunk["idx"])
	var biome: String = str(chunk["biome"])
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var half_w: float = float(chunk["width"]) * 0.5
	var has_town: bool = not str(chunk.get("town_kind", "")).is_empty()
	var town_dist: float = float(chunk.get("town_dist_m", -999.0))
	var water_side: float = float(chunk.get("water_side", -1.0))

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int((rules.world_seed * 41231) ^ (idx * 91813) ^ 17389)

	var root: Node3D = Node3D.new()
	root.name = "NatureStamps"
	root.add_to_group("gt_nature_stamps")
	parent.add_child(root)

	var placed: int = 0
	var target: int = 2
	for _attempt: int in range(18):
		if placed >= target:
			break
		var d: float = rng.randf_range(38.0, c_len - 38.0)
		if has_town and absf(d - town_dist) < 42.0:
			continue
		var p: Vector3 = curve.sample_baked(d)
		var p1: Vector3 = curve.sample_baked(minf(c_len, d + 2.0))
		var fwd: Vector3 = Vector3(p1.x - p.x, 0.0, p1.z - p.z).normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		var yaw: float = atan2(-fwd.x, -fwd.z)

		var side: float = -water_side if biome == "aegean_coast" else (water_side if biome == "coastal_lagoon" else (1.0 if rng.randf() >= 0.5 else -1.0))
		var lat: float = rng.randf_range(half_w + 9.5, half_w + 26.0)
		var wp: Vector3 = p + right * (side * lat)
		if rules.dist_to_nearest_road_xz(wp.x, wp.z) < 8.5:
			continue

		if biome == "coastal_lagoon":
			var sy_l: float = rules.sample_terrain_y(wp.x, wp.z)
			if sy_l > GrandTourRules.OCEAN_Y + 0.8 or sy_l < GrandTourRules.OCEAN_Y - 3.6:
				continue
			_build_lagoon_mooring_stamp(root, Vector3(wp.x, GrandTourRules.OCEAN_Y, wp.z), yaw + rng.randf_range(-0.4, 0.4), models, mats)
			placed += 1
			continue

		var probe: Dictionary = rules.sample_terrain_slope_and_rim(wp.x, wp.z, 3.2)
		var sy: float = float(probe["y"])
		var slope_deg: float = float(probe["slope_deg"])
		var max_drop: float = float(probe["max_drop"])
		if sy < GrandTourRules.OCEAN_Y + 2.4 or (sy - max_drop) < GrandTourRules.OCEAN_Y + 1.4 or slope_deg > 18.0 or max_drop > 1.15:
			continue

		var base_pos: Vector3 = Vector3(wp.x, sy, wp.z)
		match biome:
			"aegean_coast":
				_build_olive_terrace_stamp(root, base_pos, yaw + rng.randf_range(-0.3, 0.3), models, rules)
			"terracotta_canyon":
				_build_sandstone_spire_stamp(root, base_pos, rng.randf() * TAU, models)
			"twin_peaks_woods", "autumn_orchard":
				_build_fallen_trunk_stamp(root, base_pos, rng.randf() * TAU, models)
			"alpine_pass":
				_build_alpine_cairn_stamp(root, base_pos, yaw + rng.randf_range(-0.25, 0.25), models, mats)
		placed += 1


func _build_olive_terrace_stamp(parent: Node3D, pos: Vector3, yaw: float, models: Dictionary, rules: GrandTourRules) -> void:
	var s: Node3D = Node3D.new()
	s.position = pos
	s.rotation.y = yaw
	parent.add_child(s)
	var wall: PackedScene = models.get("stone_wall", null) as PackedScene
	var olive: PackedScene = models.get("olive", null) as PackedScene
	var bush: PackedScene = models.get("bush_med", null) as PackedScene
	_spawn_model(s, wall, Vector3(-1.8, -0.18, 2.2), 0.12, Vector3.ONE)
	_spawn_model(s, wall, Vector3(2.2, -0.18, 2.5), -0.08, Vector3.ONE)
	var rot_b: Basis = Basis(Vector3.UP, yaw)
	for o_off: Vector3 in [Vector3(-2.6, -0.25, -0.6), Vector3(1.8, -0.25, -1.4), Vector3(0.1, -0.25, 0.9)]:
		var wp_o: Vector3 = pos + rot_b * o_off
		var dy: float = rules.sample_terrain_y(wp_o.x, wp_o.z) - pos.y
		_spawn_model(s, olive, Vector3(o_off.x, dy - 0.32, o_off.z), o_off.x * 1.4, Vector3.ONE * 0.92)
	_spawn_model(s, bush, Vector3(-3.4, -0.28, 1.1), 0.6, Vector3.ONE * 0.85)
	_spawn_model(s, bush, Vector3(3.1, -0.28, 0.4), 2.1, Vector3.ONE * 0.78)


func _build_lagoon_mooring_stamp(parent: Node3D, pos: Vector3, yaw: float, models: Dictionary, mats: Dictionary) -> void:
	var s: Node3D = Node3D.new()
	s.position = pos
	s.rotation.y = yaw
	parent.add_child(s)
	var mat_wood: Material = mats.get("wood", _mat_moss_log) as Material
	for pi: int in range(5):
		var px: float = -3.2 + float(pi) * 1.6
		var h: float = 1.9 + float(pi % 2) * 0.45
		_add_cyl(s, 0.14, 0.17, h, 6, Vector3(px, h * 0.5 - 0.55, 0.0), mat_wood)
	_add_box(s, Vector3(7.0, 0.16, 0.24), Vector3(0.0, 0.82, 0.16), mat_wood)
	var boat: PackedScene = models.get("fishing_boat", null) as PackedScene
	_spawn_model(s, boat, Vector3(1.2, 0.08, 2.8), 0.45, Vector3.ONE * 0.92)
	var boulder: PackedScene = models.get("boulder", null) as PackedScene
	_spawn_model(s, boulder, Vector3(-4.2, -0.25, -0.8), 1.1, Vector3.ONE * 0.85)
	_spawn_model(s, boulder, Vector3(4.5, -0.25, -1.2), 2.6, Vector3.ONE * 0.72)


func _build_sandstone_spire_stamp(parent: Node3D, pos: Vector3, yaw: float, models: Dictionary) -> void:
	var s: Node3D = Node3D.new()
	s.position = pos
	s.rotation.y = yaw
	parent.add_child(s)
	_add_box(s, Vector3(4.4, 2.8, 3.8), Vector3(0.0, 0.9, 0.0), _mat_sandstone, Vector3(0.0, 0.18, 0.0))
	_add_box(s, Vector3(3.1, 2.6, 2.8), Vector3(-0.35, 3.2, 0.15), _mat_sandstone, Vector3(0.0, -0.22, 0.05))
	_add_box(s, Vector3(1.8, 2.4, 1.8), Vector3(0.15, 5.2, -0.10), _mat_sandstone, Vector3(0.04, 0.35, -0.04))
	var boulder: PackedScene = models.get("boulder", null) as PackedScene
	for b_off: Vector3 in [Vector3(2.8, -0.25, 1.4), Vector3(-2.6, -0.25, 1.2), Vector3(0.8, -0.25, -2.5)]:
		_spawn_model(s, boulder, b_off, b_off.x * 1.9, Vector3.ONE * 0.72)
	var jun: PackedScene = models.get("desert_juniper", null) as PackedScene
	_spawn_model(s, jun, Vector3(-2.8, -0.28, -1.8), 0.7, Vector3.ONE * 0.92)


func _build_fallen_trunk_stamp(parent: Node3D, pos: Vector3, yaw: float, models: Dictionary) -> void:
	var s: Node3D = Node3D.new()
	s.position = pos
	s.rotation.y = yaw
	parent.add_child(s)
	_add_cyl(s, 0.44, 0.56, 8.6, 7, Vector3(0.0, 0.38, 0.0), _mat_moss_log, Vector3(0.0, 0.0, PI * 0.5))
	for mx: float in [-2.2, 0.4, 2.5]:
		_add_box(s, Vector3(1.5, 0.14, 0.72), Vector3(mx, 0.80, 0.05), _mat_moss_cap, Vector3(0.05, mx * 0.2, 0.0))
	var bush: PackedScene = models.get("bush_med", null) as PackedScene
	for b_off: Vector3 in [Vector3(-3.2, -0.28, 1.2), Vector3(1.8, -0.28, -1.4), Vector3(3.6, -0.28, 0.8)]:
		_spawn_model(s, bush, b_off, b_off.x * 2.1, Vector3.ONE * 0.85)
	var boulder: PackedScene = models.get("boulder", null) as PackedScene
	_spawn_model(s, boulder, Vector3(-1.4, -0.28, -1.6), 0.9, Vector3.ONE * 0.65)
	_spawn_model(s, boulder, Vector3(2.8, -0.28, 1.6), 2.3, Vector3.ONE * 0.55)


func _build_alpine_cairn_stamp(parent: Node3D, pos: Vector3, yaw: float, models: Dictionary, mats: Dictionary) -> void:
	var s: Node3D = Node3D.new()
	s.position = pos
	s.rotation.y = yaw
	parent.add_child(s)
	# 4-tier stacked granite trail cairn
	var tiers: Array = [[0.62, 0.34, 0.16], [0.46, 0.28, 0.44], [0.33, 0.24, 0.68], [0.20, 0.22, 0.88]]
	for t: Array in tiers:
		_add_cyl(s, float(t[0]) * 0.82, float(t[0]), float(t[1]), 6, Vector3(0.0, float(t[2]), 0.0), _mat_cairn_stone)
	# Weathered slatted timber avalanche / snow-fence behind cairn
	var mat_wood: Material = mats.get("wood", _mat_moss_log) as Material
	for fx: float in [-2.6, 0.0, 2.6]:
		_add_box(s, Vector3(0.16, 1.7, 0.16), Vector3(fx, 0.85, -1.8), mat_wood, Vector3(-0.18, 0.0, 0.0))
	for ry: float in [0.55, 0.95, 1.35]:
		_add_box(s, Vector3(6.2, 0.16, 0.08), Vector3(0.0, ry, -1.8 + (ry - 0.85) * -0.18), mat_wood)
	var boulder: PackedScene = models.get("boulder", null) as PackedScene
	_spawn_model(s, boulder, Vector3(-2.4, -0.28, 1.2), 0.5, Vector3.ONE * 0.78)
	_spawn_model(s, boulder, Vector3(2.2, -0.28, 0.9), 2.1, Vector3.ONE * 0.64)
