class_name GrandTourRoadInfra
extends RefCounted

## Extracted bridge, dirt fork, km post, scenic pullout, utility pole & roadside infrastructure builders for GrandTourWorld.

var _w: GrandTourWorld = null


func _init(world: GrandTourWorld) -> void:
	_w = world


func _build_bridge_structure(parent: Node3D, curve: Curve3D, c_len: float, half_w: float) -> void:
	var b_root: Node3D = Node3D.new()
	b_root.name = "ViaductStructure"
	parent.add_child(b_root)

	var segs: int = 18
	for i: int in range(segs):
		var d0: float = (float(i) / float(segs)) * c_len
		var d1: float = (float(i + 1) / float(segs)) * c_len
		var dm: float = (d0 + d1) * 0.5
		var p0: Vector3 = curve.sample_baked(d0)
		var p1: Vector3 = curve.sample_baked(d1)
		var pm: Vector3 = (p0 + p1) * 0.5
		var seg_vec: Vector3 = p1 - p0
		var seg_len: float = seg_vec.length()
		var fwd: Vector3 = Vector3(seg_vec.x, 0.0, seg_vec.z).normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		var yaw: float = atan2(-fwd.x, -fwd.z)

		# Twin parapet walls with collider
		for side: float in [-1.0, 1.0]:
			var wall: StaticBody3D = StaticBody3D.new()
			wall.collision_layer = 1
			wall.position = pm + right * (side * (half_w + 0.25)) + Vector3(0.0, 0.42, 0.0)
			wall.rotation.y = yaw
			b_root.add_child(wall)
			var wmi: MeshInstance3D = MeshInstance3D.new()
			var wbm: BoxMesh = BoxMesh.new()
			wbm.size = Vector3(0.45, 0.88, seg_len + 0.2)
			wmi.mesh = wbm
			wmi.material_override = _w._mat_bridge
			wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wall.add_child(wmi)
			var wc: CollisionShape3D = CollisionShape3D.new()
			var wbs: BoxShape3D = BoxShape3D.new()
			wbs.size = wbm.size
			wc.shape = wbs
			wall.add_child(wc)

		# Concrete piers every 3 segments
		if i % 3 == 1:
			var pier: MeshInstance3D = MeshInstance3D.new()
			var pbm: BoxMesh = BoxMesh.new()
			pbm.size = Vector3(half_w * 1.6, 30.0, 2.2)
			pier.mesh = pbm
			pier.position = curve.sample_baked(dm) + Vector3(0.0, -15.2, 0.0)
			pier.rotation.y = yaw
			pier.material_override = _w._mat_bridge
			pier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b_root.add_child(pier)


