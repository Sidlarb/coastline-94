class_name GrandTourLivingNature
extends Node3D

# Coastline '94 Living Nature Controller (100% visual, zero audio):
# - Biome-tailored wildflower clusters along road verges & sunlit nearby meadows
# - Sky & horizon bird flocks ONLY (seagulls, soaring hawks, songbirds — no roadside flush)
# - Daytime & nighttime biome particles (pollen, autumn leaves, canyon dust, snow, fireflies,
#   and pooled street-lamp moths orbiting beneath active road_spot_lights bulbs)

const WILDFLOWER_SHADER: Shader = preload("res://resources/shaders/wildflower_sway.gdshader")
const BIRD_FLAP_SHADER: Shader = preload("res://resources/shaders/bird_flap.gdshader")

const FLORA_MODEL_PATHS: Dictionary = {
	"poppy": "res://assets/models/flora_poppy_cluster.glb",
	"lavender": "res://assets/models/flora_lavender_cluster.glb",
	"daisy": "res://assets/models/flora_daisy_cluster.glb",
	"fern_bloom": "res://assets/models/flora_forest_fern_bloom.glb",
	"autumn_meadow": "res://assets/models/flora_autumn_meadow.glb"
}

const BIRD_MODEL_PATHS: Dictionary = {
	"seagull": "res://assets/models/bird_seagull.glb",
	"hawk": "res://assets/models/bird_hawk.glb",
	"songbird": "res://assets/models/bird_songbird.glb"
}

const BIRD_WING_HALF_SPANS: Dictionary = {
	"seagull": 0.575,
	"hawk": 0.775,
	"songbird": 0.210
}

const MAX_SEAGULLS: int = 22
const MAX_HAWKS: int = 6
const MAX_SONGBIRDS: int = 18
const MOTH_POOL_SIZE: int = 6

var _world: Node3D = null
var _is_setup: bool = false

# Cached flora ArrayMeshes (with wildflower_sway.gdshader applied per surface)
var _flora_meshes: Dictionary = {}
var _wildflower_shader_mats: Array[ShaderMaterial] = []

# Sky bird pools & state
var _bird_meshes: Dictionary = {}
var _bird_shader_mats: Array[ShaderMaterial] = []
var _seagull_mmi: MultiMeshInstance3D = null
var _hawk_mmi: MultiMeshInstance3D = null
var _songbird_mmi: MultiMeshInstance3D = null
var _seagull_states: Array[Dictionary] = []
var _hawk_states: Array[Dictionary] = []
var _songbird_states: Array[Dictionary] = []
var _songbird_flocks: Array[Dictionary] = []
var _bird_time: float = 0.0

# Cached environment state (updated via update_environment)
var _anchor_pos: Vector3 = Vector3.ZERO
var _cur_biome: String = "aegean_coast"
var _cur_sub_zone: String = ""
var _cur_time_of_day: float = 12.0
var _cur_weather: String = "sunny"
var _cur_lamp_t: float = 0.0
var _cur_cloud_cov: float = 0.44
var _cur_cloud_shadow_str: float = 0.0
var _cur_water_side: float = -1.0
var _bird_vis_scale: float = 1.0
var _particle_preset_ratio: float = 1.0
var _bird_preset_scale: float = 1.0
var _decor_vis_scale: float = 1.0

# Biome particle emitters (all render_priority = 2, cast_shadow = OFF)
var _pollen_particles: GPUParticles3D = null
var _leaf_particles: GPUParticles3D = null
var _dust_particles: GPUParticles3D = null
var _snow_particles: GPUParticles3D = null
var _firefly_particles: GPUParticles3D = null
var _moth_pool: Array[GPUParticles3D] = []
var _moth_targets: Array[Node3D] = []
var _moth_refresh_timer: float = 0.0
var _soft_dot_tex: ImageTexture = null
var _leaf_tex: ImageTexture = null


func setup(world_ref: Node3D) -> void:
	_world = world_ref
	if _is_setup:
		return
	_is_setup = true
	name = "LivingNature"
	_soft_dot_tex = _make_soft_radial_texture(32, 2.2)
	_leaf_tex = _make_leaf_texture(24)
	_load_flora_meshes()
	_load_bird_meshes()
	_setup_bird_pools()
	_setup_particles()
	_setup_moth_pool()
	_refresh_bird_targets()


func _load_flora_meshes() -> void:
	_flora_meshes.clear()
	_wildflower_shader_mats.clear()
	for key_var: Variant in FLORA_MODEL_PATHS.keys():
		var key: String = str(key_var)
		var path: String = str(FLORA_MODEL_PATHS[key])
		var mesh: ArrayMesh = _extract_glb_array_mesh(path, true)
		if mesh == null:
			mesh = _build_fallback_flora_mesh(key)
		_flora_meshes[key] = mesh


func _load_bird_meshes() -> void:
	_bird_meshes.clear()
	_bird_shader_mats.clear()
	for key_var: Variant in BIRD_MODEL_PATHS.keys():
		var key: String = str(key_var)
		var path: String = str(BIRD_MODEL_PATHS[key])
		var half_span: float = float(BIRD_WING_HALF_SPANS.get(key, 0.55))
		var mesh: ArrayMesh = _extract_glb_array_mesh(path, false, half_span)
		if mesh == null:
			mesh = _build_fallback_bird_mesh(key)
		_bird_meshes[key] = mesh


func _extract_glb_array_mesh(res_path: String, is_flora: bool, bird_half_span: float = 0.55) -> ArrayMesh:
	if not ResourceLoader.exists(res_path):
		return null
	var packed: PackedScene = load(res_path) as PackedScene
	if packed == null:
		return null
	var root: Node = packed.instantiate()
	if root == null:
		return null
	var collected: Array[Dictionary] = []
	_collect_mesh_instances(root, Transform3D.IDENTITY, collected)
	if collected.is_empty():
		root.free()
		return null

	var out_mesh: ArrayMesh = ArrayMesh.new()
	for entry: Dictionary in collected:
		var src_mi: MeshInstance3D = entry["mi"] as MeshInstance3D
		var local_xf: Transform3D = entry["xf"] as Transform3D
		var src_mesh: Mesh = src_mi.mesh
		if src_mesh == null:
			continue
		var norm_basis: Basis = local_xf.basis.inverse().transposed()
		var surf_count: int = src_mesh.get_surface_count()
		for si: int in range(surf_count):
			if src_mesh is ArrayMesh and (src_mesh as ArrayMesh).surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arrays: Array = src_mesh.surface_get_arrays(si)
			if arrays.is_empty():
				continue
			if local_xf != Transform3D.IDENTITY:
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
				for vi: int in range(verts.size()):
					verts[vi] = local_xf * verts[vi]
				arrays[Mesh.ARRAY_VERTEX] = verts
				if arrays[Mesh.ARRAY_NORMAL] != null:
					var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
					for ni: int in range(norms.size()):
						norms[ni] = (norm_basis * norms[ni]).normalized()
					arrays[Mesh.ARRAY_NORMAL] = norms
			var orig_mat: Material = src_mi.get_surface_override_material(si)
			if orig_mat == null:
				orig_mat = src_mesh.surface_get_material(si)
			var base_col: Color = _extract_albedo_color(orig_mat, is_flora)
			var s_idx: int = out_mesh.get_surface_count()
			out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var sm: ShaderMaterial = _create_wildflower_material(base_col) if is_flora else _create_bird_material(base_col, bird_half_span)
			out_mesh.surface_set_material(s_idx, sm)

	root.free()
	if out_mesh.get_surface_count() == 0:
		return null
	return out_mesh


