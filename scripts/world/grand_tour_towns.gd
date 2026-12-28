class_name GrandTourTowns
extends RefCounted

# Pack 11C -> Pack 13: Living Settlement Hubs with weathered world-space shaders, solid gable pediments,
# terracotta olive planters & roadside low walls. All decorative meshes use cast_shadow = OFF.

const SCENIC_BENCH_SCRIPT: Script = preload("res://scripts/world/scenic_bench.gd")
const BOBBING_BOAT_SCRIPT: Script = preload("res://scripts/world/bobbing_boat.gd")
const ARCH_SHADER: Shader = preload("res://resources/shaders/coastline_arch.gdshader")

var _mat_flagstone: Material
var _mat_cobble: Material
var _mat_whitewash: Material
var _mat_cream: Material
var _mat_aegean_blue: Material
var _mat_cafe_red: Material
var _mat_timber_dark: Material
var _mat_timber_mid: Material
var _mat_slate_roof: Material
var _mat_terracotta: Material
var _mat_bougainvillea: StandardMaterial3D
var _mat_foliage_olive: StandardMaterial3D
var _mat_fountain_water: StandardMaterial3D
var _mat_bulb_glow: StandardMaterial3D
var _mat_stone_grey: Material
var _mat_cable: StandardMaterial3D
var _mat_parked_tire: StandardMaterial3D
var _initialized: bool = false


func init_materials() -> void:
	if _initialized:
		return
	_initialized = true
	_mat_flagstone = _make_arch_mat(3, Color(0.76, 0.72, 0.62), Color(0.58, 0.54, 0.45), 0.0, 0.94)
	_mat_cobble = _make_arch_mat(3, Color(0.59, 0.56, 0.51), Color(0.42, 0.40, 0.36), 0.0, 0.94)
	_mat_whitewash = _make_arch_mat(0, Color(0.93, 0.91, 0.85), Color(0.79, 0.75, 0.67), 0.24, 0.90)
	_mat_cream = _make_arch_mat(0, Color(0.90, 0.84, 0.72), Color(0.74, 0.67, 0.55), 0.26, 0.88)
	_mat_aegean_blue = _make_arch_mat(4, Color(0.16, 0.45, 0.74), Color(0.12, 0.35, 0.58), 0.14, 0.72)
	_mat_cafe_red = _make_arch_mat(4, Color(0.70, 0.22, 0.17), Color(0.52, 0.16, 0.12), 0.14, 0.82)
	_mat_timber_dark = _make_arch_mat(1, Color(0.28, 0.19, 0.12), Color(0.18, 0.12, 0.08), 0.22, 0.92)
	_mat_timber_mid = _make_arch_mat(1, Color(0.50, 0.34, 0.20), Color(0.34, 0.23, 0.13), 0.20, 0.90)
	_mat_slate_roof = _make_arch_mat(2, Color(0.27, 0.29, 0.33), Color(0.19, 0.20, 0.24), 0.10, 0.90)
	_mat_terracotta = _make_arch_mat(5, Color(0.66, 0.33, 0.20), Color(0.47, 0.23, 0.15), 0.24, 0.92)
	_mat_bougainvillea = _make_mat(Color(0.84, 0.22, 0.48), 0.86)
	_mat_foliage_olive = _make_mat(Color(0.30, 0.41, 0.22), 0.90)
	_mat_stone_grey = _make_arch_mat(2, Color(0.56, 0.55, 0.53), Color(0.39, 0.38, 0.37), 0.26, 0.94)
	_mat_cable = _make_mat(Color(0.08, 0.09, 0.10), 0.90)
	_mat_parked_tire = _make_mat(Color(0.12, 0.12, 0.14), 0.86)

	_mat_fountain_water = StandardMaterial3D.new()
	_mat_fountain_water.albedo_color = Color(0.18, 0.66, 0.72)
	_mat_fountain_water.roughness = 0.18

	_mat_bulb_glow = StandardMaterial3D.new()
	_mat_bulb_glow.albedo_color = Color(1.0, 0.86, 0.48)
	_mat_bulb_glow.emission_enabled = true
	_mat_bulb_glow.emission = Color(1.0, 0.74, 0.28)
	_mat_bulb_glow.emission_energy_multiplier = 2.8


