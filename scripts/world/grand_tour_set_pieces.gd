class_name GrandTourSetPieces
extends RefCounted

# Pack 14C: 5 Iconic One-Time Expedition Set-Pieces (Finish Cape Lighthouse lives in GrandTourWorld).
# All decorative meshes use SHADOW_CASTING_SETTING_OFF for Forward+ 120-250+ FPS performance.

const ARCH_SHADER: Shader = preload("res://resources/shaders/coastline_arch.gdshader")
const OCEAN_SHADER: Shader = preload("res://resources/shaders/aegean_ocean.gdshader")
const ROADSIDE_SALVAGE_SCRIPT: Script = preload("res://scripts/world/roadside_salvage.gd")

var _mat_limestone: ShaderMaterial
var _mat_limestone_dark: ShaderMaterial
var _mat_terracotta_cut: ShaderMaterial
var _mat_terracotta_lo: ShaderMaterial
var _mat_concrete: ShaderMaterial
var _mat_concrete_dark: ShaderMaterial
var _mat_steel: StandardMaterial3D
var _mat_amber_glow: StandardMaterial3D
var _mat_barrel_red: StandardMaterial3D
var _mat_bar_white: StandardMaterial3D
var _mat_reservoir: ShaderMaterial
var _initialized: bool = false


func init_materials() -> void:
	if _initialized:
		return
	_initialized = true

	_mat_limestone = ShaderMaterial.new()
	_mat_limestone.shader = ARCH_SHADER
	_mat_limestone.set_shader_parameter("mat_style", 2)
	_mat_limestone.set_shader_parameter("base_color", Color(0.82, 0.77, 0.65))
	_mat_limestone.set_shader_parameter("alt_color", Color(0.62, 0.56, 0.45))
	_mat_limestone.set_shader_parameter("ao_strength", 0.30)
	_mat_limestone.set_shader_parameter("rough_base", 0.92)

	_mat_limestone_dark = ShaderMaterial.new()
	_mat_limestone_dark.shader = ARCH_SHADER
	_mat_limestone_dark.set_shader_parameter("mat_style", 2)
	_mat_limestone_dark.set_shader_parameter("base_color", Color(0.64, 0.59, 0.49))
	_mat_limestone_dark.set_shader_parameter("alt_color", Color(0.44, 0.39, 0.32))
	_mat_limestone_dark.set_shader_parameter("ao_strength", 0.35)
	_mat_limestone_dark.set_shader_parameter("rough_base", 0.95)

	_mat_terracotta_cut = ShaderMaterial.new()
	_mat_terracotta_cut.shader = ARCH_SHADER
	_mat_terracotta_cut.set_shader_parameter("mat_style", 5)
	_mat_terracotta_cut.set_shader_parameter("base_color", Color(0.70, 0.38, 0.22))
	_mat_terracotta_cut.set_shader_parameter("alt_color", Color(0.48, 0.24, 0.14))
	_mat_terracotta_cut.set_shader_parameter("ao_strength", 0.26)
	_mat_terracotta_cut.set_shader_parameter("rough_base", 0.94)

	_mat_terracotta_lo = ShaderMaterial.new()
	_mat_terracotta_lo.shader = ARCH_SHADER
	_mat_terracotta_lo.set_shader_parameter("mat_style", 5)
	_mat_terracotta_lo.set_shader_parameter("base_color", Color(0.56, 0.29, 0.17))
	_mat_terracotta_lo.set_shader_parameter("alt_color", Color(0.36, 0.18, 0.11))
	_mat_terracotta_lo.set_shader_parameter("ao_strength", 0.32)
	_mat_terracotta_lo.set_shader_parameter("rough_base", 0.96)

	_mat_concrete = ShaderMaterial.new()
	_mat_concrete.shader = ARCH_SHADER
	_mat_concrete.set_shader_parameter("mat_style", 3)
	_mat_concrete.set_shader_parameter("base_color", Color(0.62, 0.63, 0.64))
	_mat_concrete.set_shader_parameter("alt_color", Color(0.44, 0.45, 0.47))
	_mat_concrete.set_shader_parameter("ao_strength", 0.26)
	_mat_concrete.set_shader_parameter("rough_base", 0.90)

	_mat_concrete_dark = ShaderMaterial.new()
	_mat_concrete_dark.shader = ARCH_SHADER
	_mat_concrete_dark.set_shader_parameter("mat_style", 3)
	_mat_concrete_dark.set_shader_parameter("base_color", Color(0.38, 0.40, 0.42))
	_mat_concrete_dark.set_shader_parameter("alt_color", Color(0.24, 0.26, 0.28))
	_mat_concrete_dark.set_shader_parameter("ao_strength", 0.35)
	_mat_concrete_dark.set_shader_parameter("rough_base", 0.94)

	_mat_steel = StandardMaterial3D.new()
	_mat_steel.albedo_color = Color(0.30, 0.32, 0.35)
	_mat_steel.metallic = 0.65
	_mat_steel.roughness = 0.52

	_mat_amber_glow = StandardMaterial3D.new()
	_mat_amber_glow.albedo_color = Color(1.0, 0.62, 0.16)
	_mat_amber_glow.emission_enabled = true
	_mat_amber_glow.emission = Color(1.0, 0.54, 0.10)
	_mat_amber_glow.emission_energy_multiplier = 3.2

	_mat_barrel_red = StandardMaterial3D.new()
	_mat_barrel_red.albedo_color = Color(0.84, 0.22, 0.14)
	_mat_barrel_red.roughness = 0.55

	_mat_bar_white = StandardMaterial3D.new()
	_mat_bar_white.albedo_color = Color(0.94, 0.92, 0.88)
	_mat_bar_white.roughness = 0.65

	_mat_reservoir = ShaderMaterial.new()
	_mat_reservoir.shader = OCEAN_SHADER
	_mat_reservoir.render_priority = 1
	_mat_reservoir.set_shader_parameter("shallow_color", Color(0.10, 0.44, 0.48))
	_mat_reservoir.set_shader_parameter("deep_color", Color(0.05, 0.20, 0.30))
	_mat_reservoir.set_shader_parameter("wave_amp", 0.04)
	_mat_reservoir.set_shader_parameter("foam_depth", 0.65)


func _sample_frame(curve: Curve3D, d: float, c_len: float) -> Dictionary:
	var dc: float = clampf(d, 1.0, maxf(1.0, c_len - 1.0))
	var pos: Vector3 = curve.sample_baked(dc)
	var p0: Vector3 = curve.sample_baked(maxf(0.0, dc - 2.0))
	var p1: Vector3 = curve.sample_baked(minf(c_len, dc + 2.0))
	var fwd: Vector3 = Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
	if fwd.length_squared() < 0.0001:
		fwd = Vector3(0.0, 0.0, -1.0)
	fwd = fwd.normalized()
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	return {"pos": pos, "fwd": fwd, "right": right, "yaw": atan2(-fwd.x, -fwd.z)}


