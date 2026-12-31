class_name GrandTourVignettes
extends RefCounted

# Pack 11B-1: 18 Intra-Biome Micro-Scenes (Vignettes) + Roadside Furniture Character
# All meshes cast_shadow = SHADOW_CASTING_SETTING_OFF to protect 120–144 FPS Forward+ budget.

var _mat_whitewash: StandardMaterial3D
var _mat_aegean_blue: StandardMaterial3D
var _mat_terracotta: StandardMaterial3D
var _mat_terracotta_lo: StandardMaterial3D
var _mat_timber_dark: StandardMaterial3D
var _mat_timber_mid: StandardMaterial3D
var _mat_barn_red: StandardMaterial3D
var _mat_roof_slate: StandardMaterial3D
var _mat_stone_grey: StandardMaterial3D
var _mat_cream: StandardMaterial3D
var _mat_hay: StandardMaterial3D
var _mat_limestone: StandardMaterial3D
var _mat_chevron_yel: StandardMaterial3D
var _mat_chevron_blk: StandardMaterial3D
var _mat_pole_red: StandardMaterial3D
var _mat_orange_drum: StandardMaterial3D
var _mat_buoy_green: StandardMaterial3D
var _mat_bulb_warm: StandardMaterial3D
var _mat_cable: StandardMaterial3D
var _mat_awning_red: StandardMaterial3D
var _granite_crag_mesh: Mesh = null
var _granite_crag_checked: bool = false
var _initialized: bool = false


func init_materials() -> void:
	if _initialized:
		return
	_initialized = true
	_mat_whitewash = _make_mat(Color(0.95, 0.93, 0.88), 0.90)
	_mat_aegean_blue = _make_mat(Color(0.14, 0.42, 0.72), 0.72)
	_mat_terracotta = _make_mat(Color(0.68, 0.32, 0.18), 0.94)
	_mat_terracotta_lo = _make_mat(Color(0.46, 0.21, 0.13), 0.96)
	_mat_timber_dark = _make_mat(Color(0.26, 0.17, 0.11), 0.92)
	_mat_timber_mid = _make_mat(Color(0.46, 0.31, 0.18), 0.90)
	_mat_barn_red = _make_mat(Color(0.62, 0.17, 0.13), 0.88)
	_mat_roof_slate = _make_mat(Color(0.22, 0.24, 0.27), 0.90)
	_mat_stone_grey = _make_mat(Color(0.50, 0.50, 0.52), 0.94)
	_mat_cream = _make_mat(Color(0.94, 0.90, 0.80), 0.86)
	_mat_hay = _make_mat(Color(0.84, 0.68, 0.28), 0.95)
	_mat_limestone = _make_mat(Color(0.78, 0.73, 0.62), 0.92)
	_mat_chevron_yel = _make_mat(Color(0.98, 0.78, 0.12), 0.52)
	_mat_chevron_blk = _make_mat(Color(0.10, 0.10, 0.11), 0.72)
	_mat_pole_red = _make_mat(Color(0.88, 0.20, 0.16), 0.62)
	_mat_orange_drum = _make_mat(Color(0.96, 0.38, 0.08), 0.48)
	_mat_buoy_green = _make_mat(Color(0.18, 0.62, 0.34), 0.55)
	_mat_cable = _make_mat(Color(0.08, 0.09, 0.10), 0.90)
	_mat_awning_red = _make_mat(Color(0.76, 0.18, 0.16), 0.82)

	_mat_bulb_warm = StandardMaterial3D.new()
	_mat_bulb_warm.albedo_color = Color(1.0, 0.82, 0.42)
	_mat_bulb_warm.emission_enabled = true
	_mat_bulb_warm.emission = Color(1.0, 0.72, 0.28)
	_mat_bulb_warm.emission_energy_multiplier = 3.2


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


func _add_lamp(parent: Node3D, pos: Vector3, col: Color = Color(1.0, 0.68, 0.28), energy: float = 2.4, rng_m: float = 16.0) -> void:
	var omni: OmniLight3D = OmniLight3D.new()
	omni.position = pos
	omni.light_color = col
	omni.light_energy = energy
	omni.omni_range = rng_m
	omni.shadow_enabled = false
	omni.set_meta("base_energy", energy + 0.3)
	omni.add_to_group("dusk_lights")
	parent.add_child(omni)


func _sample_frame(curve: Curve3D, d: float, c_len: float) -> Dictionary:
	var p: Vector3 = curve.sample_baked(clampf(d, 0.0, c_len))
	var p0: Vector3 = curve.sample_baked(maxf(0.0, d - 2.0))
	var p1: Vector3 = curve.sample_baked(minf(c_len, d + 2.0))
	var fwd: Vector3 = Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
	if fwd.length_squared() < 0.0001:
		fwd = Vector3(0.0, 0.0, -1.0)
	fwd = fwd.normalized()
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	return {"pos": p, "fwd": fwd, "right": right, "yaw": atan2(-fwd.x, -fwd.z)}


func _ground_y(pen: GrandTourRules, wp: Vector3, road_y: float, lat: float, hw: float, biome: String) -> float:
	return pen.sample_side_terrain_y(wp.x, wp.z, road_y, lat, hw, biome, false, 0.0)


func build_vignette(parent: Node3D, chunk: Dictionary, pen: GrandTourRules, props: Dictionary) -> void:
	init_materials()
	var v_kind: String = str(chunk.get("vignette_kind", ""))
	if v_kind.is_empty() or v_kind == "departure_station" or v_kind == "service_stop" or v_kind == "viaduct_crossing":
		return
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var hw: float = float(chunk["width"]) * 0.5
	var biome: String = str(chunk["biome"])
	var idx: int = int(chunk["idx"])

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int((pen.world_seed * 6151) ^ (idx * 3571) ^ v_kind.hash())

	var root: Node3D = Node3D.new()
	root.name = "Vignette_" + v_kind
	root.add_to_group("gt_vignettes")
	root.set_meta("vignette_kind", v_kind)
	parent.add_child(root)

	match v_kind:
		"aegean_village_pass":
			_v_aegean_village(root, curve, c_len, hw, biome, pen, props, rng)
		"aegean_cypress_avenue":
			_v_aegean_cypress_avenue(root, curve, c_len, hw, biome, pen, props)
		"aegean_quarry_cove":
			_v_aegean_quarry_cove(root, curve, c_len, hw, biome, pen, props, float(chunk.get("water_side", -1.0)))
		"canyon_slot_gorge":
			_v_canyon_slot_gorge(root, curve, c_len, hw, biome, pen, rng)
		"canyon_ghost_billboard":
			_v_canyon_ghost_billboard(root, curve, c_len, hw, biome, pen)
		"canyon_mesa_buttes":
			_v_canyon_mesa_buttes(root, curve, c_len, hw, biome, pen, rng)
		"woods_covered_bridge":
			_v_woods_covered_bridge(root, curve, c_len, hw)
		"woods_logging_camp":
			_v_woods_logging_camp(root, curve, c_len, hw, biome, pen, props)
		"woods_cathedral_firs":
			_v_woods_cathedral_firs(root, curve, c_len, hw, biome, pen, props, rng)
		"orchard_red_barn":
			_v_orchard_red_barn(root, curve, c_len, hw, biome, pen)
		"orchard_leaf_tunnel":
			_v_orchard_leaf_tunnel(root, curve, c_len, hw, biome, pen, props, rng)
		"orchard_cider_stand":
			_v_orchard_cider_stand(root, curve, c_len, hw, biome, pen)
		"alpine_chevron_hairpins":
			_v_alpine_chevron_hairpins(root, curve, c_len, hw)
		"alpine_stone_chalet_pass":
			_v_alpine_stone_chalet(root, curve, c_len, hw, biome, pen)
		"alpine_granite_overlook":
			_v_alpine_granite_overlook(root, curve, c_len, hw, biome, pen, rng, chunk)
		"lagoon_fishing_stilts":
			_v_lagoon_fishing_stilts(root, curve, c_len, hw, props)
		"lagoon_reed_islets":
			_v_lagoon_reed_islets(root, curve, c_len, hw, props, rng)
		"lagoon_mirror_causeway":
			_v_lagoon_mirror_causeway(root, curve, c_len, hw)
		"aegean_cliff_overlook":
			_v_aegean_cliff_overlook(root, curve, c_len, hw, biome, pen, float(chunk.get("water_side", -1.0)))
		"aegean_dry_creek_arch":
			_v_aegean_dry_creek_arch(root, curve, c_len, hw, biome, pen, rng)
		"canyon_abandoned_gas":
			_v_canyon_abandoned_gas(root, curve, c_len, hw, biome, pen, float(chunk.get("asymmetry", 0.0)), rng)
		"canyon_rock_overhang":
			_v_canyon_rock_overhang(root, curve, c_len, hw, float(chunk.get("asymmetry", 0.0)))
		"canyon_dry_riverbed":
			_v_canyon_dry_riverbed(root, curve, c_len, hw, biome, pen, props, rng)
		"woods_sawmill_yard":
			_v_woods_sawmill_yard(root, curve, c_len, hw, biome, pen, float(chunk.get("asymmetry", 0.0)), props, rng)
		"woods_misty_hollow":
			_v_woods_misty_hollow(root, curve, c_len, hw, biome, pen, props, rng)
		"alpine_snow_shed":
			_v_alpine_snow_shed(root, curve, c_len, hw, float(chunk.get("asymmetry", 0.0)))
		"lagoon_boat_dock":
			_v_lagoon_boat_dock(root, curve, c_len, hw, float(chunk.get("water_side", -1.0)), props)
		"cape_weather_station":
			_v_cape_weather_station(root, curve, c_len, hw, biome, pen, float(chunk.get("water_side", -1.0)))


# --- 1. AEGEAN COAST (3) ---