func _make_arch_mat(style: int, col: Color, alt: Color, ao: float, rough: float) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = ARCH_SHADER
	m.set_shader_parameter("mat_style", style)
	m.set_shader_parameter("base_color", col)
	m.set_shader_parameter("alt_color", alt)
	m.set_shader_parameter("ao_strength", ao)
	m.set_shader_parameter("rough_base", rough)
	return m


func _add_planter_pot(parent: Node3D, pos: Vector3) -> void:
	_add_cyl(parent, 0.42, 0.28, 0.58, 7, pos + Vector3(0.0, 0.29, 0.0), _mat_terracotta)
	_add_cyl(parent, 0.06, 0.08, 0.78, 5, pos + Vector3(0.0, 0.86, 0.0), _mat_timber_dark)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radial_segments = 6
	sm.rings = 3
	sm.radius = 0.52
	sm.height = 0.88
	mi.mesh = sm
	mi.position = pos + Vector3(0.0, 1.38, 0.0)
	mi.material_override = _mat_foliage_olive
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _add_gable_prism(parent: Node3D, width_x: float, height_y: float, depth_z: float, base_y: float, mat: Material) -> void:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw: float = width_x * 0.5
	var hd: float = depth_z * 0.5
	var fl: Vector3 = Vector3(-hw, base_y, -hd)
	var fr: Vector3 = Vector3(-hw, base_y, hd)
	var ft: Vector3 = Vector3(-hw, base_y + height_y, 0.0)
	var bl: Vector3 = Vector3(hw, base_y, -hd)
	var br: Vector3 = Vector3(hw, base_y, hd)
	var bt: Vector3 = Vector3(hw, base_y + height_y, 0.0)
	# -X front triangle
	st.add_vertex(fl)
	st.add_vertex(ft)
	st.add_vertex(fr)
	# +X back triangle
	st.add_vertex(bl)
	st.add_vertex(br)
	st.add_vertex(bt)
	st.generate_normals()
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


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


func _add_lamp(parent: Node3D, pos: Vector3, col: Color = Color(1.0, 0.72, 0.34), energy: float = 2.6, rng_m: float = 18.0) -> void:
	var omni: OmniLight3D = OmniLight3D.new()
	omni.position = pos
	omni.light_color = col
	omni.light_energy = energy
	omni.omni_range = rng_m
	omni.shadow_enabled = false
	omni.set_meta("base_energy", energy + 0.3)
	omni.add_to_group("dusk_lights")
	parent.add_child(omni)