func _collect_mesh_instances(node: Node, parent_xf: Transform3D, out_list: Array[Dictionary]) -> void:
	var cur_xf: Transform3D = parent_xf
	if node is Node3D:
		cur_xf = parent_xf * (node as Node3D).transform
	if node is MeshInstance3D:
		out_list.append({"mi": node as MeshInstance3D, "xf": cur_xf})
	for child: Node in node.get_children():
		_collect_mesh_instances(child, cur_xf, out_list)


func _extract_albedo_color(mat: Material, is_flora: bool) -> Color:
	if mat is BaseMaterial3D:
		return (mat as BaseMaterial3D).albedo_color
	if mat is ShaderMaterial:
		var sm: ShaderMaterial = mat as ShaderMaterial
		var p_val: Variant = sm.get_shader_parameter("albedo_color")
		if p_val is Color:
			return p_val as Color
	return Color(0.76, 0.72, 0.34) if is_flora else Color(0.88, 0.88, 0.86)


func _create_wildflower_material(albedo: Color) -> ShaderMaterial:
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = WILDFLOWER_SHADER
	sm.set_shader_parameter("albedo_color", albedo)
	sm.set_shader_parameter("wind_strength", 0.055)
	sm.set_shader_parameter("sun_backlight_scale", 1.0)
	sm.set_shader_parameter("cloud_shadow_strength", _cur_cloud_shadow_str)
	sm.set_shader_parameter("cloud_coverage", _cur_cloud_cov)
	_wildflower_shader_mats.append(sm)
	return sm


func _create_bird_material(albedo: Color, half_span: float = 0.55) -> ShaderMaterial:
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = BIRD_FLAP_SHADER
	sm.set_shader_parameter("albedo_color", albedo)
	sm.set_shader_parameter("wing_half_span", half_span)
	sm.set_shader_parameter("max_flap_height", clampf(half_span * 0.58, 0.12, 0.48))
	sm.set_shader_parameter("glide_dihedral", clampf(half_span * 0.10, 0.02, 0.08))
	sm.set_shader_parameter("sun_backlight_scale", 1.0)
	_bird_shader_mats.append(sm)
	return sm


func _build_fallback_flora_mesh(key: String) -> ArrayMesh:
	var stem_col: Color = Color(0.24, 0.44, 0.20)
	var petal_col: Color = Color(0.92, 0.90, 0.84)
	var center_col: Color = Color(0.95, 0.76, 0.16)
	var cluster_h: float = 0.56
	match key:
		"poppy":
			petal_col = Color(0.88, 0.17, 0.14)
			center_col = Color(0.14, 0.10, 0.08)
			cluster_h = 0.58
		"lavender":
			stem_col = Color(0.32, 0.45, 0.34)
			petal_col = Color(0.50, 0.34, 0.76)
			center_col = Color(0.62, 0.46, 0.86)
			cluster_h = 0.62
		"daisy":
			petal_col = Color(0.95, 0.94, 0.88)
			center_col = Color(0.96, 0.74, 0.14)
			cluster_h = 0.46
		"fern_bloom":
			stem_col = Color(0.20, 0.46, 0.22)
			petal_col = Color(0.86, 0.68, 0.24)
			center_col = Color(0.58, 0.36, 0.74)
			cluster_h = 0.66
		"autumn_meadow":
			stem_col = Color(0.68, 0.52, 0.22)
			petal_col = Color(0.78, 0.40, 0.16)
			center_col = Color(0.90, 0.64, 0.20)
			cluster_h = 0.72

	var out_mesh: ArrayMesh = ArrayMesh.new()
	var st_stem: SurfaceTool = SurfaceTool.new()
	st_stem.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_petal: SurfaceTool = SurfaceTool.new()
	st_petal.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_center: SurfaceTool = SurfaceTool.new()
	st_center.begin(Mesh.PRIMITIVE_TRIANGLES)

	var offsets: Array[Vector3] = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.24, 0.0, 0.16),
		Vector3(-0.22, 0.0, 0.18),
		Vector3(0.14, 0.0, -0.26),
		Vector3(-0.20, 0.0, -0.18)
	]
	for i: int in range(offsets.size()):
		var o: Vector3 = offsets[i]
		var h: float = cluster_h * (0.78 + 0.12 * float((i * 3) % 4))
		var tilt: Vector3 = Vector3(o.x * 0.48, h, o.z * 0.48)
		var b_p: Vector3 = o + Vector3(0.0, -0.08, 0.0)
		var t_p: Vector3 = o + tilt
		_add_tri_blade(st_stem, b_p, t_p, 0.065)
		_add_tri_blade(st_stem, b_p + Vector3(0.02, 0.0, -0.02), o + Vector3(o.x * 0.9 + 0.12, h * 0.55, o.z * 0.9), 0.09)
		_add_star_head(st_petal, t_p, 0.12 if key != "lavender" else 0.09, 5)
		_add_star_head(st_center, t_p + Vector3(0.0, 0.025, 0.0), 0.05, 4)

	st_stem.generate_normals()
	var s_stem: int = out_mesh.get_surface_count()
	st_stem.commit(out_mesh)
	out_mesh.surface_set_material(s_stem, _create_wildflower_material(stem_col))

	st_petal.generate_normals()
	var s_pet: int = out_mesh.get_surface_count()
	st_petal.commit(out_mesh)
	out_mesh.surface_set_material(s_pet, _create_wildflower_material(petal_col))

	st_center.generate_normals()
	var s_ctr: int = out_mesh.get_surface_count()
	st_center.commit(out_mesh)
	out_mesh.surface_set_material(s_ctr, _create_wildflower_material(center_col))

	return out_mesh


func _add_tri_blade(st: SurfaceTool, base_p: Vector3, tip_p: Vector3, half_w: float) -> void:
	var dir: Vector3 = tip_p - base_p
	var side: Vector3 = dir.cross(Vector3.UP)
	if side.length_squared() < 0.0001:
		side = Vector3.RIGHT
	side = side.normalized() * half_w
	st.add_vertex(base_p - side)
	st.add_vertex(base_p + side)
	st.add_vertex(tip_p)


func _add_star_head(st: SurfaceTool, center: Vector3, radius: float, petals: int) -> void:
	for i: int in range(petals):
		var a0: float = float(i) * TAU / float(petals)
		var a1: float = a0 + TAU / float(petals) * 0.62
		var p0: Vector3 = center + Vector3(cos(a0) * radius, 0.025, sin(a0) * radius)
		var p1: Vector3 = center + Vector3(cos(a1) * radius, 0.025, sin(a1) * radius)
		st.add_vertex(center)
		st.add_vertex(p0)
		st.add_vertex(p1)