func _build_dirt_fork(parent: Node3D, main_curve: Curve3D, fork_curve: Curve3D, salvage_kind: String) -> void:
	var f_len: float = fork_curve.get_baked_length()
	var hw: float = GrandTourRules.ROAD_WIDTH_FORK * 0.5
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev_l: Vector3 = Vector3.ZERO
	var prev_r: Vector3 = Vector3.ZERO
	var segs: int = 20
	for i: int in range(segs + 1):
		var u: float = float(i) / float(segs)
		var d: float = u * f_len
		var pos: Vector3 = fork_curve.sample_baked(d)
		var p0: Vector3 = fork_curve.sample_baked(maxf(0.0, d - 1.5))
		var p1: Vector3 = fork_curve.sample_baked(minf(f_len, d + 1.5))
		var fwd: Vector3 = Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
		if fwd.length_squared() < 0.0001:
			fwd = Vector3(0.0, 0.0, -1.0)
		fwd = fwd.normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		# Offset outward from main highway right edge at entry/exit so fork never cuts across asphalt
		var edge_shift: float = (1.0 - smoothstep(0.0, 0.14, u) * smoothstep(0.0, 0.14, 1.0 - u)) * (GrandTourRules.ROAD_WIDTH_MAIN * 0.5 + hw - 0.15)
		var center: Vector3 = pos + right * edge_shift + Vector3(0.0, 0.02, 0.0)
		var cur_l: Vector3 = center - right * hw
		var cur_r: Vector3 = center + right * hw
		if i > 0:
			var fv0: float = float(i - 1) / float(segs)
			_w._add_quad_uv(st, prev_l, prev_r, cur_r, cur_l, Vector2(0.0, fv0), Vector2(1.0, fv0), Vector2(1.0, u), Vector2(0.0, u))
		prev_l = cur_l
		prev_r = cur_r
	st.generate_normals()
	_w._add_mesh_body(parent, "ForkDirtSurface", st.commit(), _w._mat_dirt, true, "surface_dirt")

	# Fork signpost at entrance
	var sp: Vector3 = main_curve.sample_baked(main_curve.get_baked_length() * 0.14)
	var sfwd: Vector3 = (main_curve.sample_baked(main_curve.get_baked_length() * 0.16) - sp)
	sfwd.y = 0.0
	if sfwd.length_squared() < 0.001:
		sfwd = Vector3(0.0, 0.0, -1.0)
	sfwd = sfwd.normalized()
	var sright: Vector3 = sfwd.cross(Vector3.UP).normalized()
	var sign_root: Node3D = Node3D.new()
	sign_root.name = "ForkSignpost"
	sign_root.position = sp + sright * 5.6
	sign_root.rotation.y = atan2(-sfwd.x, -sfwd.z)
	parent.add_child(sign_root)

	var post: MeshInstance3D = MeshInstance3D.new()
	var pm: BoxMesh = BoxMesh.new()
	pm.size = Vector3(0.14, 2.4, 0.14)
	post.mesh = pm
	post.position = Vector3(0.0, 1.2, 0.0)
	post.material_override = _w._mat_wood
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign_root.add_child(post)

	var board: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(2.4, 0.65, 0.08)
	board.mesh = bm
	board.position = Vector3(0.0, 2.25, 0.0)
	board.material_override = _w._mat_sign_green
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign_root.add_child(board)

	var lbl: Label3D = Label3D.new()
	lbl.text = "← MAIN HWY  |  DIRT CUT →"
	lbl.font_size = 28
	lbl.position = Vector3(0.0, 2.25, 0.06)
	lbl.modulate = Color(0.98, 0.94, 0.82)
	sign_root.add_child(lbl)

	# Guaranteed salvage stash mid-shortcut
	var mid_p: Vector3 = fork_curve.sample_baked(f_len * 0.5)
	var salv: StaticBody3D = _w.ROADSIDE_SALVAGE_SCRIPT.new() as StaticBody3D
	salv.set("salvage_kind", salvage_kind)
	salv.position = mid_p + Vector3(2.2, 0.08, 0.0)
	parent.add_child(salv)


func _spawn_km_post(parent: Node3D, pos: Vector3, fwd: Vector3, km_val: float, half_w: float) -> void:
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var root: Node3D = Node3D.new()
	root.name = "KMPost_%.1f" % km_val
	root.position = pos + right * (half_w + 1.45)
	root.rotation.y = atan2(-fwd.x, -fwd.z)
	parent.add_child(root)

	var post: MeshInstance3D = MeshInstance3D.new()
	var pm: BoxMesh = BoxMesh.new()
	pm.size = Vector3(0.18, 1.15, 0.12)
	post.mesh = pm
	post.position = Vector3(0.0, 0.57, 0.0)
	post.material_override = _w._mat_post_white
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(post)

	var lbl: Label3D = Label3D.new()
	lbl.text = "KM %.1f" % km_val
	lbl.font_size = 32
	lbl.position = Vector3(0.0, 1.25, 0.08)
	lbl.modulate = Color(1.0, 0.90, 0.60)
	lbl.shaded = true
	lbl.double_sided = false
	root.add_child(lbl)