func _add_bench(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var bench: StaticBody3D = SCENIC_BENCH_SCRIPT.new() as StaticBody3D
	bench.position = pos
	bench.rotation.y = rot_y
	parent.add_child(bench)
	_add_box(bench, Vector3(1.65, 0.12, 0.52), Vector3(0.0, 0.44, 0.0), _mat_timber_mid)
	_add_box(bench, Vector3(1.65, 0.46, 0.10), Vector3(0.0, 0.76, -0.22), _mat_timber_mid)
	for lx: float in [-0.68, 0.68]:
		_add_box(bench, Vector3(0.10, 0.44, 0.46), Vector3(lx, 0.22, 0.0), _mat_timber_dark)
	var bcol: CollisionShape3D = CollisionShape3D.new()
	var bbs: BoxShape3D = BoxShape3D.new()
	bbs.size = Vector3(1.75, 0.95, 0.62)
	bcol.shape = bbs
	bcol.position = Vector3(0.0, 0.48, 0.0)
	bench.add_child(bcol)


func _add_parked_prop_car(parent: Node3D, scene: PackedScene, pos: Vector3, yaw: float, axle_z: float, track_x: float) -> void:
	if scene == null:
		return
	var car_p: Node3D = Node3D.new()
	car_p.position = pos
	car_p.rotation.y = yaw
	parent.add_child(car_p)
	var body: Node3D = scene.instantiate() as Node3D
	car_p.add_child(body)
	for wx: float in [-track_x, track_x]:
		for wz: float in [-axle_z, axle_z]:
			_add_cyl(car_p, 0.30, 0.30, 0.22, 10, Vector3(wx, 0.30, wz), _mat_parked_tire, Vector3(0.0, 0.0, PI * 0.5))


func _build_pad_with_plinth(parent: Node3D, size_xz: Vector2, surface_mat: Material, plinth_mat: Material) -> void:
	var pad: StaticBody3D = StaticBody3D.new()
	pad.collision_layer = 1
	pad.add_to_group("surface_dirt")
	parent.add_child(pad)
	_add_box(pad, Vector3(size_xz.x, 0.30, size_xz.y), Vector3(0.0, -0.15, 0.0), surface_mat)
	# Deep 4.8m retaining wall plinth so cliffside / sloped edges never show a floating gap
	_add_box(pad, Vector3(size_xz.x - 0.15, 4.8, size_xz.y - 0.15), Vector3(0.0, -2.55, 0.0), plinth_mat)
	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(size_xz.x, 0.32, size_xz.y)
	col.shape = bs
	col.position = Vector3(0.0, -0.15, 0.0)
	pad.add_child(col)


func _add_driveway_apron(parent: Node3D, pad_inner_x: float, apron_len_x: float, apron_mat: Material) -> void:
	var apron: StaticBody3D = StaticBody3D.new()
	apron.collision_layer = 1
	apron.add_to_group("surface_dirt")
	apron.position = Vector3(pad_inner_x - apron_len_x * 0.5, -0.02, 0.0)
	parent.add_child(apron)
	_add_box(apron, Vector3(apron_len_x, 0.16, 8.0), Vector3(0.0, -0.08, 0.0), apron_mat)
	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(apron_len_x, 0.18, 8.0)
	col.shape = bs
	col.position = Vector3(0.0, -0.08, 0.0)
	apron.add_child(col)


func build_town_hub(parent: Node3D, chunk: Dictionary, _pen: GrandTourRules, props: Dictionary) -> Node3D:
	init_materials()
	var town_kind: String = str(chunk.get("town_kind", ""))
	if town_kind.is_empty():
		return null
	var town_name: String = str(chunk.get("town_name", "Coastal Stop"))
	var town_dist_m: float = float(chunk.get("town_dist_m", float(chunk["length_m"]) * 0.52))
	var town_side: float = float(chunk.get("town_side", 1.0))
	var hw: float = float(chunk["width"]) * 0.5
	var idx: int = int(chunk["idx"])
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])

	var p: Vector3 = curve.sample_baked(clampf(town_dist_m, 0.0, c_len))
	var p0: Vector3 = curve.sample_baked(maxf(0.0, town_dist_m - 2.0))
	var p1: Vector3 = curve.sample_baked(minf(c_len, town_dist_m + 2.0))
	var fwd: Vector3 = Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
	if fwd.length_squared() < 0.0001:
		fwd = Vector3(0.0, 0.0, -1.0)
	fwd = fwd.normalized()
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var yaw: float = atan2(-fwd.x, -fwd.z)

	var lat_dist: float = hw + (11.6 if town_kind == "aegean_tea_garden" else 13.4)
	var hub_pos: Vector3 = p + right * (town_side * lat_dist)
	hub_pos.y = p.y - 0.04

	var root: Node3D = Node3D.new()
	root.name = "TownHub_" + town_kind
	root.add_to_group("gt_town_hubs")
	root.add_to_group("gt_micro_landmarks")
	root.set_meta("town_kind", town_kind)
	root.set_meta("town_name", town_name)
	root.position = hub_pos
	# Local +Z runs along the highway, local +X faces AWAY from the highway toward sea/valley
	root.rotation.y = yaw + (0.0 if town_side > 0.0 else PI)
	parent.add_child(root)

	if town_kind == "aegean_tea_garden":
		_build_aegean_tea_garden(root, town_name, props)
	else:
		_build_crossroads_town_plaza(root, town_name, idx, props)
	return root