func _v_aegean_village(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules, props: Dictionary, rng: RandomNumberGenerator) -> void:
	var house_us: Array[float] = [0.30, 0.42, 0.54, 0.64]
	for hi: int in range(house_us.size()):
		var f: Dictionary = _sample_frame(curve, c_len * house_us[hi], c_len)
		var p: Vector3 = f["pos"] as Vector3
		var r: Vector3 = f["right"] as Vector3
		var side: float = 1.0 if (hi % 2 == 0) else -1.0
		var lat: float = side * (hw + rng.randf_range(6.4, 8.2))
		var hp: Vector3 = p + r * lat
		hp.y = _ground_y(pen, hp, p.y, lat, hw, biome) - 0.35
		var house: Node3D = Node3D.new()
		house.position = hp
		house.rotation.y = float(f["yaw"]) + (PI * 0.5 if side > 0.0 else -PI * 0.5)
		root.add_child(house)
		if hi == 1 and props.has("stone_cottage"):
			house.add_child((props["stone_cottage"] as PackedScene).instantiate() as Node3D)
		else:
			var bw: float = rng.randf_range(5.2, 6.8)
			var bh: float = rng.randf_range(4.2, 5.4)
			var bd: float = rng.randf_range(5.4, 7.0)
			_add_box(house, Vector3(bw, bh, bd), Vector3(0.0, bh * 0.5, 0.0), _mat_whitewash)
			# Stone foundation plinth so hillside cottages never overhang steep slopes
			_add_box(house, Vector3(bw + 0.15, 3.6, bd + 0.15), Vector3(0.0, -1.7, 0.0), _mat_limestone)
			_add_box(house, Vector3(bw + 0.35, 0.42, bd + 0.35), Vector3(0.0, bh + 0.12, 0.0), _mat_aegean_blue)
			_add_box(house, Vector3(1.15, 2.2, 0.14), Vector3(0.0, 1.1, bd * 0.5 + 0.04), _mat_aegean_blue)
			_add_box(house, Vector3(0.95, 1.05, 0.14), Vector3(-1.6, 2.6, bd * 0.5 + 0.04), _mat_bulb_warm)
			_add_box(house, Vector3(0.95, 1.05, 0.14), Vector3(1.6, 2.6, bd * 0.5 + 0.04), _mat_aegean_blue)
		_add_lamp(house, Vector3(0.0, 3.0, 3.6), Color(1.0, 0.72, 0.34), 2.2, 15.0)

	# 3 overhead festoon lantern strings crossing the narrow Aegean village lane (clear_h = 6.0m)
	for fu: float in [0.36, 0.48, 0.60]:
		var ff: Dictionary = _sample_frame(curve, c_len * fu, c_len)
		var fp: Vector3 = ff["pos"] as Vector3
		var fr: Vector3 = ff["right"] as Vector3
		var span: float = (hw + 4.8) * 2.0
		var str_root: Node3D = Node3D.new()
		str_root.position = fp
		str_root.rotation.y = float(ff["yaw"])
		root.add_child(str_root)
		for sx: float in [-1.0, 1.0]:
			_add_cyl(str_root, 0.10, 0.13, 6.4, 6, Vector3(sx * (hw + 4.8), 3.1, 0.0), _mat_timber_dark)
		_add_box(str_root, Vector3(span, 0.06, 0.06), Vector3(0.0, 6.05, 0.0), _mat_cable)
		for bi: int in range(5):
			var bx: float = lerpf(-hw * 0.85, hw * 0.85, float(bi) / 4.0)
			_add_box(str_root, Vector3(0.24, 0.28, 0.24), Vector3(bx, 5.82, 0.0), _mat_bulb_warm)
		_add_lamp(str_root, Vector3(0.0, 5.6, 0.0), Color(1.0, 0.76, 0.38), 2.6, 18.0)


func _v_aegean_cypress_avenue(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules, props: Dictionary) -> void:
	if not props.has("tree_cypress"):
		return
	var scene: PackedScene = props["tree_cypress"] as PackedScene
	var d: float = c_len * 0.18
	while d <= c_len * 0.82:
		var f: Dictionary = _sample_frame(curve, d, c_len)
		var p: Vector3 = f["pos"] as Vector3
		var r: Vector3 = f["right"] as Vector3
		for side: float in [-1.0, 1.0]:
			var lat: float = side * (hw + 4.5)
			var tp: Vector3 = p + r * lat
			tp.y = _ground_y(pen, tp, p.y, lat, hw, biome) - 0.18
			if tp.y < GrandTourRules.OCEAN_Y + 0.5:
				continue
			var t: Node3D = scene.instantiate() as Node3D
			t.position = tp
			t.rotation.y = d * 0.37 + side
			t.scale = Vector3(1.15, 1.48, 1.15)
			root.add_child(t)
		d += 18.0


func _v_aegean_quarry_cove(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules, props: Dictionary, water_side: float = -1.0) -> void:
	var f: Dictionary = _sample_frame(curve, c_len * 0.48, c_len)
	var p: Vector3 = f["pos"] as Vector3
	var r: Vector3 = f["right"] as Vector3
	var yaw: float = float(f["yaw"])
	var hill_side: float = -water_side

	var q_pos: Vector3 = p + r * (hill_side * (hw + 6.8))
	q_pos.y = _ground_y(pen, q_pos, p.y, hill_side * (hw + 6.8), hw, biome) - 0.25
	var q_root: Node3D = Node3D.new()
	q_root.position = q_pos
	q_root.rotation.y = yaw
	root.add_child(q_root)
	# Stacked carved pale limestone quarry blocks + timber hoist A-frame
	for bi: int in range(6):
		var col: int = bi % 3
		var row: int = bi / 3
		_add_box(q_root, Vector3(2.2, 1.4, 1.6), Vector3((float(col) - 1.0) * 2.45, 0.7 + float(row) * 1.42, 0.0), _mat_limestone)
	_add_box(q_root, Vector3(0.32, 6.2, 0.32), Vector3(-2.6, 3.0, -3.4), _mat_timber_dark, Vector3(0.0, 0.0, -0.18))
	_add_box(q_root, Vector3(0.32, 6.2, 0.32), Vector3(2.6, 3.0, -3.4), _mat_timber_dark, Vector3(0.0, 0.0, 0.18))
	_add_box(q_root, Vector3(5.8, 0.34, 0.34), Vector3(0.0, 5.8, -3.4), _mat_timber_mid)
	_add_lamp(q_root, Vector3(0.0, 5.2, -3.0), Color(1.0, 0.72, 0.34), 2.0, 14.0)

	if props.has("fishing_boat"):
		var bp: Vector3 = p + r * (water_side * (hw + 6.8))
		bp.y = _ground_y(pen, bp, p.y, water_side * (hw + 6.8), hw, biome) - 0.15
		if bp.y > GrandTourRules.OCEAN_Y + 0.4:
			var boat: Node3D = (props["fishing_boat"] as PackedScene).instantiate() as Node3D
			boat.position = bp
			boat.rotation = Vector3(0.08, yaw + 0.45, 0.16)
			root.add_child(boat)


# --- 2. TERRACOTTA CANYON (3) ---

func _v_canyon_slot_gorge(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules, rng: RandomNumberGenerator) -> void:
	var d: float = c_len * 0.18
	while d <= c_len * 0.80:
		var f: Dictionary = _sample_frame(curve, d, c_len)
		var p: Vector3 = f["pos"] as Vector3
		var r: Vector3 = f["right"] as Vector3
		var yaw: float = float(f["yaw"])
		for side: float in [-1.0, 1.0]:
			var lat: float = side * (hw + rng.randf_range(7.2, 10.2))
			var fp: Vector3 = p + r * lat
			fp.y = _ground_y(pen, fp, p.y, lat, hw, biome) - 2.0
			var fh: float = rng.randf_range(12.0, 21.0)
			_add_box(root, Vector3(rng.randf_range(4.2, 6.2), fh, rng.randf_range(7.5, 11.5)), fp + Vector3(0.0, fh * 0.45, 0.0), _mat_terracotta if int(d) % 2 == 0 else _mat_terracotta_lo, Vector3(0.0, yaw, -side * 0.14))
		# Outer hazard drums on curves
		var dp: Vector3 = p - r * (hw + 1.55)
		dp.y = p.y
		_add_cyl(root, 0.36, 0.36, 1.05, 8, dp + Vector3(0.0, 0.52, 0.0), _mat_orange_drum)
		_add_cyl(root, 0.37, 0.37, 0.24, 8, dp + Vector3(0.0, 0.65, 0.0), _mat_cream)
		d += 28.0


func _v_canyon_ghost_billboard(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules) -> void:
	var f: Dictionary = _sample_frame(curve, c_len * 0.46, c_len)
	var p: Vector3 = f["pos"] as Vector3
	var r: Vector3 = f["right"] as Vector3
	var yaw: float = float(f["yaw"])

	# Weathered 1990s highway billboard
	var bb_pos: Vector3 = p + r * (hw + 7.2)
	bb_pos.y = _ground_y(pen, bb_pos, p.y, hw + 7.2, hw, biome) - 0.3
	var bb: Node3D = Node3D.new()
	bb.position = bb_pos
	bb.rotation.y = yaw - 0.32
	root.add_child(bb)
	_add_box(bb, Vector3(0.32, 6.4, 0.32), Vector3(-2.6, 3.1, 0.0), _mat_timber_dark)
	_add_box(bb, Vector3(0.32, 6.4, 0.32), Vector3(2.6, 3.1, 0.0), _mat_timber_dark)
	_add_box(bb, Vector3(8.2, 3.6, 0.24), Vector3(0.0, 5.1, 0.0), _mat_cream)
	_add_box(bb, Vector3(8.5, 0.26, 0.34), Vector3(0.0, 6.9, 0.0), _mat_terracotta_lo)
	_add_box(bb, Vector3(8.5, 0.26, 0.34), Vector3(0.0, 3.3, 0.0), _mat_terracotta_lo)
	var lbl: Label3D = Label3D.new()
	lbl.text = "ROUTE 94\nLAST WATER 40 MI"
	lbl.font_size = 46
	lbl.position = Vector3(0.0, 5.15, 0.20)
	lbl.modulate = Color(0.56, 0.18, 0.10)
	bb.add_child(lbl)

	# Tall desert timber water tower on opposite side
	var wt_pos: Vector3 = p - r * (hw + 10.5)
	wt_pos.y = _ground_y(pen, wt_pos, p.y, -(hw + 10.5), hw, biome) - 0.4
	var wt: Node3D = Node3D.new()
	wt.position = wt_pos
	root.add_child(wt)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_add_box(wt, Vector3(0.36, 9.5, 0.36), Vector3(sx * 1.9, 4.6, sz * 1.9), _mat_timber_dark, Vector3(-sz * 0.06, 0.0, sx * 0.06))
	_add_cyl(wt, 2.75, 2.75, 4.2, 10, Vector3(0.0, 11.2, 0.0), _mat_timber_mid)
	_add_cyl(wt, 0.25, 3.15, 2.1, 10, Vector3(0.0, 14.3, 0.0), _mat_roof_slate)
	_add_lamp(wt, Vector3(0.0, 9.2, 2.4), Color(1.0, 0.66, 0.28), 2.0, 15.0)


func _v_canyon_mesa_buttes(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules, rng: RandomNumberGenerator) -> void:
	for i: int in range(4):
		var u: float = 0.22 + float(i) * 0.19
		var f: Dictionary = _sample_frame(curve, c_len * u, c_len)
		var p: Vector3 = f["pos"] as Vector3
		var r: Vector3 = f["right"] as Vector3
		var side: float = -1.0 if (i % 2 == 0) else 1.0
		var lat: float = side * rng.randf_range(26.0, 44.0)
		var bp: Vector3 = p + r * lat
		bp.y = _ground_y(pen, bp, p.y, lat, hw, biome) - 3.0
		var h: float = rng.randf_range(18.0, 30.0)
		var b_root: Node3D = Node3D.new()
		b_root.position = bp
		b_root.rotation.y = rng.randf() * TAU
		root.add_child(b_root)
		_add_cyl(b_root, 7.8, 12.2, h * 0.52, 7, Vector3(0.0, h * 0.26, 0.0), _mat_terracotta_lo)
		_add_cyl(b_root, 6.4, 8.2, h * 0.34, 7, Vector3(0.0, h * 0.68, 0.0), _mat_terracotta)
		_add_cyl(b_root, 5.2, 5.8, h * 0.18, 7, Vector3(0.0, h * 0.92, 0.0), _mat_terracotta_lo)


# --- 3. TWIN PEAKS WOODS (3) ---

