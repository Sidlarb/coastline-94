class_name GrandTourRoadFurniture
extends RefCounted

# Procedural 1990s retro road lights (Types A / B / C — NO Type D) & dynamic highway signs.
# All poles/signs use cast_shadow = OFF and shared materials for 120+ FPS streaming.
# SpotLight3D nodes join "road_spot_lights" and are distance-culled (<= 145m) in AtmosphereController.

const LAMP_CONE_SHADER: Shader = preload("res://resources/shaders/lamp_light_cone.gdshader")

const ENV_LAMP_COBRA_A_PATH: String = "res://assets/models/env_lamp_cobra_a.glb"
const ENV_LAMP_UTILITY_B_PATH: String = "res://assets/models/env_lamp_utility_b.glb"
const ENV_LAMP_TIMBER_C_PATH: String = "res://assets/models/env_lamp_timber_c.glb"
const ENV_LAMP_BOLLARD_C_PATH: String = "res://assets/models/env_lamp_bollard_c.glb"
const ENV_SIGN_CHEVRON_PATH: String = "res://assets/models/env_sign_chevron.glb"
const ENV_SIGN_DIAMOND_PATH: String = "res://assets/models/env_sign_diamond.glb"
const ENV_SIGN_SPEED_PATH: String = "res://assets/models/env_sign_speed.glb"
const ENV_SIGN_HIGHWAY_PATH: String = "res://assets/models/env_sign_highway.glb"
const ENV_DELINEATOR_POST_PATH: String = "res://assets/models/env_delineator_post.glb"

# Shared hardware & pole materials
var _mat_steel: StandardMaterial3D
var _mat_concrete: StandardMaterial3D
var _mat_timber: StandardMaterial3D
var _mat_enamel_green: StandardMaterial3D
var _mat_housing: StandardMaterial3D

# Shared emissive lamp bulbs & soft volumetric cones
var _mat_bulb_a: StandardMaterial3D
var _mat_bulb_b: StandardMaterial3D
var _mat_bulb_c: StandardMaterial3D
var _mat_bollard_slit: StandardMaterial3D
var _mat_cone_a: ShaderMaterial
var _mat_cone_b: ShaderMaterial
var _mat_cone_c: ShaderMaterial

# Shared road-sign materials
var _mat_sign_green: StandardMaterial3D
var _mat_sign_yellow: StandardMaterial3D
var _mat_sign_white: StandardMaterial3D
var _mat_sign_red: StandardMaterial3D
var _mat_sign_black: StandardMaterial3D
var _mat_delin_red: StandardMaterial3D
var _mat_delin_white: StandardMaterial3D

# Cached volumetric open-cone meshes (UV.y = 0 at apex, 1 at bottom skirt)
var _cone_mesh_a: ArrayMesh
var _cone_mesh_b: ArrayMesh
var _cone_mesh_c: ArrayMesh

# Cached primitive meshes
var _mast_a_mesh: CylinderMesh
var _arm_a_mesh: BoxMesh
var _head_a_mesh: BoxMesh
var _lens_a_mesh: BoxMesh

var _pole_b_mesh: CylinderMesh
var _cross_b_mesh: BoxMesh
var _arm_b_mesh: BoxMesh
var _head_b_mesh: SphereMesh
var _lens_b_mesh: BoxMesh

var _post_c_mesh: BoxMesh
var _beam_c_mesh: BoxMesh
var _brace_c_mesh: BoxMesh
var _shade_c_mesh: CylinderMesh
var _bulb_c_mesh: SphereMesh

var _bollard_post_mesh: BoxMesh
var _bollard_slit_mesh: BoxMesh

var _delin_post_mesh: BoxMesh
var _delin_band_mesh: BoxMesh
var _sign_post_mesh: CylinderMesh

# Cached Blender glTF 2.0 road furniture ArrayMeshes (with emissive lens/slit mats bound)
var _glb_lamp_a: ArrayMesh = null
var _glb_lamp_b: ArrayMesh = null
var _glb_lamp_c: ArrayMesh = null
var _glb_bollard_c: ArrayMesh = null
var _glb_sign_chevron: ArrayMesh = null
var _glb_sign_diamond: ArrayMesh = null
var _glb_sign_speed: ArrayMesh = null
var _glb_sign_highway: ArrayMesh = null
var _glb_delineator: ArrayMesh = null

var _vis_scale: float = 1.0
var _cur_buckets: Dictionary = {}
var _batch_root: Node3D = null
var _chunk_mm_data: Dictionary = {} # chunk_idx -> Dictionary(pool_name -> Array[Transform3D])
var _batch_mm_nodes: Dictionary = {} # pool_name -> MultiMeshInstance3D
var _dirty_pools: Dictionary = {} # pool_name -> true