func _build_fallback_bird_mesh(key: String) -> ArrayMesh:
	var span: float = 0.58
	var body_len: float = 0.28
	var col: Color = Color(0.94, 0.94, 0.92)
	match key:
		"seagull":
			span = 0.58
			body_len = 0.26
			col = Color(0.94, 0.94, 0.92)
		"hawk":
			span = 0.78
			body_len = 0.34
			col = Color(0.46, 0.32, 0.20)
		"songbird":
			span = 0.22
			body_len = 0.14
			col = Color(0.28, 0.38, 0.54)

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nose: Vector3 = Vector3(0.0, 0.0, -body_len)
	var tail: Vector3 = Vector3(0.0, 0.0, body_len * 0.85)
	var mid_l: Vector3 = Vector3(-span * 0.48, 0.02, -body_len * 0.10)
	var mid_r: Vector3 = Vector3(span * 0.48, 0.02, -body_len * 0.10)
	var tip_l: Vector3 = Vector3(-span, 0.0, body_len * 0.24)
	var tip_r: Vector3 = Vector3(span, 0.0, body_len * 0.24)
	var root_l: Vector3 = Vector3(-span * 0.08, 0.0, body_len * 0.18)
	var root_r: Vector3 = Vector3(span * 0.08, 0.0, body_len * 0.18)

	# Left wing & right wing (strictly symmetric +/-X, beak toward -Z)
	st.add_vertex(nose); st.add_vertex(mid_l); st.add_vertex(root_l)
	st.add_vertex(mid_l); st.add_vertex(tip_l); st.add_vertex(root_l)
	st.add_vertex(nose); st.add_vertex(root_r); st.add_vertex(mid_r)
	st.add_vertex(mid_r); st.add_vertex(root_r); st.add_vertex(tip_r)
	# Body & fanned tail
	st.add_vertex(nose); st.add_vertex(root_l); st.add_vertex(tail)
	st.add_vertex(nose); st.add_vertex(tail); st.add_vertex(root_r)
	st.add_vertex(tail); st.add_vertex(Vector3(-span * 0.16, 0.0, body_len * 1.15)); st.add_vertex(Vector3(span * 0.16, 0.0, body_len * 1.15))
	st.generate_normals()
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _create_bird_material(col, float(BIRD_WING_HALF_SPANS.get(key, 0.55))))
	return m


func populate_chunk_wildflowers(parent: Node3D, chunk: Dictionary, pen: Variant) -> void:
	if parent == null or chunk.is_empty() or pen == null:
		return
	if _flora_meshes.is_empty():
		_load_flora_meshes()

	if bool(chunk.get("is_bridge", false)) or bool(chunk.get("is_tunnel", false)):
		return
	var sp_kind: String = str(chunk.get("set_piece_kind", ""))
	if sp_kind in ["timber_mud_ford", "alpine_dam_wall", "landslide_gallery"]:
		return

	var biome: String = str(chunk.get("biome", "aegean_coast"))
	var sz_id: String = str(chunk.get("sub_zone_id", ""))
	var idx: int = int(chunk.get("idx", 0))
	var half_w: float = float(chunk.get("width", 8.0)) * 0.5
	var curve: Curve3D = chunk.get("curve", null) as Curve3D
	if curve == null:
		return
	var c_len: float = float(chunk.get("length_m", 360.0))
	var stop_info: Dictionary = chunk.get("stop", {}) as Dictionary
	var has_stop: bool = not stop_info.is_empty()
	var stop_dist: float = float(stop_info.get("dist_m", -999.0))
	var has_town: bool = not str(chunk.get("town_kind", "")).is_empty()
	var town_dist: float = float(chunk.get("town_dist_m", -999.0))
	var town_side: float = float(chunk.get("town_side", 1.0))
	var is_finish: bool = bool(chunk.get("is_finish", false))
	var vig_kind: String = str(chunk.get("vignette_kind", ""))

	var species_pool: Array[String] = []
	var patch_count: int = 24
	var clusters_per_patch_min: int = 4
	var clusters_per_patch_max: int = 8

	var is_tree_tunnel: bool = (sz_id == "green_tree_tunnel")
	# Biome & expedition sub-zone tailored wildflower mixes
	if sz_id in ["green_tree_tunnel", "cedar_valley", "woods_autumn_foothills", "woods_deep_redwoods", "woods_misty_creek_climb"]:
		species_pool = ["fern_bloom", "fern_bloom", "daisy", "daisy", "poppy"]
		patch_count = 36 if is_tree_tunnel else (20 if sz_id == "woods_deep_redwoods" else 28)
		clusters_per_patch_min = 5 if is_tree_tunnel else 4
		clusters_per_patch_max = 9 if is_tree_tunnel else 8
	elif sz_id in ["timber_foothills", "timber_pine_climb", "riverbend_road", "riverbend_approach"]:
		species_pool = ["autumn_meadow", "autumn_meadow", "autumn_meadow", "daisy", "daisy"]
		patch_count = 30
		clusters_per_patch_min = 5
		clusters_per_patch_max = 9
	elif sz_id in ["mistwood_switchbacks", "mistwood_summit", "alpine_timberline_climb", "alpine_slate_summit", "alpine_descent_gorge"]:
		species_pool = ["daisy", "daisy", "lavender"]
		patch_count = 12 if sz_id in ["alpine_slate_summit", "mistwood_summit"] else 20
		clusters_per_patch_min = 3
		clusters_per_patch_max = 6
	else:
		match biome:
			"aegean_coast":
				species_pool = ["poppy", "poppy", "lavender", "lavender", "daisy"]
				patch_count = 30
				clusters_per_patch_min = 5
				clusters_per_patch_max = 9
			"twin_peaks_woods":
				species_pool = ["fern_bloom", "fern_bloom", "daisy", "daisy", "poppy"]
				patch_count = 26
				clusters_per_patch_min = 4
				clusters_per_patch_max = 8
			"autumn_orchard":
				species_pool = ["autumn_meadow", "autumn_meadow", "autumn_meadow", "daisy", "daisy"]
				patch_count = 30
				clusters_per_patch_min = 5
				clusters_per_patch_max = 9
			"alpine_pass":
				species_pool = ["daisy", "daisy", "lavender"]
				patch_count = 18
				clusters_per_patch_min = 3
				clusters_per_patch_max = 6
			"terracotta_canyon":
				species_pool = ["autumn_meadow"]
				patch_count = 10
				clusters_per_patch_min = 2
				clusters_per_patch_max = 5
			"coastal_lagoon":
				species_pool = ["daisy", "lavender", "autumn_meadow"]
				patch_count = 18
				clusters_per_patch_min = 3
				clusters_per_patch_max = 7
			_:
				species_pool = ["daisy", "lavender", "autumn_meadow"]
				patch_count = 18

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var w_seed: int = int(pen.world_seed)
	rng.seed = int((w_seed * 91573) ^ (idx * 35717) ^ 199409)

	var tf_buckets: Dictionary = {}
	var col_buckets: Dictionary = {}
	for sp: String in species_pool:
		if not tf_buckets.has(sp):
			tf_buckets[sp] = [] as Array[Transform3D]
			col_buckets[sp] = [] as Array[Color]

	var min_y: float = GrandTourRules.OCEAN_Y + 0.45

	for _pi: int in range(patch_count):
		var d_base: float = rng.randf_range(8.0, maxf(10.0, c_len - 8.0))
		if has_stop and absf(d_base - stop_dist) < 42.0:
			continue
		if is_finish and d_base > c_len - 46.0:
			continue
		var side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var is_verge: bool = rng.randf() < (0.74 if is_tree_tunnel else 0.56)
		var verge_min: float = half_w + (1.6 if is_tree_tunnel else 1.8)
		var verge_max: float = maxf(verge_min + 0.5, 7.5 if is_tree_tunnel else 10.0)
		var lat_base: float = rng.randf_range(verge_min, verge_max) if is_verge else rng.randf_range(10.0, 38.0)
		var patch_sp: String = species_pool[rng.randi_range(0, species_pool.size() - 1)]
		var count: int = rng.randi_range(clusters_per_patch_min, clusters_per_patch_max)
		var patch_r: float = rng.randf_range(2.4, 5.8)

		for _ci: int in range(count):
			var d: float = clampf(d_base + rng.randf_range(-patch_r, patch_r), 4.0, maxf(6.0, c_len - 4.0))
			if has_stop and absf(d - stop_dist) < 40.0:
				continue
			if is_finish and d > c_len - 44.0:
				continue
			var lat_mag: float = clampf(lat_base + rng.randf_range(-patch_r * 0.72, patch_r * 0.72), verge_min, 38.0)
			if has_town and absf(d - town_dist) < 30.0 and (side * town_side > 0.0) and lat_mag < 36.0:
				continue
			if vig_kind == "woods_sawmill_yard" and absf(d - c_len * 0.48) < 28.0 and lat_mag < 28.0:
				continue

			var p: Vector3 = curve.sample_baked(d)
			var p1: Vector3 = curve.sample_baked(minf(c_len, d + 2.0))
			var fwd: Vector3 = Vector3(p1.x - p.x, 0.0, p1.z - p.z)
			if fwd.length_squared() < 0.0001:
				fwd = Vector3.FORWARD
			else:
				fwd = fwd.normalized()
			var right: Vector3 = fwd.cross(Vector3.UP).normalized()
			var wp: Vector3 = p + right * (side * lat_mag)

			if float(pen.dist_to_nearest_road_xz(wp.x, wp.z)) < (1.9 if is_tree_tunnel else 2.2):
				continue
			var probe: Dictionary = pen.sample_terrain_slope_and_rim(wp.x, wp.z, 1.8)
			var yc: float = float(probe["y"])
			var slope_deg: float = float(probe["slope_deg"])
			var max_slope: float = 42.0 if (is_tree_tunnel and is_verge) else 34.0
			if yc < min_y or slope_deg > max_slope:
				continue
			var t_norm: Vector3 = probe["normal"] as Vector3

			# Natural dominant-species drift with occasional companion bloom
			var sp_name: String = patch_sp if rng.randf() < 0.78 else species_pool[rng.randi_range(0, species_pool.size() - 1)]
			var sc: float = rng.randf_range(0.78, 1.38)
			var tilt_up: Vector3 = Vector3.UP.lerp(t_norm, 0.35).normalized()
			var yaw: float = rng.randf() * TAU
			var fwd_f: Vector3 = Vector3(cos(yaw), 0.0, sin(yaw))
			var right_f: Vector3 = tilt_up.cross(fwd_f)
			if right_f.length_squared() < 0.0001:
				right_f = Vector3.RIGHT
			else:
				right_f = right_f.normalized()
			fwd_f = right_f.cross(tilt_up).normalized()
			var b: Basis = Basis(right_f, tilt_up, fwd_f).scaled(Vector3(sc, sc * rng.randf_range(0.86, 1.18), sc))

			# Slight sink so the -0.08m skirt grounds cleanly on sloped verges
			var sink_y: float = -0.04 - (slope_deg / 34.0) * 0.08
			(tf_buckets[sp_name] as Array[Transform3D]).append(Transform3D(b, Vector3(wp.x, yc + sink_y, wp.z)))
			var tr: float = rng.randf_range(0.88, 1.12)
			var tg: float = clampf(tr + rng.randf_range(-0.06, 0.06), 0.82, 1.14)
			var tb: float = clampf(tr + rng.randf_range(-0.08, 0.06), 0.80, 1.12)
			(col_buckets[sp_name] as Array[Color]).append(Color(tr, tg, tb))

	for sp_key_var: Variant in tf_buckets.keys():
		var sp_key: String = str(sp_key_var)
		var tfs: Array[Transform3D] = tf_buckets[sp_key] as Array[Transform3D]
		if tfs.is_empty():
			continue
		var cols: Array[Color] = col_buckets[sp_key] as Array[Color]
		var flora_mesh: ArrayMesh = _flora_meshes.get(sp_key, null) as ArrayMesh
		if flora_mesh == null:
			continue
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = false
		mm.mesh = flora_mesh
		mm.instance_count = tfs.size()
		for i: int in range(tfs.size()):
			mm.set_instance_transform(i, tfs[i])
			mm.set_instance_color(i, cols[i])
		var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.name = "Wildflowers_" + sp_key
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.set_meta("base_vis_range", 130.0)
		mmi.visibility_range_end = 130.0 * _decor_vis_scale
		mmi.visibility_range_end_margin = 18.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mmi.add_to_group("gt_decor_lod")
		parent.add_child(mmi)