func _v_woods_covered_bridge(root: Node3D, curve: Curve3D, c_len: float, hw: float) -> void:
	var d_start: float = c_len * 0.28
	var d_end: float = c_len * 0.44
	var segs: int = 8
	var clear_hw: float = hw + 1.0
	var clear_h: float = 5.5
	for i: int in range(segs):
		var d0: float = lerpf(d_start, d_end, float(i) / float(segs))
		var d1: float = lerpf(d_start, d_end, float(i + 1) / float(segs))
		var p0: Vector3 = curve.sample_baked(d0)
		var p1: Vector3 = curve.sample_baked(d1)
		var pm: Vector3 = (p0 + p1) * 0.5
		var sv: Vector3 = p1 - p0
		var slen: float = sv.length() + 0.4
		var fwd: Vector3 = Vector3(sv.x, 0.0, sv.z).normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		var yaw: float = atan2(-fwd.x, -fwd.z)

		var seg_root: Node3D = Node3D.new()
		seg_root.position = pm
		seg_root.rotation.y = yaw
		root.add_child(seg_root)

		# Weathered timber bridge deck overlay (+0.03m)
		_add_box(seg_root, Vector3(hw * 2.0 + 0.4, 0.05, slen), Vector3(0.0, 0.03, 0.0), _mat_timber_mid)

		# Red-painted covered bridge side walls with open window bays & outer collision
		for side: float in [-1.0, 1.0]:
			var wx: float = side * (clear_hw + 0.35)
			var wall_body: StaticBody3D = StaticBody3D.new()
			wall_body.collision_layer = 1
			wall_body.position = Vector3(wx, clear_h * 0.5, 0.0)
			seg_root.add_child(wall_body)
			var wcol: CollisionShape3D = CollisionShape3D.new()
			var wbs: BoxShape3D = BoxShape3D.new()
			wbs.size = Vector3(0.65, clear_h, slen)
			wcol.shape = wbs
			wall_body.add_child(wcol)
			# Lower wainscot + upper frieze + timber window mullions
			_add_box(seg_root, Vector3(0.45, 2.0, slen), Vector3(wx, 1.0, 0.0), _mat_barn_red)
			_add_box(seg_root, Vector3(0.45, 1.4, slen), Vector3(wx, clear_h - 0.7, 0.0), _mat_barn_red)
			_add_box(seg_root, Vector3(0.48, clear_h, 0.55), Vector3(wx, clear_h * 0.5, -slen * 0.45), _mat_cream)

		# Steep pitched dark timber gable roof
		var roof_w: float = clear_hw + 1.8
		_add_box(seg_root, Vector3(roof_w, 0.42, slen), Vector3(-roof_w * 0.42, clear_h + 1.35, 0.0), _mat_roof_slate, Vector3(0.0, 0.0, 0.46))
		_add_box(seg_root, Vector3(roof_w, 0.42, slen), Vector3(roof_w * 0.42, clear_h + 1.35, 0.0), _mat_roof_slate, Vector3(0.0, 0.0, -0.46))

		if i == 2 or i == 5:
			_add_box(seg_root, Vector3(0.32, 0.36, 0.32), Vector3(0.0, clear_h - 0.25, 0.0), _mat_bulb_warm)
			_add_lamp(seg_root, Vector3(0.0, clear_h - 0.55, 0.0), Color(1.0, 0.68, 0.26), 3.0, 18.0)


func _v_woods_logging_camp(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules, props: Dictionary) -> void:
	var f: Dictionary = _sample_frame(curve, c_len * 0.46, c_len)
	var p: Vector3 = f["pos"] as Vector3
	var r: Vector3 = f["right"] as Vector3
	var fwd: Vector3 = f["fwd"] as Vector3
	var yaw: float = float(f["yaw"])

	var camp_p: Vector3 = p + r * (hw + 7.2)
	camp_p.y = _ground_y(pen, camp_p, p.y, hw + 7.2, hw, biome) - 0.25
	var c_root: Node3D = Node3D.new()
	c_root.position = camp_p
	c_root.rotation.y = yaw
	root.add_child(c_root)

	# Overhead timber yard gantry sign (clear beside road pullout)
	_add_box(c_root, Vector3(0.32, 5.2, 0.32), Vector3(-2.4, 2.5, -5.0), _mat_timber_dark)
	_add_box(c_root, Vector3(0.32, 5.2, 0.32), Vector3(2.4, 2.5, -5.0), _mat_timber_dark)
	_add_box(c_root, Vector3(5.6, 1.15, 0.20), Vector3(0.0, 4.9, -5.0), _mat_timber_mid)
	var lbl: Label3D = Label3D.new()
	lbl.text = "TIMBERLINE LOGGING"
	lbl.font_size = 30
	lbl.position = Vector3(0.0, 4.9, -4.84)
	lbl.modulate = Color(1.0, 0.90, 0.68)
	c_root.add_child(lbl)

	if props.has("log_stack"):
		for li: int in range(3):
			var lp: Vector3 = p + r * (hw + 7.5 + float(li % 2) * 3.2) + fwd * (float(li - 1) * 7.5)
			lp.y = _ground_y(pen, lp, p.y, hw + 7.5, hw, biome) - 0.14
			var ls: Node3D = (props["log_stack"] as PackedScene).instantiate() as Node3D
			ls.position = lp
			ls.rotation.y = yaw + 0.18 * float(li)
			root.add_child(ls)
	if props.has("harbor_fish_shed"):
		var sh: Node3D = (props["harbor_fish_shed"] as PackedScene).instantiate() as Node3D
		sh.position = Vector3(2.6, 0.0, 4.0)
		sh.rotation.y = -PI * 0.5
		c_root.add_child(sh)
	_add_lamp(c_root, Vector3(-1.5, 4.0, -3.5), Color(1.0, 0.66, 0.26), 2.8, 18.0)


func _v_woods_cathedral_firs(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules, props: Dictionary, rng: RandomNumberGenerator) -> void:
	var scene: PackedScene = props.get("tree_redwood", props.get("tree_pine", null)) as PackedScene
	if scene == null:
		return
	var d: float = c_len * 0.16
	while d <= c_len * 0.84:
		var f: Dictionary = _sample_frame(curve, d, c_len)
		var p: Vector3 = f["pos"] as Vector3
		var r: Vector3 = f["right"] as Vector3
		for side: float in [-1.0, 1.0]:
			var lat: float = side * (hw + rng.randf_range(5.4, 8.2))
			var tp: Vector3 = p + r * lat
			tp.y = _ground_y(pen, tp, p.y, lat, hw, biome) - 0.32
			var t: Node3D = scene.instantiate() as Node3D
			t.position = tp
			t.rotation.y = rng.randf() * TAU
			var sc: float = rng.randf_range(1.18, 1.56) if props.has("tree_redwood") else rng.randf_range(1.62, 2.08)
			t.scale = Vector3(sc * 0.94, sc * 1.12, sc * 0.94)
			root.add_child(t)
		d += 15.0


# --- 4. AUTUMN ORCHARD (3) ---

func _v_orchard_red_barn(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules) -> void:
	var f: Dictionary = _sample_frame(curve, c_len * 0.46, c_len)
	var p: Vector3 = f["pos"] as Vector3
	var r: Vector3 = f["right"] as Vector3
	var yaw: float = float(f["yaw"])

	var bp: Vector3 = p + r * (hw + 11.2)
	bp.y = _ground_y(pen, bp, p.y, hw + 11.2, hw, biome) - 0.45
	var barn: Node3D = Node3D.new()
	barn.position = bp
	barn.rotation.y = yaw - PI * 0.5
	root.add_child(barn)

	# Red Wooden Gambrel Barn + white cross-braced doors + cylindrical silo + golden hay bales
	_add_box(barn, Vector3(11.0, 6.2, 8.2), Vector3(0.0, 3.1, 0.0), _mat_barn_red)
	_add_box(barn, Vector3(11.5, 0.55, 5.2), Vector3(0.0, 6.7, -2.1), _mat_roof_slate, Vector3(0.46, 0.0, 0.0))
	_add_box(barn, Vector3(11.5, 0.55, 5.2), Vector3(0.0, 6.7, 2.1), _mat_roof_slate, Vector3(-0.46, 0.0, 0.0))
	_add_box(barn, Vector3(3.6, 3.8, 0.16), Vector3(0.0, 1.9, 4.14), _mat_cream)
	_add_box(barn, Vector3(3.0, 3.2, 0.20), Vector3(0.0, 1.9, 4.16), _mat_barn_red)
	_add_box(barn, Vector3(0.22, 4.1, 0.24), Vector3(0.0, 1.9, 4.20), _mat_cream)
	_add_cyl(barn, 2.0, 2.0, 10.6, 10, Vector3(7.8, 5.3, -1.0), _mat_stone_grey)
	_add_cyl(barn, 0.25, 2.35, 1.9, 10, Vector3(7.8, 11.4, -1.0), _mat_roof_slate)
	for hi: int in range(3):
		_add_box(barn, Vector3(2.2, 1.2, 1.3), Vector3(-3.6 + float(hi) * 2.4, 0.6, 6.4), _mat_hay)
	_add_lamp(barn, Vector3(0.0, 4.6, 4.8), Color(1.0, 0.72, 0.34), 2.5, 18.0)

	# Split-rail wooden fence lining the orchard verge
	var fd: float = c_len * 0.28
	while fd <= c_len * 0.68:
		var ff: Dictionary = _sample_frame(curve, fd, c_len)
		var fp: Vector3 = (ff["pos"] as Vector3) + (ff["right"] as Vector3) * (hw + 4.9)
		fp.y = _ground_y(pen, fp, (ff["pos"] as Vector3).y, hw + 4.9, hw, biome) - 0.1
		var sec: Node3D = Node3D.new()
		sec.position = fp
		sec.rotation.y = float(ff["yaw"])
		root.add_child(sec)
		_add_box(sec, Vector3(0.18, 1.35, 0.18), Vector3(0.0, 0.65, -2.5), _mat_timber_mid)
		_add_box(sec, Vector3(0.12, 0.16, 5.2), Vector3(0.0, 0.98, 0.0), _mat_timber_mid)
		_add_box(sec, Vector3(0.12, 0.16, 5.2), Vector3(0.0, 0.52, 0.0), _mat_timber_mid)
		fd += 5.4


func _v_orchard_leaf_tunnel(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules, props: Dictionary, rng: RandomNumberGenerator) -> void:
	var keys: Array[String] = ["tree_autumn_gold", "tree_autumn_rust"]
	if props.has("tree_birch_autumn"):
		keys = ["tree_birch_autumn", "tree_autumn_gold", "tree_autumn_rust"]
	var d: float = c_len * 0.18
	var toggle: int = 0
	while d <= c_len * 0.82:
		var f: Dictionary = _sample_frame(curve, d, c_len)
		var p: Vector3 = f["pos"] as Vector3
		var r: Vector3 = f["right"] as Vector3
		for side: float in [-1.0, 1.0]:
			var sk: String = keys[(toggle + (1 if side > 0.0 else 0)) % keys.size()]
			if not props.has(sk):
				continue
			var lat: float = side * (hw + 4.4)
			var tp: Vector3 = p + r * lat
			tp.y = _ground_y(pen, tp, p.y, lat, hw, biome) - 0.24
			var t: Node3D = (props[sk] as PackedScene).instantiate() as Node3D
			t.position = tp
			t.rotation = Vector3(0.0, rng.randf() * TAU, side * 0.16) # Gentle inward canopy arch!
			var sc: float = rng.randf_range(1.32, 1.64)
			t.scale = Vector3.ONE * sc
			root.add_child(t)
		toggle += 1
		d += 14.0


