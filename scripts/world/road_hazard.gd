class_name RoadHazardBuilder
extends RefCounted


static func _sample_frame(curve: Curve3D, dist_m: float) -> Dictionary:
	var c_len: float = curve.get_baked_length()
	var d: float = clampf(dist_m, 2.0, maxf(2.0, c_len - 2.0))
	var pos: Vector3 = curve.sample_baked(d)
	var p0: Vector3 = curve.sample_baked(maxf(0.0, d - 2.0))
	var p1: Vector3 = curve.sample_baked(minf(c_len, d + 2.0))
	var fwd: Vector3 = Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
	if fwd.length_squared() < 0.0001:
		fwd = Vector3(0.0, 0.0, -1.0)
	fwd = fwd.normalized()
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	return {"pos": pos, "fwd": fwd, "right": right, "yaw": atan2(-fwd.x, -fwd.z)}


static func spawn_pothole_cluster(
	parent: Node3D,
	curve: Curve3D,
	dist_m: float,
	side_sign: float,
	mat_dark: StandardMaterial3D,
	mat_dirt: StandardMaterial3D
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Hazard_Potholes"
	root.add_to_group("road_hazards")
	parent.add_child(root)

	var offsets: Array[Vector2] = [
		Vector2(side_sign * 1.9, -4.5),
		Vector2(side_sign * 2.5, -0.8),
		Vector2(side_sign * 1.5, 3.2),
		Vector2(-side_sign * 1.8, 6.2)
	]
	for oi: int in range(offsets.size()):
		var off: Vector2 = offsets[oi]
		var fr: Dictionary = _sample_frame(curve, dist_m + off.y)
		var bp: Vector3 = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * off.x
		var sb: StaticBody3D = StaticBody3D.new()
		sb.collision_layer = 1
		sb.add_to_group("surface_dirt")
		sb.position = bp
		sb.rotation.y = float(fr["yaw"]) + float(oi) * 0.35
		root.add_child(sb)

		# Dark cracked patch visual
		var patch: MeshInstance3D = MeshInstance3D.new()
		var pm: CylinderMesh = CylinderMesh.new()
		pm.top_radius = 1.05
		pm.bottom_radius = 1.18
		pm.height = 0.05
		pm.radial_segments = 7
		patch.mesh = pm
		patch.position = Vector3(0.0, 0.02, 0.0)
		patch.material_override = mat_dark if oi % 2 == 0 else mat_dirt
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sb.add_child(patch)

		# Low physical bump ridge to visibly jolt suspension + trigger suspension_thump
		var col: CollisionShape3D = CollisionShape3D.new()
		var bs: BoxShape3D = BoxShape3D.new()
		bs.size = Vector3(1.55, 0.11, 0.65)
		col.shape = bs
		col.position = Vector3(0.0, 0.055, 0.0)
		sb.add_child(col)
	return root


static func spawn_rockslide(
	parent: Node3D,
	curve: Curve3D,
	dist_m: float,
	side_sign: float,
	boulder_scene: PackedScene,
	mat_cone: StandardMaterial3D
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Hazard_Rockslide"
	root.add_to_group("road_hazards")
	parent.add_child(root)

	var specs: Array = [
		[Vector2(side_sign * 2.9, -2.0), 0.72],
		[Vector2(side_sign * 2.1, 0.6), 0.56],
		[Vector2(side_sign * 3.4, 2.4), 0.85]
	]
	for sp: Array in specs:
		var off: Vector2 = sp[0] as Vector2
		var sc: float = float(sp[1])
		var fr: Dictionary = _sample_frame(curve, dist_m + off.y)
		var rp: Vector3 = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * off.x
		var sb: StaticBody3D = StaticBody3D.new()
		sb.collision_layer = 1
		sb.position = rp
		sb.rotation.y = float(fr["yaw"]) + sc * 2.1
		root.add_child(sb)
		if boulder_scene != null:
			var mi: Node3D = boulder_scene.instantiate() as Node3D
			mi.scale = Vector3.ONE * sc
			sb.add_child(mi)
		var col: CollisionShape3D = CollisionShape3D.new()
		var cs: SphereShape3D = SphereShape3D.new()
		cs.radius = 0.62 * sc
		col.shape = cs
		col.position = Vector3(0.0, 0.42 * sc, 0.0)
		sb.add_child(col)

	# Orange warning cones before & after slide
	for cone_dz: float in [-8.5, 8.5]:
		var fr_c: Dictionary = _sample_frame(curve, dist_m + cone_dz)
		var cp: Vector3 = (fr_c["pos"] as Vector3) + (fr_c["right"] as Vector3) * (side_sign * 2.0)
		var cone: MeshInstance3D = MeshInstance3D.new()
		var cm: CylinderMesh = CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 0.22
		cm.height = 0.58
		cm.radial_segments = 6
		cone.mesh = cm
		cone.position = cp + Vector3(0.0, 0.29, 0.0)
		cone.material_override = mat_cone
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(cone)
	return root


static func spawn_fallen_log(
	parent: Node3D,
	curve: Curve3D,
	dist_m: float,
	side_sign: float,
	mat_wood: StandardMaterial3D
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Hazard_FallenLog"
	root.add_to_group("road_hazards")
	parent.add_child(root)

	var fr: Dictionary = _sample_frame(curve, dist_m)
	var lp: Vector3 = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * (side_sign * 2.65)
	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = lp + Vector3(0.0, 0.26, 0.0)
	sb.rotation.y = float(fr["yaw"]) + side_sign * 0.22
	root.add_child(sb)

	var log_mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.24
	cm.bottom_radius = 0.30
	cm.height = 4.6
	cm.radial_segments = 7
	log_mi.mesh = cm
	log_mi.rotation.z = PI * 0.5
	log_mi.material_override = mat_wood
	log_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(log_mi)

	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(4.5, 0.44, 0.48)
	col.shape = bs
	sb.add_child(col)
	return root


static func spawn_broken_traffic(
	parent: Node3D,
	curve: Curve3D,
	dist_m: float,
	side_sign: float,
	car_scene: PackedScene
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Hazard_BrokenCar"
	root.add_to_group("road_hazards")
	parent.add_child(root)

	var fr: Dictionary = _sample_frame(curve, dist_m)
	var cp: Vector3 = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * (side_sign * 3.15)
	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = cp + Vector3(0.0, 0.04, 0.0)
	sb.rotation.y = float(fr["yaw"]) + side_sign * 0.14
	root.add_child(sb)

	if car_scene != null:
		var m: Node3D = car_scene.instantiate() as Node3D
		sb.add_child(m)

	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(1.85, 1.35, 4.3)
	col.shape = bs
	col.position = Vector3(0.0, 0.68, 0.0)
	sb.add_child(col)

	# White steam plume rising from broken hood
	var steam: GPUParticles3D = GPUParticles3D.new()
	steam.amount = 18
	steam.lifetime = 1.8
	steam.position = Vector3(0.0, 0.95, -1.65)
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 22.0
	proc.initial_velocity_min = 0.6
	proc.initial_velocity_max = 1.2
	proc.gravity = Vector3(0.15, 0.4, 0.0)
	steam.process_material = proc
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	sm.radial_segments = 6
	sm.rings = 3
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.90, 0.92, 0.95, 0.38)
	smat.render_priority = 2
	sm.material = smat
	steam.draw_pass_1 = sm
	sb.add_child(steam)

	# Amber warning light behind car
	var hazard_orb: MeshInstance3D = MeshInstance3D.new()
	var om: BoxMesh = BoxMesh.new()
	om.size = Vector3(0.45, 0.35, 0.06)
	hazard_orb.mesh = om
	hazard_orb.position = Vector3(0.0, 0.22, 3.6)
	var omat: StandardMaterial3D = StandardMaterial3D.new()
	omat.albedo_color = Color(1.0, 0.44, 0.08)
	omat.emission_enabled = true
	omat.emission = Color(1.0, 0.46, 0.08)
	omat.emission_energy_multiplier = 2.0
	hazard_orb.material_override = omat
	hazard_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(hazard_orb)
	return root


static func _add_advisory_sign(
	parent: Node3D,
	curve: Curve3D,
	dist_m: float,
	side_offset: float,
	text: String,
	mat_wood: Material,
	mat_warn: Material
) -> void:
	var fr: Dictionary = _sample_frame(curve, dist_m)
	var root: Node3D = Node3D.new()
	root.position = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * side_offset
	root.rotation.y = float(fr["yaw"])
	parent.add_child(root)

	var post: MeshInstance3D = MeshInstance3D.new()
	var pm: BoxMesh = BoxMesh.new()
	pm.size = Vector3(0.14, 1.68, 0.14)
	post.mesh = pm
	post.position = Vector3(0.0, 0.84, 0.0)
	post.material_override = mat_wood
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(post)

	var board: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(2.35, 1.0, 0.08)
	board.mesh = bm
	board.position = Vector3(0.0, 2.15, 0.0)
	board.material_override = mat_warn
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(board)

	for sz: float in [0.06, -0.06]:
		var lbl: Label3D = Label3D.new()
		lbl.text = text
		lbl.font_size = 34
		lbl.pixel_size = 0.0072
		lbl.outline_size = 4
		lbl.position = Vector3(0.0, 2.15, sz)
		if sz < 0.0:
			lbl.rotation.y = PI
		lbl.modulate = Color(0.12, 0.09, 0.06)
		root.add_child(lbl)


static func spawn_mud_bog(
	parent: Node3D,
	curve: Curve3D,
	dist_m: float,
	half_w: float,
	mat_mud: Material,
	mat_wood: Material,
	mat_warn: Material
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Hazard_MudBog"
	root.add_to_group("road_hazards")
	root.add_to_group("gt_mud_bogs")
	parent.add_child(root)

	var bog_len: float = 20.0
	var bog_hw: float = half_w + 0.65
	var segs: int = 6
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev_l: Vector3 = Vector3.ZERO
	var prev_r: Vector3 = Vector3.ZERO

	var sb: StaticBody3D = StaticBody3D.new()
	sb.name = "MudBogSurface"
	sb.collision_layer = 1
	sb.add_to_group("surface_mud")
	root.add_child(sb)

	for i: int in range(segs + 1):
		var u: float = float(i) / float(segs)
		var d: float = dist_m + lerpf(-bog_len * 0.5, bog_len * 0.5, u)
		var fr: Dictionary = _sample_frame(curve, d)
		var bp: Vector3 = (fr["pos"] as Vector3) + Vector3(0.0, 0.038, 0.0)
		var br: Vector3 = fr["right"] as Vector3
		var cur_l: Vector3 = bp - br * bog_hw
		var cur_r: Vector3 = bp + br * bog_hw
		if i > 0:
			var v0: float = float(i - 1) / float(segs)
			# Godot CW front-face winding (normal points +Y for Jolt downward raycasts!)
			st.set_uv(Vector2(0.0, v0))
			st.add_vertex(prev_l)
			st.set_uv(Vector2(1.0, u))
			st.add_vertex(cur_r)
			st.set_uv(Vector2(1.0, v0))
			st.add_vertex(prev_r)
			st.set_uv(Vector2(0.0, v0))
			st.add_vertex(prev_l)
			st.set_uv(Vector2(0.0, u))
			st.add_vertex(cur_l)
			st.set_uv(Vector2(1.0, u))
			st.add_vertex(cur_r)
		prev_l = cur_l
		prev_r = cur_r

	st.generate_normals()
	var mud_mesh: ArrayMesh = st.commit()
	var mud_mi: MeshInstance3D = MeshInstance3D.new()
	mud_mi.mesh = mud_mesh
	mud_mi.material_override = mat_mud
	mud_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mud_mi)

	var mud_shape: ConcavePolygonShape3D = mud_mesh.create_trimesh_shape()
	mud_shape.backface_collision = true
	var mud_col: CollisionShape3D = CollisionShape3D.new()
	mud_col.shape = mud_shape
	sb.add_child(mud_col)

	# 4 half-sunk weathered corduroy log planks near bog edges
	for plank_spec: Array in [[-5.6, -1.0], [-2.2, 1.0], [2.4, -1.0], [5.8, 1.0]]:
		var fr_p: Dictionary = _sample_frame(curve, dist_m + float(plank_spec[0]))
		var side_p: float = float(plank_spec[1])
		var plank: MeshInstance3D = MeshInstance3D.new()
		var pbm: BoxMesh = BoxMesh.new()
		pbm.size = Vector3(2.8, 0.14, 0.36)
		plank.mesh = pbm
		plank.position = (fr_p["pos"] as Vector3) + (fr_p["right"] as Vector3) * (side_p * (half_w - 0.9)) + Vector3(0.0, 0.03, 0.0)
		plank.rotation = Vector3(0.0, float(fr_p["yaw"]) + side_p * 0.18, side_p * 0.04)
		plank.material_override = mat_wood
		plank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(plank)

	# Red/white roadside bog stakes
	var mat_red: StandardMaterial3D = StandardMaterial3D.new()
	mat_red.albedo_color = Color(0.84, 0.18, 0.14)
	mat_red.roughness = 0.6
	var mat_white: StandardMaterial3D = StandardMaterial3D.new()
	mat_white.albedo_color = Color(0.94, 0.92, 0.88)
	mat_white.roughness = 0.6
	for dz: float in [-9.0, 9.0]:
		var fr_s: Dictionary = _sample_frame(curve, dist_m + dz)
		for side_s: float in [-1.0, 1.0]:
			var sp: Vector3 = (fr_s["pos"] as Vector3) + (fr_s["right"] as Vector3) * (side_s * (half_w + 1.05))
			var stake: MeshInstance3D = MeshInstance3D.new()
			var sm: CylinderMesh = CylinderMesh.new()
			sm.top_radius = 0.06
			sm.bottom_radius = 0.07
			sm.height = 1.05
			sm.radial_segments = 6
			stake.mesh = sm
			stake.position = sp + Vector3(0.0, 0.52, 0.0)
			stake.material_override = mat_white
			stake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(stake)
			var cap: MeshInstance3D = MeshInstance3D.new()
			var cm: CylinderMesh = CylinderMesh.new()
			cm.top_radius = 0.068
			cm.bottom_radius = 0.068
			cm.height = 0.24
			cm.radial_segments = 6
			cap.mesh = cm
			cap.position = sp + Vector3(0.0, 0.92, 0.0)
			cap.material_override = mat_red
			cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(cap)

	_add_advisory_sign(root, curve, dist_m - 24.0, half_w + 1.65, "MUD BOG\nAWD ADVISED", mat_wood, mat_warn)
	return root


static func spawn_water_ford(
	parent: Node3D,
	curve: Curve3D,
	dist_m: float,
	half_w: float,
	mat_water: Material,
	mat_gravel: Material,
	mat_post_white: Material,
	mat_warn: Material,
	rules: GrandTourRules = null
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Hazard_WaterFord"
	root.add_to_group("road_hazards")
	root.add_to_group("gt_water_fords")
	parent.add_child(root)

	var ford_len: float = 16.4
	var ford_hw: float = half_w + 0.25

	# Smooth curve-hugging submerged wet roadbed + trimesh collision (ZERO stair-stepped boxes!)
	var bed_st: SurfaceTool = SurfaceTool.new()
	bed_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bed_segs: int = 7
	var prev_bl: Vector3 = Vector3.ZERO
	var prev_br: Vector3 = Vector3.ZERO
	for i: int in range(bed_segs + 1):
		var u: float = float(i) / float(bed_segs)
		var d: float = dist_m + lerpf(-ford_len * 0.5, ford_len * 0.5, u)
		var fr_b: Dictionary = _sample_frame(curve, d)
		var bp: Vector3 = (fr_b["pos"] as Vector3) + Vector3(0.0, 0.032, 0.0)
		var br: Vector3 = fr_b["right"] as Vector3
		var cur_bl: Vector3 = bp - br * ford_hw
		var cur_br: Vector3 = bp + br * ford_hw
		if i > 0:
			var v0: float = float(i - 1) / float(bed_segs)
			bed_st.set_uv(Vector2(0.0, v0))
			bed_st.add_vertex(prev_bl)
			bed_st.set_uv(Vector2(1.0, u))
			bed_st.add_vertex(cur_br)
			bed_st.set_uv(Vector2(1.0, v0))
			bed_st.add_vertex(prev_br)
			bed_st.set_uv(Vector2(0.0, v0))
			bed_st.add_vertex(prev_bl)
			bed_st.set_uv(Vector2(0.0, u))
			bed_st.add_vertex(cur_bl)
			bed_st.set_uv(Vector2(1.0, u))
			bed_st.add_vertex(cur_br)
		prev_bl = cur_bl
		prev_br = cur_br
	bed_st.generate_normals()
	var bed_mesh: ArrayMesh = bed_st.commit()

	var sb: StaticBody3D = StaticBody3D.new()
	sb.name = "WaterFordBed"
	sb.collision_layer = 1
	sb.add_to_group("surface_water_ford")
	root.add_child(sb)
	var bed_shape: ConcavePolygonShape3D = bed_mesh.create_trimesh_shape()
	bed_shape.backface_collision = true
	var bed_col: CollisionShape3D = CollisionShape3D.new()
	bed_col.shape = bed_shape
	sb.add_child(bed_col)

	var bed_mi: MeshInstance3D = MeshInstance3D.new()
	bed_mi.mesh = bed_mesh
	var wet_bed_mat: StandardMaterial3D = StandardMaterial3D.new()
	wet_bed_mat.albedo_color = Color(0.18, 0.19, 0.20, 0.62)
	wet_bed_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet_bed_mat.roughness = 0.22
	bed_mi.material_override = wet_bed_mat
	bed_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bed_mi)

	# Road-hugging horizontal creek mesh (never climbs hills & never floats off downhill banks!)
	var lat_stops: Array[float] = [-14.0, -half_w - 3.6, -half_w - 0.5, 0.0, half_w + 0.5, half_w + 3.6, 14.0]
	var long_segs: int = 6
	var w_st: SurfaceTool = SurfaceTool.new()
	w_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid_pts: Array = []
	var grid_uvs: Array = []
	for li: int in range(long_segs + 1):
		var u_long: float = float(li) / float(long_segs)
		var di: float = dist_m + lerpf(-7.8, 7.8, u_long)
		var fr_w: Dictionary = _sample_frame(curve, di)
		var rpos: Vector3 = fr_w["pos"] as Vector3
		var rvec: Vector3 = fr_w["right"] as Vector3
		var row_p: Array[Vector3] = []
		var row_u: Array[Vector2] = []
		for lat: float in lat_stops:
			var wx: float = rpos.x + rvec.x * lat
			var wz: float = rpos.z + rvec.z * lat
			var vy: float = rpos.y + 0.10
			if absf(lat) > half_w + 0.6:
				# Stay at or slightly below road grade so rising hills hide the edge naturally (zero wall climbing!)
				var drop_t: float = smoothstep(half_w + 0.6, 14.0, absf(lat))
				vy = rpos.y + 0.09 - drop_t * 0.42
				if rules != null:
					var ty: float = rules.sample_terrain_y(wx, wz)
					# On downhill banks, gently tuck water into the verge ditch instead of jutting into air
					if ty < rpos.y:
						vy = minf(vy, ty + 0.08)
			row_p.append(Vector3(wx, vy, wz))
			row_u.append(Vector2((lat + 14.0) / 28.0, u_long))
		grid_pts.append(row_p)
		grid_uvs.append(row_u)

	for li: int in range(long_segs):
		var rp0: Array[Vector3] = grid_pts[li] as Array[Vector3]
		var rp1: Array[Vector3] = grid_pts[li + 1] as Array[Vector3]
		var ru0: Array[Vector2] = grid_uvs[li] as Array[Vector2]
		var ru1: Array[Vector2] = grid_uvs[li + 1] as Array[Vector2]
		for ci: int in range(lat_stops.size() - 1):
			w_st.set_uv(ru0[ci])
			w_st.add_vertex(rp0[ci])
			w_st.set_uv(ru1[ci + 1])
			w_st.add_vertex(rp1[ci + 1])
			w_st.set_uv(ru0[ci + 1])
			w_st.add_vertex(rp0[ci + 1])
			w_st.set_uv(ru0[ci])
			w_st.add_vertex(rp0[ci])
			w_st.set_uv(ru1[ci])
			w_st.add_vertex(rp1[ci])
			w_st.set_uv(ru1[ci + 1])
			w_st.add_vertex(rp1[ci + 1])
	w_st.generate_normals()
	var water_mi: MeshInstance3D = MeshInstance3D.new()
	water_mi.mesh = w_st.commit()
	water_mi.material_override = mat_water
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water_mi)

	# 4 white/red depth-gauge posts along both sides of the crossing
	var mat_gauge_red: StandardMaterial3D = StandardMaterial3D.new()
	mat_gauge_red.albedo_color = Color(0.86, 0.18, 0.12)
	mat_gauge_red.roughness = 0.55
	for dz: float in [-7.2, 7.2]:
		var fr_g: Dictionary = _sample_frame(curve, dist_m + dz)
		for side_g: float in [-1.0, 1.0]:
			var gp: Vector3 = (fr_g["pos"] as Vector3) + (fr_g["right"] as Vector3) * (side_g * (half_w + 1.05))
			var post: MeshInstance3D = MeshInstance3D.new()
			var gbm: BoxMesh = BoxMesh.new()
			gbm.size = Vector3(0.14, 1.55, 0.14)
			post.mesh = gbm
			post.position = gp + Vector3(0.0, 0.78, 0.0)
			post.rotation.y = float(fr_g["yaw"])
			post.material_override = mat_post_white
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(post)
			for stripe_y: float in [0.30, 0.90]:
				var st_mi: MeshInstance3D = MeshInstance3D.new()
				var sbm: BoxMesh = BoxMesh.new()
				sbm.size = Vector3(0.155, 0.24, 0.155)
				st_mi.mesh = sbm
				st_mi.position = gp + Vector3(0.0, stripe_y, 0.0)
				st_mi.rotation.y = float(fr_g["yaw"])
				st_mi.material_override = mat_gauge_red
				st_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(st_mi)

	# Bank cobble stones flanking the water edges
	for b_idx: int in range(6):
		var side_b: float = -1.0 if (b_idx % 2 == 0) else 1.0
		var lat_b: float = side_b * (half_w + 2.4 + float(b_idx % 3) * 1.9)
		var dz_b: float = -6.8 + float((b_idx / 2) % 3) * 6.8
		var fr_b: Dictionary = _sample_frame(curve, dist_m + dz_b)
		var stone: MeshInstance3D = MeshInstance3D.new()
		var ssm: SphereMesh = SphereMesh.new()
		ssm.radius = 0.55 + float(b_idx % 2) * 0.25
		ssm.height = 0.65
		ssm.radial_segments = 6
		ssm.rings = 3
		stone.mesh = ssm
		stone.position = (fr_b["pos"] as Vector3) + (fr_b["right"] as Vector3) * lat_b + Vector3(0.0, 0.08, 0.0)
		stone.material_override = mat_gravel
		stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(stone)

	var mat_post_wood: StandardMaterial3D = StandardMaterial3D.new()
	mat_post_wood.albedo_color = Color(0.38, 0.26, 0.16)
	mat_post_wood.roughness = 0.90
	_add_advisory_sign(root, curve, dist_m - 24.0, half_w + 1.65, "WATER FORD\nCROSS SLOW", mat_post_wood, mat_warn)
	return root


static func spawn_landslide_pinch(
	parent: Node3D,
	curve: Curve3D,
	dist_m: float,
	side_sign: float,
	half_w: float,
	boulder_scene: PackedScene,
	mat_cone: Material,
	mat_dirt: Material,
	mat_warn: Material
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Hazard_LandslidePinch"
	root.add_to_group("road_hazards")
	root.add_to_group("gt_landslides")
	parent.add_child(root)

	# Block side_sign lane from shoulder inward to side_sign * 0.55m -> guarantees >= 3.9m clear lane on -side_sign!
	var b_specs: Array = [
		[1.85, -3.4, 0.92],
		[3.20, -1.6, 1.25],
		[1.55, 0.4, 0.86],
		[3.05, 2.2, 1.18],
		[2.10, 4.1, 0.95]
	]
	for sp: Array in b_specs:
		var lat_raw: float = maxf(float(sp[0]), 0.55 + 0.62 * float(sp[2]))
		var dz: float = float(sp[1])
		var sc: float = float(sp[2])
		var fr: Dictionary = _sample_frame(curve, dist_m + dz)
		var rp: Vector3 = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * (side_sign * lat_raw)
		var sb: StaticBody3D = StaticBody3D.new()
		sb.collision_layer = 1
		sb.position = rp
		sb.rotation.y = float(fr["yaw"]) + sc * 1.9
		root.add_child(sb)
		if boulder_scene != null:
			var mi: Node3D = boulder_scene.instantiate() as Node3D
			mi.scale = Vector3.ONE * sc
			sb.add_child(mi)
		var col: CollisionShape3D = CollisionShape3D.new()
		var cs: SphereShape3D = SphereShape3D.new()
		cs.radius = 0.58 * sc
		col.shape = cs
		col.position = Vector3(0.0, 0.40 * sc, 0.0)
		sb.add_child(col)

	# Organic low scree/talus rock mounds under the boulders (replaces sharp box slab!)
	var fr_t: Dictionary = _sample_frame(curve, dist_m)
	for tal_spec: Array in [[-3.8, 2.5, 1.35, 0.32], [-1.2, 2.8, 1.65, 0.36], [1.4, 2.7, 1.55, 0.34], [3.6, 2.5, 1.30, 0.30]]:
		var fr_tm: Dictionary = _sample_frame(curve, dist_m + float(tal_spec[0]))
		var mound_mi: MeshInstance3D = MeshInstance3D.new()
		var m_sm: SphereMesh = SphereMesh.new()
		m_sm.radius = float(tal_spec[2])
		m_sm.height = float(tal_spec[2]) * 1.4
		m_sm.radial_segments = 7
		m_sm.rings = 4
		mound_mi.mesh = m_sm
		mound_mi.scale = Vector3(1.15, float(tal_spec[3]), 1.35)
		mound_mi.position = (fr_tm["pos"] as Vector3) + (fr_tm["right"] as Vector3) * (side_sign * float(tal_spec[1])) + Vector3(0.0, 0.02, 0.0)
		mound_mi.rotation.y = float(fr_tm["yaw"]) + float(tal_spec[0]) * 0.4
		mound_mi.material_override = mat_dirt
		mound_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mound_mi)

	# 2 striped sawhorse barricades framing entry and exit of the slide
	var mat_bar_w: StandardMaterial3D = StandardMaterial3D.new()
	mat_bar_w.albedo_color = Color(0.94, 0.92, 0.88)
	mat_bar_w.roughness = 0.65
	var mat_amber_em: StandardMaterial3D = StandardMaterial3D.new()
	mat_amber_em.albedo_color = Color(1.0, 0.52, 0.10)
	mat_amber_em.emission_enabled = true
	mat_amber_em.emission = Color(1.0, 0.48, 0.08)
	mat_amber_em.emission_energy_multiplier = 3.0

	for b_dz: float in [-7.2, 7.2]:
		var fr_b: Dictionary = _sample_frame(curve, dist_m + b_dz)
		var bar_root: Node3D = Node3D.new()
		bar_root.position = (fr_b["pos"] as Vector3) + (fr_b["right"] as Vector3) * (side_sign * 2.15)
		bar_root.rotation.y = float(fr_b["yaw"])
		root.add_child(bar_root)
		var rail_r: MeshInstance3D = MeshInstance3D.new()
		var rbm: BoxMesh = BoxMesh.new()
		rbm.size = Vector3(2.4, 0.28, 0.08)
		rail_r.mesh = rbm
		rail_r.position = Vector3(0.0, 0.92, 0.0)
		rail_r.material_override = mat_cone
		rail_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar_root.add_child(rail_r)
		var rail_w: MeshInstance3D = MeshInstance3D.new()
		var wbm: BoxMesh = BoxMesh.new()
		wbm.size = Vector3(2.4, 0.16, 0.08)
		rail_w.mesh = wbm
		rail_w.position = Vector3(0.0, 0.64, 0.0)
		rail_w.material_override = mat_bar_w
		rail_w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar_root.add_child(rail_w)
		for lx: float in [-0.95, 0.95]:
			var leg: MeshInstance3D = MeshInstance3D.new()
			var lbm: BoxMesh = BoxMesh.new()
			lbm.size = Vector3(0.10, 1.05, 0.10)
			leg.mesh = lbm
			leg.position = Vector3(lx, 0.52, 0.0)
			leg.material_override = mat_bar_w
			leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bar_root.add_child(leg)
		var beacon: MeshInstance3D = MeshInstance3D.new()
		var bsm: SphereMesh = SphereMesh.new()
		bsm.radius = 0.13
		bsm.height = 0.26
		bsm.radial_segments = 6
		bsm.rings = 3
		beacon.mesh = bsm
		beacon.position = Vector3(-side_sign * 1.05, 1.15, 0.0)
		beacon.material_override = mat_amber_em
		beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar_root.add_child(beacon)

	var amber_omni: OmniLight3D = OmniLight3D.new()
	amber_omni.position = (fr_t["pos"] as Vector3) + (fr_t["right"] as Vector3) * (side_sign * 1.1) + Vector3(0.0, 1.8, 0.0)
	amber_omni.light_color = Color(1.0, 0.55, 0.14)
	amber_omni.light_energy = 2.4
	amber_omni.omni_range = 16.0
	amber_omni.shadow_enabled = false
	root.add_child(amber_omni)

	# Orange taper cones guiding traffic into the open lane (-side_sign)
	for c_spec: Array in [[-13.5, 2.2], [-10.5, 1.5], [10.5, 1.5], [13.5, 2.2]]:
		var fr_c: Dictionary = _sample_frame(curve, dist_m + float(c_spec[0]))
		var cp: Vector3 = (fr_c["pos"] as Vector3) + (fr_c["right"] as Vector3) * (side_sign * float(c_spec[1]))
		var cone: MeshInstance3D = MeshInstance3D.new()
		var cm: CylinderMesh = CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 0.22
		cm.height = 0.58
		cm.radial_segments = 6
		cone.mesh = cm
		cone.position = cp + Vector3(0.0, 0.29, 0.0)
		cone.material_override = mat_cone
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(cone)

	var mat_post_wood: StandardMaterial3D = StandardMaterial3D.new()
	mat_post_wood.albedo_color = Color(0.38, 0.26, 0.16)
	mat_post_wood.roughness = 0.90
	_add_advisory_sign(root, curve, dist_m - 26.0, half_w + 1.65, "SINGLE LANE\nROCKSLIDE", mat_post_wood, mat_warn)
	return root


static func _build_curve_ribbon_hazard(
	root: Node3D,
	curve: Curve3D,
	dist_m: float,
	seg_len_total: float,
	ribbon_hw: float,
	y_lift: float,
	segs: int,
	mat_ribbon: Material,
	surface_group: String,
	body_name: String
) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev_l: Vector3 = Vector3.ZERO
	var prev_r: Vector3 = Vector3.ZERO
	for i: int in range(segs + 1):
		var u: float = float(i) / float(segs)
		var d: float = dist_m + lerpf(-seg_len_total * 0.5, seg_len_total * 0.5, u)
		var fr: Dictionary = _sample_frame(curve, d)
		var bp: Vector3 = (fr["pos"] as Vector3) + Vector3(0.0, y_lift, 0.0)
		var br: Vector3 = fr["right"] as Vector3
		var cur_l: Vector3 = bp - br * ribbon_hw
		var cur_r: Vector3 = bp + br * ribbon_hw
		if i > 0:
			var v0: float = float(i - 1) / float(segs)
			# Godot CW front-face winding (normal points +Y for Jolt downward raycasts!)
			st.set_uv(Vector2(0.0, v0))
			st.add_vertex(prev_l)
			st.set_uv(Vector2(1.0, u))
			st.add_vertex(cur_r)
			st.set_uv(Vector2(1.0, v0))
			st.add_vertex(prev_r)
			st.set_uv(Vector2(0.0, v0))
			st.add_vertex(prev_l)
			st.set_uv(Vector2(0.0, u))
			st.add_vertex(cur_l)
			st.set_uv(Vector2(1.0, u))
			st.add_vertex(cur_r)
		prev_l = cur_l
		prev_r = cur_r
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat_ribbon
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

	var sb: StaticBody3D = StaticBody3D.new()
	sb.name = body_name
	sb.collision_layer = 1
	sb.add_to_group(surface_group)
	root.add_child(sb)
	var shape: ConcavePolygonShape3D = mesh.create_trimesh_shape()
	shape.backface_collision = true
	var col: CollisionShape3D = CollisionShape3D.new()
	col.shape = shape
	sb.add_child(col)
	return mesh


static func spawn_sand_drift(
	parent: Node3D,
	curve: Curve3D,
	dist_m: float,
	half_w: float,
	mat_sand: Material,
	mat_wood: Material,
	mat_warn: Material
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Hazard_SandDrift"
	root.add_to_group("road_hazards")
	root.add_to_group("gt_sand_drifts")
	parent.add_child(root)
	_build_curve_ribbon_hazard(root, curve, dist_m, 22.0, half_w + 1.2, 0.04, 7, mat_sand, "surface_sand", "SandDriftSurface")
	_add_advisory_sign(root, curve, dist_m - 24.0, half_w + 1.65, "SAND DRIFT\nSLIPPERY", mat_wood, mat_warn)
	return root


static func spawn_washboard(
	parent: Node3D,
	curve: Curve3D,
	dist_m: float,
	half_w: float,
	mat_wash: Material,
	mat_wood: Material,
	mat_warn: Material
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Hazard_Washboard"
	root.add_to_group("road_hazards")
	root.add_to_group("gt_washboards")
	parent.add_child(root)
	_build_curve_ribbon_hazard(root, curve, dist_m, 24.0, half_w + 0.1, 0.035, 8, mat_wash, "surface_washboard", "WashboardSurface")
	_add_advisory_sign(root, curve, dist_m - 24.0, half_w + 1.65, "ROUGH ROAD\nSLOW 50 KM/H", mat_wood, mat_warn)
	return root