func _setup_bird_pools() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 199477

	_seagull_mmi = _create_bird_pool("SkySeagulls", _bird_meshes["seagull"] as ArrayMesh, MAX_SEAGULLS)
	_hawk_mmi = _create_bird_pool("SkyHawks", _bird_meshes["hawk"] as ArrayMesh, MAX_HAWKS)
	_songbird_mmi = _create_bird_pool("SkySongbirds", _bird_meshes["songbird"] as ArrayMesh, MAX_SONGBIRDS)

	_seagull_states.clear()
	for i: int in range(MAX_SEAGULLS):
		_seagull_states.append({
			"angle": rng.randf() * TAU,
			"speed": rng.randf_range(0.085, 0.145) * (1.0 if i % 2 == 0 else -1.0),
			"radius_x": rng.randf_range(28.0, 92.0),
			"radius_z": rng.randf_range(24.0, 82.0),
			"height": rng.randf_range(24.0, 68.0),
			"center_off": Vector2(rng.randf_range(18.0, 82.0), rng.randf_range(-90.0, 90.0)),
			"phase": rng.randf() * TAU,
			"flap_rate": rng.randf_range(5.2, 6.8),
			"glide_timer": rng.randf_range(0.0, 7.0),
			"scale": rng.randf_range(0.88, 1.24)
		})

	_hawk_states.clear()
	for i: int in range(MAX_HAWKS):
		_hawk_states.append({
			"angle": rng.randf() * TAU,
			"speed": rng.randf_range(0.055, 0.088) * (1.0 if i % 2 == 0 else -1.0),
			"radius": rng.randf_range(38.0, 88.0),
			"height": rng.randf_range(48.0, 115.0),
			"center_off": Vector2(rng.randf_range(-75.0, 75.0), rng.randf_range(-105.0, 105.0)),
			"phase": rng.randf() * TAU,
			"flap_rate": rng.randf_range(3.2, 4.2),
			"glide_timer": rng.randf_range(0.0, 12.0),
			"scale": rng.randf_range(1.05, 1.38)
		})

	_songbird_flocks.clear()
	for fi: int in range(3):
		_songbird_flocks.append({
			"angle": float(fi) * (TAU / 3.0),
			"speed": rng.randf_range(0.11, 0.17) * (1.0 if fi % 2 == 0 else -1.0),
			"radius_x": rng.randf_range(48.0, 95.0),
			"radius_z": rng.randf_range(42.0, 88.0),
			"height": rng.randf_range(26.0, 52.0),
			"center_off": Vector2(rng.randf_range(-42.0, 42.0), rng.randf_range(-65.0, 65.0))
		})

	_songbird_states.clear()
	for i: int in range(MAX_SONGBIRDS):
		_songbird_states.append({
			"flock": i % 3,
			"local_off": Vector3(rng.randf_range(-9.0, 9.0), rng.randf_range(-3.6, 3.6), rng.randf_range(-8.0, 8.0)),
			"phase": rng.randf() * TAU,
			"flap_rate": rng.randf_range(9.5, 14.0),
			"scale": rng.randf_range(0.92, 1.35)
		})


func _create_bird_pool(pool_name: String, mesh: ArrayMesh, max_count: int) -> MultiMeshInstance3D:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = false
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = max_count
	mm.visible_instance_count = 0

	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = pool_name
	mmi.multimesh = mm
	mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 160.0
	mmi.custom_aabb = AABB(Vector3(-240.0, -20.0, -240.0), Vector3(480.0, 180.0, 480.0))
	add_child(mmi)
	return mmi