func _v_orchard_cider_stand(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules) -> void:
	var f: Dictionary = _sample_frame(curve, c_len * 0.48, c_len)
	var p: Vector3 = f["pos"] as Vector3
	var r: Vector3 = f["right"] as Vector3
	var sp: Vector3 = p + r * (hw + 6.4)
	sp.y = _ground_y(pen, sp, p.y, hw + 6.4, hw, biome) - 0.2
	var stand: Node3D = Node3D.new()
	stand.position = sp
	stand.rotation.y = float(f["yaw"]) - PI * 0.5
	root.add_child(stand)
	_add_box(stand, Vector3(5.6, 1.15, 2.6), Vector3(0.0, 0.58, 0.0), _mat_timber_mid)
	_add_box(stand, Vector3(0.18, 2.8, 0.18), Vector3(-2.6, 1.4, -1.1), _mat_timber_dark)
	_add_box(stand, Vector3(0.18, 2.8, 0.18), Vector3(2.6, 1.4, -1.1), _mat_timber_dark)
	_add_box(stand, Vector3(6.2, 0.22, 3.6), Vector3(0.0, 2.85, 0.2), _mat_awning_red, Vector3(0.24, 0.0, 0.0))
	for ci: int in range(3):
		_add_box(stand, Vector3(0.95, 0.55, 0.85), Vector3(-1.5 + float(ci) * 1.5, 1.4, 0.3), _mat_hay)
	var lbl: Label3D = Label3D.new()
	lbl.text = "FRESH APPLES & CIDER"
	lbl.font_size = 28
	lbl.position = Vector3(0.0, 3.25, 1.55)
	lbl.modulate = Color(1.0, 0.94, 0.78)
	stand.add_child(lbl)
	_add_lamp(stand, Vector3(0.0, 2.55, 0.8), Color(1.0, 0.74, 0.36), 2.4, 15.0)


# --- 5. ALPINE PASS (3) ---

func _v_alpine_chevron_hairpins(root: Node3D, curve: Curve3D, c_len: float, hw: float) -> void:
	var d: float = c_len * 0.12
	while d <= c_len * 0.88:
		var f: Dictionary = _sample_frame(curve, d, c_len)
		var p: Vector3 = f["pos"] as Vector3
		var r: Vector3 = f["right"] as Vector3
		var yaw: float = float(f["yaw"])
		# Outer yellow/black >>> Chevron warning marker
		var cp: Vector3 = p - r * (hw + 1.55)
		var ch_root: Node3D = Node3D.new()
		ch_root.position = cp
		ch_root.rotation.y = yaw
		root.add_child(ch_root)
		_add_box(ch_root, Vector3(0.10, 1.65, 0.10), Vector3(0.0, 0.82, 0.0), _mat_chevron_blk)
		_add_box(ch_root, Vector3(0.95, 0.82, 0.08), Vector3(0.0, 1.42, 0.0), _mat_chevron_yel)
		var lbl: Label3D = Label3D.new()
		lbl.text = ">>>"
		lbl.font_size = 42
		lbl.position = Vector3(0.0, 1.42, 0.06)
		lbl.modulate = Color(0.08, 0.08, 0.09)
		ch_root.add_child(lbl)
		var lbl_back: Label3D = Label3D.new()
		lbl_back.text = ">>>"
		lbl_back.font_size = 42
		lbl_back.position = Vector3(0.0, 1.42, -0.06)
		lbl_back.rotation.y = PI
		lbl_back.modulate = Color(0.08, 0.08, 0.09)
		ch_root.add_child(lbl_back)
		# Red/white Alpine snow-depth pole on opposite verge
		var sp: Vector3 = p + r * (hw + 1.55)
		_add_cyl(root, 0.06, 0.06, 2.35, 6, sp + Vector3(0.0, 1.18, 0.0), _mat_pole_red)
		_add_cyl(root, 0.065, 0.065, 0.42, 6, sp + Vector3(0.0, 2.1, 0.0), _mat_cream)
		d += 18.0


func _v_alpine_stone_chalet(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules) -> void:
	var f: Dictionary = _sample_frame(curve, c_len * 0.48, c_len)
	var p: Vector3 = f["pos"] as Vector3
	var r: Vector3 = f["right"] as Vector3
	var yaw: float = float(f["yaw"])
	var cp: Vector3 = p + r * (hw + 9.2)
	cp.y = _ground_y(pen, cp, p.y, hw + 9.2, hw, biome) - 0.5
	var chal: Node3D = Node3D.new()
	chal.position = cp
	chal.rotation.y = yaw - PI * 0.5
	root.add_child(chal)
	_add_box(chal, Vector3(7.6, 2.6, 6.2), Vector3(0.0, 1.3, 0.0), _mat_stone_grey)
	_add_box(chal, Vector3(8.0, 2.5, 6.6), Vector3(0.0, 3.85, 0.0), _mat_timber_dark)
	_add_box(chal, Vector3(9.4, 0.42, 4.8), Vector3(0.0, 5.7, -1.8), _mat_roof_slate, Vector3(0.55, 0.0, 0.0))
	_add_box(chal, Vector3(9.4, 0.42, 4.8), Vector3(0.0, 5.7, 1.8), _mat_roof_slate, Vector3(-0.55, 0.0, 0.0))
	_add_box(chal, Vector3(1.1, 1.0, 0.14), Vector3(-1.8, 3.8, 3.32), _mat_bulb_warm)
	_add_box(chal, Vector3(1.1, 1.0, 0.14), Vector3(1.8, 3.8, 3.32), _mat_bulb_warm)
	_add_lamp(chal, Vector3(0.0, 2.8, 4.2), Color(1.0, 0.72, 0.34), 2.8, 18.0)

	# Altitude signpost near road
	var sp: Vector3 = p + r * (hw + 2.4)
	var sign_n: Node3D = Node3D.new()
	sign_n.position = sp
	sign_n.rotation.y = yaw
	root.add_child(sign_n)
	_add_box(sign_n, Vector3(0.14, 2.4, 0.14), Vector3(0.0, 1.2, 0.0), _mat_timber_dark)
	_add_box(sign_n, Vector3(3.0, 0.78, 0.10), Vector3(0.0, 2.2, 0.0), _mat_timber_mid)
	var lbl: Label3D = Label3D.new()
	lbl.text = "ALPINE PASS • ELEV. 1420M"
	lbl.font_size = 24
	lbl.position = Vector3(0.0, 2.2, 0.08)
	lbl.modulate = Color(1.0, 0.94, 0.80)
	sign_n.add_child(lbl)


func _get_granite_crag_mesh() -> Mesh:
	if _granite_crag_checked:
		return _granite_crag_mesh
	_granite_crag_checked = true
	const CRAG_PATH: String = "res://assets/models/rock_alpine_granite_crag.glb"
	if not ResourceLoader.exists(CRAG_PATH):
		return null
	var ps: PackedScene = load(CRAG_PATH) as PackedScene
	if ps == null:
		return null
	var inst: Node = ps.instantiate()
	if inst == null:
		return null
	var mi: MeshInstance3D = inst.find_child("*", true, false) as MeshInstance3D
	if mi == null and inst is MeshInstance3D:
		mi = inst as MeshInstance3D
	if mi == null:
		for c: Node in inst.find_children("*", "MeshInstance3D", true, false):
			mi = c as MeshInstance3D
			if mi != null:
				break
	if mi != null and mi.mesh != null:
		var dup: Mesh = mi.mesh.duplicate(true) as Mesh
		for si: int in range(dup.get_surface_count()):
			var sm: Material = dup.surface_get_material(si)
			if sm is BaseMaterial3D:
				var bmat: BaseMaterial3D = sm as BaseMaterial3D
				bmat.vertex_color_use_as_albedo = true
				bmat.roughness = maxf(bmat.roughness, 0.88)
		_granite_crag_mesh = dup
	inst.free()
	return _granite_crag_mesh


func _v_alpine_granite_overlook(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules, rng: RandomNumberGenerator, chunk: Dictionary = {}) -> void:
	var crag_mesh: Mesh = _get_granite_crag_mesh()
	var stop_info: Dictionary = chunk.get("stop", {}) as Dictionary
	var has_stop: bool = not stop_info.is_empty()
	var stop_dist: float = float(stop_info.get("dist_m", -999.0))
	var pullout_dists: Array[float] = []
	for hz_v: Variant in (chunk.get("hazards", []) as Array):
		var hz: Dictionary = hz_v as Dictionary
		if str(hz.get("kind", "")) == "scenic_pullout":
			pullout_dists.append(float(hz.get("dist_m", -999.0)))

	for i: int in range(6):
		var d: float = lerpf(c_len * 0.22, c_len * 0.78, float(i) / 5.0)
		if has_stop and absf(d - stop_dist) < 14.0:
			continue
		var f: Dictionary = _sample_frame(curve, d, c_len)
		var p: Vector3 = f["pos"] as Vector3
		var r: Vector3 = f["right"] as Vector3
		var side: float = 1.0 if (i % 2 == 0) else -1.0
		var lat: float = side * (hw + rng.randf_range(8.5, 14.5))
		var rp: Vector3 = p + r * lat
		var too_close: bool = false
		for pd: float in pullout_dists:
			if absf(d - pd) < 14.0:
				too_close = true
				break
		if too_close:
			continue
		rp.y = _ground_y(pen, rp, p.y, lat, hw, biome) - 1.2
		if crag_mesh != null:
			var mi: MeshInstance3D = MeshInstance3D.new()
			mi.mesh = crag_mesh
			mi.position = rp
			var sc_h: float = rng.randf_range(1.45, 2.25)
			var sc_v: float = rng.randf_range(1.30, 2.10)
			mi.scale = Vector3(sc_h, sc_v, sc_h * rng.randf_range(0.88, 1.14))
			mi.rotation = Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, rng.randf_range(-0.08, 0.08))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
		else:
			var rh: float = rng.randf_range(6.5, 11.0)
			_add_box(root, Vector3(4.2, rh, 5.4), rp + Vector3(0.0, rh * 0.4, 0.0), _mat_stone_grey, Vector3(0.0, float(f["yaw"]), side * 0.16))


# --- 6. COASTAL LAGOON (3) ---

func _v_lagoon_fishing_stilts(root: Node3D, curve: Curve3D, c_len: float, hw: float, props: Dictionary) -> void:
	for hi: int in range(3):
		var u: float = 0.28 + float(hi) * 0.22
		var f: Dictionary = _sample_frame(curve, c_len * u, c_len)
		var p: Vector3 = f["pos"] as Vector3
		var r: Vector3 = f["right"] as Vector3
		var side: float = -1.0 if (hi % 2 == 0) else 1.0
		var hp: Vector3 = p + r * (side * (hw + 12.5))
		hp.y = GrandTourRules.OCEAN_Y + 0.5
		var hut: Node3D = Node3D.new()
		hut.position = hp
		hut.rotation.y = float(f["yaw"]) + (0.0 if side < 0.0 else PI)
		root.add_child(hut)
		for sx: float in [-2.6, 2.6]:
			for sz: float in [-2.6, 2.6]:
				_add_cyl(hut, 0.22, 0.25, 4.8, 6, Vector3(sx, 0.5, sz), _mat_timber_dark)
		_add_box(hut, Vector3(7.2, 0.34, 7.2), Vector3(0.0, 2.8, 0.0), _mat_timber_mid)
		_add_box(hut, Vector3(4.4, 3.0, 4.4), Vector3(0.0, 4.45, 0.0), _mat_cream)
		_add_box(hut, Vector3(5.2, 0.32, 3.2), Vector3(0.0, 6.45, -1.2), _mat_barn_red, Vector3(0.45, 0.0, 0.0))
		_add_box(hut, Vector3(5.2, 0.32, 3.2), Vector3(0.0, 6.45, 1.2), _mat_barn_red, Vector3(-0.45, 0.0, 0.0))
		_add_box(hut, Vector3(1.1, 0.9, 0.14), Vector3(2.22, 4.6, 0.0), _mat_bulb_warm)
		_add_lamp(hut, Vector3(2.8, 4.2, 0.0), Color(1.0, 0.72, 0.34), 2.5, 18.0)

		if hi < 2 and props.has("fishing_boat"):
			var boat: Node3D = (props["fishing_boat"] as PackedScene).instantiate() as Node3D
			boat.position = hp + r * (side * 6.5) + Vector3(0.0, -0.35, 3.5)
			boat.rotation.y = 0.4 + float(hi) * 0.8
			root.add_child(boat)