func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, with_col: bool = false) -> Node3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if with_col:
		var sb: StaticBody3D = StaticBody3D.new()
		sb.collision_layer = 1
		sb.position = pos
		sb.rotation = rot
		parent.add_child(sb)
		sb.add_child(mi)
		var col: CollisionShape3D = CollisionShape3D.new()
		var bs: BoxShape3D = BoxShape3D.new()
		bs.size = sz
		col.shape = bs
		sb.add_child(col)
		return sb
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, segs: int, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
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
	return mi


func _add_lamp(parent: Node3D, pos: Vector3, col: Color = Color(1.0, 0.72, 0.34), energy: float = 3.2, rng_m: float = 22.0) -> void:
	var omni: OmniLight3D = OmniLight3D.new()
	omni.position = pos
	omni.light_color = col
	omni.light_energy = energy
	omni.omni_range = rng_m
	omni.shadow_enabled = false
	omni.set_meta("base_energy", energy)
	omni.add_to_group("dusk_lights")
	parent.add_child(omni)


func _add_plaque_sign(parent: Node3D, curve: Curve3D, dist_m: float, c_len: float, lat_off: float, text: String, mat_post: Material, mat_board: Material, text_col: Color) -> void:
	var fr: Dictionary = _sample_frame(curve, dist_m, c_len)
	var sroot: Node3D = Node3D.new()
	sroot.position = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * lat_off
	sroot.rotation.y = float(fr["yaw"])
	parent.add_child(sroot)
	_add_box(sroot, Vector3(0.18, 1.85, 0.18), Vector3(0.0, 0.92, 0.0), mat_post)
	_add_box(sroot, Vector3(3.15, 1.15, 0.10), Vector3(0.0, 2.35, 0.0), mat_board)
	for sz: float in [0.07, -0.07]:
		var lbl: Label3D = Label3D.new()
		lbl.text = text
		lbl.font_size = 34
		lbl.pixel_size = 0.0068
		lbl.outline_size = 5
		lbl.shaded = true
		lbl.double_sided = false
		lbl.position = Vector3(0.0, 2.35, sz)
		if sz < 0.0:
			lbl.rotation.y = PI
		lbl.modulate = text_col
		sroot.add_child(lbl)


func _sample_footprint_heights(rules: GrandTourRules, center: Vector3, yaw: float, half_x: float, half_z: float) -> Vector2:
	var yc: float = float(rules.sample_terrain_y(center.x, center.z))
	var mn: float = yc
	var mx: float = yc
	var bas: Basis = Basis(Vector3.UP, yaw)
	for cx: float in [-half_x, half_x]:
		for cz: float in [-half_z, half_z]:
			var cp: Vector3 = center + bas * Vector3(cx, 0.0, cz)
			var cy: float = float(rules.sample_terrain_y(cp.x, cp.z))
			mn = minf(mn, cy)
			mx = maxf(mx, cy)
	return Vector2(mn, mx)


func _add_masonry_plinth(parent: Node3D, base_pos: Vector3, yaw: float, size_xz: Vector2, height: float, mat: Material) -> void:
	_add_box(parent, Vector3(size_xz.x, height, size_xz.y), Vector3(base_pos.x, base_pos.y - height * 0.5 - 0.25, base_pos.z), mat, Vector3(0.0, yaw, 0.0), false)


func _add_mesh_or_fallback(parent: Node3D, mesh: Mesh, pos: Vector3, yaw: float, scale_v: Vector3, fallback_sz: Vector3, fallback_mat: Material, add_col: bool = false) -> Node3D:
	if mesh != null:
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = pos
		mi.rotation.y = yaw
		mi.scale = scale_v
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		if add_col:
			var sb: StaticBody3D = StaticBody3D.new()
			sb.collision_layer = 1
			sb.position = pos
			sb.rotation.y = yaw
			var cs: CollisionShape3D = CollisionShape3D.new()
			var bx: BoxShape3D = BoxShape3D.new()
			bx.size = fallback_sz * scale_v
			cs.shape = bx
			cs.position = Vector3(0.0, bx.size.y * 0.5, 0.0)
			sb.add_child(cs)
			parent.add_child(sb)
		return mi
	var fb: Node3D = _add_box(parent, fallback_sz * scale_v, pos + Vector3(0.0, fallback_sz.y * scale_v.y * 0.5, 0.0), fallback_mat, Vector3(0.0, yaw, 0.0), add_col)
	return fb


func build_set_piece(parent: Node3D, chunk: Dictionary, rules: GrandTourRules, models: Dictionary, mats: Dictionary) -> Node3D:
	init_materials()
	var sp_kind: String = str(chunk.get("set_piece_kind", ""))
	if sp_kind.is_empty():
		return null
	match sp_kind:
		"ancient_aqueduct":
			return _build_ancient_aqueduct(parent, chunk, models, mats)
		"quarry_bypass":
			return _build_quarry_bypass(parent, chunk, rules, models, mats)
		"timber_mud_ford":
			return _build_timber_mud_ford(parent, chunk, rules, models, mats)
		"alpine_dam_wall":
			return _build_alpine_dam_wall(parent, chunk, mats)
		"landslide_gallery":
			return _build_landslide_gallery(parent, chunk, models, mats)
		"highland_teahouse_stop":
			return _build_highland_teahouse_stop(parent, chunk, rules, models, mats)
		"mistwood_pass_summit":
			return _build_mistwood_pass_summit(parent, chunk, rules, models, mats)
		"cedar_gorge_hamlet":
			return _build_cedar_gorge_hamlet(parent, chunk, rules, models, mats)
		"finish_riverbend_bridge":
			return _build_finish_riverbend_bridge(parent, chunk, rules, models, mats)
	return null