func _make_soft_radial_texture(tex_size: int, power_val: float) -> ImageTexture:
	var img: Image = Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	var half: float = float(tex_size) * 0.5
	for y: int in range(tex_size):
		for x: int in range(tex_size):
			var dx: float = (float(x) + 0.5 - half) / half
			var dy: float = (float(y) + 0.5 - half) / half
			var d: float = sqrt(dx * dx + dy * dy)
			var a: float = pow(clampf(1.0 - d, 0.0, 1.0), power_val)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _make_leaf_texture(tex_size: int) -> ImageTexture:
	var img: Image = Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	var half: float = float(tex_size) * 0.5
	for y: int in range(tex_size):
		for x: int in range(tex_size):
			var nx: float = (float(x) + 0.5 - half) / half
			var ny: float = (float(y) + 0.5 - half) / half
			var width_env: float = maxf(0.0, 1.0 - ny * ny) * 0.58
			var edge_d: float = absf(nx) / maxf(0.08, width_env)
			var a: float = clampf(1.0 - edge_d, 0.0, 1.0)
			a = smoothstep(0.0, 0.42, a) * (1.0 - smoothstep(0.82, 1.0, absf(ny)))
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _make_particle_quad_mat(tex: Texture2D, tint: Color, additive: bool, quad_sz: Vector2) -> QuadMesh:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = tex
	mat.albedo_color = tint
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 1.50
	mat.distance_fade_max_distance = 2.80
	mat.render_priority = 2
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var qm: QuadMesh = QuadMesh.new()
	qm.size = quad_sz
	qm.material = mat
	return qm


func _setup_particles() -> void:
	# 1. Daytime / golden-hour Pollen & Sun Motes
	var p_pollen: ParticleProcessMaterial = ParticleProcessMaterial.new()
	p_pollen.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p_pollen.emission_box_extents = Vector3(16.0, 3.6, 16.0)
	p_pollen.direction = Vector3(0.4, 0.15, 0.25)
	p_pollen.spread = 180.0
	p_pollen.initial_velocity_min = 0.25
	p_pollen.initial_velocity_max = 0.65
	p_pollen.gravity = Vector3(0.0, 0.04, 0.0)
	p_pollen.scale_min = 0.65
	p_pollen.scale_max = 1.35
	p_pollen.turbulence_enabled = true
	p_pollen.turbulence_noise_strength = 0.45
	p_pollen.turbulence_noise_speed = Vector3(0.25, 0.18, 0.25)
	p_pollen.color = Color(1.0, 0.94, 0.72, 0.52)
	var pollen_grad: Gradient = Gradient.new()
	pollen_grad.offsets = PackedFloat32Array([0.0, 0.22, 0.78, 1.0])
	pollen_grad.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var pollen_ramp: GradientTexture1D = GradientTexture1D.new()
	pollen_ramp.gradient = pollen_grad
	p_pollen.color_ramp = pollen_ramp
	_pollen_particles = _spawn_gpu_particles("PollenMotes", 48, 5.2, p_pollen, _make_particle_quad_mat(_soft_dot_tex, Color.WHITE, false, Vector2(0.11, 0.11)))

	# 2. Drifting Autumn Leaves
	var p_leaf: ParticleProcessMaterial = ParticleProcessMaterial.new()
	p_leaf.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p_leaf.emission_box_extents = Vector3(17.0, 4.5, 17.0)
	p_leaf.direction = Vector3(0.65, -0.35, 0.35)
	p_leaf.spread = 48.0
	p_leaf.initial_velocity_min = 0.8
	p_leaf.initial_velocity_max = 1.9
	p_leaf.gravity = Vector3(0.18, -0.78, 0.08)
	p_leaf.angular_velocity_min = -130.0
	p_leaf.angular_velocity_max = 130.0
	p_leaf.angle_min = -180.0
	p_leaf.angle_max = 180.0
	p_leaf.scale_min = 0.75
	p_leaf.scale_max = 1.35
	p_leaf.turbulence_enabled = true
	p_leaf.turbulence_noise_strength = 0.75
	p_leaf.turbulence_noise_speed = Vector3(0.45, 0.25, 0.45)
	var leaf_init_grad: Gradient = Gradient.new()
	leaf_init_grad.offsets = PackedFloat32Array([0.0, 0.38, 0.72, 1.0])
	leaf_init_grad.colors = PackedColorArray([
		Color(0.92, 0.64, 0.18, 0.90),
		Color(0.84, 0.40, 0.14, 0.90),
		Color(0.72, 0.24, 0.12, 0.88),
		Color(0.96, 0.76, 0.26, 0.88)
	])
	var leaf_init_tex: GradientTexture1D = GradientTexture1D.new()
	leaf_init_tex.gradient = leaf_init_grad
	p_leaf.color_initial_ramp = leaf_init_tex
	p_leaf.color_ramp = pollen_ramp
	_leaf_particles = _spawn_gpu_particles("AutumnLeaves", 44, 5.5, p_leaf, _make_particle_quad_mat(_leaf_tex, Color.WHITE, false, Vector2(0.24, 0.24)))

	# 3. Canyon Warm Dust
	var p_dust: ParticleProcessMaterial = ParticleProcessMaterial.new()
	p_dust.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p_dust.emission_box_extents = Vector3(20.0, 2.8, 20.0)
	p_dust.direction = Vector3(1.0, 0.06, 0.32)
	p_dust.spread = 28.0
	p_dust.initial_velocity_min = 1.6
	p_dust.initial_velocity_max = 3.4
	p_dust.gravity = Vector3(0.0, -0.05, 0.0)
	p_dust.scale_min = 0.85
	p_dust.scale_max = 1.65
	p_dust.color = Color(0.88, 0.64, 0.44, 0.32)
	p_dust.color_ramp = pollen_ramp
	_dust_particles = _spawn_gpu_particles("CanyonDust", 40, 4.4, p_dust, _make_particle_quad_mat(_soft_dot_tex, Color.WHITE, false, Vector2(0.46, 0.46)))

	# 4. Alpine Snow Flurries
	var p_snow: ParticleProcessMaterial = ParticleProcessMaterial.new()
	p_snow.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p_snow.emission_box_extents = Vector3(18.0, 5.5, 18.0)
	p_snow.direction = Vector3(0.25, -1.0, 0.15)
	p_snow.spread = 32.0
	p_snow.initial_velocity_min = 0.55
	p_snow.initial_velocity_max = 1.25
	p_snow.gravity = Vector3(0.2, -1.45, 0.12)
	p_snow.scale_min = 0.65
	p_snow.scale_max = 1.30
	p_snow.turbulence_enabled = true
	p_snow.turbulence_noise_strength = 0.55
	p_snow.turbulence_noise_speed = Vector3(0.35, 0.25, 0.35)
	p_snow.color = Color(0.94, 0.97, 1.0, 0.72)
	p_snow.color_ramp = pollen_ramp
	_snow_particles = _spawn_gpu_particles("AlpineSnow", 64, 4.8, p_snow, _make_particle_quad_mat(_soft_dot_tex, Color.WHITE, false, Vector2(0.14, 0.14)))

	# 5. Night Fireflies (strictly lamp_t > 0.25; drifts low at 0.6..3.2 m)
	var p_ff: ParticleProcessMaterial = ParticleProcessMaterial.new()
	p_ff.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p_ff.emission_box_extents = Vector3(16.0, 1.3, 16.0)
	p_ff.direction = Vector3(0.0, 0.2, 0.0)
	p_ff.spread = 180.0
	p_ff.initial_velocity_min = 0.22
	p_ff.initial_velocity_max = 0.55
	p_ff.gravity = Vector3.ZERO
	p_ff.scale_min = 0.75
	p_ff.scale_max = 1.35
	p_ff.turbulence_enabled = true
	p_ff.turbulence_noise_strength = 0.65
	p_ff.turbulence_noise_speed = Vector3(0.45, 0.35, 0.45)
	var ff_grad: Gradient = Gradient.new()
	ff_grad.offsets = PackedFloat32Array([0.0, 0.18, 0.36, 0.55, 0.75, 0.90, 1.0])
	ff_grad.colors = PackedColorArray([
		Color(0.96, 1.0, 0.42, 0.0),
		Color(0.96, 1.0, 0.46, 0.95),
		Color(0.84, 0.98, 0.32, 0.12),
		Color(1.0, 0.92, 0.38, 1.0),
		Color(0.84, 0.98, 0.32, 0.18),
		Color(0.96, 1.0, 0.46, 0.85),
		Color(0.96, 1.0, 0.42, 0.0)
	])
	var ff_ramp: GradientTexture1D = GradientTexture1D.new()
	ff_ramp.gradient = ff_grad
	p_ff.color_ramp = ff_ramp
	_firefly_particles = _spawn_gpu_particles("NightFireflies", 36, 6.0, p_ff, _make_particle_quad_mat(_soft_dot_tex, Color.WHITE, true, Vector2(0.22, 0.22)))