func _v_lagoon_reed_islets(root: Node3D, curve: Curve3D, c_len: float, hw: float, _props: Dictionary, rng: RandomNumberGenerator) -> void:
	var d: float = c_len * 0.16
	while d <= c_len * 0.84:
		var f: Dictionary = _sample_frame(curve, d, c_len)
		var p: Vector3 = f["pos"] as Vector3
		var r: Vector3 = f["right"] as Vector3
		var side: float = -1.0 if (int(d) % 2 == 0) else 1.0
		var mp: Vector3 = p + r * (side * rng.randf_range(hw + 7.5, hw + 18.0))
		mp.y = GrandTourRules.OCEAN_Y
		# Clustered weathered mooring pilings rising out of glassy water
		for pi: int in range(3):
			var off: Vector3 = Vector3(rng.randf_range(-0.9, 0.9), 0.9 + rng.randf_range(0.0, 1.0), rng.randf_range(-0.9, 0.9))
			_add_cyl(root, 0.18, 0.22, 3.6, 6, mp + off, _mat_timber_dark, Vector3(rng.randf_range(-0.12, 0.12), 0.0, rng.randf_range(-0.12, 0.12)))
		# Floating channel buoy
		var bp: Vector3 = p - r * (side * (hw + 12.0))
		bp.y = GrandTourRules.OCEAN_Y + 0.55
		_add_cyl(root, 0.45, 0.65, 1.35, 7, bp, _mat_pole_red if side < 0.0 else _mat_buoy_green)
		_add_box(root, Vector3(0.24, 0.24, 0.24), bp + Vector3(0.0, 0.85, 0.0), _mat_bulb_warm)
		d += 32.0


func _v_lagoon_mirror_causeway(root: Node3D, curve: Curve3D, c_len: float, hw: float) -> void:
	var d: float = c_len * 0.10
	while d <= c_len * 0.90:
		var f: Dictionary = _sample_frame(curve, d, c_len)
		var p: Vector3 = f["pos"] as Vector3
		var r: Vector3 = f["right"] as Vector3
		for side: float in [-1.0, 1.0]:
			var bp: Vector3 = p + r * (side * (hw + 1.45))
			_add_box(root, Vector3(0.16, 0.95, 0.16), bp + Vector3(0.0, 0.47, 0.0), _mat_whitewash)
			_add_box(root, Vector3(0.20, 0.16, 0.20), bp + Vector3(0.0, 0.96, 0.0), _mat_bulb_warm)
		d += 20.0


# --- PACK 15B: LEG 1 & LEG 2 SUB-ZONE VIGNETTES (5) ---

func _v_aegean_cliff_overlook(root: Node3D, curve: Curve3D, c_len: float, hw: float, _biome: String, _pen: GrandTourRules, water_side: float) -> void:
	var f: Dictionary = _sample_frame(curve, c_len * 0.48, c_len)
	var p: Vector3 = f["pos"] as Vector3
	var r: Vector3 = f["right"] as Vector3
	var yaw: float = float(f["yaw"])

	var plaza: Node3D = Node3D.new()
	plaza.position = p + r * (water_side * (hw + 6.4))
	plaza.rotation.y = yaw
	root.add_child(plaza)

	# Cantilevered stone viewing terrace plunging down coastal cliff
	_add_box(plaza, Vector3(12.0, 0.45, 16.0), Vector3(0.0, -0.18, 0.0), _mat_limestone)
	_add_box(plaza, Vector3(11.6, 14.0, 15.6), Vector3(0.0, -7.25, 0.0), _mat_stone_grey)
	# Low sea-facing stone parapet + ends
	_add_box(plaza, Vector3(0.55, 1.05, 16.0), Vector3(water_side * 5.7, 0.52, 0.0), _mat_whitewash)
	for ez: float in [-7.7, 7.7]:
		_add_box(plaza, Vector3(11.6, 1.05, 0.55), Vector3(0.0, 0.52, ez), _mat_whitewash)

	# Tiny iconic whitewashed blue-domed coastal chapel shrine
	var chapel: Node3D = Node3D.new()
	chapel.position = Vector3(water_side * 2.1, 0.04, -3.2)
	plaza.add_child(chapel)
	_add_box(chapel, Vector3(3.2, 2.8, 3.2), Vector3(0.0, 1.4, 0.0), _mat_whitewash)
	_add_box(chapel, Vector3(3.4, 0.25, 3.4), Vector3(0.0, 2.85, 0.0), _mat_aegean_blue)
	_add_cyl(chapel, 0.35, 1.35, 1.35, 10, Vector3(0.0, 3.6, 0.0), _mat_aegean_blue)
	_add_box(chapel, Vector3(0.16, 0.95, 0.16), Vector3(0.0, 4.55, 0.0), _mat_whitewash)
	_add_box(chapel, Vector3(0.62, 0.16, 0.16), Vector3(0.0, 4.65, 0.0), _mat_whitewash)
	_add_box(chapel, Vector3(0.14, 1.65, 0.92), Vector3(-water_side * 1.62, 0.85, 0.0), _mat_aegean_blue)
	_add_box(chapel, Vector3(0.14, 0.65, 0.55), Vector3(0.0, 1.55, 1.62), _mat_bulb_warm)
	_add_lamp(chapel, Vector3(-water_side * 2.1, 2.2, 0.0), Color(1.0, 0.74, 0.36), 2.8, 18.0)

	# Weathered outlook bench
	_add_box(plaza, Vector3(0.62, 0.48, 2.2), Vector3(water_side * 4.4, 0.28, 3.2), _mat_timber_mid)

	# Yellow/black cliff-edge chevron reflectors curving along outside shoulder
	for ci: int in range(7):
		var cd: float = lerpf(c_len * 0.28, c_len * 0.72, float(ci) / 6.0)
		var cf: Dictionary = _sample_frame(curve, cd, c_len)
		var cp: Vector3 = (cf["pos"] as Vector3) + (cf["right"] as Vector3) * (water_side * (hw + 1.45))
		var post: Node3D = Node3D.new()
		post.position = cp
		post.rotation.y = float(cf["yaw"])
		root.add_child(post)
		_add_box(post, Vector3(0.12, 1.05, 0.12), Vector3(0.0, 0.52, 0.0), _mat_timber_dark)
		_add_box(post, Vector3(0.75, 0.65, 0.08), Vector3(0.0, 1.25, 0.0), _mat_chevron_yel)
		_add_box(post, Vector3(0.24, 0.66, 0.095), Vector3(0.0, 1.25, 0.0), _mat_chevron_blk)


func _v_aegean_dry_creek_arch(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules, rng: RandomNumberGenerator) -> void:
	var f: Dictionary = _sample_frame(curve, c_len * 0.50, c_len)
	var p: Vector3 = f["pos"] as Vector3
	var r: Vector3 = f["right"] as Vector3
	var yaw: float = float(f["yaw"])

	var cull: Node3D = Node3D.new()
	cull.position = p
	cull.rotation.y = yaw
	root.add_child(cull)

	# Weathered limestone dry-creek culvert wing-walls flanking BOTH road edges
	for side: float in [-1.0, 1.0]:
		var wx: float = side * (hw + 1.35)
		_add_box(cull, Vector3(0.85, 1.65, 9.8), Vector3(wx, 0.55, 0.0), _mat_limestone)
		_add_box(cull, Vector3(1.15, 0.34, 10.4), Vector3(wx, 1.42, 0.0), _mat_stone_grey)
		_add_box(cull, Vector3(0.95, 3.2, 5.2), Vector3(wx + side * 0.25, -1.65, 0.0), _mat_stone_grey)
	# Dry cobble wash bed running out past shoulder
	for si: int in range(6):
		var lat_s: float = (-1.0 if si % 2 == 0 else 1.0) * (hw + 3.2 + float(si % 3) * 2.4)
		var sp: Vector3 = p + r * lat_s
		var sy: float = _ground_y(pen, sp, p.y, lat_s, hw, biome)
		_add_cyl(root, 0.55, 0.72, 0.48, 6, Vector3(sp.x, sy + 0.05, sp.z), _mat_limestone)

	# Ruined roofless stone olive-press wall + terracotta amphorae on hillside
	var rside: float = 1.0 if rng.randf() >= 0.5 else -1.0
	var rlat: float = rside * (hw + 11.5)
	var rp: Vector3 = p + r * rlat
	rp.y = _ground_y(pen, rp, p.y, rlat, hw, biome) - 0.35
	var ruin: Node3D = Node3D.new()
	ruin.position = rp
	ruin.rotation.y = yaw + rside * 0.22
	root.add_child(ruin)
	_add_box(ruin, Vector3(6.8, 3.1, 0.75), Vector3(0.0, 1.55, -2.8), _mat_limestone)
	_add_box(ruin, Vector3(0.75, 2.3, 5.6), Vector3(-3.0, 1.15, 0.0), _mat_limestone)
	_add_box(ruin, Vector3(0.75, 1.9, 4.2), Vector3(3.0, 0.95, -0.7), _mat_limestone)
	_add_box(ruin, Vector3(7.2, 2.2, 6.2), Vector3(0.0, -1.05, -0.2), _mat_stone_grey)
	for ai: int in range(3):
		_add_cyl(ruin, 0.22, 0.32, 0.92, 7, Vector3(-1.5 + float(ai) * 1.1, 0.46, -1.4), _mat_terracotta)
	_add_lamp(ruin, Vector3(0.0, 2.5, -1.0), Color(1.0, 0.72, 0.34), 2.2, 16.0)


