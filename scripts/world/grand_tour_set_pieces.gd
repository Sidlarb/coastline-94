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
		lbl.position = Vector3(0.0, 2.35, sz)
		if sz < 0.0:
			lbl.rotation.y = PI
		lbl.modulate = text_col
		sroot.add_child(lbl)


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

	# Combo signature challenge: Mud bog leading directly into shallow Timber Creek Ford!
	if mat_mud != null:
		RoadHazardBuilder.spawn_mud_bog(root, curve, c_len * 0.43, half_w, mat_mud, mat_wood, mat_warn)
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
