class_name GrandTourFoliage
extends RefCounted

## Extracted ecology density, time-sliced foliage scatter, hillside forest canopy & micro-landmark builders for GrandTourWorld.

var _w: GrandTourWorld = null


func _init(world: GrandTourWorld) -> void:
	_w = world


func _ecology_density(wx: float, wz: float, seed_i: int) -> float:
	var ph: float = float(seed_i % 997) * 0.173
	var n1: float = 0.5 + 0.5 * sin(wx * 0.021 + wz * 0.017 + ph)
	var n2: float = 0.5 + 0.5 * cos(wx * 0.013 - wz * 0.027 + ph * 1.4)
	var n3: float = 0.5 + 0.5 * sin(wx * 0.043 + wz * 0.039 - ph * 0.8)
	return clampf(n1 * 0.45 + n2 * 0.35 + n3 * 0.20, 0.0, 1.0)


func _populate_chunk_foliage(parent: Node3D, chunk: Dictionary) -> void:
	if not _w._active_foliage_job.is_empty():
		_step_foliage_job(-1)
	_begin_foliage_job(parent, chunk)
	_step_foliage_job(-1)


func _begin_foliage_job(parent: Node3D, chunk: Dictionary) -> void:
	var idx: int = int(chunk["idx"])
	var biome: String = str(chunk["biome"])
	var is_bridge: bool = bool(chunk["is_bridge"])
	var half_w: float = float(chunk["width"]) * 0.5
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var stop_info: Dictionary = chunk["stop"] as Dictionary
	var has_stop: bool = not stop_info.is_empty()
	var stop_dist: float = float(stop_info.get("dist_m", -999.0))
	var has_town_f: bool = not str(chunk.get("town_kind", "")).is_empty()
	var town_dist_f: float = float(chunk.get("town_dist_m", -999.0))
	var town_side_f: float = float(chunk.get("town_side", 1.0))
	var is_coast: bool = biome == "aegean_coast"
	var is_lagoon: bool = biome == "coastal_lagoon"
	var water_side: float = float(chunk.get("water_side", -1.0))
	var openness: float = float(chunk.get("openness", 0.5))

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int((_w.peninsula.world_seed * 48271) ^ (idx * 69621))

	var species_pool: Array[String] = []
	var bush_pool: Array[String] = []
	var guild_bush_pool: Array[String] = []
	var grove_count: int = 34
	var y_scale_mult: float = 1.0
	var tuft_base_col: Color = Color(0.48, 0.46, 0.26)
	var tuft_attempts: int = 400
	match biome:
		"aegean_coast":
			species_pool = ["umbrella_pine", "olive", "cypress", "umbrella_pine", "boulder"]
			bush_pool = ["bush_med", "boulder"]
			guild_bush_pool = ["bush_med"]
			grove_count = 34
			tuft_base_col = Color(0.50, 0.48, 0.26)
			tuft_attempts = 440
		"coastal_lagoon":
			species_pool = ["umbrella_pine", "olive", "boulder", "bush_med"]
			bush_pool = ["bush_med", "boulder"]
			guild_bush_pool = ["bush_med"]
			grove_count = 20
			tuft_base_col = Color(0.56, 0.53, 0.31)
			tuft_attempts = 420
		"terracotta_canyon":
			species_pool = ["desert_juniper", "desert_juniper", "boulder", "boulder"]
			bush_pool = ["boulder", "bush_autumn"]
			guild_bush_pool = ["bush_autumn"]
			grove_count = 24
			y_scale_mult = 0.92
			tuft_base_col = Color(0.56, 0.41, 0.24)
			tuft_attempts = 340
		"twin_peaks_woods":
			species_pool = ["redwood", "pine", "redwood", "pine", "birch_autumn"]
			bush_pool = ["bush_med", "bush_autumn", "boulder"]
			guild_bush_pool = ["bush_med", "bush_autumn"]
			grove_count = 46
			y_scale_mult = 1.18
			tuft_base_col = Color(0.24, 0.38, 0.21)
			tuft_attempts = 520
		"autumn_orchard":
			species_pool = ["birch_autumn", "autumn_gold", "autumn_rust", "birch_autumn", "pine"]
			bush_pool = ["bush_autumn", "bush_autumn", "boulder"]
			guild_bush_pool = ["bush_autumn"]
			grove_count = 42
			y_scale_mult = 1.06
			tuft_base_col = Color(0.54, 0.36, 0.17)
			tuft_attempts = 480
		"alpine_pass":
			species_pool = ["pine", "redwood", "boulder", "boulder", "desert_juniper"]
			bush_pool = ["boulder", "bush_autumn"]
			guild_bush_pool = ["bush_autumn", "bush_med"]
			grove_count = 26
			y_scale_mult = 0.92
			tuft_base_col = Color(0.39, 0.42, 0.28)
			tuft_attempts = 360
		_:
			species_pool = ["pine", "autumn_gold", "boulder"]
			bush_pool = ["bush_autumn", "boulder"]
			guild_bush_pool = ["bush_autumn"]

	# Pack 15B Sub-Zone Flora DNA Overrides (Expedition Leg 1 & Leg 2 progression)
	var sz_id_f: String = str(chunk.get("sub_zone_id", ""))
	match sz_id_f:
		"aegean_olive_villages":
			species_pool = ["olive", "olive", "cypress", "umbrella_pine"]
			bush_pool = ["bush_med"]
			guild_bush_pool = ["bush_med"]
			grove_count = 40
			tuft_base_col = Color(0.46, 0.49, 0.25)
			tuft_attempts = 460
		"aegean_cliff_balcony":
			species_pool = ["umbrella_pine", "boulder", "boulder", "cypress"]
			bush_pool = ["bush_med", "boulder"]
			guild_bush_pool = ["bush_med"]
			grove_count = 26
			tuft_base_col = Color(0.56, 0.52, 0.32)
			tuft_attempts = 380
		"aegean_limestone_creek":
			species_pool = ["olive", "desert_juniper", "boulder", "cypress"]
			bush_pool = ["bush_med", "boulder"]
			guild_bush_pool = ["bush_med"]
			grove_count = 28
			tuft_base_col = Color(0.58, 0.48, 0.28)
			tuft_attempts = 380
		"canyon_desert_flats":
			species_pool = ["desert_juniper", "boulder"]
			bush_pool = ["boulder", "bush_autumn"]
			guild_bush_pool = ["bush_autumn"]
			grove_count = 16
			tuft_base_col = Color(0.62, 0.46, 0.26)
			tuft_attempts = 280
		"canyon_slot_narrows":
			species_pool = ["boulder", "boulder", "desert_juniper"]
			bush_pool = ["boulder", "bush_autumn"]
			guild_bush_pool = ["bush_autumn"]
			grove_count = 24
			tuft_base_col = Color(0.56, 0.36, 0.20)
			tuft_attempts = 300
		"canyon_red_wash":
			species_pool = ["desert_juniper", "autumn_rust", "boulder", "pine"]
			bush_pool = ["bush_autumn", "boulder"]
			guild_bush_pool = ["bush_autumn"]
			grove_count = 30
			tuft_base_col = Color(0.54, 0.38, 0.20)
			tuft_attempts = 360
		"woods_autumn_foothills":
			species_pool = ["birch_autumn", "autumn_gold", "autumn_rust", "pine"]
			bush_pool = ["bush_autumn", "bush_med", "boulder"]
			guild_bush_pool = ["bush_autumn"]
			grove_count = 52
			y_scale_mult = 1.12
			tuft_base_col = Color(0.52, 0.38, 0.18)
			tuft_attempts = 520
		"woods_deep_redwoods":
			species_pool = ["redwood", "redwood", "pine", "pine", "redwood"]
			bush_pool = ["bush_med", "bush_autumn", "boulder"]
			guild_bush_pool = ["bush_med", "bush_autumn"]
			grove_count = 68
			y_scale_mult = 1.38
			tuft_base_col = Color(0.18, 0.33, 0.17)
			tuft_attempts = 620
		"woods_misty_creek_climb":
			species_pool = ["redwood", "pine", "pine", "boulder", "birch_autumn"]
			bush_pool = ["bush_med", "bush_autumn", "boulder"]
			guild_bush_pool = ["bush_med", "bush_autumn"]
			grove_count = 56
			y_scale_mult = 1.24
			tuft_base_col = Color(0.22, 0.35, 0.21)
			tuft_attempts = 540
		"alpine_timberline_climb":
			species_pool = ["pine", "pine", "redwood", "boulder"]
			bush_pool = ["boulder", "bush_autumn"]
			guild_bush_pool = ["bush_autumn", "bush_med"]
			grove_count = 36
			y_scale_mult = 1.02
			tuft_base_col = Color(0.32, 0.39, 0.25)
			tuft_attempts = 420
		"alpine_slate_summit":
			species_pool = ["boulder", "boulder", "boulder", "desert_juniper"]
			bush_pool = ["boulder", "bush_autumn"]
			guild_bush_pool = ["bush_autumn"]
			grove_count = 20
			y_scale_mult = 0.78
			tuft_base_col = Color(0.42, 0.43, 0.34)
			tuft_attempts = 260
		"alpine_descent_gorge":
			species_pool = ["pine", "boulder", "boulder", "birch_autumn"]
			bush_pool = ["boulder", "bush_autumn"]
			guild_bush_pool = ["bush_autumn", "bush_med"]
			grove_count = 32
			y_scale_mult = 0.96
			tuft_base_col = Color(0.36, 0.40, 0.27)
			tuft_attempts = 380
		"lagoon_reed_estuary":
			species_pool = ["olive", "umbrella_pine", "bush_med", "boulder"]
			bush_pool = ["bush_med", "boulder"]
			guild_bush_pool = ["bush_med"]
			grove_count = 26
			tuft_base_col = Color(0.50, 0.52, 0.29)
			tuft_attempts = 480
		"lagoon_timber_causeway":
			species_pool = ["boulder", "bush_med", "olive"]
			bush_pool = ["bush_med", "boulder"]
			guild_bush_pool = ["bush_med"]
			grove_count = 14
			tuft_base_col = Color(0.56, 0.53, 0.32)
			tuft_attempts = 380
		"lagoon_cape_headland":
			species_pool = ["umbrella_pine", "cypress", "boulder", "boulder"]
			bush_pool = ["bush_med", "boulder"]
			guild_bush_pool = ["bush_med"]
			grove_count = 28
			tuft_base_col = Color(0.46, 0.48, 0.28)
			tuft_attempts = 400

	var buckets: Dictionary = {}
	var color_buckets: Dictionary = {}
	var all_keys: Array[String] = species_pool + bush_pool + guild_bush_pool
	all_keys.append("boulder")
	for s: String in all_keys:
		if not buckets.has(s):
			buckets[s] = [] as Array[Transform3D]
			color_buckets[s] = [] as Array[Color]

	var tuft_tfs: Array[Transform3D] = []
	var tuft_cols: Array[Color] = []
	var reed_tfs: Array[Transform3D] = []
	var reed_cols: Array[Color] = []
	_w._active_foliage_job = {
		"idx": idx,
		"parent": parent,
		"chunk": chunk,
		"biome": biome,
		"sz_id_f": sz_id_f,
		"is_bridge": is_bridge,
		"half_w": half_w,
		"curve": curve,
		"c_len": c_len,
		"has_stop": has_stop,
		"stop_dist": stop_dist,
		"has_town_f": has_town_f,
		"town_dist_f": town_dist_f,
		"town_side_f": town_side_f,
		"is_coast": is_coast,
		"is_lagoon": is_lagoon,
		"water_side": water_side,
		"openness": openness,
		"rng": rng,
		"species_pool": species_pool,
		"bush_pool": bush_pool,
		"guild_bush_pool": guild_bush_pool,
		"grove_count": grove_count,
		"y_scale_mult": y_scale_mult,
		"tuft_base_col": tuft_base_col,
		"tuft_attempts": int(round(float(tuft_attempts) * 1.30)),
		"min_y": GrandTourRules.OCEAN_Y + (0.15 if is_lagoon else 0.55),
		"open_lat_mult": lerpf(0.76, 1.25, openness),
		"buckets": buckets,
		"color_buckets": color_buckets,
		"tuft_tfs": tuft_tfs,
		"tuft_cols": tuft_cols,
		"reed_tfs": reed_tfs,
		"reed_cols": reed_cols,
		"stage": 0,
		"sub_stage": 0,
		"cursor": 0,
		"sub_f": 10.0,
		"commit_keys": [] as Array[String]
	}