func _v_canyon_abandoned_gas(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules, asym: float, rng: RandomNumberGenerator) -> void:
	var f: Dictionary = _sample_frame(curve, c_len * 0.48, c_len)
	var p: Vector3 = f["pos"] as Vector3
	var r: Vector3 = f["right"] as Vector3
	var yaw: float = float(f["yaw"])
	var side: float = -1.0 if asym > 0.1 else 1.0
	var lat: float = side * (hw + 10.5)
	var sp: Vector3 = p + r * lat
	sp.y = minf(p.y - 0.05, _ground_y(pen, sp, p.y, lat, hw, biome))

	var st: Node3D = Node3D.new()
	st.position = sp
	st.rotation.y = yaw + (PI * 0.5 if side > 0.0 else -PI * 0.5)
	root.add_child(st)

	var mat_rust_roof: StandardMaterial3D = _make_mat(Color(0.56, 0.28, 0.18), 0.90)
	var mat_faded_conc: StandardMaterial3D = _make_mat(Color(0.68, 0.63, 0.54), 0.94)
	var mat_rust_steel: StandardMaterial3D = _make_mat(Color(0.36, 0.26, 0.21), 0.85)

	# Concrete desert pad + plinth
	_add_box(st, Vector3(14.0, 0.34, 18.0), Vector3(0.0, -0.17, 0.0), mat_faded_conc)
	_add_box(st, Vector3(13.6, 4.2, 17.6), Vector3(0.0, -2.35, 0.0), _mat_terracotta_lo)

	# Flat-roof filling canopy on 4 slender steel posts
	for px: float in [-4.0, 4.0]:
		for pz: float in [-4.8, 4.8]:
			_add_cyl(st, 0.14, 0.16, 4.5, 6, Vector3(px, 2.25, pz), mat_rust_steel)
	_add_box(st, Vector3(9.4, 0.65, 11.4), Vector3(0.0, 4.65, 0.0), mat_rust_roof)
	_add_box(st, Vector3(9.6, 0.24, 11.6), Vector3(0.0, 4.98, 0.0), _mat_cream)

	# 2 derelict retro fuel pumps
	for pz_pump: float in [-2.0, 2.0]:
		_add_box(st, Vector3(0.75, 1.85, 0.68), Vector3(0.0, 0.92, pz_pump), _mat_pole_red)
		_add_box(st, Vector3(0.80, 0.42, 0.50), Vector3(0.0, 1.48, pz_pump), _mat_cream)

	# Tilted rusty desert sign tower ("LAST GAS — 94 MI")
	var tower: Node3D = Node3D.new()
	tower.position = Vector3(-5.2, 0.0, 6.2)
	tower.rotation = Vector3(0.0, 0.18, 0.09)
	st.add_child(tower)
	_add_cyl(tower, 0.18, 0.22, 4.8, 6, Vector3(0.0, 2.4, 0.0), mat_rust_steel)
	_add_box(tower, Vector3(3.2, 1.45, 0.22), Vector3(0.0, 5.4, 0.0), mat_rust_roof)
	for sz: float in [0.13, -0.13]:
		var lbl: Label3D = Label3D.new()
		lbl.text = "LAST GAS\n94 MI"
		lbl.font_size = 38
		lbl.pixel_size = 0.0072
		lbl.outline_size = 6
		lbl.position = Vector3(0.0, 5.4, sz)
		if sz < 0.0:
			lbl.rotation.y = PI
		lbl.modulate = Color(1.0, 0.88, 0.58)
		tower.add_child(lbl)

	# Rusted oil drums + free RoadsideSalvage pickup!
	for di: int in range(3):
		_add_cyl(st, 0.34, 0.34, 0.96, 8, Vector3(3.4 + float(di % 2) * 0.85, 0.48, -6.5 + float(di) * 0.9), _mat_orange_drum if di == 1 else mat_rust_steel)
	var salv_script: Script = load("res://scripts/world/roadside_salvage.gd") as Script
	if salv_script != null:
		var salv: StaticBody3D = salv_script.new() as StaticBody3D
		salv.set("salvage_kind", "fuel_stash" if rng.randf() < 0.65 else "cash_tin")
		salv.position = Vector3(-1.8, 0.06, 0.2)
		st.add_child(salv)
	_add_lamp(st, Vector3(0.0, 3.9, 0.0), Color(1.0, 0.62, 0.26), 2.4, 18.0)


func _v_canyon_rock_overhang(root: Node3D, curve: Curve3D, c_len: float, hw: float, asym: float) -> void:
	var rock_side: float = 1.0 if asym >= 0.0 else -1.0
	var segs: int = 6
	for i: int in range(segs):
		var u: float = float(i) / float(segs - 1)
		var d: float = lerpf(c_len * 0.42, c_len * 0.60, u)
		var f: Dictionary = _sample_frame(curve, d, c_len)
		var p: Vector3 = f["pos"] as Vector3
		var yaw: float = float(f["yaw"])
		var holder: Node3D = Node3D.new()
		holder.position = p
		holder.rotation.y = yaw
		root.add_child(holder)

		var end_taper: float = sin(u * PI) # thick in middle, tapers at ends
		var j_yaw: float = sin(float(i) * 1.9) * 0.09
		var buttress_r: float = 3.8 + end_taper * 1.2
		# Tapered faceted sandstone buttress anchored cleanly behind outer shoulder (never touches road)
		_add_cyl(holder, buttress_r * 0.85, buttress_r * 1.12, 14.5 + end_taper * 2.5, 6, Vector3(rock_side * (hw + 8.2), 6.2, 0.0), _mat_terracotta_lo, Vector3(0.03, j_yaw, -rock_side * 0.08))
		# Continuous layered sandstone shelf curving naturally over the shoulder (clear height >= 7.6m)
		var ledge_w: float = 8.4 + end_taper * 3.6
		var ledge_x: float = rock_side * (hw + 5.2 - end_taper * 2.6)
		_add_cyl(holder, ledge_w * 0.56, ledge_w * 0.66, 12.2, 6, Vector3(ledge_x, 9.4 + end_taper * 0.5, 0.0), _mat_terracotta, Vector3(PI * 0.5, j_yaw * 0.5, rock_side * 0.22))
		# Upper stepped strata crown blending upward into cliff wall
		_add_cyl(holder, ledge_w * 0.52, ledge_w * 0.72, 13.4, 5, Vector3(ledge_x + rock_side * 2.8, 12.4 + end_taper * 0.7, 0.0), _mat_terracotta_lo, Vector3(PI * 0.5, -j_yaw * 0.4, rock_side * 0.12))
		# Low shoulder scree rock bank clearly off asphalt
		_add_cyl(holder, 1.1, 1.9, 1.4, 5, Vector3(rock_side * (hw + 3.2), 0.2, 0.0), _mat_terracotta_lo, Vector3(0.08, j_yaw * 1.4, -rock_side * 0.18))
		if i == 1 or i == 4:
			_add_lamp(holder, Vector3(rock_side * (hw * 0.35), 6.8, 0.0), Color(1.0, 0.64, 0.24), 2.8, 18.0)


func _v_canyon_dry_riverbed(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules, props: Dictionary, rng: RandomNumberGenerator) -> void:
	var f: Dictionary = _sample_frame(curve, c_len * 0.50, c_len)
	var p: Vector3 = f["pos"] as Vector3
	var r: Vector3 = f["right"] as Vector3
	var yaw: float = float(f["yaw"])

	# Weathered timber flood-warning gauge posts on both shoulders
	for side: float in [-1.0, 1.0]:
		var gp: Vector3 = p + r * (side * (hw + 1.55))
		var post: Node3D = Node3D.new()
		post.position = gp
		post.rotation.y = yaw
		root.add_child(post)
		_add_box(post, Vector3(0.16, 1.75, 0.16), Vector3(0.0, 0.87, 0.0), _mat_timber_mid)
		_add_box(post, Vector3(0.22, 0.24, 0.22), Vector3(0.0, 1.4, 0.0), _mat_pole_red)
		if side > 0.0:
			_add_box(post, Vector3(2.35, 0.92, 0.08), Vector3(0.0, 2.25, 0.0), _mat_chevron_yel)
			for sz: float in [0.06, -0.06]:
				var lbl: Label3D = Label3D.new()
				lbl.text = "FLASH FLOOD\nDRY WASH"
				lbl.font_size = 32
				lbl.pixel_size = 0.0068
				lbl.outline_size = 4
				lbl.position = Vector3(0.0, 2.25, sz)
				if sz < 0.0:
					lbl.rotation.y = PI
				lbl.modulate = Color(0.12, 0.09, 0.06)
				post.add_child(lbl)

	# Bleached driftwood logs & rounded sandstone boulders scattered along sandy banks
	var mat_drift: StandardMaterial3D = _make_mat(Color(0.68, 0.62, 0.52), 0.95)
	var b_scene: PackedScene = props.get("boulder", null) as PackedScene
	var j_scene: PackedScene = props.get("tree_desert_juniper", null) as PackedScene
	for i: int in range(8):
		var side_b: float = -1.0 if i % 2 == 0 else 1.0
		var lat_b: float = side_b * rng.randf_range(hw + 3.8, hw + 13.5)
		var df: Dictionary = _sample_frame(curve, c_len * rng.randf_range(0.42, 0.58), c_len)
		var bp: Vector3 = (df["pos"] as Vector3) + (df["right"] as Vector3) * lat_b
		bp.y = _ground_y(pen, bp, (df["pos"] as Vector3).y, lat_b, hw, biome)
		if i < 3:
			_add_cyl(root, 0.22, 0.28, 3.8, 6, bp + Vector3(0.0, 0.18, 0.0), mat_drift, Vector3(0.06, rng.randf() * TAU, PI * 0.5))
		elif b_scene != null:
			var bmi: Node3D = b_scene.instantiate() as Node3D
			bmi.position = bp + Vector3(0.0, -0.22, 0.0)
			bmi.rotation.y = rng.randf() * TAU
			bmi.scale = Vector3.ONE * rng.randf_range(0.65, 1.35)
			root.add_child(bmi)
		if i < 3 and j_scene != null:
			var jp: Vector3 = bp + (df["right"] as Vector3) * (side_b * 3.4)
			jp.y = _ground_y(pen, jp, (df["pos"] as Vector3).y, lat_b + side_b * 3.4, hw, biome) - 0.30
			var jmi: Node3D = j_scene.instantiate() as Node3D
			jmi.position = jp
			jmi.rotation.y = rng.randf() * TAU
			root.add_child(jmi)


# --- PACK 15C: LEGS 3-5 SUB-ZONE VIGNETTES (5) ---