func _spawn_gpu_particles(p_name: String, amount: int, lifetime_s: float, proc_mat: ParticleProcessMaterial, draw_mesh: Mesh) -> GPUParticles3D:
	var gp: GPUParticles3D = GPUParticles3D.new()
	gp.name = p_name
	gp.amount = amount
	gp.lifetime = lifetime_s
	gp.preprocess = 1.5
	gp.local_coords = false
	gp.emitting = false
	gp.visible = false
	gp.process_material = proc_mat
	gp.draw_pass_1 = draw_mesh
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.visibility_aabb = AABB(Vector3(-32.0, -14.0, -32.0), Vector3(64.0, 28.0, 64.0))
	add_child(gp)
	return gp


func _setup_moth_pool() -> void:
	_moth_pool.clear()
	_moth_targets.clear()
	var moth_quad: QuadMesh = _make_particle_quad_mat(_soft_dot_tex, Color.WHITE, false, Vector2(0.085, 0.085))
	var moth_grad: Gradient = Gradient.new()
	moth_grad.offsets = PackedFloat32Array([0.0, 0.16, 0.84, 1.0])
	moth_grad.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	var moth_ramp: GradientTexture1D = GradientTexture1D.new()
	moth_ramp.gradient = moth_grad

	for i: int in range(MOTH_POOL_SIZE):
		var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.52
		pm.direction = Vector3(1.0, 0.15, 0.0)
		pm.spread = 180.0
		pm.initial_velocity_min = 0.55
		pm.initial_velocity_max = 1.05
		pm.gravity = Vector3.ZERO
		pm.radial_accel_min = -2.4
		pm.radial_accel_max = -1.5
		pm.damping_min = 0.35
		pm.damping_max = 0.65
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.65
		pm.turbulence_noise_speed = Vector3(0.55, 0.45, 0.55)
		pm.color = Color(1.0, 0.90, 0.68, 0.82)
		pm.color_ramp = moth_ramp

		var gp: GPUParticles3D = GPUParticles3D.new()
		gp.name = "LampMoths_" + str(i)
		gp.amount = 8
		gp.lifetime = 2.1
		gp.preprocess = 0.8
		gp.local_coords = true
		gp.emitting = false
		gp.visible = false
		gp.process_material = pm
		gp.draw_pass_1 = moth_quad
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gp.visibility_aabb = AABB(Vector3(-1.8, -1.8, -1.8), Vector3(3.6, 3.6, 3.6))
		add_child(gp)
		_moth_pool.append(gp)
		_moth_targets.append(null)


func update_environment(
	anchor_pos: Vector3,
	biome: String,
	sub_zone_id: String,
	time_of_day: float,
	weather: String,
	lamp_t: float,
	cloud_cov: float,
	cloud_shadow_str: float,
	water_side: float
) -> void:
	_anchor_pos = anchor_pos
	var biome_changed: bool = (biome != _cur_biome or sub_zone_id != _cur_sub_zone)
	_cur_biome = biome
	_cur_sub_zone = sub_zone_id
	_cur_time_of_day = time_of_day
	_cur_weather = weather
	_cur_lamp_t = clampf(lamp_t, 0.0, 1.0)
	_cur_cloud_cov = clampf(cloud_cov, 0.0, 1.0)
	_cur_cloud_shadow_str = clampf(cloud_shadow_str, 0.0, 0.5)
	_cur_water_side = water_side

	# Keep wildflower & bird shaders synced with daylight/cloud shadow/wind
	var sun_back: float = clampf(1.0 - _cur_lamp_t * 1.15, 0.0, 1.0)
	var wind_val: float = 0.055
	if _cur_weather == "rain":
		wind_val = 0.095
	elif _cur_weather == "storm":
		wind_val = 0.145
	elif _cur_weather == "mist":
		wind_val = 0.042
	var sh_tint: Color = Color(0.76, 0.84, 0.96)
	for fmat: ShaderMaterial in _wildflower_shader_mats:
		if fmat != null:
			fmat.set_shader_parameter("cloud_shadow_strength", _cur_cloud_shadow_str)
			fmat.set_shader_parameter("cloud_coverage", _cur_cloud_cov)
			fmat.set_shader_parameter("cloud_shadow_tint", sh_tint)
			fmat.set_shader_parameter("sun_backlight_scale", sun_back)
			fmat.set_shader_parameter("wind_strength", wind_val)
	for bmat: ShaderMaterial in _bird_shader_mats:
		if bmat != null:
			bmat.set_shader_parameter("sun_backlight_scale", sun_back)

	if biome_changed:
		_refresh_bird_targets()

	# Smooth hide factor for deep night (lamp_t > 0.85) or storm
	var night_hide: float = 1.0 - smoothstep(0.68, 0.85, _cur_lamp_t)
	var weather_hide: float = 0.0 if _cur_weather == "storm" else (0.55 if _cur_weather == "rain" else 1.0)
	_bird_vis_scale = night_hide * weather_hide

	_update_biome_particles()


func apply_graphics_preset(cfg: Dictionary) -> void:
	_particle_preset_ratio = clampf(float(cfg.get("particle_ratio", 1.0)), 0.1, 1.0)
	_bird_preset_scale = clampf(float(cfg.get("bird_scale", 1.0)), 0.25, 1.0)
	_decor_vis_scale = clampf(float(cfg.get("vis_scale", 1.0)), 0.35, 1.25)
	_refresh_bird_targets()
	_update_biome_particles()