func _build_aegean_tea_garden(root: Node3D, town_name: String, props: Dictionary) -> void:
	_build_pad_with_plinth(root, Vector2(15.5, 24.0), _mat_flagstone, _mat_cream)
	_add_driveway_apron(root, -7.75, 2.55, _mat_flagstone)

	# Low whitewashed seaward balustrade with blue coping cap
	_add_box(root, Vector3(0.45, 0.92, 23.6), Vector3(7.45, 0.46, 0.0), _mat_whitewash)
	_add_box(root, Vector3(0.58, 0.14, 23.8), Vector3(7.45, 0.96, 0.0), _mat_aegean_blue)

	# Open-air timber pergola + bougainvillea blooms + 7 warm dusk festoon bulbs
	for px: float in [-4.6, 5.2]:
		for pz: float in [-7.8, 0.0, 7.8]:
			_add_box(root, Vector3(0.24, 3.2, 0.24), Vector3(px, 1.6, pz), _mat_timber_dark)
	for ri: int in range(9):
		var rz: float = lerpf(-7.8, 7.8, float(ri) / 8.0)
		_add_box(root, Vector3(10.6, 0.16, 0.18), Vector3(0.3, 3.28, rz), _mat_timber_mid)
	for bx: float in [-4.6, 5.2]:
		_add_box(root, Vector3(0.22, 0.20, 16.4), Vector3(bx, 3.16, 0.0), _mat_timber_dark)
	_add_box(root, Vector3(2.2, 0.72, 3.4), Vector3(4.2, 3.55, -5.2), _mat_bougainvillea, Vector3(0.08, 0.2, -0.06))
	_add_box(root, Vector3(2.0, 0.68, 3.0), Vector3(-3.8, 3.52, 4.6), _mat_bougainvillea, Vector3(-0.06, -0.25, 0.08))

	_add_box(root, Vector3(0.06, 0.06, 15.6), Vector3(0.3, 3.02, 0.0), _mat_cable)
	for bi: int in range(7):
		var bz: float = lerpf(-6.6, 6.6, float(bi) / 6.0)
		_add_box(root, Vector3(0.22, 0.24, 0.22), Vector3(0.3, 2.86, bz), _mat_bulb_glow)
	_add_lamp(root, Vector3(0.3, 2.75, -3.2), Color(1.0, 0.74, 0.36), 2.8, 18.0)
	_add_lamp(root, Vector3(0.3, 2.75, 4.0), Color(1.0, 0.74, 0.36), 2.8, 18.0)

	# 4 Aegean-blue wooden cafe tables + chairs + red/cream runners
	var tbl_coords: Array[Vector2] = [
		Vector2(2.2, -5.2),
		Vector2(2.2, -1.0),
		Vector2(2.2, 3.2),
		Vector2(-1.4, 3.2)
	]
	for tc: Vector2 in tbl_coords:
		_add_box(root, Vector3(1.55, 0.10, 1.55), Vector3(tc.x, 0.78, tc.y), _mat_aegean_blue)
		_add_box(root, Vector3(1.60, 0.04, 0.56), Vector3(tc.x, 0.84, tc.y), _mat_cafe_red)
		_add_box(root, Vector3(0.18, 0.76, 0.18), Vector3(tc.x, 0.38, tc.y), _mat_timber_dark)
		_add_box(root, Vector3(0.16, 0.22, 0.16), Vector3(tc.x, 0.96, tc.y), _mat_bulb_glow)
		for cx: float in [-1.05, 1.05]:
			_add_box(root, Vector3(0.42, 0.08, 0.42), Vector3(tc.x + cx, 0.48, tc.y), _mat_aegean_blue)
			_add_box(root, Vector3(0.42, 0.46, 0.42), Vector3(tc.x + cx, 0.24, tc.y), _mat_timber_dark)

	# Weathered seaside tea kiosk facing the terrace & road
	_add_box(root, Vector3(3.6, 2.75, 5.2), Vector3(-4.2, 1.38, -2.6), _mat_whitewash)
	_add_box(root, Vector3(4.1, 0.30, 5.7), Vector3(-4.2, 2.90, -2.6), _mat_aegean_blue)
	_add_box(root, Vector3(0.24, 1.12, 3.4), Vector3(-2.35, 1.52, -2.6), _mat_bulb_glow)
	_add_box(root, Vector3(0.95, 0.12, 3.8), Vector3(-1.95, 0.98, -2.6), _mat_timber_mid)
	_add_box(root, Vector3(1.5, 0.12, 4.2), Vector3(-1.75, 2.48, -2.6), _mat_cafe_red, Vector3(0.0, 0.0, -0.26))
	var lbl: Label3D = Label3D.new()
	lbl.text = "%s\nFRESH TEA • COFFEE • SHADE" % town_name.to_upper()
	lbl.font_size = 24
	lbl.outline_size = 6
	lbl.position = Vector3(-1.98, 3.35, -2.6)
	lbl.rotation.y = PI * 0.5
	lbl.modulate = Color(1.0, 0.94, 0.78)
	root.add_child(lbl)

	# Interactive ScenicBench looking straight out over the sea + terracotta olive planters
	_add_bench(root, Vector3(6.4, 0.0, 0.8), -PI * 0.5)
	_add_planter_pot(root, Vector3(5.8, 0.0, -7.2))
	_add_planter_pot(root, Vector3(5.8, 0.0, 7.2))
	_add_planter_pot(root, Vector3(-4.2, 0.0, -7.6))
	_add_planter_pot(root, Vector3(-5.8, 0.0, 5.2))

	# Parked retro hatchback prop resting cleanly in the open south terrace bay (clear of pergola posts!)
	if props.has("traffic_hatchback"):
		_add_parked_prop_car(root, props["traffic_hatchback"] as PackedScene, Vector3(-3.6, 0.0, 10.3), PI * 0.5 - 0.10, 1.14, 0.76)

	# 1 bobbing fishing boat moored below on the seaward (+X) side
	if props.has("fishing_boat"):
		var bw: Node3D = BOBBING_BOAT_SCRIPT.new() as Node3D
		bw.position = Vector3(18.5, GrandTourRules.OCEAN_Y - root.position.y + 0.05, -2.5)
		bw.rotation.y = 0.55
		root.add_child(bw)
		bw.add_child((props["fishing_boat"] as PackedScene).instantiate() as Node3D)