func init_materials() -> void:
	_mat_steel = StandardMaterial3D.new()
	_mat_steel.albedo_color = Color(0.50, 0.53, 0.56)
	_mat_steel.metallic = 0.55
	_mat_steel.roughness = 0.42

	_mat_concrete = StandardMaterial3D.new()
	_mat_concrete.albedo_color = Color(0.58, 0.56, 0.52)
	_mat_concrete.roughness = 0.92

	_mat_timber = StandardMaterial3D.new()
	_mat_timber.albedo_color = Color(0.26, 0.17, 0.11)
	_mat_timber.roughness = 0.94

	_mat_enamel_green = StandardMaterial3D.new()
	_mat_enamel_green.albedo_color = Color(0.11, 0.30, 0.22)
	_mat_enamel_green.metallic = 0.25
	_mat_enamel_green.roughness = 0.40

	_mat_housing = StandardMaterial3D.new()
	_mat_housing.albedo_color = Color(0.20, 0.22, 0.24)
	_mat_housing.metallic = 0.42
	_mat_housing.roughness = 0.52

	# Type A: 2200K High-Pressure Sodium amber-orange
	_mat_bulb_a = _make_emissive_bulb(Color(1.0, 0.76, 0.42), Color(1.0, 0.66, 0.24))
	# Type B: 3000K Rural warm-white / peach
	_mat_bulb_b = _make_emissive_bulb(Color(1.0, 0.88, 0.72), Color(1.0, 0.82, 0.58))
	# Type C: 2500K Forest cozy warm-gold
	_mat_bulb_c = _make_emissive_bulb(Color(1.0, 0.84, 0.52), Color(1.0, 0.74, 0.34))
	_mat_bollard_slit = _make_emissive_bulb(Color(1.0, 0.78, 0.42), Color(1.0, 0.68, 0.26))

	_mat_cone_a = _make_cone_mat(Color(1.0, 0.64, 0.24), 1.65)
	_mat_cone_b = _make_cone_mat(Color(1.0, 0.82, 0.56), 1.75)
	_mat_cone_c = _make_cone_mat(Color(1.0, 0.74, 0.34), 1.80)

	_mat_sign_green = StandardMaterial3D.new()
	_mat_sign_green.albedo_color = Color(0.08, 0.34, 0.21)
	_mat_sign_green.roughness = 0.58

	_mat_sign_yellow = StandardMaterial3D.new()
	_mat_sign_yellow.albedo_color = Color(0.95, 0.74, 0.14)
	_mat_sign_yellow.roughness = 0.46

	_mat_sign_white = StandardMaterial3D.new()
	_mat_sign_white.albedo_color = Color(0.92, 0.91, 0.88)
	_mat_sign_white.roughness = 0.52

	_mat_sign_red = StandardMaterial3D.new()
	_mat_sign_red.albedo_color = Color(0.78, 0.14, 0.12)
	_mat_sign_red.roughness = 0.50

	_mat_sign_black = StandardMaterial3D.new()
	_mat_sign_black.albedo_color = Color(0.08, 0.08, 0.09)
	_mat_sign_black.roughness = 0.65

	_mat_delin_white = StandardMaterial3D.new()
	_mat_delin_white.albedo_color = Color(0.92, 0.92, 0.90)
	_mat_delin_white.roughness = 0.50

	_mat_delin_red = StandardMaterial3D.new()
	_mat_delin_red.albedo_color = Color(0.88, 0.16, 0.12)
	_mat_delin_red.emission_enabled = true
	_mat_delin_red.emission = Color(0.90, 0.18, 0.12)
	_mat_delin_red.emission_energy_multiplier = 0.35
	_mat_delin_red.roughness = 0.35

	_cone_mesh_a = _build_open_cone_mesh(0.22, 3.2, 7.4, 14)
	_cone_mesh_a.surface_set_material(0, _mat_cone_a)
	_cone_mesh_b = _build_open_cone_mesh(0.18, 2.8, 6.6, 14)
	_cone_mesh_b.surface_set_material(0, _mat_cone_b)
	_cone_mesh_c = _build_open_cone_mesh(0.16, 2.4, 4.6, 12)
	_cone_mesh_c.surface_set_material(0, _mat_cone_c)

	# Type A meshes (Classic Cobra-Head, 8.4m)
	_mast_a_mesh = CylinderMesh.new()
	_mast_a_mesh.top_radius = 0.09
	_mast_a_mesh.bottom_radius = 0.16
	_mast_a_mesh.height = 8.0
	_mast_a_mesh.radial_segments = 8
	_arm_a_mesh = BoxMesh.new()
	_arm_a_mesh.size = Vector3(0.95, 0.09, 0.09)
	_head_a_mesh = BoxMesh.new()
	_head_a_mesh.size = Vector3(0.76, 0.18, 0.36)
	_lens_a_mesh = BoxMesh.new()
	_lens_a_mesh.size = Vector3(0.56, 0.08, 0.26)

	# Type B meshes (Concrete Utility-Pole Arm, 7.4m)
	_pole_b_mesh = CylinderMesh.new()
	_pole_b_mesh.top_radius = 0.10
	_pole_b_mesh.bottom_radius = 0.16
	_pole_b_mesh.height = 7.4
	_pole_b_mesh.radial_segments = 6
	_cross_b_mesh = BoxMesh.new()
	_cross_b_mesh.size = Vector3(0.14, 0.14, 1.55)
	_arm_b_mesh = BoxMesh.new()
	_arm_b_mesh.size = Vector3(1.95, 0.07, 0.07)
	_head_b_mesh = SphereMesh.new()
	_head_b_mesh.radius = 0.26
	_head_b_mesh.height = 0.22
	_head_b_mesh.radial_segments = 10
	_head_b_mesh.rings = 4
	_lens_b_mesh = BoxMesh.new()
	_lens_b_mesh.size = Vector3(0.42, 0.07, 0.28)

	# Type C meshes (Timber Forest Lamp, 5.4m)
	_post_c_mesh = BoxMesh.new()
	_post_c_mesh.size = Vector3(0.20, 5.4, 0.20)
	_beam_c_mesh = BoxMesh.new()
	_beam_c_mesh.size = Vector3(1.55, 0.15, 0.15)
	_brace_c_mesh = BoxMesh.new()
	_brace_c_mesh.size = Vector3(0.95, 0.10, 0.10)
	_shade_c_mesh = CylinderMesh.new()
	_shade_c_mesh.top_radius = 0.12
	_shade_c_mesh.bottom_radius = 0.42
	_shade_c_mesh.height = 0.24
	_shade_c_mesh.radial_segments = 8
	_bulb_c_mesh = SphereMesh.new()
	_bulb_c_mesh.radius = 0.14
	_bulb_c_mesh.height = 0.22
	_bulb_c_mesh.radial_segments = 8
	_bulb_c_mesh.rings = 4

	# Type C companion wooden glowing bollard (1.05m)
	_bollard_post_mesh = BoxMesh.new()
	_bollard_post_mesh.size = Vector3(0.16, 1.05, 0.16)
	_bollard_slit_mesh = BoxMesh.new()
	_bollard_slit_mesh.size = Vector3(0.08, 0.28, 0.18)

	# Reflective delineator & sign post
	_delin_post_mesh = BoxMesh.new()
	_delin_post_mesh.size = Vector3(0.11, 1.08, 0.06)
	_delin_band_mesh = BoxMesh.new()
	_delin_band_mesh.size = Vector3(0.12, 0.22, 0.075)
	_sign_post_mesh = CylinderMesh.new()
	_sign_post_mesh.top_radius = 0.045
	_sign_post_mesh.bottom_radius = 0.05
	_sign_post_mesh.height = 2.6
	_sign_post_mesh.radial_segments = 6

	_glb_lamp_a = _load_env_glb_mesh(ENV_LAMP_COBRA_A_PATH)
	_glb_lamp_b = _load_env_glb_mesh(ENV_LAMP_UTILITY_B_PATH)
	_glb_lamp_c = _load_env_glb_mesh(ENV_LAMP_TIMBER_C_PATH)
	_glb_bollard_c = _load_env_glb_mesh(ENV_LAMP_BOLLARD_C_PATH)
	_glb_sign_chevron = _load_env_glb_mesh(ENV_SIGN_CHEVRON_PATH)
	_glb_sign_diamond = _load_env_glb_mesh(ENV_SIGN_DIAMOND_PATH)
	_glb_sign_speed = _load_env_glb_mesh(ENV_SIGN_SPEED_PATH)
	_glb_sign_highway = _load_env_glb_mesh(ENV_SIGN_HIGHWAY_PATH)
	_glb_delineator = _load_env_glb_mesh(ENV_DELINEATOR_POST_PATH)

	set_night_lamp_factor(0.0, 1.0)


func _load_env_glb_mesh(res_path: String) -> ArrayMesh:
	if not ResourceLoader.exists(res_path):
		return null
	var packed: PackedScene = load(res_path) as PackedScene
	if packed == null:
		return null
	var root: Node = packed.instantiate()
	if root == null:
		return null
	var collected: Array[Dictionary] = []
	_collect_glb_meshes(root, Transform3D.IDENTITY, collected)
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
		for si: int in range(src_mesh.get_surface_count()):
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
			var bound_mat: Material = _resolve_env_surface_mat(orig_mat)
			var s_idx: int = out_mesh.get_surface_count()
			out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			if bound_mat != null:
				out_mesh.surface_set_material(s_idx, bound_mat)
	root.free()
	return out_mesh if out_mesh.get_surface_count() > 0 else null