func _build_ancient_aqueduct(parent: Node3D, chunk: Dictionary, models: Dictionary, mats: Dictionary) -> Node3D:
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var half_w: float = float(chunk["width"]) * 0.5
	var fr: Dictionary = _sample_frame(curve, c_len * 0.50, c_len)

	var root: Node3D = Node3D.new()
	root.name = "SetPiece_AncientAqueduct"
	root.add_to_group("gt_set_pieces")
	root.add_to_group("gt_hero_vistas")
	root.position = fr["pos"] as Vector3
	root.rotation.y = float(fr["yaw"])
	parent.add_child(root)

	# Monumental 9-arch Roman/Aegean aqueduct spanning perpendicular (local X) across highway
	var bay_span: float = 15.6 # Highway arch clear width ~13.0m
	var arch_spring_y: float = 6.2
	var deck_y: float = 13.8
	var pier_thick_x: float = 2.6
	var pier_depth_z: float = 3.8
	var num_arches: int = 9 # indices -4..+4, center index 0 directly over highway

	for ai: int in range(-4, 5):
		var cx: float = float(ai) * bay_span
		var left_px: float = cx - bay_span * 0.5
		var right_px: float = cx + bay_span * 0.5
		var is_road_bay: bool = (ai == 0)

		# Deep masonry piers extending down into terrain/valley so zero piers ever float
		if ai == -4:
			_add_box(root, Vector3(pier_thick_x, deck_y + 34.0, pier_depth_z), Vector3(left_px, deck_y * 0.5 - 17.0, 0.0), _mat_limestone, Vector3.ZERO, false)
		_add_box(root, Vector3(pier_thick_x, deck_y + 34.0, pier_depth_z), Vector3(right_px, deck_y * 0.5 - 17.0, 0.0), _mat_limestone, Vector3.ZERO, is_road_bay)
		if is_road_bay:
			# Also collide left highway pier
			_add_box(root, Vector3(pier_thick_x, deck_y + 2.0, pier_depth_z), Vector3(left_px, deck_y * 0.5, 0.0), _mat_limestone, Vector3.ZERO, true)
			# Molded stone cornice capitals flanking the road
			for px_cap: float in [left_px, right_px]:
				_add_box(root, Vector3(pier_thick_x + 0.65, 0.65, pier_depth_z + 0.65), Vector3(px_cap, arch_spring_y, 0.0), _mat_limestone_dark)
				_add_lamp(root, Vector3(px_cap * 0.72, 4.8, 2.2), Color(1.0, 0.76, 0.42), 3.4, 22.0)

		# Real curved semicircular Roman stone arch voussoirs (9 angled wedges per bay)
		var arch_r: float = (bay_span - pier_thick_x) * 0.5
		var wedge_cnt: int = 9
		for wi: int in range(wedge_cnt):
			var ang: float = lerpf(0.14, PI - 0.14, (float(wi) + 0.5) / float(wedge_cnt))
			var wx: float = cx + cos(ang) * (arch_r + 0.42)
			var wy: float = arch_spring_y + sin(ang) * arch_r
			var rot_z: float = ang - PI * 0.5
			var is_key: bool = (wi == wedge_cnt / 2)
			var w_mat: Material = _mat_limestone_dark if is_key else _mat_limestone
			_add_box(root, Vector3(2.55, 1.35 if is_key else 1.05, pier_depth_z + (0.28 if is_key else 0.08)), Vector3(wx, wy, 0.0), w_mat, Vector3(0.0, 0.0, rot_z))

		# Spandrel masonry wall fill connecting arch crown to upper channel deck
		_add_box(root, Vector3(bay_span + 0.15, 1.85, pier_depth_z - 0.25), Vector3(cx, deck_y - 0.75, 0.0), _mat_limestone)

	# Continuous upper water channel trough + parapet ledges across entire span
	var total_span: float = float(num_arches) * bay_span + pier_thick_x
	_add_box(root, Vector3(total_span, 0.65, pier_depth_z + 0.55), Vector3(0.0, deck_y + 0.35, 0.0), _mat_limestone_dark)
	for pz: float in [-pier_depth_z * 0.44, pier_depth_z * 0.44]:
		_add_box(root, Vector3(total_span, 1.45, 0.62), Vector3(0.0, deck_y + 1.25, pz), _mat_limestone)

	# Optional Mediterranean scrub clinging to stone shoulders
	var bush_scene: PackedScene = models.get("bush_med", null) as PackedScene
	if bush_scene != null:
		for bx: float in [-11.5, 12.2, -26.0, 27.5]:
			var bi: Node3D = bush_scene.instantiate() as Node3D
			bi.position = Vector3(bx, deck_y + 0.65, 1.35)
			bi.scale = Vector3.ONE * 0.75
			root.add_child(bi)

	var mat_wood: Material = mats.get("wood", _mat_limestone_dark) as Material
	_add_plaque_sign(parent, curve, c_len * 0.50 - 28.0, c_len, half_w + 2.0, "ANCIENT AQUEDUCT\n2ND CENTURY", mat_wood, _mat_limestone_dark, Color(1.0, 0.94, 0.76))
	return root