func _step_foliage_job(budget_usec: int = 3000) -> void:
	if _w._active_foliage_job.is_empty():
		return
	var parent: Node3D = _w._active_foliage_job["parent"] as Node3D
	if parent == null or not is_instance_valid(parent):
		_w._active_foliage_job.clear()
		return

	var t0: int = Time.get_ticks_usec()
	var timed: bool = (budget_usec > 0)
	var job: Dictionary = _w._active_foliage_job
	var idx: int = int(job["idx"])
	var biome: String = str(job["biome"])
	var sz_id_f: String = str(job["sz_id_f"])
	var is_bridge: bool = bool(job["is_bridge"])
	var half_w: float = float(job["half_w"])
	var curve: Curve3D = job["curve"] as Curve3D
	var c_len: float = float(job["c_len"])
	var has_stop: bool = bool(job["has_stop"])
	var stop_dist: float = float(job["stop_dist"])
	var has_town_f: bool = bool(job["has_town_f"])
	var town_dist_f: float = float(job["town_dist_f"])
	var town_side_f: float = float(job["town_side_f"])
	var is_coast: bool = bool(job["is_coast"])
	var is_lagoon: bool = bool(job["is_lagoon"])
	var water_side: float = float(job["water_side"])
	var rng: RandomNumberGenerator = job["rng"] as RandomNumberGenerator
	var species_pool: Array[String] = job["species_pool"] as Array[String]
	var bush_pool: Array[String] = job["bush_pool"] as Array[String]
	var guild_bush_pool: Array[String] = job["guild_bush_pool"] as Array[String]
	var grove_count: int = int(job["grove_count"])
	var y_scale_mult: float = float(job["y_scale_mult"])
	var tuft_base_col: Color = job["tuft_base_col"] as Color
	var tuft_attempts: int = int(job["tuft_attempts"])
	var min_y: float = float(job["min_y"])
	var open_lat_mult: float = float(job["open_lat_mult"])
	var chunk: Dictionary = job["chunk"] as Dictionary
	var buckets: Dictionary = job["buckets"] as Dictionary
	var color_buckets: Dictionary = job["color_buckets"] as Dictionary
	var tuft_tfs: Array[Transform3D] = job["tuft_tfs"] as Array[Transform3D]
	var tuft_cols: Array[Color] = job["tuft_cols"] as Array[Color]
	var reed_tfs: Array[Transform3D] = job["reed_tfs"] as Array[Transform3D]
	var reed_cols: Array[Color] = job["reed_cols"] as Array[Color]
	var tintable_species: Array[String] = [
		"olive", "cypress", "pine", "autumn_gold", "autumn_rust",
		"umbrella_pine", "redwood", "birch_autumn", "desert_juniper",
		"bush_med", "bush_autumn"
	]

	while not _w._active_foliage_job.is_empty():
		var stage: int = int(job["stage"])
		if stage == 0:
			# Stage 0: Clustered ecological forest groves + fast guild-child tangent-plane tufts
			var gi: int = int(job["cursor"])
			while gi < grove_count:
				gi += 1
				var d_base: float = rng.randf_range(8.0, c_len - 8.0)
				if has_stop and absf(d_base - stop_dist) < 42.0:
					if timed and (Time.get_ticks_usec() - t0) >= budget_usec:
						break
					continue
				for side: float in [-1.0, 1.0]:
					if is_coast and side * water_side > 0.0 and rng.randf() < 0.64:
						continue
					var is_near_band: bool = rng.randf() < (0.58 if biome == "autumn_orchard" else 0.45)
					var base_lat: float = rng.randf_range(half_w + 5.8, 21.0) if is_near_band else rng.randf_range(22.0, 92.0)
					var lat_center: float = clampf(base_lat * open_lat_mult, half_w + 5.2, 102.0)
					if is_bridge and lat_center < 22.0:
						continue
					var anchor_p: Vector3 = curve.sample_baked(d_base)
					var anchor_p1: Vector3 = curve.sample_baked(minf(c_len, d_base + 2.0))
					var anchor_fwd: Vector3 = Vector3(anchor_p1.x - anchor_p.x, 0.0, anchor_p1.z - anchor_p.z).normalized()
					var anchor_r: Vector3 = anchor_fwd.cross(Vector3.UP).normalized()
					var anchor_wp: Vector3 = anchor_p + anchor_r * (side * lat_center)
					var dens: float = _ecology_density(anchor_wp.x, anchor_wp.z, _w.peninsula.world_seed)
					if sz_id_f != "woods_deep_redwoods" and not is_lagoon and biome != "terracotta_canyon" and dens < 0.34 and rng.randf() < 0.68:
						continue
					var cluster_sz: int = rng.randi_range(2, 4)
					for ci: int in range(cluster_sz):
						var d: float = clampf(d_base + rng.randf_range(-9.0, 9.0), 4.0, c_len - 4.0)
						if has_stop and absf(d - stop_dist) < 40.0:
							continue
						var p: Vector3 = curve.sample_baked(d)
						var p1: Vector3 = curve.sample_baked(minf(c_len, d + 2.0))
						var fwd: Vector3 = Vector3(p1.x - p.x, 0.0, p1.z - p.z).normalized()
						var right: Vector3 = fwd.cross(Vector3.UP).normalized()
						var lat_mag: float = clampf(lat_center + rng.randf_range(-5.5, 5.5), half_w + 4.8, 106.0)
						if is_bridge and lat_mag < 20.0:
							continue
						if has_town_f and absf(d - town_dist_f) < 28.0 and (side * town_side_f > 0.0) and lat_mag < 30.0:
							continue
						if str(chunk.get("vignette_kind", "")) == "woods_sawmill_yard" and absf(d - c_len * 0.48) < 28.0 and lat_mag < 28.0:
							continue
						var wp: Vector3 = p + right * (side * lat_mag)
						var parent_road_d: float = _w.peninsula.dist_to_nearest_road_xz(wp.x, wp.z)
						if parent_road_d < 3.6:
							continue
						var probe: Dictionary = _w.peninsula.sample_terrain_slope_and_rim(wp.x, wp.z, 2.8)
						var yc: float = float(probe["y"])
						var slope_deg: float = float(probe["slope_deg"])
						var max_drop: float = float(probe["max_drop"])
						var relief: float = float(probe["relief"])
						var t_norm: Vector3 = probe["normal"] as Vector3
						var inv_ny: float = 1.0 / maxf(t_norm.y, 0.35)
						if yc < min_y:
							continue

						var use_bush: bool = (ci == cluster_sz - 1) or (rng.randf() < 0.30)
						var sp_name: String = bush_pool[rng.randi_range(0, bush_pool.size() - 1)] if use_bush else species_pool[rng.randi_range(0, species_pool.size() - 1)]
						var is_boulder: bool = (sp_name == "boulder")
						var is_shrub: bool = sp_name.begins_with("bush_")
						var is_hardy: bool = is_shrub or sp_name == "desert_juniper"
						var is_large_tree: bool = (not is_boulder) and (not is_shrub) and (sp_name != "desert_juniper")

						var sink_y: float = -0.42
						if is_large_tree:
							if slope_deg > 23.0 or max_drop > 1.35 or relief > 2.0:
								continue
							if is_lagoon and (yc < GrandTourRules.OCEAN_Y + 2.4 or max_drop > 0.95 or lat_mag < half_w + 10.0):
								continue
							sink_y = -0.42 - (slope_deg / 25.0) * 0.35
						elif is_hardy:
							if slope_deg > 32.0 or max_drop > 2.1:
								continue
							sink_y = -0.48 - (slope_deg / 32.0) * 0.45
						else:
							if slope_deg > 44.0:
								continue
							sink_y = -0.45 - clampf(slope_deg / 45.0, 0.0, 1.0) * 0.78
						if biome == "terracotta_canyon" and (is_boulder or is_shrub) and absf(yc - p.y) > 16.0:
							continue

						wp.y = yc + sink_y
						var sc: float = rng.randf_range(0.82, 1.48) if not is_shrub else rng.randf_range(0.75, 1.32)
						var sx: float = sc * rng.randf_range(0.88, 1.14)
						var sy: float = sc * (y_scale_mult if not is_shrub else 1.0) * rng.randf_range(0.92, 1.12)
						var lean_x: float = rng.randf_range(-0.085, 0.085)
						var lean_z: float = rng.randf_range(-0.085, 0.085)
						if is_coast and not is_shrub and not is_boulder:
							lean_z += -water_side * rng.randf_range(0.02, 0.07)
						var b: Basis = Basis.from_euler(Vector3(lean_x, rng.randf() * TAU, lean_z))
						if is_boulder:
							var tilt_up: Vector3 = Vector3.UP.lerp(t_norm, 0.45).normalized()
							var fwd_b: Vector3 = Vector3(cos(rng.randf() * TAU), 0.0, sin(rng.randf() * TAU))
							var right_b: Vector3 = tilt_up.cross(fwd_b).normalized()
							if right_b.length_squared() < 0.001:
								right_b = Vector3.RIGHT
							fwd_b = right_b.cross(tilt_up).normalized()
							b = Basis(right_b, tilt_up, fwd_b)
						b = b.scaled(Vector3(sx, sy, sx))
						(buckets[sp_name] as Array[Transform3D]).append(Transform3D(b, wp))
						if sp_name in tintable_species:
							var tr: float = clampf(rng.randf_range(0.86, 1.14), 0.80, 1.18)
							var tg: float = clampf(tr + rng.randf_range(-0.08, 0.08), 0.80, 1.18)
							var tb: float = clampf(tr + rng.randf_range(-0.10, 0.06), 0.78, 1.16)
							(color_buckets[sp_name] as Array[Color]).append(Color(tr, tg, tb))

						if is_large_tree or sp_name == "desert_juniper":
							var nb: int = rng.randi_range(2, 3)
							for _bi: int in range(nb):
								var bang: float = rng.randf() * TAU
								var br: float = rng.randf_range(1.6, 4.4)
								var bx: float = wp.x + cos(bang) * br
								var bz: float = wp.z + sin(bang) * br
								if (parent_road_d - br) < 2.5 and _w.peninsula.dist_to_nearest_road_xz(bx, bz) < 2.2:
									continue
								var by: float = _w.peninsula.sample_terrain_y(bx, bz)
								if by < min_y or absf(by - yc) > 1.15:
									continue
								var bsp: String = guild_bush_pool[rng.randi_range(0, guild_bush_pool.size() - 1)]
								var bsc: float = rng.randf_range(0.62, 1.08)
								var bb: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, rng.randf_range(-0.08, 0.08))).scaled(Vector3(bsc, bsc * rng.randf_range(0.82, 1.12), bsc))
								(buckets[bsp] as Array[Transform3D]).append(Transform3D(bb, Vector3(bx, by - 0.36, bz)))
								var btr: float = clampf(rng.randf_range(0.82, 1.08), 0.78, 1.12)
								(color_buckets[bsp] as Array[Color]).append(Color(btr, clampf(btr + 0.02, 0.78, 1.14), clampf(btr - 0.03, 0.75, 1.10)))

							# Fast tangent-plane child grass tufts (zero extra sample_terrain_y calls!)
							var nt: int = rng.randi_range(4, 7)
							for _ti: int in range(nt):
								var tang: float = rng.randf() * TAU
								var tr_m: float = rng.randf_range(0.9, 4.6)
								var tx: float = wp.x + cos(tang) * tr_m
								var tz: float = wp.z + sin(tang) * tr_m
								if (parent_road_d - tr_m) < 2.5 and _w.peninsula.dist_to_nearest_road_xz(tx, tz) < 1.9:
									continue
								var ty: float = yc - ((tx - wp.x) * t_norm.x + (tz - wp.z) * t_norm.z) * inv_ny
								if ty < GrandTourRules.OCEAN_Y + 0.15 or absf(ty - yc) > 1.25:
									continue
								var tsc: float = rng.randf_range(0.85, 1.55)
								var tbas: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.09, 0.09), rng.randf() * TAU, rng.randf_range(-0.09, 0.09))).scaled(Vector3(tsc, tsc * rng.randf_range(0.82, 1.26), tsc))
								tuft_tfs.append(Transform3D(tbas, Vector3(tx, ty - 0.14, tz)))
								var tj: float = rng.randf_range(-0.09, 0.05)
								tuft_cols.append(Color(
									clampf(tuft_base_col.r * 0.90 + tj, 0.08, 0.88),
									clampf(tuft_base_col.g * 0.94 + tj * 0.9, 0.08, 0.88),
									clampf(tuft_base_col.b * 0.90 + tj * 0.6, 0.08, 0.82)
								))

							if rng.randf() < 0.65:
								var ns: int = rng.randi_range(1, 2)
								for _si: int in range(ns):
									var sang: float = rng.randf() * TAU
									var sr: float = rng.randf_range(1.2, 3.5)
									var sxp: float = wp.x + cos(sang) * sr
									var szp: float = wp.z + sin(sang) * sr
									if (parent_road_d - sr) < 2.5 and _w.peninsula.dist_to_nearest_road_xz(sxp, szp) < 2.2:
										continue
									var syp: float = _w.peninsula.sample_terrain_y(sxp, szp)
									if syp < min_y or absf(syp - yc) > 1.2:
										continue
									var ssc: float = rng.randf_range(0.28, 0.52)
									var sb: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.22, 0.22), rng.randf() * TAU, rng.randf_range(-0.22, 0.22))).scaled(Vector3(ssc * rng.randf_range(0.9, 1.2), ssc * rng.randf_range(0.7, 1.0), ssc))
									(buckets["boulder"] as Array[Transform3D]).append(Transform3D(sb, Vector3(sxp, syp - 0.28, szp)))

							if is_large_tree and biome in ["twin_peaks_woods", "autumn_orchard", "aegean_coast"] and rng.randf() < 0.38:
								var pang: float = rng.randf() * TAU
								var pr: float = rng.randf_range(3.2, 5.6)
								var px: float = wp.x + cos(pang) * pr
								var pz: float = wp.z + sin(pang) * pr
								if (parent_road_d - pr) >= 3.6 or _w.peninsula.dist_to_nearest_road_xz(px, pz) >= 3.6:
									var py: float = _w.peninsula.sample_terrain_y(px, pz)
									if py >= min_y and absf(py - yc) <= 0.85:
										var psc: float = rng.randf_range(0.50, 0.72)
										var pbas: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.07, 0.07), rng.randf() * TAU, rng.randf_range(-0.07, 0.07))).scaled(Vector3(psc, psc * y_scale_mult, psc))
										(buckets[sp_name] as Array[Transform3D]).append(Transform3D(pbas, Vector3(px, py - 0.34, pz)))
										var ptr: float = clampf(rng.randf_range(0.90, 1.16), 0.82, 1.20)
										(color_buckets[sp_name] as Array[Color]).append(Color(ptr, clampf(ptr + 0.04, 0.84, 1.20), clampf(ptr - 0.04, 0.78, 1.14)))

						elif is_boulder and sc >= 0.75:
							var nsat: int = rng.randi_range(2, 3)
							for _ki: int in range(nsat):
								var kang: float = rng.randf() * TAU
								var kr: float = rng.randf_range(1.2, 3.4)
								var kx: float = wp.x + cos(kang) * kr
								var kz: float = wp.z + sin(kang) * kr
								if (parent_road_d - kr) < 2.5 and _w.peninsula.dist_to_nearest_road_xz(kx, kz) < 2.1:
									continue
								var ky: float = _w.peninsula.sample_terrain_y(kx, kz)
								if ky < min_y or absf(ky - yc) > 1.6:
									continue
								var ksc: float = rng.randf_range(0.30, 0.56)
								var kb: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.28, 0.28), rng.randf() * TAU, rng.randf_range(-0.28, 0.28))).scaled(Vector3(ksc * rng.randf_range(0.85, 1.25), ksc * rng.randf_range(0.7, 1.0), ksc))
								(buckets["boulder"] as Array[Transform3D]).append(Transform3D(kb, Vector3(kx, ky - 0.30, kz)))

							var nbt: int = rng.randi_range(3, 5)
							for _bti: int in range(nbt):
								var btang: float = rng.randf() * TAU
								var btr_m: float = rng.randf_range(1.1, 3.2)
								var btx: float = wp.x + cos(btang) * btr_m
								var btz: float = wp.z + sin(btang) * btr_m
								if (parent_road_d - btr_m) < 2.5 and _w.peninsula.dist_to_nearest_road_xz(btx, btz) < 1.9:
									continue
								var bty: float = yc - ((btx - wp.x) * t_norm.x + (btz - wp.z) * t_norm.z) * inv_ny
								if bty < GrandTourRules.OCEAN_Y + 0.12 or absf(bty - yc) > 1.2:
									continue
								var btsc: float = rng.randf_range(0.75, 1.35)
								var btbas: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, rng.randf_range(-0.08, 0.08))).scaled(Vector3(btsc, btsc * rng.randf_range(0.78, 1.22), btsc))
								tuft_tfs.append(Transform3D(btbas, Vector3(btx, bty - 0.14, btz)))
								var btj: float = rng.randf_range(-0.07, 0.08)
								tuft_cols.append(Color(
									clampf(tuft_base_col.r + btj, 0.08, 0.90),
									clampf(tuft_base_col.g + btj * 0.85, 0.08, 0.90),
									clampf(tuft_base_col.b + btj * 0.6, 0.08, 0.85)
								))

							if rng.randf() < 0.55:
								var rsang: float = rng.randf() * TAU
								var rsr: float = rng.randf_range(1.4, 2.8)
								var rsx: float = wp.x + cos(rsang) * rsr
								var rsz: float = wp.z + sin(rsang) * rsr
								if (parent_road_d - rsr) >= 2.5 or _w.peninsula.dist_to_nearest_road_xz(rsx, rsz) >= 2.2:
									var rsy: float = _w.peninsula.sample_terrain_y(rsx, rsz)
									if rsy >= min_y and absf(rsy - yc) <= 1.2:
										var rssp: String = guild_bush_pool[rng.randi_range(0, guild_bush_pool.size() - 1)]
										var rssc: float = rng.randf_range(0.62, 0.98)
										var rsb: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.1, 0.1), rng.randf() * TAU, rng.randf_range(-0.1, 0.1))).scaled(Vector3(rssc, rssc * 0.92, rssc))
										(buckets[rssp] as Array[Transform3D]).append(Transform3D(rsb, Vector3(rsx, rsy - 0.36, rsz)))
										(color_buckets[rssp] as Array[Color]).append(Color(0.96, 0.96, 0.92))
				if timed and (Time.get_ticks_usec() - t0) >= budget_usec:
					break
			job["cursor"] = gi
			if gi >= grove_count:
				job["stage"] = 1
				job["sub_stage"] = 0
				job["sub_f"] = 10.0
				job["cursor"] = 0
			elif timed:
				return

		elif stage == 1:
			# Stage 1: Forest wall + Green Tunnel grounded canopy + living valley houses
			var sub_s: int = int(job["sub_stage"])
			if sub_s == 0:
				if (sz_id_f == "woods_deep_redwoods" or sz_id_f == "woods_misty_creek_climb") and not is_bridge:
					var fw_step: float = 11.5 if sz_id_f == "woods_deep_redwoods" else 15.5
					var vig_f: String = str(chunk.get("vignette_kind", ""))
					var sp_kind_f: String = str(chunk.get("set_piece_kind", ""))
					var has_sp_f: bool = (not sp_kind_f.is_empty()) and (sp_kind_f != "finish_cape_lighthouse")
					var fw_d: float = float(job["sub_f"])
					while fw_d <= c_len - 10.0:
						if (not has_stop or absf(fw_d - stop_dist) >= 42.0) and (not has_town_f or absf(fw_d - town_dist_f) >= 30.0) and (not has_sp_f or absf(fw_d - c_len * 0.5) >= 42.0) and (not (vig_f == "woods_sawmill_yard" or vig_f == "woods_covered_bridge") or absf(fw_d - c_len * 0.48) >= 36.0):
							var fwp: Vector3 = curve.sample_baked(fw_d)
							var fwp1: Vector3 = curve.sample_baked(minf(c_len, fw_d + 2.0))
							var fwfwd: Vector3 = Vector3(fwp1.x - fwp.x, 0.0, fwp1.z - fwp.z).normalized()
							var fwright: Vector3 = fwfwd.cross(Vector3.UP).normalized()
							for fw_side: float in [-1.0, 1.0]:
								for rank_i: int in range(2):
									var rlat: float = rng.randf_range(half_w + 5.8, half_w + 11.5) if rank_i == 0 else rng.randf_range(half_w + 12.5, half_w + 22.5)
									var rd_j: float = clampf(fw_d + rng.randf_range(-4.2, 4.2), 6.0, c_len - 6.0)
									var rp: Vector3 = curve.sample_baked(rd_j) + fwright * (fw_side * rlat)
									var fw_rd: float = _w.peninsula.dist_to_nearest_road_xz(rp.x, rp.z)
									if fw_rd < 4.2:
										continue
									var fw_probe: Dictionary = _w.peninsula.sample_terrain_slope_and_rim(rp.x, rp.z, 2.8)
									var fwy: float = float(fw_probe["y"])
									if fwy < min_y or float(fw_probe["slope_deg"]) > 26.0 or float(fw_probe["max_drop"]) > 1.65:
										continue
									var fw_sp: String = "redwood" if (rank_i == 0 or rng.randf() < 0.62) else "pine"
									if not buckets.has(fw_sp):
										buckets[fw_sp] = [] as Array[Transform3D]
										color_buckets[fw_sp] = [] as Array[Color]
									var fw_sc: float = rng.randf_range(1.05, 1.58)
									var fw_sy: float = fw_sc * rng.randf_range(1.28, 1.48)
									var fw_b: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.06, 0.06), rng.randf() * TAU, rng.randf_range(-0.06, 0.06))).scaled(Vector3(fw_sc, fw_sy, fw_sc))
									(buckets[fw_sp] as Array[Transform3D]).append(Transform3D(fw_b, Vector3(rp.x, fwy - 0.55 - (float(fw_probe["slope_deg"]) / 26.0) * 0.35, rp.z)))
									var ftr: float = clampf(rng.randf_range(0.84, 1.12), 0.80, 1.16)
									(color_buckets[fw_sp] as Array[Color]).append(Color(ftr, clampf(ftr + rng.randf_range(-0.06, 0.06), 0.80, 1.16), clampf(ftr + rng.randf_range(-0.08, 0.05), 0.78, 1.14)))
									var n_fw_b: int = rng.randi_range(1, 2)
									for _fbi: int in range(n_fw_b):
										var fba: float = rng.randf() * TAU
										var fbr: float = rng.randf_range(1.6, 3.8)
										var fbx: float = rp.x + cos(fba) * fbr
										var fbz: float = rp.z + sin(fba) * fbr
										if (fw_rd - fbr) < 2.6 and _w.peninsula.dist_to_nearest_road_xz(fbx, fbz) < 2.6:
											continue
										var fby: float = _w.peninsula.sample_terrain_y(fbx, fbz)
										if fby < min_y or absf(fby - fwy) > 1.8:
											continue
										var fb_sp: String = guild_bush_pool[rng.randi_range(0, guild_bush_pool.size() - 1)]
										var fb_sc: float = rng.randf_range(0.75, 1.25)
										var fb_b: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, rng.randf_range(-0.08, 0.08))).scaled(Vector3(fb_sc, fb_sc * 0.92, fb_sc))
										(buckets[fb_sp] as Array[Transform3D]).append(Transform3D(fb_b, Vector3(fbx, fby - 0.36, fbz)))
										(color_buckets[fb_sp] as Array[Color]).append(Color(0.92, 0.95, 0.88))
						fw_d += fw_step
						if timed and (Time.get_ticks_usec() - t0) >= budget_usec:
							break
					job["sub_f"] = fw_d
					if fw_d > c_len - 10.0:
						job["sub_stage"] = 1
						job["sub_f"] = 8.0
					elif timed:
						return
				else:
					job["sub_stage"] = 1
					job["sub_f"] = 8.0
			elif sub_s == 1:
				if sz_id_f == "green_tree_tunnel" and not is_bridge:
					var tt_species: Array[String] = ["autumn_gold", "birch_autumn", "olive", "autumn_rust", "umbrella_pine"]
					var tt_back_species: Array[String] = ["redwood", "pine", "birch_autumn", "autumn_gold"]
					var tt_d: float = float(job["sub_f"])
					while tt_d <= c_len - 8.0:
						if (not has_stop or absf(tt_d - stop_dist) >= 42.0) and (not has_town_f or absf(tt_d - town_dist_f) >= 30.0):
							var tp_c: Vector3 = curve.sample_baked(tt_d)
							var tp_1: Vector3 = curve.sample_baked(minf(c_len, tt_d + 2.0))
							var t_fwd: Vector3 = Vector3(tp_1.x - tp_c.x, 0.0, tp_1.z - tp_c.z).normalized()
							var t_right: Vector3 = t_fwd.cross(Vector3.UP).normalized()
							for side_f: float in [-1.0, 1.0]:
								var lat_in: float = half_w + rng.randf_range(2.6, 4.2)
								var xp: Vector3 = tp_c + t_right * (side_f * lat_in)
								var p_in: Dictionary = _w.peninsula.sample_terrain_slope_and_rim(xp.x, xp.z)
								var ty_in: float = float(p_in["y"])
								if ty_in >= min_y and float(p_in["slope_deg"]) <= 34.0:
									var sp_in: String = tt_species[rng.randi_range(0, tt_species.size() - 1)]
									if not buckets.has(sp_in):
										buckets[sp_in] = [] as Array[Transform3D]
										color_buckets[sp_in] = [] as Array[Color]
									var sc_h: float = rng.randf_range(1.62, 2.18)
									var sc_w: float = rng.randf_range(1.48, 1.86)
									var lean_ang: float = -rng.randf_range(0.44, 0.56) * side_f
									var lean_bas: Basis = (Basis(t_fwd, lean_ang) * Basis(Vector3.UP, rng.randf() * TAU)).scaled(Vector3(sc_w, sc_h, sc_w))
									(buckets[sp_in] as Array[Transform3D]).append(Transform3D(lean_bas, Vector3(xp.x, ty_in - 0.78, xp.z)))
									var j_tt: float = rng.randf_range(0.86, 1.12)
									(color_buckets[sp_in] as Array[Color]).append(Color(j_tt, clampf(j_tt + rng.randf_range(-0.04, 0.08), 0.80, 1.18), clampf(j_tt * 0.88, 0.72, 1.08)))
								var lat_bk: float = half_w + rng.randf_range(8.5, 14.0)
								var xbk: Vector3 = tp_c + t_right * (side_f * lat_bk)
								var p_bk: Dictionary = _w.peninsula.sample_terrain_slope_and_rim(xbk.x, xbk.z)
								var ty_bk: float = float(p_bk["y"])
								if ty_bk >= min_y and float(p_bk["slope_deg"]) <= 34.0:
									var sp_bk: String = tt_back_species[rng.randi_range(0, tt_back_species.size() - 1)]
									if not buckets.has(sp_bk):
										buckets[sp_bk] = [] as Array[Transform3D]
										color_buckets[sp_bk] = [] as Array[Color]
									var sc_bk: float = rng.randf_range(1.12, 1.62)
									var b_bk: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.05, 0.05), rng.randf() * TAU, rng.randf_range(-0.05, 0.05))).scaled(Vector3(sc_bk, sc_bk * rng.randf_range(1.18, 1.42), sc_bk))
									(buckets[sp_bk] as Array[Transform3D]).append(Transform3D(b_bk, Vector3(xbk.x, ty_bk - 0.65, xbk.z)))
									var j_bk: float = rng.randf_range(0.82, 1.08)
									(color_buckets[sp_bk] as Array[Color]).append(Color(j_bk, clampf(j_bk + 0.04, 0.80, 1.14), clampf(j_bk * 0.90, 0.74, 1.08)))
						tt_d += 5.6
						if timed and (Time.get_ticks_usec() - t0) >= budget_usec:
							break
					job["sub_f"] = tt_d
					if tt_d > c_len - 8.0:
						job["sub_stage"] = 2
					elif timed:
						return
				else:
					job["sub_stage"] = 2
			else:
				var sp_kind_vh: String = str(chunk.get("set_piece_kind", ""))
				var has_sp_vh: bool = (not sp_kind_vh.is_empty()) and (sp_kind_vh != "finish_cape_lighthouse")
				if sz_id_f in ["timber_foothills", "cedar_valley", "riverbend_road", "riverbend_approach"] and not is_bridge and not has_sp_vh and not has_town_f and _w._highland_meshes.has("house_highland_timber"):
					var house_m: Mesh = _w._highland_meshes["house_highland_timber"] as Mesh
					var target_h: int = 2 if (idx % 2 == 0) else 1
					var placed_h: int = 0
					for _hi: int in range(6):
						if placed_h >= target_h:
							break
						var hd_v: float = rng.randf_range(34.0, maxf(40.0, c_len - 34.0))
						if has_stop and absf(hd_v - stop_dist) < 48.0:
							continue
						var hs: float = 1.0 if rng.randf() >= 0.5 else -1.0
						var hlat: float = rng.randf_range(14.0, 32.0)
						var hp_r: Vector3 = curve.sample_baked(hd_v)
						var hp_r1: Vector3 = curve.sample_baked(minf(c_len, hd_v + 2.0))
						var hfwd: Vector3 = Vector3(hp_r1.x - hp_r.x, 0.0, hp_r1.z - hp_r.z).normalized()
						var hright: Vector3 = hfwd.cross(Vector3.UP).normalized()
						var hwp: Vector3 = hp_r + hright * (hs * hlat)
						if _w.peninsula.dist_to_nearest_road_xz(hwp.x, hwp.z) < 9.5:
							continue
						var hpr: Dictionary = _w.peninsula.sample_terrain_slope_and_rim(hwp.x, hwp.z, 3.0)
						var hy_c: float = float(hpr["y"])
						if hy_c < min_y or float(hpr["slope_deg"]) >= 20.0:
							continue
						var hyaw: float = atan2(-hfwd.x, -hfwd.z) + (-PI * 0.5 if hs > 0.0 else PI * 0.5)
						var hb: Basis = Basis(Vector3.UP, hyaw)
						var hy_min: float = hy_c
						var hy_max: float = hy_c
						for cx: float in [-3.6, 3.6]:
							for cz: float in [-2.9, 2.9]:
								var cp: Vector3 = hwp + hb * Vector3(cx, 0.0, cz)
								var cy: float = float(_w.peninsula.sample_terrain_y(cp.x, cp.z))
								hy_min = minf(hy_min, cy)
								hy_max = maxf(hy_max, cy)
						var hy_seat: float = lerpf(hy_min, hy_max, 0.35)
						var hmi: MeshInstance3D = MeshInstance3D.new()
						hmi.name = "ValleyHouse_" + str(placed_h)
						hmi.mesh = house_m
						hmi.position = Vector3(hwp.x, hy_seat, hwp.z)
						hmi.rotation.y = hyaw
						hmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						parent.add_child(hmi)
						var plinth_mi: MeshInstance3D = MeshInstance3D.new()
						plinth_mi.name = "ValleyHousePlinth_" + str(placed_h)
						var pbx: BoxMesh = BoxMesh.new()
						pbx.size = Vector3(7.4, 5.2, 6.1)
						plinth_mi.mesh = pbx
						plinth_mi.material_override = _w._mat_masonry_plinth
						plinth_mi.position = Vector3(hwp.x, hy_seat - 2.95, hwp.z)
						plinth_mi.rotation.y = hyaw
						plinth_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						parent.add_child(plinth_mi)
						placed_h += 1
				job["stage"] = 2
				job["sub_stage"] = 0
				job["cursor"] = 0
				if timed and (Time.get_ticks_usec() - t0) >= budget_usec:
					return

		elif stage == 2:
			# Stage 2: Coastal shoreline pass + roadside verge grass tufts (budget-checked every 25!) + verge shrubs
			var sub_s2: int = int(job["sub_stage"])
			if sub_s2 == 0:
				if (is_coast or is_lagoon) and not is_bridge:
					var shore_scans: int = 110 if sz_id_f == "lagoon_reed_estuary" else (75 if is_lagoon else 45)
					var sc_i: int = int(job["cursor"])
					while sc_i < shore_scans:
						sc_i += 1
						var sd: float = rng.randf_range(6.0, c_len - 6.0)
						if not has_stop or absf(sd - stop_dist) >= 36.0:
							var sside: float = (1.0 if rng.randf() >= 0.5 else -1.0) if is_lagoon else water_side
							var slat: float = rng.randf_range(half_w + 5.0, 68.0)
							if not has_town_f or absf(sd - town_dist_f) >= 28.0 or (sside * town_side_f <= 0.0) or slat >= 32.0:
								var sp: Vector3 = curve.sample_baked(sd)
								var sp1: Vector3 = curve.sample_baked(minf(c_len, sd + 2.0))
								var sfwd: Vector3 = Vector3(sp1.x - sp.x, 0.0, sp1.z - sp.z).normalized()
								var sright: Vector3 = sfwd.cross(Vector3.UP).normalized()
								var sxp: float = sp.x + sright.x * (sside * slat)
								var szp: float = sp.z + sright.z * (sside * slat)
								var s_rd: float = _w.peninsula.dist_to_nearest_road_xz(sxp, szp)
								if s_rd >= 2.2:
									var sprobe: Dictionary = _w.peninsula.sample_terrain_slope_and_rim(sxp, szp, 2.2)
									var syc: float = float(sprobe["y"])
									var sslope: float = float(sprobe["slope_deg"])
									if syc >= GrandTourRules.OCEAN_Y + 0.08 and syc <= GrandTourRules.OCEAN_Y + 3.6 and sslope <= 28.0:
										var nreeds: int = rng.randi_range(5, 9)
										for _ri: int in range(nreeds):
											var rang: float = rng.randf() * TAU
											var rr: float = rng.randf_range(0.6, 3.8)
											var rx: float = sxp + cos(rang) * rr
											var rz: float = szp + sin(rang) * rr
											if (s_rd - rr) < 2.5 and _w.peninsula.dist_to_nearest_road_xz(rx, rz) < 1.9:
												continue
											var ry: float = _w.peninsula.sample_terrain_y(rx, rz)
											if ry < GrandTourRules.OCEAN_Y + 0.14 or absf(ry - syc) > 1.3:
												continue
											var rsc: float = rng.randf_range(0.75, 1.45)
											var rbas: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.10, 0.10), rng.randf() * TAU, rng.randf_range(-0.10, 0.10))).scaled(Vector3(rsc, rsc * rng.randf_range(0.85, 1.25), rsc))
											reed_tfs.append(Transform3D(rbas, Vector3(rx, ry - 0.10, rz)))
											var rj: float = rng.randf_range(-0.07, 0.09)
											reed_cols.append(Color(clampf(0.58 + rj, 0.12, 0.90), clampf(0.56 + rj * 0.9, 0.12, 0.88), clampf(0.32 + rj * 0.6, 0.10, 0.78)))
										var ndt: int = rng.randi_range(3, 5)
										for _dti: int in range(ndt):
											var dtang: float = rng.randf() * TAU
											var dtr: float = rng.randf_range(0.8, 3.6)
											var dtx: float = sxp + cos(dtang) * dtr
											var dtz: float = szp + sin(dtang) * dtr
											if (s_rd - dtr) < 2.5 and _w.peninsula.dist_to_nearest_road_xz(dtx, dtz) < 1.8:
												continue
											var dty: float = _w.peninsula.sample_terrain_y(dtx, dtz)
											if dty < GrandTourRules.OCEAN_Y + 0.28 or absf(dty - syc) > 1.2:
												continue
											var dtsc: float = rng.randf_range(0.85, 1.55)
											var dtbas: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, rng.randf_range(-0.08, 0.08))).scaled(Vector3(dtsc, dtsc * rng.randf_range(0.80, 1.22), dtsc))
											tuft_tfs.append(Transform3D(dtbas, Vector3(dtx, dty - 0.14, dtz)))
											var dtj: float = rng.randf_range(-0.07, 0.08)
											tuft_cols.append(Color(clampf(0.56 + dtj, 0.10, 0.90), clampf(0.53 + dtj * 0.9, 0.10, 0.90), clampf(0.32 + dtj * 0.6, 0.10, 0.82)))
										if rng.randf() < 0.55:
											var nsr: int = rng.randi_range(1, 2)
											for _sri: int in range(nsr):
												var srang: float = rng.randf() * TAU
												var srr: float = rng.randf_range(0.8, 3.2)
												var srx: float = sxp + cos(srang) * srr
												var srz: float = szp + sin(srang) * srr
												if (s_rd - srr) < 2.5 and _w.peninsula.dist_to_nearest_road_xz(srx, srz) < 2.1:
													continue
												var sry: float = _w.peninsula.sample_terrain_y(srx, srz)
												if sry < GrandTourRules.OCEAN_Y - 0.15 or absf(sry - syc) > 1.4:
													continue
												var srsc: float = rng.randf_range(0.35, 0.82)
												var srbas: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.22, 0.22), rng.randf() * TAU, rng.randf_range(-0.22, 0.22))).scaled(Vector3(srsc * rng.randf_range(0.9, 1.25), srsc * rng.randf_range(0.65, 0.95), srsc))
												(buckets["boulder"] as Array[Transform3D]).append(Transform3D(srbas, Vector3(srx, sry - 0.35, srz)))
										if rng.randf() < 0.40:
											if syc >= GrandTourRules.OCEAN_Y + 0.35:
												var shsc: float = rng.randf_range(0.60, 0.95)
												var shbas: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, rng.randf_range(-0.08, 0.08))).scaled(Vector3(shsc, shsc * 0.88, shsc))
												(buckets["bush_med"] as Array[Transform3D]).append(Transform3D(shbas, Vector3(sxp, syc - 0.36, szp)))
												(color_buckets["bush_med"] as Array[Color]).append(Color(0.94, 0.96, 0.88))
						if timed and (sc_i % 10 == 0) and (Time.get_ticks_usec() - t0) >= budget_usec:
							break
					job["cursor"] = sc_i
					if sc_i >= shore_scans:
						job["sub_stage"] = 1
						job["cursor"] = 0
					elif timed:
						return
				else:
					job["sub_stage"] = 1
					job["cursor"] = 0
			elif sub_s2 == 1:
				if _w._ground_cover_mesh != null and not is_bridge:
					var ti: int = int(job["cursor"])
					while ti < tuft_attempts:
						ti += 1
						var td: float = rng.randf_range(4.0, c_len - 4.0)
						if not has_stop or absf(td - stop_dist) >= 34.0:
							var tside: float = 1.0 if rng.randf() >= 0.5 else -1.0
							var is_verge: bool = rng.randf() < 0.72
							var tlat: float = rng.randf_range(half_w + 2.6, half_w + 12.0) if is_verge else rng.randf_range(half_w + 12.5, 64.0)
							if not has_town_f or absf(td - town_dist_f) >= 26.0 or (tside * town_side_f <= 0.0) or tlat >= 30.0:
								var tp: Vector3 = curve.sample_baked(td)
								var tp1: Vector3 = curve.sample_baked(minf(c_len, td + 2.0))
								var tfwd: Vector3 = Vector3(tp1.x - tp.x, 0.0, tp1.z - tp.z).normalized()
								var tright: Vector3 = tfwd.cross(Vector3.UP).normalized()
								var twp: Vector3 = tp + tright * (tside * tlat)
								if (is_verge or _ecology_density(twp.x, twp.z, _w.peninsula.world_seed) >= 0.30 or rng.randf() >= 0.65):
									if _w.peninsula.dist_to_nearest_road_xz(twp.x, twp.z) >= 1.8:
										var ty_raw: float = _w.peninsula.sample_terrain_y(twp.x, twp.z)
										if ty_raw >= GrandTourRules.OCEAN_Y + 0.35 and absf(ty_raw - tp.y) <= 10.0:
											var ty_out: float = _w.peninsula.sample_terrain_y(twp.x + tright.x * tside * 2.0, twp.z + tright.z * tside * 2.0)
											if absf(ty_out - ty_raw) <= 0.78:
												twp.y = ty_raw - 0.12
												var tsc: float = rng.randf_range(0.85, 1.65)
												var tbasis: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, rng.randf_range(-0.08, 0.08))).scaled(Vector3(tsc, tsc * rng.randf_range(0.78, 1.25), tsc))
												tuft_tfs.append(Transform3D(tbasis, twp))
												var j: float = rng.randf_range(-0.08, 0.09)
												tuft_cols.append(Color(clampf(tuft_base_col.r + j, 0.08, 0.90), clampf(tuft_base_col.g + j * 0.9, 0.08, 0.90), clampf(tuft_base_col.b + j * 0.6, 0.08, 0.85)))
						if timed and (ti % 25 == 0) and (Time.get_ticks_usec() - t0) >= budget_usec:
							break
					job["cursor"] = ti
					if ti >= tuft_attempts:
						job["sub_stage"] = 2
					elif timed:
						return
				else:
					job["sub_stage"] = 2
			else:
				if not is_bridge:
					var verge_bush_sp: String = "bush_autumn" if biome in ["autumn_orchard", "twin_peaks_woods"] else "bush_med"
					for _vi: int in range(18):
						var vd: float = rng.randf_range(8.0, c_len - 8.0)
						if has_stop and absf(vd - stop_dist) < 34.0:
							continue
						if has_town_f and absf(vd - town_dist_f) < 26.0:
							continue
						var vside: float = 1.0 if rng.randf() >= 0.5 else -1.0
						var vlat: float = half_w + rng.randf_range(3.2, 9.5)
						var vp0: Vector3 = curve.sample_baked(vd)
						var vp1: Vector3 = curve.sample_baked(minf(c_len, vd + 2.0))
						var vfwd: Vector3 = Vector3(vp1.x - vp0.x, 0.0, vp1.z - vp0.z).normalized()
						var vright: Vector3 = vfwd.cross(Vector3.UP).normalized()
						var vwp: Vector3 = vp0 + vright * (vside * vlat)
						var vsamp: Dictionary = _w.peninsula.sample_world_terrain(vwp.x, vwp.z)
						if float(vsamp.get("d_road", 9999.0)) < half_w + 2.6:
							continue
						var vy: float = float(vsamp["y"])
						if vy < GrandTourRules.OCEAN_Y + 0.5 or absf(vy - vp0.y) > 9.0:
							continue
						if rng.randf() < 0.66 and buckets.has(verge_bush_sp):
							var bsc: float = rng.randf_range(0.55, 0.98)
							var bbas: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, rng.randf_range(-0.08, 0.08))).scaled(Vector3(bsc, bsc * rng.randf_range(0.75, 1.05), bsc))
							(buckets[verge_bush_sp] as Array[Transform3D]).append(Transform3D(bbas, Vector3(vwp.x, vy - 0.34, vwp.z)))
							var bj: float = rng.randf_range(0.86, 1.12)
							(color_buckets[verge_bush_sp] as Array[Color]).append(Color(bj, clampf(bj * 0.98, 0.78, 1.12), clampf(bj * 0.90, 0.72, 1.08)))
						elif buckets.has("boulder"):
							var rsc: float = rng.randf_range(0.28, 0.62)
							var rbas: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.22, 0.22), rng.randf() * TAU, rng.randf_range(-0.22, 0.22))).scaled(Vector3(rsc * rng.randf_range(0.85, 1.25), rsc * rng.randf_range(0.65, 0.95), rsc))
							(buckets["boulder"] as Array[Transform3D]).append(Transform3D(rbas, Vector3(vwp.x, vy - 0.28, vwp.z)))
				var ckeys: Array[String] = []
				for sp_k_v: Variant in buckets.keys():
					ckeys.append(str(sp_k_v))
				job["commit_keys"] = ckeys
				job["stage"] = 3
				job["cursor"] = 0
				if timed and (Time.get_ticks_usec() - t0) >= budget_usec:
					return

		else:
			# Stage 3: Commit MultiMesh nodes & batch registrations (at most 4 species/step when timed!)
			var ckeys2: Array[String] = job["commit_keys"] as Array[String]
			var ci_k: int = int(job["cursor"])
			var committed_this: int = 0
			while ci_k < ckeys2.size():
				var sp_name: String = ckeys2[ci_k]
				ci_k += 1
				var list: Array[Transform3D] = buckets[sp_name] as Array[Transform3D]
				if list.is_empty():
					continue
				if sp_name == "boulder":
					var small_boulders: Array[Transform3D] = []
					var rock_pools: Dictionary = {}
					var is_alpine_r: bool = (biome == "alpine_pass" or sz_id_f.begins_with("mistwood_"))
					var is_forest_r: bool = (biome in ["twin_peaks_woods", "autumn_orchard"] or sz_id_f.begins_with("timber_") or sz_id_f in ["green_tree_tunnel", "cedar_valley", "riverbend_road", "riverbend_approach"])
					for bi_r: int in range(list.size()):
						var btf: Transform3D = list[bi_r]
						var bsc_x: float = btf.basis.get_scale().x
						var rkey: String = ""
						if bsc_x >= 0.68:
							if is_coast or is_lagoon:
								if _w._prop_mesh_cache.has("rock_aegean_limestone") and (bi_r % 4 != 0):
									rkey = "rock_aegean_limestone"
							elif biome == "terracotta_canyon":
								if _w._prop_mesh_cache.has("rock_canyon_spire") and (bi_r % 3 == 0) and bsc_x >= 0.85:
									rkey = "rock_canyon_spire"
								elif _w._prop_mesh_cache.has("rock_canyon_butte"):
									rkey = "rock_canyon_butte"
							elif is_alpine_r:
								if _w._prop_mesh_cache.has("rock_alpine_crag"):
									rkey = "rock_alpine_crag"
							elif is_forest_r:
								if _w._prop_mesh_cache.has("rock_forest_mossy"):
									rkey = "rock_forest_mossy"
						if rkey.is_empty():
							small_boulders.append(btf)
						else:
							if not rock_pools.has(rkey):
								rock_pools[rkey] = [] as Array[Transform3D]
							var r_sc: float = 0.72 if (rkey in ["rock_canyon_butte", "rock_canyon_spire", "rock_alpine_crag"]) else 0.84
							var scaled_b: Basis = btf.basis.scaled(Vector3.ONE * r_sc)
							(rock_pools[rkey] as Array[Transform3D]).append(Transform3D(scaled_b, btf.origin))
					if not small_boulders.is_empty() and _w._prop_mesh_cache.has("boulder"):
						_w._register_world_batch(idx, "MM_boulder", _w._prop_mesh_cache["boulder"] as Mesh, small_boulders)
					for rkey_var: Variant in rock_pools.keys():
						var rk: String = str(rkey_var)
						_w._register_world_batch(idx, "MM_" + rk, _w._prop_mesh_cache[rk] as Mesh, rock_pools[rk] as Array[Transform3D])
					committed_this += 1
				elif _w._prop_mesh_cache.has(sp_name):
					var cols: Array[Color] = color_buckets[sp_name] as Array[Color]
					if sp_name in ["bush_med", "bush_autumn"]:
						_w._register_world_batch(idx, "MM_" + sp_name, _w._prop_mesh_cache[sp_name] as Mesh, list, cols)
					else:
						var cast_sh: bool = sp_name in _w.SHADOW_CASTER_SPECIES
						_w._spawn_multimesh(parent, "MM_" + sp_name, _w._prop_mesh_cache[sp_name] as Mesh, list, cols, cast_sh, idx)
					committed_this += 1
				if timed and committed_this >= 4:
					break
			job["cursor"] = ci_k
			if ci_k < ckeys2.size():
				if timed:
					return
				continue

			# Final commit: coastal sea stacks + ground cover + coastal reeds
			if (is_coast or is_lagoon) and _w._prop_mesh_cache.has("rock_aegean_stack"):
				var stack_tfs: Array[Transform3D] = []
				var stack_count: int = 3 if is_coast else 2
				for _sti: int in range(stack_count):
					var sd_st: float = rng.randf_range(28.0, maxf(32.0, c_len - 28.0))
					if has_stop and absf(sd_st - stop_dist) < 42.0:
						continue
					var sp_st: Vector3 = curve.sample_baked(sd_st)
					var sp_st1: Vector3 = curve.sample_baked(minf(c_len, sd_st + 2.0))
					var sfwd_st: Vector3 = Vector3(sp_st1.x - sp_st.x, 0.0, sp_st1.z - sp_st.z).normalized()
					var sright_st: Vector3 = sfwd_st.cross(Vector3.UP).normalized()
					var slat_st: float = rng.randf_range(26.0, 62.0) * water_side
					var swp_st: Vector3 = sp_st + sright_st * slat_st
					var sy_st: float = _w.peninsula.sample_terrain_y(swp_st.x, swp_st.z)
					if sy_st <= GrandTourRules.OCEAN_Y + 2.4:
						var s_sc: float = rng.randf_range(0.85, 1.55)
						var s_bas: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.04, 0.04), rng.randf() * TAU, rng.randf_range(-0.04, 0.04))).scaled(Vector3(s_sc, s_sc * rng.randf_range(0.82, 1.32), s_sc))
						stack_tfs.append(Transform3D(s_bas, Vector3(swp_st.x, GrandTourRules.OCEAN_Y - rng.randf_range(0.15, 0.55), swp_st.z)))
				if not stack_tfs.is_empty():
					_w._register_world_batch(idx, "MM_rock_aegean_stack", _w._prop_mesh_cache["rock_aegean_stack"] as Mesh, stack_tfs)

			if _w._ground_cover_mesh != null and not tuft_tfs.is_empty():
				_w._spawn_multimesh(parent, "MM_GroundCover", _w._ground_cover_mesh, tuft_tfs, tuft_cols)
			if _w._reed_cover_mesh != null and not reed_tfs.is_empty():
				_w._spawn_multimesh(parent, "MM_CoastalReeds", _w._reed_cover_mesh, reed_tfs, reed_cols)

			_w._active_foliage_job.clear()
			return