func _v_woods_sawmill_yard(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules, asym: float, _props: Dictionary, rng: RandomNumberGenerator) -> void:
	var f: Dictionary = _sample_frame(curve, c_len * 0.48, c_len)
	var p: Vector3 = f["pos"] as Vector3
	var r: Vector3 = f["right"] as Vector3
	var yaw: float = float(f["yaw"])
	var side: float = -1.0 if asym > 0.1 else 1.0
	var lat: float = side * (hw + 12.8)
	var sp: Vector3 = p + r * lat
	sp.y = _ground_y(pen, sp, p.y, lat, hw, biome) - 0.15

	var yd: Node3D = Node3D.new()
	yd.position = sp
	yd.rotation.y = yaw + (PI * 0.5 if side > 0.0 else -PI * 0.5)
	root.add_child(yd)

	var mat_bark: StandardMaterial3D = _make_mat(Color(0.32, 0.21, 0.13), 0.94)
	var mat_cut_wood: StandardMaterial3D = _make_mat(Color(0.76, 0.58, 0.34), 0.88)
	var mat_metal: StandardMaterial3D = _make_mat(Color(0.68, 0.71, 0.74), 0.36)
	var mat_pad: StandardMaterial3D = _make_mat(Color(0.38, 0.31, 0.22), 0.96)

	# Compacted sawdust yard pad + deep stone/timber retaining plinth (never overhangs steep forest slopes)
	_add_box(yd, Vector3(13.8, 0.36, 17.6), Vector3(0.0, -0.18, 0.0), mat_pad)
	_add_box(yd, Vector3(13.4, 8.8, 17.2), Vector3(0.0, -4.65, 0.0), _mat_stone_grey)

	# Open-sided heavy timber sawmill shed
	for px: float in [-3.4, 3.4]:
		for pz: float in [-4.8, 4.8]:
			_add_box(yd, Vector3(0.38, 4.4, 0.38), Vector3(px, 2.2, pz), _mat_timber_dark)
	_add_box(yd, Vector3(8.6, 0.32, 11.4), Vector3(0.0, 4.55, 0.0), _mat_roof_slate, Vector3(0.0, 0.0, 0.10))
	_add_box(yd, Vector3(8.2, 0.24, 0.32), Vector3(0.0, 4.25, 5.2), _mat_timber_mid)

	# Saw bench + circular steel blade
	_add_box(yd, Vector3(1.5, 0.92, 5.2), Vector3(-0.4, 0.46, 0.0), _mat_timber_mid)
	_add_cyl(yd, 0.62, 0.62, 0.08, 12, Vector3(-0.4, 1.05, 0.2), mat_metal, Vector3(0.0, 0.0, PI * 0.5))
	_add_cyl(yd, 0.28, 0.30, 3.6, 7, Vector3(-0.4, 1.18, -0.8), mat_bark, Vector3(PI * 0.5, 0.0, 0.0))

	# Twin stacked timber log bunks
	for bk_i: int in range(2):
		var bz: float = -7.0 if bk_i == 0 else 6.8
		for row: int in range(2):
			var count_r: int = 3 - row
			for li: int in range(count_r):
				var lx: float = (float(li) - float(count_r - 1) * 0.5) * 0.68 + 1.8
				var ly: float = 0.34 + float(row) * 0.56
				_add_cyl(yd, 0.30, 0.32, 4.6, 7, Vector3(lx, ly, bz), mat_bark, Vector3(0.0, 0.0, PI * 0.5))
				_add_cyl(yd, 0.27, 0.27, 4.64, 7, Vector3(lx, ly, bz), mat_cut_wood, Vector3(0.0, 0.0, PI * 0.5))

	# Double-sided fascia sign facing the road (along +X / -X depending on road side)
	var fascia_z: float = 5.5
	_add_box(yd, Vector3(5.6, 1.05, 0.16), Vector3(0.0, 5.15, fascia_z), _mat_timber_dark)
	for sz_f: float in [0.10, -0.10]:
		var lbl: Label3D = Label3D.new()
		lbl.text = "TWIN PEAKS TIMBER CO."
		lbl.font_size = 24
		lbl.pixel_size = 0.0064
		lbl.outline_size = 4
		lbl.position = Vector3(0.0, 5.15, fascia_z + sz_f)
		if sz_f < 0.0:
			lbl.rotation.y = PI
		lbl.modulate = Color(0.98, 0.88, 0.62)
		yd.add_child(lbl)

	# Warm hanging lamps + free roadside salvage
	_add_lamp(yd, Vector3(0.0, 3.8, -2.0), Color(1.0, 0.72, 0.32), 2.8, 20.0)
	_add_lamp(yd, Vector3(0.0, 3.8, 2.2), Color(1.0, 0.72, 0.32), 2.8, 20.0)
	var salv_script: Script = load("res://scripts/world/roadside_salvage.gd") as Script
	if salv_script != null:
		var salv: StaticBody3D = salv_script.new() as StaticBody3D
		salv.set("salvage_kind", "repair_kit" if rng.randf() < 0.6 else "fuel_stash")
		salv.position = Vector3(-2.6, 0.08, 3.2)
		yd.add_child(salv)


func _v_woods_misty_hollow(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules, props: Dictionary, rng: RandomNumberGenerator) -> void:
	var mat_moss: StandardMaterial3D = _make_mat(Color(0.24, 0.36, 0.20), 0.96)
	var mat_bark: StandardMaterial3D = _make_mat(Color(0.26, 0.17, 0.11), 0.94)
	var mat_amber: StandardMaterial3D = StandardMaterial3D.new()
	mat_amber.albedo_color = Color(1.0, 0.70, 0.16)
	mat_amber.emission_enabled = true
	mat_amber.emission = Color(1.0, 0.62, 0.14)
	mat_amber.emission_energy_multiplier = 2.0

	# Twin stone culvert headwalls flanking road center at u=0.50
	var fc: Dictionary = _sample_frame(curve, c_len * 0.50, c_len)
	var pc: Vector3 = fc["pos"] as Vector3
	var rc: Vector3 = fc["right"] as Vector3
	var yc: float = float(fc["yaw"])
	for side: float in [-1.0, 1.0]:
		var lat_w: float = side * (hw + 2.4)
		var wp: Vector3 = pc + rc * lat_w
		wp.y = _ground_y(pen, wp, pc.y, lat_w, hw, biome) - 0.15
		var hw_node: Node3D = Node3D.new()
		hw_node.position = wp
		hw_node.rotation.y = yc
		root.add_child(hw_node)
		_add_box(hw_node, Vector3(0.95, 2.0, 8.6), Vector3(0.0, 0.35, 0.0), _mat_stone_grey)
		_add_box(hw_node, Vector3(1.18, 0.28, 9.0), Vector3(0.0, 1.42, 0.0), _mat_limestone)

	# Amber fog delineator posts along curves (u = 0.36..0.64)
	for di: int in range(6):
		var df_p: Dictionary = _sample_frame(curve, lerpf(c_len * 0.36, c_len * 0.64, float(di) / 5.0), c_len)
		var dp: Vector3 = df_p["pos"] as Vector3
		var dr: Vector3 = df_p["right"] as Vector3
		for side_p: float in [-1.0, 1.0]:
			var pp: Vector3 = dp + dr * (side_p * (hw + 1.4))
			pp.y = _ground_y(pen, pp, dp.y, side_p * (hw + 1.4), hw, biome) - 0.05
			var pn: Node3D = Node3D.new()
			pn.position = pp
			root.add_child(pn)
			_add_box(pn, Vector3(0.11, 1.15, 0.11), Vector3(0.0, 0.57, 0.0), _mat_whitewash)
			_add_box(pn, Vector3(0.13, 0.18, 0.13), Vector3(0.0, 0.96, 0.0), mat_amber)

	# 4 mossy fallen nurse logs off the shoulders
	for li: int in range(4):
		var side_l: float = -1.0 if li % 2 == 0 else 1.0
		var lat_l: float = side_l * rng.randf_range(hw + 5.8, hw + 10.5)
		var lf: Dictionary = _sample_frame(curve, lerpf(c_len * 0.38, c_len * 0.62, float(li) / 3.0), c_len)
		var lp: Vector3 = (lf["pos"] as Vector3) + (lf["right"] as Vector3) * lat_l
		lp.y = _ground_y(pen, lp, (lf["pos"] as Vector3).y, lat_l, hw, biome) + 0.12
		var ry: float = rng.randf() * TAU
		_add_cyl(root, 0.34, 0.42, 5.2, 7, lp, mat_bark, Vector3(0.04, ry, PI * 0.5))
		_add_cyl(root, 0.24, 0.30, 3.4, 6, lp + Vector3(0.0, 0.28, 0.0), mat_moss, Vector3(0.04, ry + 0.1, PI * 0.5))

	# 8 towering framing redwoods & pines hugging the hollow
	var rw_scene: PackedScene = props.get("tree_redwood", null) as PackedScene
	var pn_scene: PackedScene = props.get("tree_pine", null) as PackedScene
	for ti: int in range(8):
		var side_t: float = -1.0 if ti % 2 == 0 else 1.0
		var lat_t: float = side_t * rng.randf_range(hw + 5.4, hw + 8.8)
		var tf: Dictionary = _sample_frame(curve, lerpf(c_len * 0.36, c_len * 0.64, float(ti) / 7.0), c_len)
		var tp: Vector3 = (tf["pos"] as Vector3) + (tf["right"] as Vector3) * lat_t
		tp.y = _ground_y(pen, tp, (tf["pos"] as Vector3).y, lat_t, hw, biome) - 0.55
		var t_sc: PackedScene = rw_scene if (ti % 2 == 0 and rw_scene != null) else pn_scene
		if t_sc != null:
			var t_inst: Node3D = t_sc.instantiate() as Node3D
			t_inst.position = tp
			t_inst.rotation.y = rng.randf() * TAU
			var sc_f: float = rng.randf_range(1.18, 1.56)
			t_inst.scale = Vector3(sc_f, sc_f * 1.25, sc_f)
			root.add_child(t_inst)


func _v_alpine_snow_shed(root: Node3D, curve: Curve3D, c_len: float, hw: float, asym: float) -> void:
	var rock_side: float = 1.0 if asym >= 0.0 else -1.0
	var open_side: float = -rock_side
	var mat_conc: StandardMaterial3D = _make_mat(Color(0.56, 0.57, 0.58), 0.92)
	var mat_conc_dk: StandardMaterial3D = _make_mat(Color(0.40, 0.41, 0.43), 0.95)
	var mat_snow_cap: StandardMaterial3D = _make_mat(Color(0.88, 0.91, 0.94), 0.88)

	# Warning sign ~18m before gallery entrance
	var sf: Dictionary = _sample_frame(curve, c_len * 0.36, c_len)
	var sp: Vector3 = (sf["pos"] as Vector3) + (sf["right"] as Vector3) * (hw + 1.85)
	var sroot: Node3D = Node3D.new()
	sroot.position = sp
	sroot.rotation.y = float(sf["yaw"])
	root.add_child(sroot)
	_add_box(sroot, Vector3(0.12, 1.85, 0.12), Vector3(0.0, 0.92, 0.0), _mat_stone_grey)
	_add_box(sroot, Vector3(3.3, 0.86, 0.08), Vector3(0.0, 2.30, 0.0), _mat_chevron_yel)
	for sz: float in [0.06, -0.06]:
		var lbl: Label3D = Label3D.new()
		lbl.text = "AVALANCHE GALLERY"
		lbl.font_size = 24
		lbl.pixel_size = 0.0064
		lbl.position = Vector3(0.0, 2.30, sz)
		if sz < 0.0:
			lbl.rotation.y = PI
		lbl.modulate = Color(0.12, 0.10, 0.08)
		sroot.add_child(lbl)

	var segs: int = 6
	var roof_w: float = hw * 2.0 + 7.2
	for i: int in range(segs):
		var u: float = float(i) / float(segs - 1)
		var f: Dictionary = _sample_frame(curve, lerpf(c_len * 0.40, c_len * 0.60, u), c_len)
		var holder: Node3D = Node3D.new()
		holder.position = f["pos"] as Vector3
		holder.rotation.y = float(f["yaw"])
		root.add_child(holder)

		# Heavy uphill retaining wall (outside shoulder)
		_add_box(holder, Vector3(2.0, 9.2, 13.6), Vector3(rock_side * (hw + 2.8), 4.0, 0.0), mat_conc_dk)
		# Open-side colonnade concrete piers letting alpine sunlight slant across the road
		_add_box(holder, Vector3(0.95, 6.8, 1.45), Vector3(open_side * (hw + 2.15), 3.3, -4.4), mat_conc)
		_add_box(holder, Vector3(0.95, 6.8, 1.45), Vector3(open_side * (hw + 2.15), 3.3, 4.4), mat_conc)
		# Low parapet curb along open side
		_add_box(holder, Vector3(0.75, 0.95, 13.4), Vector3(open_side * (hw + 2.15), 0.42, 0.0), mat_conc_dk)
		# Slanted snow-deflecting concrete roof slab (clear overhead >= 6.6m)
		_add_box(holder, Vector3(roof_w, 0.95, 13.8), Vector3(rock_side * 0.4, 7.6, 0.0), mat_conc, Vector3(0.0, 0.0, rock_side * 0.18))
		# Thick snow/timber deflecting apron cap on roof
		_add_box(holder, Vector3(roof_w - 0.6, 0.45, 13.4), Vector3(rock_side * 0.4, 8.22, 0.0), mat_snow_cap, Vector3(0.0, 0.0, rock_side * 0.18))
		if i == 1 or i == 3 or i == 5:
			_add_lamp(holder, Vector3(rock_side * (hw * 0.35), 6.2, 0.0), Color(1.0, 0.72, 0.28), 3.0, 18.0)