func _build_quarry_bypass(parent: Node3D, chunk: Dictionary, rules: GrandTourRules, models: Dictionary, mats: Dictionary) -> Node3D:
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var half_w: float = float(chunk["width"]) * 0.5
	var inland_side: float = 1.0 if float(chunk.get("asymmetry", 0.0)) >= 0.0 else -1.0
	var fr: Dictionary = _sample_frame(curve, c_len * 0.50, c_len)
	var base_p: Vector3 = fr["pos"] as Vector3

	var root: Node3D = Node3D.new()
	root.name = "SetPiece_QuarryBypass"
	root.add_to_group("gt_set_pieces")
	root.add_to_group("gt_hero_vistas")
	root.position = base_p
	root.rotation.y = float(fr["yaw"])
	parent.add_child(root)

	# 4 stepped terracotta quarry terrace walls rising on inland_side
	for ti: int in range(4):
		var tx: float = inland_side * (16.5 + float(ti) * 7.4)
		var th: float = 4.6 + float(ti) * 3.8
		var tz_len: float = 64.0 - float(ti) * 7.0
		var t_mat: Material = _mat_terracotta_cut if (ti % 2 == 0) else _mat_terracotta_lo
		_add_box(root, Vector3(8.5, th + 12.0, tz_len), Vector3(tx, th * 0.5 - 6.0, 0.0), t_mat)

	# Flat packed dirt quarry apron outside the road shoulder
	var apron_x: float = inland_side * (half_w + 5.2)
	_add_box(root, Vector3(11.0, 0.4, 58.0), Vector3(apron_x, -0.14, 0.0), mats.get("dirt", _mat_terracotta_lo) as Material)

	# Jib crane tower + angled steel boom + hanging cable + stone block
	var crane_x: float = inland_side * 15.2
	_add_box(root, Vector3(3.4, 2.2, 3.4), Vector3(crane_x, 0.9, -10.5), _mat_concrete_dark)
	_add_box(root, Vector3(1.15, 16.5, 1.15), Vector3(crane_x, 9.6, -10.5), _mat_steel)
	var boom_dir: float = -inland_side
	_add_box(root, Vector3(12.5, 0.72, 0.72), Vector3(crane_x + boom_dir * 4.5, 16.8, -10.5), _mat_steel, Vector3(0.0, 0.0, boom_dir * 0.28))
	_add_box(root, Vector3(0.09, 9.2, 0.09), Vector3(crane_x + boom_dir * 9.0, 12.8, -10.5), _mat_steel)
	_add_box(root, Vector3(1.9, 1.4, 1.9), Vector3(crane_x + boom_dir * 9.0, 7.6, -10.5), _mat_terracotta_cut)
	_add_lamp(root, Vector3(crane_x + boom_dir * 1.8, 13.5, -10.5), Color(1.0, 0.72, 0.34), 4.2, 32.0)

	# Timber/steel stone sorting hopper chute
	var hop_x: float = inland_side * 14.0
	for lx: float in [-2.2, 2.2]:
		for lz: float in [-2.2, 2.2]:
			_add_box(root, Vector3(0.45, 5.2, 0.45), Vector3(hop_x + lx, 2.6, 11.5 + lz), _mat_steel)
	_add_box(root, Vector3(5.6, 2.8, 5.6), Vector3(hop_x, 6.2, 11.5), _mat_terracotta_lo)
	_add_box(root, Vector3(4.6, 0.45, 2.4), Vector3(hop_x + boom_dir * 2.2, 4.2, 11.5), _mat_steel, Vector3(0.0, 0.0, boom_dir * 0.52))
	_add_lamp(root, Vector3(hop_x + boom_dir * 2.4, 6.6, 11.5), Color(1.0, 0.76, 0.42), 3.6, 24.0)

	# Cut sandstone block stacks + red/white bypass barrels along shoulder
	for bi: int in range(5):
		_add_box(root, Vector3(2.0, 1.25, 1.4), Vector3(inland_side * 10.6, 0.62, -4.0 + float(bi) * 2.3), _mat_terracotta_cut, Vector3(0.0, float(bi) * 0.14, 0.0))
	for dz_bar: float in [-24.0, -14.0, -4.0, 6.0, 16.0, 26.0]:
		var bx_d: float = inland_side * (half_w + 0.55)
		_add_cyl(root, 0.34, 0.34, 0.96, 8, Vector3(bx_d, 0.48, dz_bar), _mat_barrel_red)
		_add_cyl(root, 0.355, 0.355, 0.22, 8, Vector3(bx_d, 0.52, dz_bar), _mat_bar_white)

	var boulder_scene: PackedScene = models.get("boulder", null) as PackedScene
	if boulder_scene != null:
		for si: int in range(6):
			var bp: Vector3 = Vector3(inland_side * (9.5 + float(si % 2) * 3.2), 0.0, -21.0 + float(si) * 8.4)
			var bi_node: Node3D = boulder_scene.instantiate() as Node3D
			bi_node.position = bp
			bi_node.scale = Vector3.ONE * (0.9 + float(si % 3) * 0.35)
			root.add_child(bi_node)

	# Keep roadbed clean while adding slight dust awareness sign
	var _r_unused: float = rules.get_display_scale()
	var mat_wood: Material = mats.get("wood", _mat_terracotta_lo) as Material
	var mat_warn: Material = mats.get("warn", _mat_amber_glow) as Material
	_add_plaque_sign(parent, curve, c_len * 0.50 - 38.0, c_len, half_w + 1.9, "QUARRY BYPASS\nHEAVY EQUIPMENT", mat_wood, mat_warn, Color(0.12, 0.09, 0.06))
	return root


func _build_timber_mud_ford(parent: Node3D, chunk: Dictionary, rules: GrandTourRules, models: Dictionary, mats: Dictionary) -> Node3D:
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var half_w: float = float(chunk["width"]) * 0.5

	var root: Node3D = Node3D.new()
	root.name = "SetPiece_TimberMudFord"
	root.add_to_group("gt_set_pieces")
	root.add_to_group("gt_hero_vistas")
	parent.add_child(root)

	var mat_mud: Material = mats.get("mud", null) as Material
	var mat_water: Material = mats.get("water", null) as Material
	var mat_wood: Material = mats.get("wood", _mat_limestone_dark) as Material
	var mat_dirt: Material = mats.get("dirt", _mat_terracotta_lo) as Material
	var mat_white: Material = mats.get("post_white", _mat_bar_white) as Material
	var mat_warn: Material = mats.get("warn", _mat_amber_glow) as Material

	# Natural shallow Timber Creek Ford beneath logging arch (no arcade mud bog!)
	if mat_water != null:
		RoadHazardBuilder.spawn_water_ford(root, curve, c_len * 0.55, half_w, mat_water, mat_dirt, mat_white, mat_warn, rules)

	# Heavy timber logging arch gantry spanning the creek entrance (clearance 6.8m)
	var fr_g: Dictionary = _sample_frame(curve, c_len * 0.50, c_len)
	var gantry: Node3D = Node3D.new()
	gantry.position = fr_g["pos"] as Vector3
	gantry.rotation.y = float(fr_g["yaw"])
	root.add_child(gantry)

	var gx: float = half_w + 1.55
	for side_x: float in [-gx, gx]:
		_add_box(gantry, Vector3(0.56, 7.6, 0.56), Vector3(side_x, 3.8, 0.0), mat_wood, Vector3.ZERO, true)
		_add_box(gantry, Vector3(0.32, 2.2, 0.32), Vector3(side_x * 0.86, 5.9, 0.0), mat_wood, Vector3(0.0, 0.0, (-0.75 if side_x > 0.0 else 0.75)))
		_add_cyl(gantry, 0.22, 0.22, 0.44, 6, Vector3(side_x * 0.88, 5.1, 0.42), _mat_amber_glow)
	_add_box(gantry, Vector3(gx * 2.0 + 1.8, 0.85, 0.65), Vector3(0.0, 7.35, 0.0), mat_wood)
	_add_lamp(gantry, Vector3(0.0, 6.2, 0.6), Color(1.0, 0.70, 0.32), 4.0, 26.0)

	var lbl_g: Label3D = Label3D.new()
	lbl_g.text = "TIMBER CREEK FORD — LOW GEAR"
	lbl_g.font_size = 54
	lbl_g.pixel_size = 0.0080
	lbl_g.outline_size = 10
	lbl_g.position = Vector3(0.0, 7.35, 0.42)
	lbl_g.modulate = Color(1.0, 0.90, 0.58)
	gantry.add_child(lbl_g)

	# Stacked cedar log decks flanking the hollow + repair_kit salvage crate on gravel shoulder
	var log_scene: PackedScene = models.get("log_stack", null) as PackedScene
	if log_scene != null:
		for l_spec: Array in [[-1.0, -10.5], [1.0, 12.0], [-1.0, 18.0]]:
			var ls: float = float(l_spec[0])
			var fr_l: Dictionary = _sample_frame(curve, c_len * 0.50 + float(l_spec[1]), c_len)
			var lp: Vector3 = (fr_l["pos"] as Vector3) + (fr_l["right"] as Vector3) * (ls * (half_w + 5.2))
			var lm: Node3D = log_scene.instantiate() as Node3D
			lm.position = lp
			lm.rotation.y = float(fr_l["yaw"])
			root.add_child(lm)

	var fr_salv: Dictionary = _sample_frame(curve, c_len * 0.59, c_len)
	var salv: StaticBody3D = ROADSIDE_SALVAGE_SCRIPT.new() as StaticBody3D
	salv.set("salvage_kind", "repair_kit")
	salv.position = (fr_salv["pos"] as Vector3) + (fr_salv["right"] as Vector3) * (half_w + 2.4) + Vector3(0.0, 0.08, 0.0)
	root.add_child(salv)
	return root