func _refresh_bird_targets() -> void:
	var target_gulls: int = 0
	var target_hawks: int = 0
	var target_songbirds: int = 0

	if _cur_sub_zone in ["mistwood_switchbacks", "mistwood_summit"]:
		target_hawks = 5
	elif _cur_sub_zone in ["green_tree_tunnel", "cedar_valley"]:
		target_songbirds = 15
		target_hawks = 3
	elif _cur_sub_zone in ["timber_foothills", "timber_pine_climb", "riverbend_road", "riverbend_approach"]:
		target_songbirds = 14
		target_hawks = 2
	else:
		match _cur_biome:
			"aegean_coast":
				target_gulls = 20 if _cur_sub_zone == "aegean_cliff_balcony" else 18
			"coastal_lagoon":
				target_gulls = 16
			"alpine_pass":
				target_hawks = 5
			"terracotta_canyon":
				target_hawks = 4
			"twin_peaks_woods":
				target_songbirds = 16
				target_hawks = 3
			"autumn_orchard":
				target_songbirds = 14
				target_hawks = 2
			_:
				target_songbirds = 10

	if target_gulls > 0:
		target_gulls = maxi(1, int(round(float(target_gulls) * _bird_preset_scale)))
	if target_hawks > 0:
		target_hawks = maxi(1, int(round(float(target_hawks) * _bird_preset_scale)))
	if target_songbirds > 0:
		target_songbirds = maxi(1, int(round(float(target_songbirds) * _bird_preset_scale)))

	if _seagull_mmi != null and _seagull_mmi.multimesh != null:
		_seagull_mmi.multimesh.visible_instance_count = mini(target_gulls, MAX_SEAGULLS)
	if _hawk_mmi != null and _hawk_mmi.multimesh != null:
		_hawk_mmi.multimesh.visible_instance_count = mini(target_hawks, MAX_HAWKS)
	if _songbird_mmi != null and _songbird_mmi.multimesh != null:
		_songbird_mmi.multimesh.visible_instance_count = mini(target_songbirds, MAX_SONGBIRDS)


func _update_biome_particles() -> void:
	var day_vis: float = 1.0 - smoothstep(0.18, 0.55, _cur_lamp_t)
	var is_heavy_rain: bool = (_cur_weather == "storm" or _cur_weather == "rain")

	# 1. Pollen / Sun Motes
	var pollen_r: float = 0.0
	if not is_heavy_rain and day_vis > 0.02:
		if _cur_biome in ["aegean_coast", "twin_peaks_woods", "autumn_orchard", "coastal_lagoon"] or _cur_sub_zone == "green_tree_tunnel":
			pollen_r = day_vis * (0.45 if _cur_biome == "coastal_lagoon" else 0.90)
	_set_particles_state(_pollen_particles, _anchor_pos + Vector3(0.0, 2.8, 0.0), pollen_r)

	# 2. Drifting Autumn Leaves
	var leaf_r: float = 0.0
	if _cur_weather != "storm" and day_vis > 0.02:
		if _cur_biome == "autumn_orchard" or _cur_sub_zone in ["timber_foothills", "timber_pine_climb", "green_tree_tunnel", "riverbend_road", "riverbend_approach", "woods_autumn_foothills"]:
			leaf_r = day_vis * (1.0 if _cur_sub_zone == "green_tree_tunnel" else 0.85)
		elif _cur_biome == "twin_peaks_woods" or _cur_sub_zone == "cedar_valley":
			leaf_r = day_vis * 0.35
	_set_particles_state(_leaf_particles, _anchor_pos + Vector3(0.0, 4.6, 0.0), leaf_r)

	# 3. Canyon Warm Dust
	var dust_r: float = 0.0
	if not is_heavy_rain and day_vis > 0.02:
		if _cur_biome == "terracotta_canyon":
			dust_r = day_vis * 0.92
		elif _cur_sub_zone == "aegean_limestone_creek":
			dust_r = day_vis * 0.38
	_set_particles_state(_dust_particles, _anchor_pos + Vector3(0.0, 2.0, 0.0), dust_r)

	# 4. Alpine Snow Flurries
	var snow_r: float = 0.0
	var is_alpine: bool = (_cur_biome == "alpine_pass" or _cur_sub_zone in ["mistwood_switchbacks", "mistwood_summit", "alpine_slate_summit", "alpine_descent_gorge", "alpine_timberline_climb"])
	if is_alpine:
		if _cur_weather == "storm":
			snow_r = 1.0
		elif _cur_weather == "rain" or _cur_weather == "mist":
			snow_r = 0.82
		elif _cur_sub_zone in ["alpine_slate_summit", "mistwood_summit"]:
			snow_r = 0.45
		else:
			snow_r = 0.28
	_set_particles_state(_snow_particles, _anchor_pos + Vector3(0.0, 5.2, 0.0), snow_r)

	# 5. Night Fireflies (strictly lamp_t > 0.25; 0 in daylight; drifts low at 0.6..3.2 m)
	var ff_r: float = 0.0
	if _cur_lamp_t > 0.25 and _cur_weather != "storm":
		var ff_biome_ok: bool = (
			_cur_biome in ["twin_peaks_woods", "autumn_orchard"]
			or _cur_sub_zone in [
				"green_tree_tunnel", "cedar_valley", "timber_foothills",
				"riverbend_road", "riverbend_approach", "aegean_olive_villages",
				"lagoon_reed_estuary"
			]
		)
		if ff_biome_ok:
			ff_r = smoothstep(0.25, 0.72, _cur_lamp_t) * (0.45 if _cur_weather == "rain" else 0.95)
	_set_particles_state(_firefly_particles, _anchor_pos + Vector3(0.0, 1.9, 0.0), ff_r)


func _set_particles_state(gp: GPUParticles3D, world_pos: Vector3, ratio: float) -> void:
	if gp == null:
		return
	var scaled_ratio: float = ratio * _particle_preset_ratio
	var active: bool = scaled_ratio > 0.02
	gp.global_position = world_pos
	gp.visible = active
	gp.emitting = active
	if active:
		gp.amount_ratio = clampf(scaled_ratio, 0.05, 1.0)


func _process(delta: float) -> void:
	if not _is_setup:
		return
	var dt: float = clampf(delta, 0.0, 0.05)
	_bird_time += dt
	_update_birds(dt)
	_update_moth_pool(dt)