func _collect_glb_meshes(node: Node, parent_xf: Transform3D, out_list: Array[Dictionary]) -> void:
	var cur_xf: Transform3D = parent_xf
	if node is Node3D:
		cur_xf = parent_xf * (node as Node3D).transform
	if node is MeshInstance3D:
		out_list.append({"mi": node as MeshInstance3D, "xf": cur_xf})
	for child: Node in node.get_children():
		_collect_glb_meshes(child, cur_xf, out_list)


func _resolve_env_surface_mat(orig_mat: Material) -> Material:
	if orig_mat == null:
		return null
	var m_name: String = orig_mat.resource_name
	if m_name.begins_with("Mat_LampLens_A"):
		return _mat_bulb_a
	if m_name.begins_with("Mat_LampLens_B"):
		return _mat_bulb_b
	if m_name.begins_with("Mat_LampLens_C"):
		return _mat_bulb_c
	if m_name.begins_with("Mat_BollardSlit"):
		return _mat_bollard_slit
	if m_name.begins_with("Mat_DelinRed"):
		return _mat_delin_red
	return orig_mat


func _make_glb_mi(mesh: ArrayMesh) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _make_emissive_bulb(albedo: Color, emit_col: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emit_col
	m.emission_energy_multiplier = 0.0
	m.roughness = 0.25
	return m


func _make_cone_mat(col: Color, softness: float) -> ShaderMaterial:
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = LAMP_CONE_SHADER
	sm.render_priority = 2
	sm.set_shader_parameter("cone_color", col)
	sm.set_shader_parameter("intensity", 0.0)
	sm.set_shader_parameter("softness", softness)
	return sm


func _build_open_cone_mesh(top_r: float, bot_r: float, height: float, segs: int) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(segs):
		var a0: float = float(i) * (TAU / float(segs))
		var a1: float = float(i + 1) * (TAU / float(segs))
		var c0: float = cos(a0)
		var s0: float = sin(a0)
		var c1: float = cos(a1)
		var s1: float = sin(a1)
		var t0: Vector3 = Vector3(c0 * top_r, 0.0, s0 * top_r)
		var t1: Vector3 = Vector3(c1 * top_r, 0.0, s1 * top_r)
		var b0: Vector3 = Vector3(c0 * bot_r, -height, s0 * bot_r)
		var b1: Vector3 = Vector3(c1 * bot_r, -height, s1 * bot_r)
		var n0: Vector3 = Vector3(c0, 0.28, s0).normalized()
		var n1: Vector3 = Vector3(c1, 0.28, s1).normalized()
		var u0: float = float(i) / float(segs)
		var u1: float = float(i + 1) / float(segs)
		st.set_normal(n0); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t0)
		st.set_normal(n1); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(t1)
		st.set_normal(n1); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b1)
		st.set_normal(n0); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t0)
		st.set_normal(n1); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b1)
		st.set_normal(n0); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(b0)
	return st.commit()


func set_night_lamp_factor(lamp_t: float, mist_boost: float) -> void:
	if _mat_bulb_a == null:
		return
	var bulb_e: float = lerpf(0.0, 5.0, lamp_t)
	_mat_bulb_a.emission_energy_multiplier = bulb_e
	_mat_bulb_b.emission_energy_multiplier = bulb_e * 0.92
	_mat_bulb_c.emission_energy_multiplier = bulb_e * 0.88
	_mat_bollard_slit.emission_energy_multiplier = lerpf(0.0, 3.4, lamp_t)
	var cone_i: float = clampf(lamp_t * 0.44 * mist_boost, 0.0, 0.72)
	_mat_cone_a.set_shader_parameter("intensity", cone_i)
	_mat_cone_b.set_shader_parameter("intensity", cone_i * 0.86)
	_mat_cone_c.set_shader_parameter("intensity", cone_i * 0.82)
	_mat_delin_red.emission_energy_multiplier = lerpf(0.15, 0.95, lamp_t)