func _build_alpine_dam_wall(parent: Node3D, chunk: Dictionary, mats: Dictionary) -> Node3D:
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var half_w: float = float(chunk["width"]) * 0.5
	var drop_side: float = -1.0 if float(chunk.get("asymmetry", 0.0)) >= 0.0 else 1.0
	var res_side: float = -drop_side

	var root: Node3D = Node3D.new()
	root.name = "SetPiece_AlpineDamWall"
	root.add_to_group("gt_set_pieces")
	root.add_to_group("gt_hero_vistas")
	parent.add_child(root)

	var d_start: float = c_len * 0.24
	var d_end: float = c_len * 0.76
	var segs: int = 12
	var avg_y: float = 0.0
	for i: int in range(segs):
		var d0: float = lerpf(d_start, d_end, float(i) / float(segs))
		var d1: float = lerpf(d_start, d_end, float(i + 1) / float(segs))
		var dm: float = (d0 + d1) * 0.5
		var p0: Vector3 = curve.sample_baked(d0)
		var p1: Vector3 = curve.sample_baked(d1)
		var pm: Vector3 = (p0 + p1) * 0.5
		avg_y += pm.y
		var seg_vec: Vector3 = p1 - p0
		var seg_len: float = seg_vec.length() + 0.8
		var fwd: Vector3 = Vector3(seg_vec.x, 0.0, seg_vec.z).normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		var yaw: float = atan2(-fwd.x, -fwd.z)

		var seg_node: Node3D = Node3D.new()
		seg_node.position = pm
		seg_node.rotation.y = yaw
		root.add_child(seg_node)

		# Solid concrete dam parapets along BOTH road edges
		for s_side: float in [-1.0, 1.0]:
			_add_box(seg_node, Vector3(0.65, 1.25, seg_len), Vector3(s_side * (half_w + 0.55), 0.58, 0.0), _mat_concrete, Vector3.ZERO, true)

		# Massive dam face plunging 38m into the misty gorge on drop_side
		_add_box(seg_node, Vector3(6.8, 38.0, seg_len), Vector3(drop_side * (half_w + 3.4), -19.2, 0.0), _mat_concrete, Vector3(0.0, 0.0, drop_side * 0.14))
		# Recessed concrete buttress rib + spillway bay accent
		_add_box(seg_node, Vector3(2.8, 36.0, 2.2), Vector3(drop_side * (half_w + 7.2), -18.8, 0.0), _mat_concrete_dark, Vector3(0.0, 0.0, drop_side * 0.22))

		# Tall crest streetlights every 3rd segment
		if i % 3 == 1:
			var lamp_x: float = res_side * (half_w + 0.85)
			_add_cyl(seg_node, 0.09, 0.13, 6.2, 6, Vector3(lamp_x, 3.1, 0.0), _mat_steel)
			_add_box(seg_node, Vector3(1.4, 0.22, 0.35), Vector3(lamp_x - res_side * 0.65, 6.1, 0.0), _mat_steel)
			_add_cyl(seg_node, 0.18, 0.18, 0.24, 6, Vector3(lamp_x - res_side * 1.1, 5.95, 0.0), _mat_amber_glow)
			_add_lamp(seg_node, Vector3(lamp_x - res_side * 1.1, 5.2, 0.0), Color(1.0, 0.80, 0.44), 3.2, 24.0)

		# Twin intake gatehouse towers near middle of dam crest (reservoir side)
		if i == 4 or i == 7:
			var tw_x: float = res_side * (half_w + 4.2)
			_add_box(seg_node, Vector3(4.8, 12.0, 4.8), Vector3(tw_x, 1.5, 0.0), _mat_concrete)
			_add_box(seg_node, Vector3(5.4, 0.8, 5.4), Vector3(tw_x, 7.6, 0.0), _mat_concrete_dark)
			_add_box(seg_node, Vector3(4.2, 2.2, 4.2), Vector3(tw_x, 8.8, 0.0), _mat_steel)

	avg_y /= float(segs)
	# Shimmering glacial alpine reservoir plane behind the dam wall
	var fr_mid: Dictionary = _sample_frame(curve, c_len * 0.50, c_len)
	var res_mi: MeshInstance3D = MeshInstance3D.new()
	var res_pm: PlaneMesh = PlaneMesh.new()
	res_pm.size = Vector2(140.0, 200.0)
	res_pm.subdivide_width = 16
	res_pm.subdivide_depth = 16
	res_mi.mesh = res_pm
	var res_pos: Vector3 = (fr_mid["pos"] as Vector3) + (fr_mid["right"] as Vector3) * (res_side * 74.0)
	res_pos.y = avg_y - 2.6
	res_mi.position = res_pos
	res_mi.rotation.y = float(fr_mid["yaw"])
	res_mi.material_override = _mat_reservoir
	res_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(res_mi)

	var mat_wood: Material = mats.get("wood", _mat_steel) as Material
	var mat_warn: Material = mats.get("warn", _mat_amber_glow) as Material
	_add_plaque_sign(parent, curve, c_len * 0.21, c_len, half_w + 1.8, "HYDRO DAM CREST\nELEV 1840M", mat_wood, mat_warn, Color(0.12, 0.09, 0.06))
	return root