func _build_scenic_pullout(parent: Node3D, curve: Curve3D, dist_m: float, side_sign: float, half_w: float, salvage_kind: String) -> void:
	var c_len: float = curve.get_baked_length()
	var p: Vector3 = curve.sample_baked(dist_m)
	var p0: Vector3 = curve.sample_baked(maxf(0.0, dist_m - 2.0))
	var p1: Vector3 = curve.sample_baked(minf(c_len, dist_m + 2.0))
	var fwd: Vector3 = Vector3(p1.x - p0.x, 0.0, p1.z - p0.z).normalized()
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var yaw: float = atan2(-fwd.x, -fwd.z)

	var root: Node3D = Node3D.new()
	root.name = "ScenicPullout"
	root.add_to_group("road_hazards")
	root.position = p + right * (side_sign * (half_w + 3.4))
	root.rotation.y = yaw
	parent.add_child(root)

	var pad: StaticBody3D = StaticBody3D.new()
	pad.collision_layer = 1
	root.add_child(pad)
	var pmi: MeshInstance3D = MeshInstance3D.new()
	var pbm: BoxMesh = BoxMesh.new()
	pbm.size = Vector3(6.2, 0.25, 11.0)
	pmi.mesh = pbm
	pmi.position = Vector3(0.0, -0.10, 0.0)
	pmi.material_override = _w._mat_dirt
	pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad.add_child(pmi)
	var pcol: CollisionShape3D = CollisionShape3D.new()
	var pbs: BoxShape3D = BoxShape3D.new()
	pbs.size = pbm.size
	pcol.shape = pbs
	pcol.position = Vector3(0.0, -0.10, 0.0)
	pad.add_child(pcol)

	var bench: StaticBody3D = _w.SCENIC_BENCH_SCRIPT.new() as StaticBody3D
	bench.position = Vector3(side_sign * 1.6, 0.0, -1.6)
	bench.rotation.y = -side_sign * PI * 0.5
	root.add_child(bench)
	var seat: MeshInstance3D = MeshInstance3D.new()
	var sbm: BoxMesh = BoxMesh.new()
	sbm.size = Vector3(1.5, 0.45, 0.5)
	seat.mesh = sbm
	seat.position = Vector3(0.0, 0.22, 0.0)
	seat.material_override = _w._mat_wood
	bench.add_child(seat)
	var bcol: CollisionShape3D = CollisionShape3D.new()
	var bbs: BoxShape3D = BoxShape3D.new()
	bbs.size = Vector3(1.6, 0.6, 0.6)
	bcol.shape = bbs
	bcol.position = Vector3(0.0, 0.3, 0.0)
	bench.add_child(bcol)

	var salv: StaticBody3D = _w.ROADSIDE_SALVAGE_SCRIPT.new() as StaticBody3D
	salv.set("salvage_kind", salvage_kind)
	salv.position = Vector3(0.0, 0.04, 2.2)
	root.add_child(salv)

	# Pack 18A: Add classic carved stone spring fountain on Timber Ridge Highway scenic pullouts
	if _w.peninsula != null and str(_w.peninsula.expedition_id) in ["timber_ridge_highway", "safranbolu_bartin"]:
		var sp_m: Mesh = _w._highland_meshes.get("stone_spring", null) as Mesh
		if sp_m != null:
			var sp_mi: MeshInstance3D = MeshInstance3D.new()
			sp_mi.mesh = sp_m
			sp_mi.position = Vector3(side_sign * 1.4, -0.06, -3.8)
			sp_mi.rotation.y = -side_sign * PI * 0.5
			sp_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(sp_mi)


func _add_catenary_wire(st: SurfaceTool, a: Vector3, b: Vector3, sag: float, half_thick: float) -> void:
	var segs: int = 8
	var prev_p: Vector3 = a
	var side_vec: Vector3 = (b - a).cross(Vector3.UP)
	if side_vec.length_squared() < 0.001:
		side_vec = Vector3.RIGHT
	side_vec = side_vec.normalized() * half_thick
	for i: int in range(1, segs + 1):
		var u: float = float(i) / float(segs)
		var cur_p: Vector3 = a.lerp(b, u)
		cur_p.y -= sin(PI * u) * sag
		_w._add_quad(st, prev_p - side_vec, prev_p + side_vec, cur_p + side_vec, cur_p - side_vec)
		prev_p = cur_p