func _v_lagoon_boat_dock(root: Node3D, curve: Curve3D, c_len: float, hw: float, water_side: float, _props: Dictionary) -> void:
	var f: Dictionary = _sample_frame(curve, c_len * 0.50, c_len)
	var p: Vector3 = f["pos"] as Vector3
	var r: Vector3 = f["right"] as Vector3
	var yaw: float = float(f["yaw"])
	var side: float = water_side
	var water_y: float = GrandTourRules.OCEAN_Y
	var deck_y: float = maxf(water_y + 0.85, p.y - 0.15)

	var dock: Node3D = Node3D.new()
	dock.position = Vector3(p.x + r.x * (side * (hw + 3.0)), deck_y, p.z + r.z * (side * (hw + 3.0)))
	# In Godot right-handed coords (+Y up), +PI/2 maps local +Z to +right (water_side > 0)
	dock.rotation.y = yaw + (PI * 0.5 if side > 0.0 else -PI * 0.5)
	root.add_child(dock)

	var mat_hull: StandardMaterial3D = _make_mat(Color(0.84, 0.80, 0.72), 0.78)
	var mat_hull_trim: StandardMaterial3D = _make_mat(Color(0.18, 0.44, 0.54), 0.72)

	# Long elevated timber pier deck spanning sandy bank out into open lagoon water (28m reach)
	_add_box(dock, Vector3(5.6, 0.30, 28.0), Vector3(0.0, 0.0, 14.0), _mat_timber_mid)
	# Approach ramp bridging causeway shoulder to pier deck
	var ramp_dy: float = p.y - deck_y
	_add_box(dock, Vector3(4.8, 0.28, 4.0), Vector3(0.0, ramp_dy * 0.5, -1.2), _mat_timber_mid, Vector3(atan2(ramp_dy, 3.6), 0.0, 0.0))

	# Submerged timber pilings reaching cleanly down past OCEAN_Y (-4.5m) into lagoon bed
	var piling_h: float = maxf(6.2, (deck_y - water_y) + 2.4)
	for pz: float in [4.0, 9.0, 14.0, 19.0, 24.0, 27.2]:
		for px: float in [-2.3, 2.3]:
			_add_cyl(dock, 0.18, 0.22, piling_h, 6, Vector3(px, -piling_h * 0.5 + 0.05, pz), _mat_timber_dark)
			if pz >= 14.0:
				_add_cyl(dock, 0.22, 0.22, 1.35, 6, Vector3(px, 0.62, pz), _mat_timber_dark)

	# Small pitched-roof weathered timber boathouse on outer half of pier (over open water)
	_add_box(dock, Vector3(4.0, 3.0, 5.2), Vector3(0.0, 1.62, 22.8), _mat_timber_mid)
	_add_box(dock, Vector3(2.6, 0.24, 5.8), Vector3(-1.05, 3.56, 22.8), _mat_roof_slate, Vector3(0.0, 0.0, 0.46))
	_add_box(dock, Vector3(2.6, 0.24, 5.8), Vector3(1.05, 3.56, 22.8), _mat_roof_slate, Vector3(0.0, 0.0, -0.46))
	_add_box(dock, Vector3(1.5, 2.15, 0.16), Vector3(0.0, 1.18, 20.16), _mat_timber_dark)
	_add_box(dock, Vector3(1.1, 0.95, 0.14), Vector3(1.1, 2.15, 20.16), _mat_bulb_warm)

	# Moored wooden skiff hull floating clearly in lagoon water beside outer pier
	var skiff: Node3D = Node3D.new()
	skiff.position = Vector3(4.6, (water_y + 0.14) - deck_y, 20.4)
	skiff.rotation.y = 0.22
	dock.add_child(skiff)
	_add_box(skiff, Vector3(1.65, 0.52, 4.2), Vector3(0.0, 0.26, 0.0), mat_hull)
	_add_box(skiff, Vector3(1.72, 0.15, 4.3), Vector3(0.0, 0.50, 0.0), mat_hull_trim)
	_add_cyl(skiff, 0.08, 0.08, 1.5, 6, Vector3(0.0, 0.20, 0.4), _mat_timber_mid, Vector3(0.0, 0.0, PI * 0.5))

	# Green & red channel marker buoys out past pier end
	_add_cyl(dock, 0.28, 0.42, 1.55, 7, Vector3(-5.6, (water_y + 0.15) - deck_y, 29.0), _mat_buoy_green)
	_add_cyl(dock, 0.28, 0.42, 1.55, 7, Vector3(7.2, (water_y + 0.15) - deck_y, 30.2), _mat_pole_red)

	# Warm dock lantern + causeway edge sign (post cleanly below board)
	_add_box(dock, Vector3(0.28, 0.36, 0.28), Vector3(-2.1, 1.55, 26.8), _mat_bulb_warm)
	_add_lamp(dock, Vector3(-2.1, 1.75, 26.8), Color(1.0, 0.78, 0.38), 3.0, 22.0)

	var sign_n: Node3D = Node3D.new()
	sign_n.position = p + r * (side * (hw + 1.85))
	sign_n.rotation.y = yaw
	root.add_child(sign_n)
	_add_box(sign_n, Vector3(0.12, 1.85, 0.12), Vector3(0.0, 0.92, 0.0), _mat_timber_dark)
	_add_box(sign_n, Vector3(3.5, 0.84, 0.08), Vector3(0.0, 2.28, 0.0), _mat_aegean_blue)
	for sz: float in [0.06, -0.06]:
		var lbl: Label3D = Label3D.new()
		lbl.text = "NORTH ESTUARY LANDING"
		lbl.font_size = 22
		lbl.pixel_size = 0.0062
		lbl.position = Vector3(0.0, 2.28, sz)
		if sz < 0.0:
			lbl.rotation.y = PI
		lbl.modulate = Color(0.96, 0.95, 0.92)
		sign_n.add_child(lbl)


func _v_cape_weather_station(root: Node3D, curve: Curve3D, c_len: float, hw: float, biome: String, pen: GrandTourRules, water_side: float) -> void:
	var f: Dictionary = _sample_frame(curve, c_len * 0.48, c_len)
	var p: Vector3 = f["pos"] as Vector3
	var r: Vector3 = f["right"] as Vector3
	var yaw: float = float(f["yaw"])
	var side: float = water_side
	var lat: float = side * (hw + 11.2)
	var sp: Vector3 = p + r * lat
	sp.y = _ground_y(pen, sp, p.y, lat, hw, biome) - 0.15

	var st: Node3D = Node3D.new()
	st.position = sp
	st.rotation.y = yaw + (PI * 0.5 if side > 0.0 else -PI * 0.5)
	root.add_child(st)

	var mat_steel: StandardMaterial3D = _make_mat(Color(0.58, 0.62, 0.66), 0.50)

	# Stone cliff terrace plinth
	_add_box(st, Vector3(11.6, 6.5, 13.8), Vector3(0.0, -3.25, 0.0), _mat_stone_grey)
	_add_box(st, Vector3(11.8, 0.32, 14.0), Vector3(0.0, 0.16, 0.0), _mat_limestone)

	# Whitewashed meteorology cabin with red roof (door & glowing windows on both road & sea sides!)
	_add_box(st, Vector3(5.6, 3.3, 6.8), Vector3(-1.4, 1.95, 0.0), _mat_whitewash)
	_add_box(st, Vector3(6.2, 0.42, 7.4), Vector3(-1.4, 3.75, 0.0), _mat_pole_red)
	for fz: float in [3.44, -3.44]:
		_add_box(st, Vector3(1.1, 2.1, 0.14), Vector3(-1.4, 1.35, fz), _mat_aegean_blue)
		_add_box(st, Vector3(1.3, 0.95, 0.14), Vector3(-2.6, 2.35, fz), _mat_bulb_warm)
	for fx: float in [-4.24, 1.44]:
		_add_box(st, Vector3(0.14, 0.95, 1.4), Vector3(fx, 2.25, 0.0), _mat_bulb_warm)
		_add_box(st, Vector3(0.14, 0.95, 1.4), Vector3(fx, 2.25, 2.0), _mat_aegean_blue)

	# Steel lattice anemometer/radar mast (9.5m tall) with crossbars + radome cap
	var mx: float = 3.1
	var mz: float = -2.2
	for lx: float in [-0.45, 0.45]:
		for lz: float in [-0.45, 0.45]:
			_add_cyl(st, 0.06, 0.08, 9.5, 6, Vector3(mx + lx, 4.95, mz + lz), mat_steel)
	for bh: float in [2.6, 5.2, 7.6]:
		_add_box(st, Vector3(1.05, 0.10, 0.10), Vector3(mx, bh, mz - 0.45), mat_steel)
		_add_box(st, Vector3(1.05, 0.10, 0.10), Vector3(mx, bh, mz + 0.45), mat_steel)
		_add_box(st, Vector3(0.10, 0.10, 1.05), Vector3(mx - 0.45, bh, mz), mat_steel)
		_add_box(st, Vector3(0.10, 0.10, 1.05), Vector3(mx + 0.45, bh, mz), mat_steel)
	_add_box(st, Vector3(2.8, 0.12, 0.12), Vector3(mx, 9.4, mz), mat_steel)
	_add_cyl(st, 0.85, 0.85, 1.45, 8, Vector3(mx, 10.35, mz), _mat_whitewash)
	_add_lamp(st, Vector3(mx, 11.2, mz), Color(1.0, 0.48, 0.22), 3.6, 26.0)
	_add_lamp(st, Vector3(-1.4, 3.2, 4.1), Color(1.0, 0.78, 0.42), 2.4, 16.0)

	# Roadside plaque (post cleanly below text)
	var plaque: Node3D = Node3D.new()
	plaque.position = p + r * (side * (hw + 1.85))
	plaque.rotation.y = yaw
	root.add_child(plaque)
	_add_box(plaque, Vector3(0.12, 1.85, 0.12), Vector3(0.0, 0.92, 0.0), _mat_stone_grey)
	_add_box(plaque, Vector3(3.2, 0.82, 0.08), Vector3(0.0, 2.28, 0.0), _mat_whitewash)
	for sz: float in [0.06, -0.06]:
		var lbl: Label3D = Label3D.new()
		lbl.text = "NORTH CAPE METEO"
		lbl.font_size = 24
		lbl.pixel_size = 0.0064
		lbl.position = Vector3(0.0, 2.28, sz)
		if sz < 0.0:
			lbl.rotation.y = PI
		lbl.modulate = Color(0.12, 0.14, 0.18)
		plaque.add_child(lbl)