func _build_landslide_gallery(parent: Node3D, chunk: Dictionary, models: Dictionary, mats: Dictionary) -> Node3D:
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var half_w: float = float(chunk["width"]) * 0.5
	var gal_open_side: float = -1.0 if float(chunk.get("asymmetry", 0.0)) >= 0.0 else 1.0
	var rock_side: float = -gal_open_side

	var root: Node3D = Node3D.new()
	root.name = "SetPiece_LandslideGallery"
	root.add_to_group("gt_set_pieces")
	root.add_to_group("gt_hero_vistas")
	parent.add_child(root)

	var d_slide: float = c_len * 0.30
	var fr: Dictionary = _sample_frame(curve, d_slide, c_len)
	var slide_node: Node3D = Node3D.new()
	slide_node.position = fr["pos"] as Vector3
	slide_node.rotation.y = float(fr["yaw"])
	root.add_child(slide_node)

	# Fallen angled cracked concrete gallery roof slab resting solidly on boulders and wall (leaves >= 3.9m clear lane!)
	_add_box(slide_node, Vector3(3.8, 0.95, 7.6), Vector3(rock_side * 2.95, 1.48, 0.0), _mat_concrete_dark, Vector3(0.10, 0.0, rock_side * 0.64), true)

	# 6 granite boulders tumbling across rock_side lane strictly stopping at rock_side * 0.60m
	var boulder_scene: PackedScene = models.get("boulder", null) as PackedScene
	var b_specs: Array = [
		[2.15, -3.4, 1.02],
		[3.25, -1.6, 1.38],
		[1.65, 0.2, 0.92],
		[2.95, 1.9, 1.26],
		[2.20, 3.8, 0.98],
		[3.55, 0.8, 1.15]
	]
	for sp: Array in b_specs:
		var lat_x: float = maxf(float(sp[0]), 0.60 + 0.62 * float(sp[2]))
		var dz: float = float(sp[1])
		var sc: float = float(sp[2])
		var sb: StaticBody3D = StaticBody3D.new()
		sb.collision_layer = 1
		sb.position = Vector3(rock_side * lat_x, 0.0, dz)
		sb.rotation.y = sc * 2.1
		slide_node.add_child(sb)
		if boulder_scene != null:
			var bmi: Node3D = boulder_scene.instantiate() as Node3D
			bmi.scale = Vector3.ONE * sc
			sb.add_child(bmi)
		var col: CollisionShape3D = CollisionShape3D.new()
		var cs: SphereShape3D = SphereShape3D.new()
		cs.radius = 0.56 * sc
		col.shape = cs
		col.position = Vector3(0.0, 0.38 * sc, 0.0)
		sb.add_child(col)

	# Barricades + glowing amber emergency beacons + lighting
	for bz: float in [-7.0, 7.0]:
		var b_root: Node3D = Node3D.new()
		b_root.position = Vector3(rock_side * 2.25, 0.0, bz)
		slide_node.add_child(b_root)
		_add_box(b_root, Vector3(2.4, 0.28, 0.08), Vector3(0.0, 0.92, 0.0), _mat_barrel_red)
		_add_box(b_root, Vector3(2.4, 0.16, 0.08), Vector3(0.0, 0.64, 0.0), _mat_bar_white)
		for lx: float in [-0.95, 0.95]:
			_add_box(b_root, Vector3(0.10, 1.05, 0.10), Vector3(lx, 0.52, 0.0), _mat_bar_white)
		_add_cyl(b_root, 0.16, 0.16, 0.32, 6, Vector3(-rock_side * 1.05, 1.22, 0.0), _mat_amber_glow)
	_add_lamp(slide_node, Vector3(0.0, 3.2, -3.0), Color(1.0, 0.54, 0.14), 4.2, 24.0)
	_add_lamp(slide_node, Vector3(0.0, 3.2, 3.0), Color(1.0, 0.54, 0.14), 4.2, 24.0)

	var mat_wood: Material = mats.get("wood", _mat_steel) as Material
	var mat_warn: Material = mats.get("warn", _mat_amber_glow) as Material
	_add_plaque_sign(parent, curve, c_len * 0.12, c_len, half_w + 1.8, "GALLERY COLLAPSE\nSINGLE LANE", mat_wood, mat_warn, Color(0.12, 0.09, 0.06))
	return root


func _build_highland_teahouse_stop(parent: Node3D, chunk: Dictionary, rules: GrandTourRules, models: Dictionary, mats: Dictionary) -> Node3D:
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var half_w: float = float(chunk["width"]) * 0.5
	var fr: Dictionary = _sample_frame(curve, c_len * 0.50, c_len)
	var pos: Vector3 = fr["pos"] as Vector3
	var right: Vector3 = fr["right"] as Vector3
	var yaw: float = float(fr["yaw"])
	var side: float = 1.0 if float(chunk.get("asymmetry", 0.0)) < 0.0 else -1.0

	var root: Node3D = Node3D.new()
	root.name = "SetPiece_HighlandTeahouseStop"
	root.add_to_group("gt_set_pieces")
	root.add_to_group("gt_hero_vistas")
	parent.add_child(root)

	var mat_wood: Material = mats.get("wood", _mat_limestone_dark) as Material
	var mat_dirt: Material = mats.get("dirt", _mat_limestone) as Material
	var mat_warn: Material = mats.get("warn", _mat_amber_glow) as Material

	# Gravel roadside pullout apron with deep stone/dirt foundation skirt
	var pad_pos: Vector3 = pos + right * (side * (half_w + 4.8))
	var pad_root: Node3D = Node3D.new()
	pad_root.position = Vector3(pad_pos.x, pos.y, pad_pos.z)
	pad_root.rotation.y = yaw
	root.add_child(pad_root)
	_add_box(pad_root, Vector3(9.8, 4.2, 22.2), Vector3(0.0, -2.28, 0.0), _mat_limestone_dark, Vector3.ZERO, false)
	_add_box(pad_root, Vector3(9.6, 0.35, 22.0), Vector3(0.0, -0.14, 0.0), mat_dirt, Vector3.ZERO, true)

	# Roadside Teahouse seated cleanly on apron facing the highway
	var th_pos: Vector3 = pos + right * (side * (half_w + 6.9))
	th_pos.y = pos.y - 0.06
	var th_yaw: float = yaw + (-PI * 0.5 if side > 0.0 else PI * 0.5)
	_add_mesh_or_fallback(root, models.get("roadside_teahouse", null) as Mesh, th_pos, th_yaw, Vector3.ONE, Vector3(8.5, 4.0, 5.8), mat_wood, false)
	_add_masonry_plinth(root, th_pos, th_yaw, Vector2(8.2, 5.4), 4.6, _mat_limestone_dark)

	# Warm pergola lanterns
	var l_anchor: Vector3 = pos + right * (side * (half_w + 4.2))
	_add_lamp(root, Vector3(l_anchor.x, pos.y + 3.0, l_anchor.z) - (fr["fwd"] as Vector3) * 2.4, Color(1.0, 0.72, 0.34), 3.6, 20.0)
	_add_lamp(root, Vector3(l_anchor.x, pos.y + 3.0, l_anchor.z) + (fr["fwd"] as Vector3) * 2.4, Color(1.0, 0.72, 0.34), 3.6, 20.0)

	# Stone roadside spring fountain beside the pullout
	var sp_pos: Vector3 = pos + right * (side * (half_w + 4.4)) - (fr["fwd"] as Vector3) * 7.8
	sp_pos.y = pos.y - 0.08
	_add_mesh_or_fallback(root, models.get("stone_spring", null) as Mesh, sp_pos, th_yaw, Vector3.ONE, Vector3(3.4, 2.4, 1.8), _mat_limestone, false)

	# Salvage crate near pullout edge
	var salv: StaticBody3D = ROADSIDE_SALVAGE_SCRIPT.new() as StaticBody3D
	salv.set("salvage_kind", "fuel_stash")
	var s_pos: Vector3 = pos + right * (side * (half_w + 3.2)) + (fr["fwd"] as Vector3) * 6.5
	salv.position = Vector3(s_pos.x, pos.y + 0.08, s_pos.z)
	root.add_child(salv)

	_add_plaque_sign(root, curve, c_len * 0.50 - 26.0, c_len, side * (half_w + 2.2), "PINE CLIMB\nTEA HOUSE", mat_wood, mat_warn, Color(0.12, 0.09, 0.06))
	return root