func _build_crossroads_town_plaza(root: Node3D, town_name: String, idx: int, props: Dictionary) -> void:
	_build_pad_with_plinth(root, Vector2(18.5, 28.0), _mat_cobble, _mat_stone_grey)
	_add_driveway_apron(root, -9.25, 2.65, _mat_cobble)

	# Short gravel crossroads spur leading off behind the square
	_add_box(root, Vector3(14.0, 0.08, 6.4), Vector3(14.8, -0.02, 0.0), _mat_cream)

	# Central landmark: alternating stone village fountain vs timber clock-tower obelisk
	if idx % 2 == 0:
		_add_cyl(root, 2.75, 2.95, 0.85, 10, Vector3(-0.6, 0.42, 0.0), _mat_stone_grey)
		_add_cyl(root, 2.38, 2.38, 0.14, 10, Vector3(-0.6, 0.76, 0.0), _mat_fountain_water)
		_add_cyl(root, 0.52, 0.70, 1.95, 8, Vector3(-0.6, 1.40, 0.0), _mat_stone_grey)
		_add_cyl(root, 1.05, 0.55, 0.34, 8, Vector3(-0.6, 2.38, 0.0), _mat_stone_grey)
		_add_cyl(root, 0.82, 0.82, 0.08, 8, Vector3(-0.6, 2.54, 0.0), _mat_fountain_water)
	else:
		_add_box(root, Vector3(2.2, 1.6, 2.2), Vector3(-0.6, 0.8, 0.0), _mat_stone_grey)
		_add_box(root, Vector3(1.55, 4.8, 1.55), Vector3(-0.6, 3.8, 0.0), _mat_timber_dark)
		_add_box(root, Vector3(1.70, 1.1, 1.70), Vector3(-0.6, 5.2, 0.0), _mat_bulb_glow)
		_add_cyl(root, 0.16, 1.48, 1.65, 4, Vector3(-0.6, 6.95, 0.0), _mat_slate_roof, Vector3(0.0, PI * 0.25, 0.0))

	# 2 angled regional shopfronts framing the square
	var shops: Array = [
		[Vector3(4.8, 0.0, -7.2), -0.22, _mat_cream, _mat_cafe_red, "GENERAL STORE\n& BAKERY"],
		[Vector3(4.8, 0.0, 7.2), 0.22, _mat_whitewash, _mat_terracotta, "POST OFFICE\nEST. 1962"]
	]
	for sp: Array in shops:
		var shop: Node3D = Node3D.new()
		shop.position = sp[0] as Vector3
		shop.rotation.y = float(sp[1])
		root.add_child(shop)
		_add_box(shop, Vector3(5.6, 4.4, 8.2), Vector3(0.0, 2.2, 0.0), sp[2] as Material)
		# Solid triangular gable pediment closing the open roof attic gap!
		_add_gable_prism(shop, 5.56, 1.85, 8.16, 4.38, sp[2] as Material)
		_add_box(shop, Vector3(6.4, 0.42, 4.8), Vector3(0.0, 5.15, -2.0), _mat_slate_roof, Vector3(-0.44, 0.0, 0.0))
		_add_box(shop, Vector3(6.4, 0.42, 4.8), Vector3(0.0, 5.15, 2.0), _mat_slate_roof, Vector3(0.44, 0.0, 0.0))
		# Doorway frame + shuttered windows
		_add_box(shop, Vector3(0.18, 2.2, 1.25), Vector3(-2.82, 1.1, 0.0), _mat_timber_dark)
		_add_box(shop, Vector3(0.16, 1.18, 2.05), Vector3(-2.82, 1.82, -2.3), _mat_bulb_glow)
		_add_box(shop, Vector3(0.16, 1.18, 2.05), Vector3(-2.82, 1.82, 2.3), _mat_bulb_glow)
		_add_box(shop, Vector3(0.22, 0.14, 2.28), Vector3(-2.86, 1.18, -2.3), _mat_timber_dark)
		_add_box(shop, Vector3(0.22, 0.14, 2.28), Vector3(-2.86, 1.18, 2.3), _mat_timber_dark)
		_add_box(shop, Vector3(1.8, 0.16, 7.4), Vector3(-3.5, 2.82, 0.0), sp[3] as Material, Vector3(0.0, 0.0, 0.24))
		var slbl: Label3D = Label3D.new()
		slbl.text = str(sp[4])
		slbl.font_size = 24
		slbl.outline_size = 5
		slbl.position = Vector3(-3.12, 3.62, 0.0)
		slbl.rotation.y = -PI * 0.5
		slbl.modulate = Color(1.0, 0.94, 0.80)
		shop.add_child(slbl)

	# Wooden crossroads signpost
	var sign_n: Node3D = Node3D.new()
	sign_n.position = Vector3(-6.8, 0.0, -9.2)
	root.add_child(sign_n)
	_add_box(sign_n, Vector3(0.18, 3.0, 0.18), Vector3(0.0, 1.5, 0.0), _mat_timber_dark)
	_add_box(sign_n, Vector3(0.12, 0.68, 3.2), Vector3(0.0, 2.65, 0.0), _mat_timber_mid)
	var x_lbl: Label3D = Label3D.new()
	x_lbl.text = "← %s  |  OLD MILL 8 KM →" % town_name.to_upper()
	x_lbl.font_size = 22
	x_lbl.outline_size = 5
	x_lbl.position = Vector3(-0.10, 2.65, 0.0)
	x_lbl.rotation.y = -PI * 0.5
	x_lbl.modulate = Color(1.0, 0.94, 0.78)
	sign_n.add_child(x_lbl)

	# Covered village bus-stop bench + 2 warm dusk street lanterns
	_add_box(root, Vector3(2.2, 0.16, 3.8), Vector3(-6.6, 2.48, 4.4), _mat_slate_roof)
	for bz: float in [2.7, 6.1]:
		_add_box(root, Vector3(0.16, 2.5, 0.16), Vector3(-5.8, 1.25, bz), _mat_timber_dark)
	_add_bench(root, Vector3(-6.8, 0.0, 4.4), PI * 0.5)

	for lz: float in [-4.8, 4.8]:
		_add_cyl(root, 0.08, 0.11, 3.8, 6, Vector3(-4.2, 1.9, lz), _mat_timber_dark)
		_add_box(root, Vector3(0.28, 0.34, 0.28), Vector3(-4.2, 3.92, lz), _mat_bulb_glow)
		_add_lamp(root, Vector3(-4.2, 3.85, lz), Color(1.0, 0.72, 0.32), 2.8, 20.0)

	# Low stone square edge curbs + terracotta olive planters + wooden bollards (outside driveway apron!)
	_add_box(root, Vector3(0.42, 0.56, 8.8), Vector3(-9.02, 0.28, -9.2), _mat_stone_grey)
	_add_box(root, Vector3(0.42, 0.56, 8.8), Vector3(-9.02, 0.28, 9.2), _mat_stone_grey)
	_add_planter_pot(root, Vector3(1.4, 0.0, -9.6))
	_add_planter_pot(root, Vector3(1.4, 0.0, 9.6))
	_add_planter_pot(root, Vector3(-7.6, 0.0, -5.6))
	_add_planter_pot(root, Vector3(-7.6, 0.0, 9.2))

	# Parked local pickup/sedan prop on the plaza edge (clear of street lantern!)
	if props.has("traffic_pickup") and (idx % 2 == 0):
		_add_parked_prop_car(root, props["traffic_pickup"] as PackedScene, Vector3(-5.8, 0.0, -2.2), 0.06, 1.41, 0.80)
	elif props.has("traffic_sedan"):
		_add_parked_prop_car(root, props["traffic_sedan"] as PackedScene, Vector3(-5.8, 0.0, -2.2), -0.06, 1.31, 0.78)