func _make_mi(mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	if rot != Vector3.ZERO:
		mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _add_road_spot(parent: Node3D, pos: Vector3, col: Color, range_m: float, angle_deg: float, energy: float, flicker_seed: float = -1.0) -> void:
	var sl: SpotLight3D = SpotLight3D.new()
	sl.position = pos
	sl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	sl.light_color = col
	sl.spot_range = range_m
	sl.spot_angle = angle_deg
	sl.spot_attenuation = 1.45
	sl.light_energy = 0.0
	sl.shadow_enabled = false
	sl.set_meta("base_energy", energy)
	if flicker_seed >= 0.0:
		sl.set_meta("flicker_seed", flicker_seed)
	sl.add_to_group("road_spot_lights")
	parent.add_child(sl)


func set_vis_scale(v: float) -> void:
	_vis_scale = clampf(v, 0.35, 1.25)


func register_world_root(parent: Node3D) -> void:
	if parent == null:
		return
	if _batch_root != null and is_instance_valid(_batch_root):
		return
	_batch_root = Node3D.new()
	_batch_root.name = "FurnitureBatchedMM"
	parent.add_child(_batch_root)
	for pk_init: String in [
		"MM_LampA", "MM_LampB", "MM_LampC",
		"MM_ConeA", "MM_ConeB", "MM_ConeC",
		"MM_BollardC", "MM_Delineator",
		"MM_SignChevron", "MM_SignDiamond", "MM_SignSpeed", "MM_SignHighway"
	]:
		_dirty_pools[pk_init] = true


func remove_chunk(ci: int) -> void:
	if _chunk_mm_data.has(ci):
		var old_d: Dictionary = _chunk_mm_data[ci] as Dictionary
		for pk_var: Variant in old_d.keys():
			_dirty_pools[str(pk_var)] = true
		_chunk_mm_data.erase(ci)


func flush_batches(max_pools: int = -1) -> void:
	if _dirty_pools.is_empty() or _batch_root == null or not is_instance_valid(_batch_root):
		return
	var mesh_map: Dictionary = {
		"MM_LampA": _glb_lamp_a,
		"MM_LampB": _glb_lamp_b,
		"MM_LampC": _glb_lamp_c,
		"MM_ConeA": _cone_mesh_a,
		"MM_ConeB": _cone_mesh_b,
		"MM_ConeC": _cone_mesh_c,
		"MM_BollardC": _glb_bollard_c,
		"MM_Delineator": _glb_delineator,
		"MM_SignChevron": _glb_sign_chevron,
		"MM_SignDiamond": _glb_sign_diamond,
		"MM_SignSpeed": _glb_sign_speed,
		"MM_SignHighway": _glb_sign_highway
	}
	var keys_to_flush: Array[String] = []
	for k_var: Variant in _dirty_pools.keys():
		keys_to_flush.append(str(k_var))
		if max_pools > 0 and keys_to_flush.size() >= max_pools:
			break
	for p_name: String in keys_to_flush:
		_dirty_pools.erase(p_name)
		var mesh: Mesh = mesh_map.get(p_name, null) as Mesh
		if mesh == null:
			continue
		var merged: Array[Transform3D] = []
		for ci_data_var: Variant in _chunk_mm_data.values():
			var ci_data: Dictionary = ci_data_var as Dictionary
			if ci_data.has(p_name):
				var arr: Array[Transform3D] = ci_data[p_name] as Array[Transform3D]
				for xf: Transform3D in arr:
					merged.append(xf)
		var mmi: MultiMeshInstance3D = _batch_mm_nodes.get(p_name, null) as MultiMeshInstance3D
		if merged.is_empty():
			if mmi != null and is_instance_valid(mmi):
				mmi.visible = false
			continue
		if mmi == null or not is_instance_valid(mmi):
			mmi = MultiMeshInstance3D.new()
			mmi.name = p_name
			mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = 0.0 # Cross-chunk world pool spans ~1.8km
			mmi.extra_cull_margin = 200.0
			_batch_root.add_child(mmi)
			_batch_mm_nodes[p_name] = mmi
		# Allocate a fresh MultiMesh populated before assignment (avoids D3D12 buffer_update errors on resize)
		var mm_fresh: MultiMesh = MultiMesh.new()
		mm_fresh.transform_format = MultiMesh.TRANSFORM_3D
		mm_fresh.mesh = mesh
		mm_fresh.instance_count = merged.size()
		for i: int in range(merged.size()):
			mm_fresh.set_instance_transform(i, merged[i])
		mmi.multimesh = mm_fresh
		mmi.visible = true


func _add_mm_tf(pool_name: String, xf: Transform3D) -> void:
	if not _cur_buckets.has(pool_name):
		_cur_buckets[pool_name] = [] as Array[Transform3D]
	(_cur_buckets[pool_name] as Array[Transform3D]).append(xf)


func _flush_mm_buckets(parent: Node3D) -> void:
	var pool_specs: Array[Array] = [
		["MM_LampA", _glb_lamp_a, 420.0],
		["MM_LampB", _glb_lamp_b, 420.0],
		["MM_LampC", _glb_lamp_c, 420.0],
		["MM_ConeA", _cone_mesh_a, 420.0],
		["MM_ConeB", _cone_mesh_b, 420.0],
		["MM_ConeC", _cone_mesh_c, 420.0],
		["MM_BollardC", _glb_bollard_c, 185.0],
		["MM_Delineator", _glb_delineator, 185.0],
		["MM_SignChevron", _glb_sign_chevron, 260.0],
		["MM_SignDiamond", _glb_sign_diamond, 260.0],
		["MM_SignSpeed", _glb_sign_speed, 260.0],
		["MM_SignHighway", _glb_sign_highway, 260.0]
	]
	for spec: Array in pool_specs:
		var p_name: String = str(spec[0])
		if not _cur_buckets.has(p_name):
			continue
		var tfs: Array[Transform3D] = _cur_buckets[p_name] as Array[Transform3D]
		var mesh: Mesh = spec[1] as Mesh
		if tfs.is_empty() or mesh == null:
			continue
		var base_vis: float = float(spec[2])
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = tfs.size()
		for i: int in range(tfs.size()):
			mm.set_instance_transform(i, tfs[i])
		var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.name = p_name
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.set_meta("base_vis_range", base_vis)
		mmi.visibility_range_end = base_vis * _vis_scale
		mmi.visibility_range_end_margin = minf(24.0, base_vis * 0.14)
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mmi.add_to_group("gt_decor_lod")
		parent.add_child(mmi)
	_cur_buckets.clear()


func _spawn_lamp_type_a(parent: Node3D, ground_pos: Vector3, fwd: Vector3, right: Vector3, side: float, flicker_seed: float) -> void:
	if _glb_lamp_a != null:
		# Blender lamps project along Godot +X; rotate by PI on right side (side > 0) so arm reaches inward
		var yaw: float = atan2(-fwd.x, -fwd.z) + (PI if side > 0.0 else 0.0)
		var xf: Transform3D = Transform3D(Basis(Vector3.UP, yaw), ground_pos)
		_add_mm_tf("MM_LampA", xf)
		_add_mm_tf("MM_ConeA", xf * Transform3D(Basis.IDENTITY, Vector3(2.42, 8.14, 0.0)))
		_add_road_spot(parent, xf * Vector3(2.42, 7.95, 0.0), Color(1.0, 0.64, 0.24), 28.0, 58.0, 12.5, flicker_seed)
	else:
		var lamp: Node3D = Node3D.new()
		lamp.position = ground_pos
		lamp.rotation.y = atan2(-fwd.x, -fwd.z)
		parent.add_child(lamp)
		var in_x: float = -side
		lamp.add_child(_make_mi(_mast_a_mesh, _mat_steel, Vector3(0.0, 4.0, 0.0)))
		lamp.add_child(_make_mi(_arm_a_mesh, _mat_steel, Vector3(in_x * 0.42, 7.82, 0.0), Vector3(0.0, 0.0, -in_x * 0.55)))
		lamp.add_child(_make_mi(_arm_a_mesh, _mat_steel, Vector3(in_x * 1.18, 8.20, 0.0), Vector3(0.0, 0.0, -in_x * 0.22)))
		lamp.add_child(_make_mi(_arm_a_mesh, _mat_steel, Vector3(in_x * 1.98, 8.32, 0.0)))
		var hx: float = in_x * 2.42
		lamp.add_child(_make_mi(_head_a_mesh, _mat_housing, Vector3(hx, 8.26, 0.0)))
		lamp.add_child(_make_mi(_lens_a_mesh, _mat_bulb_a, Vector3(hx, 8.16, 0.0)))
		lamp.add_child(_make_mi(_cone_mesh_a, _mat_cone_a, Vector3(hx, 8.14, 0.0)))
		_add_road_spot(lamp, Vector3(hx, 7.95, 0.0), Color(1.0, 0.64, 0.24), 28.0, 58.0, 12.5, flicker_seed)
	var _unused_r: Vector3 = right


func _spawn_lamp_type_b(parent: Node3D, ground_pos: Vector3, fwd: Vector3, side: float, flicker_seed: float) -> void:
	if _glb_lamp_b != null:
		var yaw: float = atan2(-fwd.x, -fwd.z) + (PI if side > 0.0 else 0.0)
		var xf: Transform3D = Transform3D(Basis(Vector3.UP, yaw), ground_pos)
		_add_mm_tf("MM_LampB", xf)
		_add_mm_tf("MM_ConeB", xf * Transform3D(Basis.IDENTITY, Vector3(1.82, 6.58, 0.0)))
		_add_road_spot(parent, xf * Vector3(1.82, 6.40, 0.0), Color(1.0, 0.80, 0.56), 24.0, 60.0, 10.0, flicker_seed)
	else:
		var lamp: Node3D = Node3D.new()
		lamp.position = ground_pos
		lamp.rotation.y = atan2(-fwd.x, -fwd.z)
		parent.add_child(lamp)
		var in_x: float = -side
		lamp.add_child(_make_mi(_pole_b_mesh, _mat_concrete, Vector3(0.0, 3.7, 0.0)))
		lamp.add_child(_make_mi(_cross_b_mesh, _mat_timber, Vector3(0.0, 7.05, 0.0)))
		lamp.add_child(_make_mi(_arm_b_mesh, _mat_steel, Vector3(in_x * 0.92, 6.45, 0.0), Vector3(0.0, 0.0, -in_x * 0.24)))
		var hx: float = in_x * 1.82
		lamp.add_child(_make_mi(_head_b_mesh, _mat_housing, Vector3(hx, 6.72, 0.0)))
		lamp.add_child(_make_mi(_lens_b_mesh, _mat_bulb_b, Vector3(hx, 6.60, 0.0)))
		lamp.add_child(_make_mi(_cone_mesh_b, _mat_cone_b, Vector3(hx, 6.58, 0.0)))
		_add_road_spot(lamp, Vector3(hx, 6.40, 0.0), Color(1.0, 0.80, 0.56), 24.0, 60.0, 10.0, flicker_seed)


func _spawn_lamp_type_c(parent: Node3D, ground_pos: Vector3, fwd: Vector3, side: float, flicker_seed: float, energy_override: float = 8.5, range_override: float = 20.0, angle_override: float = 58.0) -> void:
	if _glb_lamp_c != null:
		var yaw: float = atan2(-fwd.x, -fwd.z) + (PI if side > 0.0 else 0.0)
		var xf: Transform3D = Transform3D(Basis(Vector3.UP, yaw), ground_pos)
		_add_mm_tf("MM_LampC", xf)
		_add_mm_tf("MM_ConeC", xf * Transform3D(Basis.IDENTITY, Vector3(1.28, 4.60, 0.0)))
		_add_road_spot(parent, xf * Vector3(1.28, 4.46, 0.0), Color(1.0, 0.72, 0.34), range_override, angle_override, energy_override, flicker_seed)
	else:
		var lamp: Node3D = Node3D.new()
		lamp.position = ground_pos
		lamp.rotation.y = atan2(-fwd.x, -fwd.z)
		parent.add_child(lamp)
		var in_x: float = -side
		lamp.add_child(_make_mi(_post_c_mesh, _mat_timber, Vector3(0.0, 2.7, 0.0)))
		lamp.add_child(_make_mi(_beam_c_mesh, _mat_timber, Vector3(in_x * 0.68, 4.98, 0.0)))
		lamp.add_child(_make_mi(_brace_c_mesh, _mat_timber, Vector3(in_x * 0.42, 4.62, 0.0), Vector3(0.0, 0.0, -in_x * 0.78)))
		var hx: float = in_x * 1.28
		lamp.add_child(_make_mi(_shade_c_mesh, _mat_enamel_green, Vector3(hx, 4.74, 0.0)))
		lamp.add_child(_make_mi(_bulb_c_mesh, _mat_bulb_c, Vector3(hx, 4.62, 0.0)))
		lamp.add_child(_make_mi(_cone_mesh_c, _mat_cone_c, Vector3(hx, 4.60, 0.0)))
		_add_road_spot(lamp, Vector3(hx, 4.46, 0.0), Color(1.0, 0.72, 0.34), range_override, angle_override, energy_override, flicker_seed)


func _spawn_wood_bollard(parent: Node3D, ground_pos: Vector3, fwd: Vector3) -> void:
	if _glb_bollard_c != null:
		var yaw: float = atan2(-fwd.x, -fwd.z)
		_add_mm_tf("MM_BollardC", Transform3D(Basis(Vector3.UP, yaw), ground_pos))
	else:
		var b: Node3D = Node3D.new()
		b.position = ground_pos
		b.rotation.y = atan2(-fwd.x, -fwd.z)
		parent.add_child(b)
		b.add_child(_make_mi(_bollard_post_mesh, _mat_timber, Vector3(0.0, 0.50, 0.0)))
		b.add_child(_make_mi(_bollard_slit_mesh, _mat_bollard_slit, Vector3(0.0, 0.76, 0.0)))


func populate_road_furniture(parent: Node3D, chunk: Dictionary, pen: Variant) -> void:
	var is_bridge: bool = bool(chunk.get("is_bridge", false))
	var is_tunnel: bool = bool(chunk.get("is_tunnel", false))
	if is_tunnel:
		return
	var fur_root: Node3D = Node3D.new()
	fur_root.name = "RoadFurniture"
	parent.add_child(fur_root)

	_cur_buckets.clear()
	_populate_lamps_and_bollards(fur_root, chunk, pen, is_bridge)
	_populate_road_signs(fur_root, chunk, pen, is_bridge)
	if _batch_root != null and is_instance_valid(_batch_root):
		var ci: int = int(chunk.get("idx", -1))
		if ci >= 0:
			if _chunk_mm_data.has(ci):
				var prev_d: Dictionary = _chunk_mm_data[ci] as Dictionary
				for prev_k: Variant in prev_d.keys():
					_dirty_pools[str(prev_k)] = true
			_chunk_mm_data[ci] = _cur_buckets.duplicate(true)
			for cur_k: Variant in _cur_buckets.keys():
				_dirty_pools[str(cur_k)] = true
		_cur_buckets.clear()
	else:
		_flush_mm_buckets(fur_root)


func _populate_lamps_and_bollards(parent: Node3D, chunk: Dictionary, pen: Variant, is_bridge: bool) -> void:
	var idx: int = int(chunk["idx"])
	var biome: String = str(chunk["biome"])
	var sz_id: String = str(chunk.get("sub_zone_id", ""))
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var half_w: float = float(chunk["width"]) * 0.5
	var water_side: float = float(chunk.get("water_side", -1.0))
	var stop_info: Dictionary = chunk.get("stop", {}) as Dictionary
	var has_stop: bool = not stop_info.is_empty()
	var stop_dist: float = float(stop_info.get("dist_m", -999.0))
	var has_town: bool = not str(chunk.get("town_kind", "")).is_empty()
	var town_dist: float = float(chunk.get("town_dist_m", -999.0))
	var is_finish: bool = bool(chunk.get("is_finish", false))
	var max_d: float = (c_len - 46.0) if is_finish else (c_len - 20.0)
	var ford_dists: Array[float] = []
	for hz_v: Variant in (chunk.get("hazards", []) as Array):
		var hz: Dictionary = hz_v as Dictionary
		if str(hz.get("kind", "")) == "water_ford":
			ford_dists.append(float(hz.get("dist_m", -999.0)))

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int((pen.world_seed * 61351) ^ (idx * 91939) ^ 1777)

	# Keep utility lamps on opposite side of coastal water when possible
	var base_side: float = -water_side if (biome == "aegean_coast") else 1.0
	var is_tree_tunnel: bool = (sz_id == "green_tree_tunnel")
	var is_woods: bool = (biome == "twin_peaks_woods" or sz_id == "cedar_valley")
	var is_pass: bool = (biome == "alpine_pass" or sz_id.begins_with("mistwood_"))

	if is_bridge:
		# Sparse Type A Cobra-Head lamps along viaduct deck
		var bd: float = 42.0
		while bd < c_len - 36.0:
			var bp: Vector3 = curve.sample_baked(bd)
			var bp1: Vector3 = curve.sample_baked(minf(c_len, bd + 2.0))
			var bfwd: Vector3 = Vector3(bp1.x - bp.x, 0.0, bp1.z - bp.z).normalized()
			var bright: Vector3 = bfwd.cross(Vector3.UP).normalized()
			var lpos: Vector3 = bp + bright * (base_side * (half_w + 0.55))
			lpos.y = bp.y - 0.12
			_spawn_lamp_type_a(parent, lpos, bfwd, bright, base_side, -1.0)
			bd += 88.0
		return

	# Select biome/context lamp type & open-road spacing
	var lamp_type: String = "B"
	var open_spacing: float = 148.0
	if has_stop or has_town or is_finish:
		lamp_type = "B" if (biome == "aegean_coast" and has_town) else "A"
		open_spacing = 42.0
	elif is_tree_tunnel or is_woods:
		lamp_type = "C"
		open_spacing = 96.0 if is_tree_tunnel else 112.0
	elif is_pass:
		lamp_type = "A"
		open_spacing = 120.0
	elif biome == "autumn_orchard":
		lamp_type = "C"
		open_spacing = 145.0
	else:
		lamp_type = "B"
		open_spacing = 152.0

	var last_lamp_d: float = -999.0
	if is_pass and not has_stop and not has_town and not is_finish:
		# Mountain pass: single Type A lamps at sharp curve apexes only!
		var pd: float = 34.0
		while pd < max_d:
			var dyaw: float = _measure_dyaw(curve, c_len, pd, 16.0)
			if absf(dyaw) >= 0.16 and (pd - last_lamp_d) >= 78.0 and not _skip_near(pd, has_stop, stop_dist, has_town, town_dist, ford_dists):
				var pp: Vector3 = curve.sample_baked(pd)
				var pp1: Vector3 = curve.sample_baked(minf(c_len, pd + 2.0))
				var pfwd: Vector3 = Vector3(pp1.x - pp.x, 0.0, pp1.z - pp.z).normalized()
				var pright: Vector3 = pfwd.cross(Vector3.UP).normalized()
				var out_s: float = 1.0 if dyaw < 0.0 else -1.0
				var lat_p: float = half_w + 2.35
				var lpos_p: Vector3 = pp + pright * (out_s * lat_p)
				lpos_p.y = float(pen.sample_terrain_y(lpos_p.x, lpos_p.z)) - 0.12
				var fseed: float = rng.randf() * 100.0 if rng.randf() < 0.06 else -1.0
				_spawn_lamp_type_a(parent, lpos_p, pfwd, pright, out_s, fseed)
				last_lamp_d = pd
			pd += 22.0
	else:
		var d: float = 36.0 if (has_stop or has_town or is_finish) else rng.randf_range(28.0, 58.0)
		while d < max_d:
			var in_approach: bool = (has_stop and absf(d - stop_dist) <= 120.0) or (has_town and absf(d - town_dist) <= 115.0) or (is_finish and d >= c_len - 135.0)
			var step_now: float = 42.0 if in_approach else open_spacing
			if not _skip_near(d, has_stop, stop_dist, has_town, town_dist, ford_dists):
				var p: Vector3 = curve.sample_baked(d)
				var p1: Vector3 = curve.sample_baked(minf(c_len, d + 2.0))
				var fwd: Vector3 = Vector3(p1.x - p.x, 0.0, p1.z - p.z).normalized()
				var right: Vector3 = fwd.cross(Vector3.UP).normalized()
				var side: float = base_side
				if not (has_stop or has_town):
					side = base_side if ((idx + int(d / 60.0)) % 2 == 0 or biome == "aegean_coast") else -base_side
				var lat: float = half_w + 2.25
				var gpos: Vector3 = p + right * (side * lat)
				gpos.y = float(pen.sample_terrain_y(gpos.x, gpos.z)) - 0.12
				var fseed2: float = rng.randf() * 100.0 if (not in_approach and rng.randf() < 0.05) else -1.0
				match lamp_type:
					"A":
						_spawn_lamp_type_a(parent, gpos, fwd, right, side, fseed2)
					"C":
						if is_tree_tunnel:
							_spawn_lamp_type_c(parent, gpos, fwd, side, fseed2, 12.5, 24.0, 62.0)
						else:
							_spawn_lamp_type_c(parent, gpos, fwd, side, fseed2)
					_:
						_spawn_lamp_type_b(parent, gpos, fwd, side, fseed2)
				last_lamp_d = d
			d += step_now

	# Type C glowing wooden bollards in The Green Tunnel & Twin Peaks Woods (zero Light3D cost!)
	if is_tree_tunnel or is_woods:
		var bol_step: float = 28.0 if is_tree_tunnel else 38.0
		var bd2: float = 22.0
		while bd2 < max_d:
			if not _skip_near(bd2, has_stop, stop_dist, has_town, town_dist, ford_dists):
				var bp2: Vector3 = curve.sample_baked(bd2)
				var bp2_1: Vector3 = curve.sample_baked(minf(c_len, bd2 + 2.0))
				var bfwd2: Vector3 = Vector3(bp2_1.x - bp2.x, 0.0, bp2_1.z - bp2.z).normalized()
				var bright2: Vector3 = bfwd2.cross(Vector3.UP).normalized()
				var b_side: float = 1.0 if (int(bd2 / bol_step) % 2 == 0) else -1.0
				var bpos: Vector3 = bp2 + bright2 * (b_side * (half_w + 1.45))
				bpos.y = float(pen.sample_terrain_y(bpos.x, bpos.z)) - 0.10
				_spawn_wood_bollard(parent, bpos, bfwd2)
				if is_tree_tunnel:
					var bpos_o: Vector3 = bp2 - bright2 * (b_side * (half_w + 1.45))
					bpos_o.y = float(pen.sample_terrain_y(bpos_o.x, bpos_o.z)) - 0.10
					_spawn_wood_bollard(parent, bpos_o, bfwd2)
			bd2 += bol_step


func _populate_road_signs(parent: Node3D, chunk: Dictionary, pen: Variant, is_bridge: bool) -> void:
	if is_bridge:
		return
	var idx: int = int(chunk["idx"])
	var biome: String = str(chunk["biome"])
	var sz_id: String = str(chunk.get("sub_zone_id", ""))
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var half_w: float = float(chunk["width"]) * 0.5
	var stop_info: Dictionary = chunk.get("stop", {}) as Dictionary
	var has_stop: bool = not stop_info.is_empty()
	var stop_dist: float = float(stop_info.get("dist_m", -999.0))
	var has_town: bool = not str(chunk.get("town_kind", "")).is_empty()
	var town_dist: float = float(chunk.get("town_dist_m", -999.0))
	var is_finish: bool = bool(chunk.get("is_finish", false))
	var max_d: float = (c_len - 46.0) if is_finish else (c_len - 18.0)
	var ford_dists: Array[float] = []
	for hz_v: Variant in (chunk.get("hazards", []) as Array):
		var hz: Dictionary = hz_v as Dictionary
		if str(hz.get("kind", "")) == "water_ford":
			ford_dists.append(float(hz.get("dist_m", -999.0)))

	# 1. Auto-curvature yellow-black chevron signs (>>>) & reflective red-white delineator posts
	var sharpest_d: float = -1.0
	var sharpest_dyaw: float = 0.0
	var sd: float = 20.0
	while sd < max_d:
		var dyaw: float = _measure_dyaw(curve, c_len, sd, 16.0)
		var abs_dy: float = absf(dyaw)
		if abs_dy > absf(sharpest_dyaw):
			sharpest_dyaw = dyaw
			sharpest_d = sd
		if not _skip_near(sd, has_stop, stop_dist, has_town, town_dist, ford_dists):
			var sp: Vector3 = curve.sample_baked(sd)
			var sp1: Vector3 = curve.sample_baked(minf(c_len, sd + 2.0))
			var sfwd: Vector3 = Vector3(sp1.x - sp.x, 0.0, sp1.z - sp.z).normalized()
			var sright: Vector3 = sfwd.cross(Vector3.UP).normalized()
			if abs_dy >= 0.14:
				# Outer curve chevron facing oncoming driver (-sfwd)
				var out_s: float = 1.0 if dyaw < 0.0 else -1.0
				var cpos: Vector3 = sp + sright * (out_s * (half_w + 1.65))
				cpos.y = float(pen.sample_terrain_y(cpos.x, cpos.z)) - 0.10
				_spawn_chevron_sign(parent, cpos, sfwd, dyaw < 0.0)
			elif abs_dy >= 0.07:
				var out_s2: float = 1.0 if dyaw < 0.0 else -1.0
				var dpos: Vector3 = sp + sright * (out_s2 * (half_w + 1.40))
				dpos.y = float(pen.sample_terrain_y(dpos.x, dpos.z)) - 0.08
				_spawn_delineator(parent, dpos, sfwd)
		sd += 22.0

	# 2. Sharp curve OR steep grade yellow diamond warning sign
	var warn_text: String = ""
	var warn_d: float = 38.0
	if absf(sharpest_dyaw) >= 0.20 and sharpest_d > 52.0:
		warn_text = "SHARP\nLEFT" if sharpest_dyaw > 0.0 else "SHARP\nRIGHT"
		warn_d = maxf(26.0, sharpest_d - 34.0)
	else:
		var mid_y0: float = curve.sample_baked(c_len * 0.25).y
		var mid_y1: float = curve.sample_baked(c_len * 0.75).y
		var grade_deg: float = rad_to_deg(atan2(absf(mid_y1 - mid_y0), maxf(1.0, c_len * 0.5)))
		if grade_deg >= 3.8:
			warn_text = "STEEP\nGRADE %d%%" % int(round(tan(deg_to_rad(grade_deg)) * 100.0))
			warn_d = 46.0
	if not warn_text.is_empty() and not _skip_near(warn_d, has_stop, stop_dist, has_town, town_dist, ford_dists):
		var wp: Vector3 = curve.sample_baked(warn_d)
		var wp1: Vector3 = curve.sample_baked(minf(c_len, warn_d + 2.0))
		var wfwd: Vector3 = Vector3(wp1.x - wp.x, 0.0, wp1.z - wp.z).normalized()
		var wright: Vector3 = wfwd.cross(Vector3.UP).normalized()
		var wpos: Vector3 = wp + wright * (half_w + 2.05)
		wpos.y = float(pen.sample_terrain_y(wpos.x, wpos.z)) - 0.10
		_spawn_diamond_warning(parent, wpos, wfwd, warn_text)

	# 3. Retro Speed Limit Sign (50 town/stop/tunnel, 70 pass/climb, 90 open highway)
	var is_slow_zone: bool = has_town or has_stop or sz_id == "green_tree_tunnel"
	var is_climb_zone: bool = biome == "alpine_pass" or sz_id.begins_with("mistwood_") or sz_id == "timber_pine_climb"
	if idx > 0 and (idx % 2 == 1 or is_slow_zone):
		var spd_val: int = 50 if is_slow_zone else (70 if is_climb_zone else 90)
		var spd_d: float = 26.0
		if not _skip_near(spd_d, has_stop, stop_dist, has_town, town_dist, ford_dists):
			var sp_p: Vector3 = curve.sample_baked(spd_d)
			var sp_p1: Vector3 = curve.sample_baked(minf(c_len, spd_d + 2.0))
			var sp_fwd: Vector3 = Vector3(sp_p1.x - sp_p.x, 0.0, sp_p1.z - sp_p.z).normalized()
			var sp_right: Vector3 = sp_fwd.cross(Vector3.UP).normalized()
			var sl_pos: Vector3 = sp_p + sp_right * (half_w + 2.05)
			sl_pos.y = float(pen.sample_terrain_y(sl_pos.x, sl_pos.z)) - 0.10
			_spawn_speed_limit_sign(parent, sl_pos, sp_fwd, spd_val)

	# 4. Dynamic Green Highway Distance Sign (every 3 chunks)
	if idx >= 1 and idx % 3 == 1 and not has_stop and not has_town and not is_finish:
		var leg_info: Dictionary = pen.call("get_leg_info_at_chunk", idx) as Dictionary
		var dest_name: String = "COAST HWY"
		if pen.call("is_expedition_mode"):
			var exp_def: Dictionary = pen.call("get_expedition_def") as Dictionary
			var fin_raw: String = str(exp_def.get("finish_name", "NORTH CAPE")).to_upper()
			dest_name = fin_raw.replace(" VALLEY BRIDGE", "").replace(" LIGHTHOUSE", "")
		var dist_km: int = maxi(1, int(round(float(leg_info.get("display_km_to_finish", 15.0)))))
		var line1: String = dest_name + "  " + str(dist_km) + " km" if pen.call("is_expedition_mode") else "ENDLESS HWY"
		var line2: String = str(chunk.get("sub_zone_name", "")).to_upper()
		if line2.is_empty():
			line2 = biome.replace("_", " ").to_upper()
		line2 = _format_highway_sub_line(line2, 20)
		# Place midway between 45m utility poles (d = 20 + 45*k) to guarantee zero pole overlap
		var gd: float = 87.0
		if not _skip_near(gd, has_stop, stop_dist, has_town, town_dist, ford_dists):
			var gp: Vector3 = curve.sample_baked(gd)
			var gp1: Vector3 = curve.sample_baked(minf(c_len, gd + 2.0))
			var gfwd: Vector3 = Vector3(gp1.x - gp.x, 0.0, gp1.z - gp.z).normalized()
			var gright: Vector3 = gfwd.cross(Vector3.UP).normalized()
			var gpos: Vector3 = gp + gright * (half_w + 2.65)
			gpos.y = float(pen.sample_terrain_y(gpos.x, gpos.z)) - 0.10
			_spawn_green_highway_sign(parent, gpos, gfwd, line1 + "\n" + line2)


func _format_highway_sub_line(raw: String, max_len: int = 20) -> String:
	var txt: String = raw.strip_edges()
	if txt.length() <= max_len:
		return txt
	var amp_idx: int = txt.find(" & ")
	if amp_idx > 0 and amp_idx <= max_len:
		return txt.substr(0, amp_idx).strip_edges()
	var cut: int = txt.rfind(" ", max_len)
	if cut > 0:
		return txt.substr(0, cut).strip_edges()
	return txt.substr(0, max_len).strip_edges()


func _spawn_chevron_sign(parent: Node3D, gpos: Vector3, fwd: Vector3, point_left: bool) -> void:
	var yaw: float = atan2(-fwd.x, -fwd.z)
	var xf: Transform3D = Transform3D(Basis(Vector3.UP, yaw), gpos)
	if _glb_sign_chevron != null:
		_add_mm_tf("MM_SignChevron", xf)
	else:
		var n: Node3D = Node3D.new()
		n.position = gpos
		n.rotation.y = yaw
		parent.add_child(n)
		n.add_child(_make_mi(_sign_post_mesh, _mat_steel, Vector3(0.0, 1.0, 0.0)))
		var board_m: BoxMesh = BoxMesh.new()
		board_m.size = Vector3(0.86, 0.62, 0.06)
		n.add_child(_make_mi(board_m, _mat_sign_yellow, Vector3(0.0, 1.72, 0.0)))
	var lbl: Label3D = Label3D.new()
	lbl.text = "<<<" if point_left else ">>>"
	lbl.position = xf * Vector3(0.0, 1.72, 0.045)
	lbl.rotation.y = yaw
	lbl.pixel_size = 0.011
	lbl.font_size = 42
	lbl.shaded = true
	lbl.modulate = Color(0.08, 0.08, 0.09)
	lbl.outline_size = 0
	lbl.no_depth_test = false
	parent.add_child(lbl)


func _spawn_delineator(parent: Node3D, gpos: Vector3, fwd: Vector3) -> void:
	var yaw: float = atan2(-fwd.x, -fwd.z)
	if _glb_delineator != null:
		_add_mm_tf("MM_Delineator", Transform3D(Basis(Vector3.UP, yaw), gpos))
	else:
		var n: Node3D = Node3D.new()
		n.position = gpos
		n.rotation.y = yaw
		parent.add_child(n)
		n.add_child(_make_mi(_delin_post_mesh, _mat_delin_white, Vector3(0.0, 0.50, 0.0)))
		n.add_child(_make_mi(_delin_band_mesh, _mat_delin_red, Vector3(0.0, 0.84, 0.0)))


func _spawn_diamond_warning(parent: Node3D, gpos: Vector3, fwd: Vector3, text_val: String) -> void:
	var yaw: float = atan2(-fwd.x, -fwd.z)
	var xf: Transform3D = Transform3D(Basis(Vector3.UP, yaw), gpos)
	if _glb_sign_diamond != null:
		_add_mm_tf("MM_SignDiamond", xf)
	else:
		var n: Node3D = Node3D.new()
		n.position = gpos
		n.rotation.y = yaw
		parent.add_child(n)
		n.add_child(_make_mi(_sign_post_mesh, _mat_steel, Vector3(0.0, 1.25, 0.0)))
		var dm: BoxMesh = BoxMesh.new()
		dm.size = Vector3(0.92, 0.92, 0.06)
		n.add_child(_make_mi(dm, _mat_sign_yellow, Vector3(0.0, 2.35, 0.0), Vector3(0.0, 0.0, PI * 0.25)))
	var lbl: Label3D = Label3D.new()
	lbl.text = text_val
	lbl.position = xf * Vector3(0.0, 2.35, 0.045)
	lbl.rotation.y = yaw
	lbl.pixel_size = 0.0055
	lbl.font_size = 34
	lbl.shaded = true
	lbl.modulate = Color(0.08, 0.08, 0.09)
	lbl.outline_size = 0
	parent.add_child(lbl)


func _spawn_speed_limit_sign(parent: Node3D, gpos: Vector3, fwd: Vector3, speed_kmh: int) -> void:
	var yaw: float = atan2(-fwd.x, -fwd.z)
	var xf: Transform3D = Transform3D(Basis(Vector3.UP, yaw), gpos)
	if _glb_sign_speed != null:
		_add_mm_tf("MM_SignSpeed", xf)
	else:
		var n: Node3D = Node3D.new()
		n.position = gpos
		n.rotation.y = yaw
		parent.add_child(n)
		n.add_child(_make_mi(_sign_post_mesh, _mat_steel, Vector3(0.0, 1.25, 0.0)))
		var rim_m: CylinderMesh = CylinderMesh.new()
		rim_m.top_radius = 0.48
		rim_m.bottom_radius = 0.48
		rim_m.height = 0.05
		rim_m.radial_segments = 16
		n.add_child(_make_mi(rim_m, _mat_sign_red, Vector3(0.0, 2.35, 0.0), Vector3(PI * 0.5, 0.0, 0.0)))
		var face_m: CylinderMesh = CylinderMesh.new()
		face_m.top_radius = 0.38
		face_m.bottom_radius = 0.38
		face_m.height = 0.06
		face_m.radial_segments = 16
		n.add_child(_make_mi(face_m, _mat_sign_white, Vector3(0.0, 2.35, 0.005), Vector3(PI * 0.5, 0.0, 0.0)))
	var lbl: Label3D = Label3D.new()
	lbl.text = str(speed_kmh)
	lbl.position = xf * Vector3(0.0, 2.35, 0.045)
	lbl.rotation.y = yaw
	lbl.pixel_size = 0.009
	lbl.font_size = 44
	lbl.shaded = true
	lbl.modulate = Color(0.08, 0.08, 0.09)
	lbl.outline_size = 0
	parent.add_child(lbl)


func _spawn_green_highway_sign(parent: Node3D, gpos: Vector3, fwd: Vector3, text_val: String) -> void:
	var yaw: float = atan2(-fwd.x, -fwd.z)
	var xf: Transform3D = Transform3D(Basis(Vector3.UP, yaw), gpos)
	if _glb_sign_highway != null:
		_add_mm_tf("MM_SignHighway", xf)
	else:
		var n: Node3D = Node3D.new()
		n.position = gpos
		n.rotation.y = yaw
		parent.add_child(n)
		n.add_child(_make_mi(_sign_post_mesh, _mat_steel, Vector3(-0.92, 1.35, 0.0)))
		n.add_child(_make_mi(_sign_post_mesh, _mat_steel, Vector3(0.92, 1.35, 0.0)))
		var border_m: BoxMesh = BoxMesh.new()
		border_m.size = Vector3(2.86, 1.24, 0.06)
		n.add_child(_make_mi(border_m, _mat_sign_white, Vector3(0.0, 2.68, 0.0)))
		var panel_m: BoxMesh = BoxMesh.new()
		panel_m.size = Vector3(2.70, 1.08, 0.08)
		n.add_child(_make_mi(panel_m, _mat_sign_green, Vector3(0.0, 2.68, 0.005)))
	var lbl: Label3D = Label3D.new()
	lbl.text = text_val
	lbl.position = xf * Vector3(0.0, 2.68, 0.060)
	lbl.rotation.y = yaw
	lbl.pixel_size = 0.0052
	lbl.font_size = 30
	lbl.shaded = true
	lbl.modulate = Color(0.96, 0.96, 0.92)
	lbl.outline_size = 0
	parent.add_child(lbl)


func _measure_dyaw(curve: Curve3D, c_len: float, d: float, span: float) -> float:
	var p0: Vector3 = curve.sample_baked(maxf(0.0, d - span))
	var pm: Vector3 = curve.sample_baked(d)
	var p1: Vector3 = curve.sample_baked(minf(c_len, d + span))
	var v0: Vector2 = Vector2(pm.x - p0.x, pm.z - p0.z)
	var v1: Vector2 = Vector2(p1.x - pm.x, p1.z - pm.z)
	if v0.length_squared() < 0.01 or v1.length_squared() < 0.01:
		return 0.0
	return wrapf(atan2(-v1.x, -v1.y) - atan2(-v0.x, -v0.y), -PI, PI)


func _skip_near(d: float, has_stop: bool, stop_dist: float, has_town: bool, town_dist: float, ford_dists: Array[float]) -> bool:
	if has_stop and absf(d - stop_dist) < 28.0:
		return true
	if has_town and absf(d - town_dist) < 20.0:
		return true
	for fd: float in ford_dists:
		if absf(d - fd) < 14.0:
			return true
	return false