func _build_mistwood_pass_summit(parent: Node3D, chunk: Dictionary, rules: GrandTourRules, models: Dictionary, mats: Dictionary) -> Node3D:
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var half_w: float = float(chunk["width"]) * 0.5
	var fr: Dictionary = _sample_frame(curve, c_len * 0.50, c_len)
	var pos: Vector3 = fr["pos"] as Vector3
	var right: Vector3 = fr["right"] as Vector3
	var yaw: float = float(fr["yaw"])

	var root: Node3D = Node3D.new()
	root.name = "SetPiece_MistwoodPassSummit"
	root.add_to_group("gt_set_pieces")
	root.add_to_group("gt_hero_vistas")
	parent.add_child(root)

	var mat_wood: Material = mats.get("wood", _mat_limestone_dark) as Material
	var mat_warn: Material = mats.get("warn", _mat_amber_glow) as Material

	# Monumental summit arch spanning road cleanly (>11.4m wide, >7.0m clear headroom)
	var arch_pos: Vector3 = Vector3(pos.x, pos.y - 0.12, pos.z)
	_add_mesh_or_fallback(root, models.get("pass_summit_arch", null) as Mesh, arch_pos, yaw, Vector3.ONE, Vector3(13.2, 8.2, 2.6), _mat_limestone, false)

	# Warm amber lanterns under arch eaves
	_add_lamp(root, pos + right * -5.4 + Vector3(0.0, 5.4, 0.0), Color(1.0, 0.72, 0.32), 4.0, 24.0)
	_add_lamp(root, pos + right * 5.4 + Vector3(0.0, 5.4, 0.0), Color(1.0, 0.72, 0.32), 4.0, 24.0)

	# Shaded summit elevation banner mounted on arch beam (both sides!)
	for fdir: float in [1.0, -1.0]:
		var lbl: Label3D = Label3D.new()
		lbl.text = "MISTWOOD PASS • ELEV. 1,030 M"
		lbl.font_size = 44
		lbl.pixel_size = 0.0072
		lbl.outline_size = 8
		lbl.shaded = true
		lbl.double_sided = false
		lbl.position = pos + (fr["fwd"] as Vector3) * (-1.38 * fdir) + Vector3(0.0, 8.12, 0.0)
		lbl.rotation.y = yaw if fdir > 0.0 else yaw + PI
		lbl.modulate = Color(0.98, 0.90, 0.64)
		root.add_child(lbl)

	# Side stone spring fountain & distant ridge lookout silhouette
	var sp_pos: Vector3 = pos + right * (half_w + 5.6) + (fr["fwd"] as Vector3) * 8.0
	sp_pos.y = float(rules.sample_terrain_y(sp_pos.x, sp_pos.z)) - 0.08
	_add_mesh_or_fallback(root, models.get("stone_spring", null) as Mesh, sp_pos, yaw - PI * 0.5, Vector3.ONE, Vector3(3.4, 2.4, 1.8), _mat_limestone, false)

	var tower_pos: Vector3 = pos - right * 26.0 + (fr["fwd"] as Vector3) * 18.0
	tower_pos.y = float(rules.sample_terrain_y(tower_pos.x, tower_pos.z)) - 0.5
	var tw: Node3D = Node3D.new()
	tw.position = tower_pos
	root.add_child(tw)
	_add_box(tw, Vector3(2.8, 12.0, 2.8), Vector3(0.0, 6.0, 0.0), mat_wood)
	_add_box(tw, Vector3(4.2, 2.8, 4.2), Vector3(0.0, 13.0, 0.0), _mat_limestone_dark)
	_add_box(tw, Vector3(5.0, 0.6, 5.0), Vector3(0.0, 14.7, 0.0), mat_wood)
	_add_lamp(tw, Vector3(0.0, 13.4, 0.0), Color(1.0, 0.66, 0.28), 3.2, 28.0)

	_add_plaque_sign(root, curve, c_len * 0.50 - 30.0, c_len, half_w + 2.2, "MISTWOOD PASS\nELEV. 1,030 M", mat_wood, mat_warn, Color(0.12, 0.09, 0.06))
	return root


func _build_cedar_gorge_hamlet(parent: Node3D, chunk: Dictionary, rules: GrandTourRules, models: Dictionary, mats: Dictionary) -> Node3D:
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var half_w: float = float(chunk["width"]) * 0.5
	var fr: Dictionary = _sample_frame(curve, c_len * 0.50, c_len)
	var pos: Vector3 = fr["pos"] as Vector3
	var right: Vector3 = fr["right"] as Vector3
	var fwd: Vector3 = fr["fwd"] as Vector3
	var yaw: float = float(fr["yaw"])

	var root: Node3D = Node3D.new()
	root.name = "SetPiece_CedarGorgeHamlet"
	root.add_to_group("gt_set_pieces")
	root.add_to_group("gt_hero_vistas")
	parent.add_child(root)

	var mat_wood: Material = mats.get("wood", _mat_limestone_dark) as Material
	var mat_warn: Material = mats.get("warn", _mat_amber_glow) as Material

	# Pick gentler side for hamlet houses
	var p_r: Vector3 = pos + right * 14.0
	var p_l: Vector3 = pos - right * 14.0
	var slope_r: float = float(rules.sample_terrain_slope_and_rim(p_r.x, p_r.z)["slope_deg"])
	var slope_l: float = float(rules.sample_terrain_slope_and_rim(p_l.x, p_l.z)["slope_deg"])
	var side: float = 1.0 if slope_r <= slope_l else -1.0
	var face_yaw: float = yaw + (-PI * 0.5 if side > 0.0 else PI * 0.5)

	var house_mesh: Mesh = models.get("house_highland_timber", null) as Mesh
	var h_offsets: Array[Array] = [[-16.0, 12.5, 0.96], [2.0, 14.5, 1.04], [19.0, 12.2, 0.92]]
	for ho: Array in h_offsets:
		var sc: float = float(ho[2])
		var hyaw: float = face_yaw + (float(ho[0]) * 0.01)
		var hp: Vector3 = pos + fwd * float(ho[0]) + right * (side * (half_w + float(ho[1])))
		var hminmax: Vector2 = _sample_footprint_heights(rules, hp, hyaw, 3.6 * sc, 2.9 * sc)
		hp.y = lerpf(hminmax.x, hminmax.y, 0.35)
		_add_mesh_or_fallback(root, house_mesh, hp, hyaw, Vector3.ONE * sc, Vector3(7.8, 7.2, 6.8), _mat_limestone, false)
		_add_masonry_plinth(root, hp, hyaw, Vector2(7.4 * sc, 6.1 * sc), 5.6, _mat_limestone_dark)
		_add_lamp(root, hp + Vector3(0.0, 4.2, 0.0) - right * (side * 3.8), Color(1.0, 0.72, 0.34), 3.0, 22.0)

	# Roadside teahouse on opposite side grounded on a masonry plinth
	var th_p: Vector3 = pos - right * (side * (half_w + 8.8)) - fwd * 4.0
	var th_yaw_h: float = face_yaw + PI
	var th_mm: Vector2 = _sample_footprint_heights(rules, th_p, th_yaw_h, 4.0, 2.6)
	th_p.y = minf(lerpf(th_mm.x, th_mm.y, 0.35), pos.y) - 0.08
	_add_mesh_or_fallback(root, models.get("roadside_teahouse", null) as Mesh, th_p, th_yaw_h, Vector3.ONE, Vector3(8.5, 4.0, 5.8), mat_wood, false)
	_add_masonry_plinth(root, th_p, th_yaw_h, Vector2(8.2, 5.4), 4.8, _mat_limestone_dark)
	_add_lamp(root, th_p + right * (side * 3.5) + Vector3(0.0, 3.0, 0.0), Color(1.0, 0.74, 0.36), 3.4, 20.0)

	# Shimmering shallow stream bed running beside the village hollow
	var stream_p: Vector3 = pos - right * (side * (half_w + 15.5))
	var stream_mi: MeshInstance3D = MeshInstance3D.new()
	var spm: PlaneMesh = PlaneMesh.new()
	spm.size = Vector2(9.0, 52.0)
	stream_mi.mesh = spm
	stream_mi.material_override = _mat_reservoir
	stream_mi.position = Vector3(stream_p.x, pos.y - 1.35, stream_p.z)
	stream_mi.rotation.y = yaw
	stream_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(stream_mi)

	_add_plaque_sign(root, curve, c_len * 0.50 - 28.0, c_len, side * (half_w + 2.2), "CEDAR CREEK\nVILLAGE", mat_wood, mat_warn, Color(0.12, 0.09, 0.06))
	return root