func _update_birds(dt: float) -> void:
	var birds_active: bool = _bird_vis_scale > 0.03
	if _seagull_mmi != null:
		_seagull_mmi.visible = birds_active and _seagull_mmi.multimesh.visible_instance_count > 0
		if _seagull_mmi.visible:
			_seagull_mmi.global_position = Vector3(_anchor_pos.x, 0.0, _anchor_pos.z)
			var mm: MultiMesh = _seagull_mmi.multimesh
			var w_sign: float = 1.0 if _cur_water_side >= 0.0 else -1.0
			for i: int in range(mm.visible_instance_count):
				var st: Dictionary = _seagull_states[i]
				var ang: float = float(st["angle"]) + float(st["speed"]) * dt
				st["angle"] = ang
				var rx: float = float(st["radius_x"])
				var rz: float = float(st["radius_z"])
				var co: Vector2 = st["center_off"] as Vector2
				var cx: float = co.x * w_sign
				var cz: float = co.y
				var base_h: float = _anchor_pos.y + float(st["height"])
				var bob_y: float = sin(_bird_time * 0.42 + float(i) * 1.1) * 3.2
				var pos: Vector3 = Vector3(cx + cos(ang) * rx, base_h + bob_y, cz + sin(ang) * rz)
				var sp_dir: float = signf(float(st["speed"]))
				var fwd: Vector3 = Vector3(-sin(ang) * rx * sp_dir, cos(_bird_time * 0.42 + float(i) * 1.1) * 0.6, cos(ang) * rz * sp_dir).normalized()
				var bank: float = clampf(-sp_dir * 0.28, -0.45, 0.45)

				# Relaxed beats alternating with coastal glides
				var g_t: float = fposmod(float(st["glide_timer"]) + dt, 7.2)
				st["glide_timer"] = g_t
				var flap_amp: float = 0.88 if g_t < 3.4 else 0.14
				var ph: float = float(st["phase"]) + float(st["flap_rate"]) * (1.0 if flap_amp > 0.3 else 0.25) * dt
				st["phase"] = ph

				var sc: float = float(st["scale"]) * _bird_vis_scale
				var basis: Basis = Basis.looking_at(fwd, Vector3.UP)
				basis = basis.rotated(fwd, bank).scaled(Vector3.ONE * sc)
				mm.set_instance_transform(i, Transform3D(basis, pos))
				mm.set_instance_custom_data(i, Color(ph, flap_amp, 0.0, 0.0))

	if _hawk_mmi != null:
		_hawk_mmi.visible = birds_active and _hawk_mmi.multimesh.visible_instance_count > 0
		if _hawk_mmi.visible:
			_hawk_mmi.global_position = Vector3(_anchor_pos.x, 0.0, _anchor_pos.z)
			var mm_h: MultiMesh = _hawk_mmi.multimesh
			for i: int in range(mm_h.visible_instance_count):
				var st_h: Dictionary = _hawk_states[i]
				var ang_h: float = float(st_h["angle"]) + float(st_h["speed"]) * dt
				st_h["angle"] = ang_h
				var r_h: float = float(st_h["radius"])
				var co_h: Vector2 = st_h["center_off"] as Vector2
				var base_hh: float = _anchor_pos.y + float(st_h["height"])
				var thermal_y: float = sin(_bird_time * 0.24 + float(i) * 2.3) * 5.0
				var pos_h: Vector3 = Vector3(co_h.x + cos(ang_h) * r_h, base_hh + thermal_y, co_h.y + sin(ang_h) * r_h)
				var sp_h: float = signf(float(st_h["speed"]))
				var fwd_h: Vector3 = Vector3(-sin(ang_h) * sp_h, 0.04, cos(ang_h) * sp_h).normalized()
				var bank_h: float = clampf(-sp_h * 0.34, -0.5, 0.5)

				# Mostly soaring glide on thermals, rare slow wingbeats
				var gh_t: float = fposmod(float(st_h["glide_timer"]) + dt, 11.5)
				st_h["glide_timer"] = gh_t
				var flap_h: float = 0.82 if gh_t < 2.2 else 0.08
				var ph_h: float = float(st_h["phase"]) + float(st_h["flap_rate"]) * (1.0 if flap_h > 0.3 else 0.15) * dt
				st_h["phase"] = ph_h

				var sc_h: float = float(st_h["scale"]) * _bird_vis_scale
				var basis_h: Basis = Basis.looking_at(fwd_h, Vector3.UP)
				basis_h = basis_h.rotated(fwd_h, bank_h).scaled(Vector3.ONE * sc_h)
				mm_h.set_instance_transform(i, Transform3D(basis_h, pos_h))
				mm_h.set_instance_custom_data(i, Color(ph_h, flap_h, 0.0, 0.0))

	if _songbird_mmi != null:
		_songbird_mmi.visible = birds_active and _songbird_mmi.multimesh.visible_instance_count > 0
		if _songbird_mmi.visible:
			_songbird_mmi.global_position = Vector3(_anchor_pos.x, 0.0, _anchor_pos.z)
			for fi: int in range(_songbird_flocks.size()):
				var fl: Dictionary = _songbird_flocks[fi]
				fl["angle"] = float(fl["angle"]) + float(fl["speed"]) * dt
			var mm_s: MultiMesh = _songbird_mmi.multimesh
			for i: int in range(mm_s.visible_instance_count):
				var st_s: Dictionary = _songbird_states[i]
				var fl_s: Dictionary = _songbird_flocks[int(st_s["flock"])]
				var ang_s: float = float(fl_s["angle"])
				var rxs: float = float(fl_s["radius_x"])
				var rzs: float = float(fl_s["radius_z"])
				var cos_c: Vector2 = fl_s["center_off"] as Vector2
				var sp_s: float = signf(float(fl_s["speed"]))
				var flock_pos: Vector3 = Vector3(
					cos_c.x + cos(ang_s) * rxs,
					_anchor_pos.y + float(fl_s["height"]) + sin(_bird_time * 0.72 + float(st_s["flock"]) * 1.9) * 5.2,
					cos_c.y + sin(ang_s) * rzs
				)
				var lo: Vector3 = st_s["local_off"] as Vector3
				var weave: Vector3 = Vector3(sin(_bird_time * 1.4 + float(i)) * 1.8, cos(_bird_time * 1.9 + float(i) * 0.7) * 1.1, sin(_bird_time * 1.1 + float(i) * 1.3) * 1.8)
				var pos_s: Vector3 = flock_pos + lo + weave
				var fwd_s: Vector3 = Vector3(-sin(ang_s) * rxs * sp_s, cos(_bird_time * 0.72 + float(st_s["flock"]) * 1.9) * 1.2, cos(ang_s) * rzs * sp_s).normalized()
				var ph_s: float = float(st_s["phase"]) + float(st_s["flap_rate"]) * dt
				st_s["phase"] = ph_s
				var flap_s: float = 0.70 + 0.35 * sin(_bird_time * 1.8 + float(i) * 0.9)
				var sc_s: float = float(st_s["scale"]) * _bird_vis_scale
				var basis_s: Basis = Basis.looking_at(fwd_s, Vector3.UP).rotated(fwd_s, clampf(-sp_s * 0.24, -0.4, 0.4)).scaled(Vector3.ONE * sc_s)
				mm_s.set_instance_transform(i, Transform3D(basis_s, pos_s))
				mm_s.set_instance_custom_data(i, Color(ph_s, flap_s, 0.0, 0.0))


func _update_moth_pool(dt: float) -> void:
	if _cur_lamp_t <= 0.25 or _cur_weather == "storm":
		for i: int in range(_moth_pool.size()):
			var gp: GPUParticles3D = _moth_pool[i]
			if gp.visible:
				gp.visible = false
				gp.emitting = false
				_moth_targets[i] = null
		return

	_moth_refresh_timer -= dt
	if _moth_refresh_timer > 0.0:
		return
	_moth_refresh_timer = 0.25

	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var max_d_sq: float = 95.0 * 95.0
	var candidates: Array[Dictionary] = []
	for rnode: Node in tree.get_nodes_in_group("road_spot_lights"):
		if not is_instance_valid(rnode):
			continue
		var sl: SpotLight3D = rnode as SpotLight3D
		if sl == null or not sl.visible:
			continue
		var d_sq: float = _anchor_pos.distance_squared_to(sl.global_position)
		if d_sq > max_d_sq:
			continue
		candidates.append({"node": sl, "d_sq": d_sq})

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["d_sq"]) < float(b["d_sq"])
	)

	var assign_count: int = mini(_moth_pool.size(), candidates.size())
	var moth_ratio: float = smoothstep(0.25, 0.65, _cur_lamp_t) * (0.40 if _cur_weather == "rain" else 1.0) * _particle_preset_ratio
	for i: int in range(_moth_pool.size()):
		var gp: GPUParticles3D = _moth_pool[i]
		if i < assign_count:
			var sl_target: Node3D = candidates[i]["node"] as Node3D
			var target_pos: Vector3 = sl_target.global_position + Vector3(0.0, -0.35, 0.0)
			if not is_instance_valid(_moth_targets[i]) or _moth_targets[i] != sl_target:
				_moth_targets[i] = sl_target
				gp.global_position = target_pos
				gp.restart()
			else:
				gp.global_position = target_pos
			gp.visible = true
			gp.emitting = true
			gp.amount_ratio = clampf(moth_ratio, 0.12, 1.0)
		else:
			_moth_targets[i] = null
			gp.visible = false
			gp.emitting = false