func _populate_hillside_forest_canopy(parent: Node3D, chunk: Dictionary) -> void:
	# Paket B ("Kel Tepe Çözümü"): Distant hillside low-poly 3-crown forest groves (2 shadowless draw calls/chunk!)
	if _w._far_canopy_conifer_mesh == null or _w._far_canopy_broadleaf_mesh == null:
		return
	var idx: int = int(chunk["idx"])
	var biome: String = str(chunk["biome"])
	var sz_id: String = str(chunk.get("sub_zone_id", ""))
	var is_bridge: bool = bool(chunk.get("is_bridge", false))
	if is_bridge:
		return
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var half_w: float = float(chunk["width"]) * 0.5
	var water_side: float = float(chunk.get("water_side", -1.0))
	var has_stop: bool = not (chunk.get("stop", {}) as Dictionary).is_empty()
	var stop_dist: float = float((chunk.get("stop", {}) as Dictionary).get("dist_m", -999.0))
	var has_town: bool = not str(chunk.get("town_kind", "")).is_empty()
	var town_dist: float = float(chunk.get("town_dist_m", -999.0))
	var is_coast: bool = (biome == "aegean_coast" or biome == "coastal_lagoon")

	var target_count: int = 58
	var broad_ratio: float = 0.45
	var palette_con: Array[Color] = [Color(0.18, 0.30, 0.18), Color(0.14, 0.25, 0.16), Color(0.22, 0.34, 0.19)]
	var palette_brd: Array[Color] = [Color(0.68, 0.42, 0.16), Color(0.76, 0.54, 0.18), Color(0.56, 0.28, 0.14), Color(0.28, 0.38, 0.19)]

	match biome:
		"autumn_orchard":
			target_count = 64
			broad_ratio = 0.62
		"twin_peaks_woods":
			target_count = 72
			broad_ratio = 0.26
			palette_con = [Color(0.12, 0.26, 0.17), Color(0.16, 0.30, 0.18), Color(0.10, 0.21, 0.14)]
			palette_brd = [Color(0.56, 0.36, 0.16), Color(0.28, 0.38, 0.20), Color(0.68, 0.46, 0.17)]
		"alpine_pass":
			target_count = 36
			broad_ratio = 0.10
			palette_con = [Color(0.16, 0.27, 0.22), Color(0.13, 0.23, 0.19), Color(0.20, 0.30, 0.23)]
		"aegean_coast":
			target_count = 32
			broad_ratio = 0.55
			palette_con = [Color(0.22, 0.32, 0.18), Color(0.18, 0.28, 0.16)]
			palette_brd = [Color(0.32, 0.40, 0.22), Color(0.38, 0.44, 0.24), Color(0.28, 0.36, 0.19)]
		"coastal_lagoon":
			target_count = 14
			broad_ratio = 0.45
			palette_con = [Color(0.24, 0.34, 0.20)]
			palette_brd = [Color(0.34, 0.42, 0.22)]
		"terracotta_canyon":
			target_count = 12
			broad_ratio = 0.20
			palette_con = [Color(0.28, 0.34, 0.20), Color(0.34, 0.36, 0.22)]
			palette_brd = [Color(0.46, 0.40, 0.22)]
	if sz_id.begins_with("timber_") or sz_id in ["green_tree_tunnel", "cedar_valley", "riverbend_road", "riverbend_approach"]:
		target_count = 74
		broad_ratio = 0.56 if sz_id != "timber_pine_climb" else 0.32
	elif sz_id.begins_with("mistwood_"):
		target_count = 44
		broad_ratio = 0.16

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int((_w.peninsula.world_seed * 92837111) ^ (idx * 27182818) ^ 514229)

	var con_tfs: Array[Transform3D] = []
	var con_cols: Array[Color] = []
	var brd_tfs: Array[Transform3D] = []
	var brd_cols: Array[Color] = []

	var attempts: int = target_count * 2
	for _ai: int in range(attempts):
		if con_tfs.size() + brd_tfs.size() >= target_count:
			break
		var d: float = rng.randf_range(6.0, c_len - 6.0)
		var side: float = -water_side if is_coast else (1.0 if rng.randf() >= 0.5 else -1.0)
		var lat: float = rng.randf_range(28.0, 148.0)
		if has_stop and absf(d - stop_dist) < 42.0 and lat < 56.0:
			continue
		if has_town and absf(d - town_dist) < 34.0 and lat < 48.0:
			continue
		var p: Vector3 = curve.sample_baked(d)
		var p1: Vector3 = curve.sample_baked(minf(c_len, d + 2.0))
		var fwd: Vector3 = Vector3(p1.x - p.x, 0.0, p1.z - p.z).normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		var wp: Vector3 = p + right * (side * lat)
		var samp: Dictionary = _w.peninsula.sample_world_terrain(wp.x, wp.z)
		if float(samp.get("d_road", 9999.0)) < half_w + 18.0:
			continue
		var wy: float = float(samp["y"])
		if wy < GrandTourRules.OCEAN_Y + 2.8:
			continue
		var sc: float = rng.randf_range(1.05, 1.95)
		var c_off: float = 3.5 * sc
		var cy_px: float = float(_w.peninsula.sample_terrain_y(wp.x + c_off, wp.z))
		var cy_nx: float = float(_w.peninsula.sample_terrain_y(wp.x - c_off, wp.z))
		var cy_pz: float = float(_w.peninsula.sample_terrain_y(wp.x, wp.z + c_off))
		var cy_nz: float = float(_w.peninsula.sample_terrain_y(wp.x, wp.z - c_off))
		var c_min_y: float = minf(wy, minf(minf(cy_px, cy_nx), minf(cy_pz, cy_nz)))
		var c_max_y: float = maxf(wy, maxf(maxf(cy_px, cy_nx), maxf(cy_pz, cy_nz)))
		if c_max_y - c_min_y > 5.0:
			continue
		var sc_y: float = sc * rng.randf_range(0.88, 1.24)
		var bas: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.04, 0.04), rng.randf() * TAU, rng.randf_range(-0.04, 0.04))).scaled(Vector3(sc, sc_y, sc))
		var tf: Transform3D = Transform3D(bas, Vector3(wp.x, c_min_y - 1.15, wp.z))
		var j: float = rng.randf_range(0.84, 1.16)
		if rng.randf() < broad_ratio:
			var bc: Color = palette_brd[rng.randi_range(0, palette_brd.size() - 1)]
			brd_tfs.append(tf)
			brd_cols.append(Color(clampf(bc.r * j, 0.06, 0.90), clampf(bc.g * j, 0.06, 0.90), clampf(bc.b * j, 0.06, 0.85)))
		else:
			var cc: Color = palette_con[rng.randi_range(0, palette_con.size() - 1)]
			con_tfs.append(tf)
			con_cols.append(Color(clampf(cc.r * j, 0.06, 0.88), clampf(cc.g * j, 0.06, 0.88), clampf(cc.b * j, 0.06, 0.82)))

	if not con_tfs.is_empty():
		_w._register_world_batch(idx, "MM_HillsideConifers", _w._far_canopy_conifer_mesh, con_tfs, con_cols)
	if not brd_tfs.is_empty():
		_w._register_world_batch(idx, "MM_HillsideBroadleaf", _w._far_canopy_broadleaf_mesh, brd_tfs, brd_cols)