func _build_finish_riverbend_bridge(parent: Node3D, chunk: Dictionary, rules: GrandTourRules, models: Dictionary, mats: Dictionary) -> Node3D:
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var half_w: float = float(chunk["width"]) * 0.5
	var dist: float = maxf(28.0, c_len - 24.0)
	var fr: Dictionary = _sample_frame(curve, dist, c_len)
	var pos: Vector3 = fr["pos"] as Vector3
	var right: Vector3 = fr["right"] as Vector3
	var fwd: Vector3 = fr["fwd"] as Vector3
	var yaw: float = float(fr["yaw"])

	var root: Node3D = Node3D.new()
	root.name = "SetPiece_FinishRiverbendBridge"
	root.add_to_group("gt_set_pieces")
	root.add_to_group("gt_finish_landmark")
	root.add_to_group("gt_hero_vistas")
	root.set_meta("finish_pos", pos)
	parent.add_child(root)

	var mat_wood: Material = mats.get("wood", _mat_limestone_dark) as Material
	var mat_warn: Material = mats.get("warn", _mat_amber_glow) as Material

	# Hero Stone Arch Valley Bridge framing the finish straight (open carriageway X = -5.6..+5.6)
	var br_pos: Vector3 = Vector3(pos.x, pos.y - 0.08, pos.z)
	_add_mesh_or_fallback(root, models.get("stone_arch_bridge", null) as Mesh, br_pos, yaw, Vector3.ONE, Vector3(13.2, 2.0, 26.0), _mat_limestone, false)

	# Shimmering river plane underneath the stone bridge arches
	var riv_mi: MeshInstance3D = MeshInstance3D.new()
	var rpm: PlaneMesh = PlaneMesh.new()
	rpm.size = Vector2(56.0, 28.0)
	riv_mi.mesh = rpm
	riv_mi.material_override = _mat_reservoir
	riv_mi.position = Vector3(pos.x, pos.y - 4.6, pos.z)
	riv_mi.rotation.y = yaw
	riv_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(riv_mi)

	# Warm amber corner bollard lamps on the 4 bridge piers
	for bx: float in [-5.8, 5.8]:
		for bz: float in [-11.8, 11.8]:
			var lp: Vector3 = pos + right * bx + fwd * bz + Vector3(0.0, 2.4, 0.0)
			_add_lamp(root, lp, Color(1.0, 0.72, 0.34), 3.8, 22.0)

	# Celebratory Timber Finish Banner across bridge entrance (clear headroom >= 7.0m)
	var banner: Node3D = Node3D.new()
	banner.position = pos - fwd * 12.2
	banner.rotation.y = yaw
	root.add_child(banner)
	for sx: float in [-6.1, 6.1]:
		_add_box(banner, Vector3(0.45, 7.6, 0.45), Vector3(sx, 3.8, 0.0), mat_wood)
	_add_box(banner, Vector3(12.8, 1.1, 0.38), Vector3(0.0, 7.25, 0.0), mat_wood)
	for fz: float in [0.24, -0.24]:
		var lbl_f: Label3D = Label3D.new()
		lbl_f.text = "RIVERBEND STONE BRIDGE — FINISH"
		lbl_f.font_size = 44
		lbl_f.pixel_size = 0.0072
		lbl_f.outline_size = 8
		lbl_f.shaded = true
		lbl_f.double_sided = false
		lbl_f.position = Vector3(0.0, 7.25, fz)
		if fz < 0.0:
			lbl_f.rotation.y = PI
		lbl_f.modulate = Color(1.0, 0.88, 0.52)
		banner.add_child(lbl_f)

	# Grounded regional timber house(s) on gentle riverbank terrain only (skip sheer cliffs)
	var house_mesh: Mesh = models.get("house_highland_timber", null) as Mesh
	for side_h: float in [-1.0, 1.0]:
		var hp: Vector3 = pos + right * (side_h * (half_w + 13.5)) + fwd * 4.5
		var hyaw: float = yaw + (-PI * 0.5 if side_h > 0.0 else PI * 0.5)
		var hmm: Vector2 = _sample_footprint_heights(rules, hp, hyaw, 3.6, 2.9)
		if hmm.y - hmm.x > 3.5:
			continue
		hp.y = lerpf(hmm.x, hmm.y, 0.30)
		_add_mesh_or_fallback(root, house_mesh, hp, hyaw, Vector3.ONE, Vector3(7.8, 7.2, 6.8), _mat_limestone, false)
		_add_masonry_plinth(root, hp, hyaw, Vector2(7.4, 6.1), 10.5, _mat_limestone_dark)

	_add_plaque_sign(root, curve, maxf(12.0, dist - 34.0), c_len, half_w + 2.2, "FINISH AHEAD\nRIVERBEND BRIDGE", mat_wood, mat_warn, Color(0.12, 0.09, 0.06))
	return root