func _build_roadside_infrastructure(parent: Node3D, chunk: Dictionary) -> void:
	var idx: int = int(chunk["idx"])
	var biome: String = str(chunk["biome"])
	var is_bridge: bool = bool(chunk["is_bridge"])
	var half_w: float = float(chunk["width"]) * 0.5
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var stop_info: Dictionary = chunk["stop"] as Dictionary
	var has_stop: bool = not stop_info.is_empty()
	var stop_dist: float = float(stop_info.get("dist_m", -999.0))
	var has_town: bool = not str(chunk.get("town_kind", "")).is_empty()
	var town_dist: float = float(chunk.get("town_dist_m", -999.0))
	var town_side: float = float(chunk.get("town_side", 1.0))
	var water_side: float = float(chunk.get("water_side", -1.0))
	var pole_side: float = -water_side if (biome == "aegean_coast") else 1.0
	var drop_side: float = water_side if (biome == "aegean_coast" or biome == "coastal_lagoon") else (-1.0 if float(chunk.get("asymmetry", 0.0)) >= 0.0 else 1.0)

	var is_finish_c: bool = bool(chunk.get("is_finish", false))
	var sp_infra: String = str(chunk.get("set_piece_kind", ""))
	var max_infra_d: float = (c_len - 50.0) if is_finish_c else (c_len - 18.0)
	var max_rail_d: float = (c_len - 46.0) if is_finish_c else (c_len - 10.0)
	var ford_dists: Array[float] = []
	for hz_f: Variant in (chunk.get("hazards", []) as Array):
		var hdf: Dictionary = hz_f as Dictionary
		if str(hdf.get("kind", "")) == "water_ford":
			ford_dists.append(float(hdf.get("dist_m", -999.0)))
	var sp_skip_lo: float = -999.0
	var sp_skip_hi: float = -999.0
	match sp_infra:
		"alpine_dam_wall":
			sp_skip_lo = c_len * 0.20
			sp_skip_hi = c_len * 0.80
		"ancient_aqueduct":
			sp_skip_lo = c_len * 0.42
			sp_skip_hi = c_len * 0.58
		"timber_mud_ford":
			sp_skip_lo = c_len * 0.36
			sp_skip_hi = c_len * 0.64
		"quarry_bypass":
			sp_skip_lo = c_len * 0.34
			sp_skip_hi = c_len * 0.68
		"highland_teahouse_stop":
			sp_skip_lo = maxf(0.0, c_len * 0.50 - 20.0)
			sp_skip_hi = minf(c_len, c_len * 0.50 + 20.0)
		"mistwood_pass_summit":
			sp_skip_lo = maxf(0.0, c_len * 0.50 - 12.0)
			sp_skip_hi = minf(c_len, c_len * 0.50 + 12.0)
		"cedar_gorge_hamlet":
			sp_skip_lo = maxf(0.0, c_len * 0.50 - 26.0)
			sp_skip_hi = minf(c_len, c_len * 0.50 + 26.0)
		"finish_riverbend_bridge":
			sp_skip_lo = maxf(0.0, c_len - 46.0)
			sp_skip_hi = c_len + 4.0
	var vig_infra: String = str(chunk.get("vignette_kind", ""))
	if vig_infra == "canyon_rock_overhang":
		sp_skip_lo = c_len * 0.38
		sp_skip_hi = c_len * 0.64
	elif vig_infra == "alpine_snow_shed":
		sp_skip_lo = c_len * 0.36
		sp_skip_hi = c_len * 0.64
	elif vig_infra in ["canyon_abandoned_gas", "woods_sawmill_yard", "lagoon_boat_dock", "cape_weather_station"]:
		sp_skip_lo = c_len * 0.42
		sp_skip_hi = c_len * 0.56

	# A. Utility Poles + Sagging Catenary Power Lines along inland shoulder
	if not is_bridge:
		var poles_root: Node3D = Node3D.new()
		poles_root.name = "UtilityPoles"
		parent.add_child(poles_root)
		var wire_st: SurfaceTool = SurfaceTool.new()
		wire_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pole_tfs: Array[Transform3D] = []
		var has_wires: bool = false
		var has_prev: bool = false
		var prev_l_w: Vector3 = Vector3.ZERO
		var prev_r_w: Vector3 = Vector3.ZERO
		var d: float = 20.0
		while d < max_infra_d:
			if has_stop and absf(d - stop_dist) < 34.0:
				has_prev = false
				d += 45.0
				continue
			if has_town and absf(d - town_dist) < 28.0 and (pole_side * town_side > 0.0):
				has_prev = false
				d += 45.0
				continue
			var near_ford_p: bool = false
			for fd: float in ford_dists:
				if absf(d - fd) < 14.0:
					near_ford_p = true
					break
			if near_ford_p or (d >= sp_skip_lo and d <= sp_skip_hi):
				has_prev = false
				d += 45.0
				continue
			var p: Vector3 = curve.sample_baked(d)
			var p1: Vector3 = curve.sample_baked(minf(c_len, d + 2.0))
			var fwd: Vector3 = Vector3(p1.x - p.x, 0.0, p1.z - p.z).normalized()
			var right: Vector3 = fwd.cross(Vector3.UP).normalized()
			var lat: float = (half_w + 3.4) * pole_side
			var pp: Vector3 = p + right * lat
			pp.y = _w.peninsula.sample_side_terrain_y(pp.x, pp.z, p.y, lat, half_w, biome, false, 0.0) - 0.15
			var yaw: float = atan2(-fwd.x, -fwd.z)

			pole_tfs.append(Transform3D(Basis(Vector3.UP, yaw), pp))

			var cur_l_w: Vector3 = pp + Vector3(0.0, 6.32, 0.0) - right * 0.90
			var cur_r_w: Vector3 = pp + Vector3(0.0, 6.32, 0.0) + right * 0.90
			if has_prev:
				_add_catenary_wire(wire_st, prev_l_w, cur_l_w, 0.78, 0.032)
				_add_catenary_wire(wire_st, prev_r_w, cur_r_w, 0.78, 0.032)
				has_wires = true
			prev_l_w = cur_l_w
			prev_r_w = cur_r_w
			has_prev = true
			d += 45.0
		if not pole_tfs.is_empty():
			if _w._utility_pole_mesh == null:
				_w._utility_pole_mesh = _build_utility_pole_mesh()
			_w._register_world_batch(int(chunk["idx"]), "MM_UtilityPoles", _w._utility_pole_mesh, pole_tfs)
		if has_wires:
			wire_st.generate_normals()
			var wire_mi: MeshInstance3D = MeshInstance3D.new()
			wire_mi.name = "PowerLines"
			wire_mi.mesh = wire_st.commit()
			wire_mi.material_override = _w._mat_wire
			wire_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			poles_root.add_child(wire_mi)

	# B. Biome-Specific Roadside Barriers (Stone Walls / Lagoon Twin Rails / Wooden Guardrails)
	if not is_bridge:
		var wall_tfs: Array[Transform3D] = []
		var rail_tfs: Array[Transform3D] = []
		var fence_rural_tfs: Array[Transform3D] = []
		var wall_canyon_tfs: Array[Transform3D] = []
		var barrier_alpine_tfs: Array[Transform3D] = []
		var sz_id_b: String = str(chunk.get("sub_zone_id", ""))
		var is_coast: bool = biome == "aegean_coast"
		var is_lagoon: bool = biome == "coastal_lagoon"
		var is_canyon: bool = biome == "terracotta_canyon"
		var is_alpine_b: bool = (biome == "alpine_pass" or sz_id_b.begins_with("mistwood_"))
		var is_rural_fence_b: bool = (biome == "autumn_orchard" or sz_id_b == "timber_foothills" or sz_id_b == "riverbend_road" or sz_id_b == "riverbend_approach")
		var retaining_wall_tfs: Array[Transform3D] = []
		var wants_retaining: bool = (sz_id_b in ["timber_pine_climb", "mistwood_switchbacks", "mistwood_summit"]) and _w._prop_mesh_cache.has("mossy_retaining_wall")
		var step_m: float = 5.4 if is_coast else (6.6 if is_canyon else 6.2)
		var wd: float = 10.0
		while wd < max_rail_d:
			if has_stop and absf(wd - stop_dist) < 34.0:
				wd += step_m
				continue
			if has_town and absf(wd - town_dist) < 22.0 and (drop_side * town_side > 0.0):
				wd += step_m
				continue
			var near_ford_r: bool = false
			for fd: float in ford_dists:
				if absf(wd - fd) < 14.0:
					near_ford_r = true
					break
			if near_ford_r or (wd >= sp_skip_lo and wd <= sp_skip_hi):
				wd += step_m
				continue
			var wp: Vector3 = curve.sample_baked(wd)
			var wp1: Vector3 = curve.sample_baked(minf(c_len, wd + 2.0))
			var wfwd: Vector3 = Vector3(wp1.x - wp.x, 0.0, wp1.z - wp.z).normalized()
			var wright: Vector3 = wfwd.cross(Vector3.UP).normalized()
			var wyaw: float = atan2(-wfwd.x, -wfwd.z)
			var out_lat: float = half_w + 1.05
			var out_p: Vector3 = wp + wright * (drop_side * out_lat)
			out_p.y = wp.y - 0.10
			var tf_out: Transform3D = Transform3D(Basis.from_euler(Vector3(0.0, wyaw, 0.0)), out_p)
			if is_coast:
				wall_tfs.append(tf_out)
				if int(wd / step_m) % 5 < 3:
					var hill_lat: float = -water_side * (half_w + 4.8)
					var in_p: Vector3 = wp + wright * hill_lat
					in_p.y = _w.peninsula.sample_side_terrain_y(in_p.x, in_p.z, wp.y, hill_lat, half_w, biome, false, 0.0) - 0.12
					wall_tfs.append(Transform3D(Basis.from_euler(Vector3(0.0, wyaw, 0.0)), in_p))
			elif is_lagoon:
				# Twin wooden causeway rails over shallow lagoon water!
				rail_tfs.append(tf_out)
				var r_in_p: Vector3 = wp - wright * (drop_side * out_lat)
				r_in_p.y = wp.y - 0.10
				rail_tfs.append(Transform3D(Basis.from_euler(Vector3(0.0, wyaw, 0.0)), r_in_p))
			elif is_canyon:
				if int(wd / step_m) % 3 == 0:
					if _w._prop_mesh_cache.has("wall_canyon"):
						wall_canyon_tfs.append(tf_out)
					else:
						wall_tfs.append(tf_out)
			elif is_alpine_b and _w._prop_mesh_cache.has("barrier_alpine"):
				barrier_alpine_tfs.append(tf_out)
			elif is_rural_fence_b and _w._prop_mesh_cache.has("fence_rural"):
				fence_rural_tfs.append(tf_out)
			else:
				rail_tfs.append(tf_out)
			# Fix 3: Mossy hillside retaining wall strictly on steep single-side rock cuts, clear of signs/lamps/poles
			if wants_retaining and wd >= 44.0 and absf(wd - 87.0) >= 14.0 and (not has_stop or absf(wd - stop_dist) >= 38.0):
				var rp_12_l: Vector3 = wp - wright * (half_w + 12.0)
				var rp_18_l: Vector3 = wp - wright * (half_w + 18.0)
				var ry_12_l: float = float(_w.peninsula.sample_terrain_y(rp_12_l.x, rp_12_l.z))
				var ry_18_l: float = float(_w.peninsula.sample_terrain_y(rp_18_l.x, rp_18_l.z))
				var rp_12_r: Vector3 = wp + wright * (half_w + 12.0)
				var rp_18_r: Vector3 = wp + wright * (half_w + 18.0)
				var ry_12_r: float = float(_w.peninsula.sample_terrain_y(rp_12_r.x, rp_12_r.z))
				var ry_18_r: float = float(_w.peninsula.sample_terrain_y(rp_18_r.x, rp_18_r.z))
				var ok_l: bool = (ry_12_l >= wp.y + 3.2 and ry_18_l >= wp.y + 5.2)
				var ok_r: bool = (ry_12_r >= wp.y + 3.2 and ry_18_r >= wp.y + 5.2)
				var pick_side: float = 0.0
				if ok_l and ry_18_l >= ry_18_r + 1.5:
					pick_side = -1.0
				elif ok_r and ry_18_r >= ry_18_l + 1.5:
					pick_side = 1.0
				if pick_side != 0.0:
					var rp_wall: Vector3 = wp + wright * (pick_side * (half_w + 4.45))
					retaining_wall_tfs.append(Transform3D(Basis.from_euler(Vector3(0.0, wyaw, 0.0)), Vector3(rp_wall.x, wp.y - 0.50, rp_wall.z)))
			wd += step_m
		var b_ci: int = int(chunk["idx"])
		if not wall_tfs.is_empty() and _w._prop_mesh_cache.has("stone_wall"):
			_w._register_world_batch(b_ci, "MM_StoneWall", _w._prop_mesh_cache["stone_wall"] as Mesh, wall_tfs)
		if not rail_tfs.is_empty() and _w._prop_mesh_cache.has("guardrail"):
			_w._register_world_batch(b_ci, "MM_Guardrail", _w._prop_mesh_cache["guardrail"] as Mesh, rail_tfs)
		if not fence_rural_tfs.is_empty() and _w._prop_mesh_cache.has("fence_rural"):
			_w._register_world_batch(b_ci, "MM_FenceRural", _w._prop_mesh_cache["fence_rural"] as Mesh, fence_rural_tfs)
		if not wall_canyon_tfs.is_empty() and _w._prop_mesh_cache.has("wall_canyon"):
			_w._register_world_batch(b_ci, "MM_WallCanyon", _w._prop_mesh_cache["wall_canyon"] as Mesh, wall_canyon_tfs)
		if not barrier_alpine_tfs.is_empty() and _w._prop_mesh_cache.has("barrier_alpine"):
			_w._register_world_batch(b_ci, "MM_BarrierAlpine", _w._prop_mesh_cache["barrier_alpine"] as Mesh, barrier_alpine_tfs)
		if not retaining_wall_tfs.is_empty() and _w._prop_mesh_cache.has("mossy_retaining_wall"):
			_w._register_world_batch(b_ci, "MM_MossyRetainingWall", _w._prop_mesh_cache["mossy_retaining_wall"] as Mesh, retaining_wall_tfs)

	# C. Retro Highway Advisory Sign at biome transition / bridge / gallery / hairpin entry
	var sign_text: String = ""
	var phrase_k: String = str(chunk.get("phrase_kind", ""))
	if is_bridge:
		sign_text = "CANYON VIADUCT"
	elif bool(chunk.get("gallery_mode", false)):
		sign_text = "ROCK GALLERY AHEAD"
	elif idx > 0 and not str(chunk.get("sub_zone_id", "")).is_empty() and str(chunk.get("sub_zone_id", "")) != str(_w.peninsula.get_chunk(idx - 1).get("sub_zone_id", "")):
		sign_text = str(chunk.get("sub_zone_name", "")).to_upper()
	elif phrase_k == "alpine_hairpin_ladder":
		sign_text = "HAIRPIN SWITCHBACKS"
	elif phrase_k == "coastal_cliff_tight" or phrase_k == "canyon_switchback_gorge":
		sign_text = "SHARP CURVES • SLOW"
	elif phrase_k == "forest_logging_track":
		sign_text = "WINDING LOGGING RD"
	elif idx > 0 and str(_w.peninsula.get_chunk(idx - 1)["biome"]) != biome:
		match biome:
			"aegean_coast":
				sign_text = "AEGEAN COAST HWY"
			"coastal_lagoon":
				sign_text = "LAGOON CAUSEWAY"
			"terracotta_canyon":
				sign_text = "TERRACOTTA GORGE"
			"twin_peaks_woods":
				sign_text = "TWIN PEAKS VALLEY"
			"autumn_orchard":
				sign_text = "AUTUMN RIDGE"
			"alpine_pass":
				sign_text = "ALPINE SLATE PASS"
	if not sign_text.is_empty() and not has_stop:
		var sd: float = 28.0
		var sp: Vector3 = curve.sample_baked(sd)
		var sp1: Vector3 = curve.sample_baked(minf(c_len, sd + 2.0))
		var sfwd: Vector3 = Vector3(sp1.x - sp.x, 0.0, sp1.z - sp.z).normalized()
		var sright: Vector3 = sfwd.cross(Vector3.UP).normalized()
		var sroot: Node3D = Node3D.new()
		sroot.name = "HighwaySign"
		sroot.position = sp + sright * (half_w + 1.8)
		sroot.rotation.y = atan2(-sfwd.x, -sfwd.z)
		parent.add_child(sroot)
		var post_mi: MeshInstance3D = MeshInstance3D.new()
		var pm: BoxMesh = BoxMesh.new()
		pm.size = Vector3(0.12, 1.95, 0.12)
		post_mi.mesh = pm
		post_mi.position = Vector3(0.0, 0.97, 0.0)
		post_mi.material_override = _w._mat_post_white
		post_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sroot.add_child(post_mi)
		var panel_mi: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(3.6, 0.78, 0.08)
		panel_mi.mesh = bm
		panel_mi.position = Vector3(0.0, 2.35, 0.0)
		panel_mi.material_override = _w._mat_sign_warn
		panel_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sroot.add_child(panel_mi)
		var lbl: Label3D = Label3D.new()
		lbl.text = sign_text
		lbl.font_size = 24
		lbl.pixel_size = 0.0062
		lbl.position = Vector3(0.0, 2.35, 0.06)
		lbl.modulate = Color(0.12, 0.10, 0.08)
		sroot.add_child(lbl)


func _build_utility_pole_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.11
	cyl.bottom_radius = 0.15
	cyl.height = 6.8
	cyl.radial_segments = 6
	st.append_from(cyl, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 3.4, 0.0)))
	var arm: BoxMesh = BoxMesh.new()
	arm.size = Vector3(2.2, 0.14, 0.14)
	st.append_from(arm, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 6.25, 0.0)))
	var mesh: ArrayMesh = st.commit()
	if mesh != null and _w._mat_wood != null:
		mesh.surface_set_material(0, _w._mat_wood)
	return mesh