func _populate_chunk_micro_landmarks(parent: Node3D, chunk: Dictionary) -> void:
	var idx: int = int(chunk["idx"])
	var biome: String = str(chunk["biome"])
	var is_bridge: bool = bool(chunk["is_bridge"])
	var stop_info: Dictionary = chunk["stop"] as Dictionary
	if is_bridge or not stop_info.is_empty():
		return
	var half_w: float = float(chunk["width"]) * 0.5
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int((_w.peninsula.world_seed * 19349) ^ (idx * 83492))

	var root: Node3D = Node3D.new()
	root.name = "MicroLandmarks"
	root.add_to_group("gt_micro_landmarks")
	parent.add_child(root)

	var d: float = rng.randf_range(c_len * 0.34, c_len * 0.66)
	var p: Vector3 = curve.sample_baked(d)
	var p1: Vector3 = curve.sample_baked(minf(c_len, d + 2.0))
	var fwd: Vector3 = Vector3(p1.x - p.x, 0.0, p1.z - p.z).normalized()
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var yaw: float = atan2(-fwd.x, -fwd.z)

	if biome == "coastal_lagoon":
		# Keep lagoon vistas ultra-open with only distant sea rocks
		for ri_l: int in range(3):
			var rdl: float = clampf(d + rng.randf_range(-120.0, 120.0), 25.0, c_len - 25.0)
			var rpl: Vector3 = curve.sample_baked(rdl)
			var rl_side: float = -1.0 if ri_l % 2 == 0 else 1.0
			var rposl: Vector3 = rpl + right * (rl_side * rng.randf_range(38.0, 74.0))
			rposl.y = GrandTourRules.OCEAN_Y - 0.35
			var rockl: Node3D = _w.ROADSIDE_BOULDER_MODEL.instantiate() as Node3D
			rockl.position = rposl
			rockl.rotation.y = rng.randf() * TAU
			rockl.scale = Vector3.ONE * rng.randf_range(2.6, 4.4)
			root.add_child(rockl)
		return

	if biome == "aegean_coast":
		var wside_a: float = float(chunk.get("water_side", -1.0))
		var hill_side_a: float = -wside_a
		# Inland Parametric Aegean Terrace Villa + Stone Well on hillside (-water_side)
		var lat_c: float = rng.randf_range(20.0, 30.0) * hill_side_a
		var cp: Vector3 = p + right * lat_c
		var c_safe: bool = _w._arch == null or bool(_w._arch.call("is_slope_safe", _w.peninsula, cp, p.y, 4.4, 6.2, 12.0))
		if c_safe:
			cp.y = _w.peninsula.sample_side_terrain_y(cp.x, cp.z, p.y, lat_c, half_w, biome, false, 0.0) - 0.35
			var villa_yaw: float = yaw + (PI * 0.5 if hill_side_a < 0.0 else -PI * 0.5)
			if _w._arch != null:
				_w._arch.call("build_regional_homestead", root, biome, cp, villa_yaw, rng, _w.peninsula)
			else:
				var cot: Node3D = _w.STONE_COTTAGE_MODEL.instantiate() as Node3D
				cot.position = cp
				cot.rotation.y = villa_yaw
				root.add_child(cot)

			var wp_well: Vector3 = cp - right * (hill_side_a * 5.8) + fwd * 4.0
			wp_well.y = _w.peninsula.sample_side_terrain_y(wp_well.x, wp_well.z, p.y, lat_c - hill_side_a * 5.8, half_w, biome, false, 0.0) - 0.12
			var well: Node3D = _w.STONE_WELL_MODEL.instantiate() as Node3D
			well.position = wp_well
			root.add_child(well)

		# Bobbing Fishing Boats & Dramatic Sea Rock Stacks in Aegean water (water_side!)
		for bi: int in range(2):
			var bd: float = clampf(d + (float(bi) - 0.5) * 95.0, 25.0, c_len - 25.0)
			var bp: Vector3 = curve.sample_baked(bd)
			var boat_lat: float = wside_a * rng.randf_range(52.0, 86.0)
			var boat_pos: Vector3 = bp + right * boat_lat
			boat_pos.y = GrandTourRules.OCEAN_Y + 0.05
			var boat_wrap: Node3D = _w.BOBBING_BOAT_SCRIPT.new() as Node3D
			boat_wrap.position = boat_pos
			boat_wrap.rotation.y = rng.randf() * TAU
			root.add_child(boat_wrap)
			var bm: Node3D = _w.FISHING_BOAT_MODEL.instantiate() as Node3D
			boat_wrap.add_child(bm)

		for ri: int in range(3):
			var rd: float = clampf(d + rng.randf_range(-120.0, 120.0), 20.0, c_len - 20.0)
			var rp: Vector3 = curve.sample_baked(rd)
			var r_lat: float = wside_a * rng.randf_range(44.0, 82.0)
			var r_pos: Vector3 = rp + right * r_lat
			r_pos.y = GrandTourRules.OCEAN_Y - 0.35
			var rock: Node3D = _w.ROADSIDE_BOULDER_MODEL.instantiate() as Node3D
			rock.position = r_pos
			rock.rotation.y = rng.randf() * TAU
			rock.scale = Vector3.ONE * rng.randf_range(3.6, 5.8)
			root.add_child(rock)
	else:
		# Parametric regional homesteads (NW A-Frame/Cabin, Autumn Farmhouse, Alpine Chalet, Canyon Adobe Outpost)
		var openness_m: float = float(chunk.get("openness", 0.5))
		if biome == "terracotta_canyon" and openness_m < 0.45:
			return
		var asym_m: float = float(chunk.get("asymmetry", 0.0))
		var h_side: float = -1.0 if asym_m > 0.15 else (1.0 if asym_m < -0.15 else (1.0 if (idx % 2 == 0) else -1.0))
		var lat_f: float = h_side * rng.randf_range(15.0, 21.0)
		var fp: Vector3 = p + right * lat_f
		var safe_max_span: float = 5.2 if biome == "alpine_pass" else 4.6
		var safe_max_dy: float = 9.5 if biome == "alpine_pass" else 8.5
		if _w._arch != null and not bool(_w._arch.call("is_slope_safe", _w.peninsula, fp, p.y, 4.2, safe_max_span, safe_max_dy)):
			# Try opposite side once before skipping
			h_side = -h_side
			lat_f = h_side * rng.randf_range(15.0, 21.0)
			fp = p + right * lat_f
			if not bool(_w._arch.call("is_slope_safe", _w.peninsula, fp, p.y, 4.2, safe_max_span, safe_max_dy)):
				return
		var fp_y: float = _w.peninsula.sample_side_terrain_y(fp.x, fp.z, p.y, lat_f, half_w, biome, false, 0.0)
		fp.y = fp_y - 0.42
		var h_yaw: float = yaw + (PI * 0.5 if h_side < 0.0 else -PI * 0.5)
		if _w._arch != null:
			_w._arch.call("build_regional_homestead", root, biome, fp, h_yaw, rng, _w.peninsula)
		else:
			var shed_scene: PackedScene = _w.HARBOR_FISH_SHED_MODEL if (idx % 2 == 0) else _w.COFFEE_KIOSK_MODEL
			var shed: Node3D = shed_scene.instantiate() as Node3D
			shed.position = fp
			shed.rotation.y = h_yaw
			root.add_child(shed)

		# Slope-checked timber log stack ONLY in Twin Peaks Woods & Autumn Orchard (never on Alpine cliffs!)
		if biome in ["twin_peaks_woods", "autumn_orchard"]:
			var log_p: Vector3 = fp + fwd * 6.4 - right * (h_side * 1.4)
			var log_ok: bool = _w._arch != null and bool(_w._arch.call("is_slope_safe", _w.peninsula, log_p, p.y, 2.2, 3.0, 7.5))
			if log_ok:
				log_p.y = _w.peninsula.sample_side_terrain_y(log_p.x, log_p.z, p.y, lat_f - h_side * 1.4, half_w, biome, false, 0.0) - 0.14
				var logs: Node3D = _w.LOG_STACK_MODEL.instantiate() as Node3D
				logs.position = log_p
				logs.rotation.y = yaw
				root.add_child(logs)
