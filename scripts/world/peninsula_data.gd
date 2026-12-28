class_name PeninsulaData
extends RefCounted

const OCEAN_Y: float = -4.5
const WORLD_MIN: Vector2 = Vector2(-760.0, -1340.0)
const WORLD_MAX: Vector2 = Vector2(760.0, 260.0)
const BUCKET_SIZE: float = 40.0
const DEFAULT_MAP_PATH: String = "res://resources/maps/peninsula_map.json"

var roads: Dictionary = {} # key -> {"points": Array[Vector3], "curve": Curve3D, "width": float, "surface": String, "label": String, "keep_start_straight": bool}
var stops: Array[Dictionary] = []
var islands: Array[Dictionary] = []
var junctions: Array[Dictionary] = [] # {"pos": Vector3, "radius": float, "surface": String}
var custom_props: Array[Dictionary] = [] # {"kind": String, "pos": Vector3, "yaw": float, "scale": float}

var _road_samples: PackedVector3Array = PackedVector3Array()
var _road_half_widths: PackedFloat32Array = PackedFloat32Array()
var _road_sample_rids: PackedStringArray = PackedStringArray()
var _road_is_bridge: PackedByteArray = PackedByteArray()
var _buckets: Dictionary = {} # Vector2i -> Array[int]


func _init() -> void:
	reset_to_defaults()


func reset_to_defaults() -> void:
	roads.clear()
	stops.clear()
	islands.clear()
	junctions.clear()
	custom_props.clear()
	_init_stops()
	_init_roads()
	_init_islands()
	_bake_road_spatial_grid()
	_init_default_scenic_props()


func _init_stops() -> void:
	stops = [
		{
			"id": "korfez_station",
			"name": "Cove Gas & Garage",
			"pos": Vector3(0.0, 0.0, 0.0),
			"lot_center": Vector3(3.0, 0.0, -2.0),
			"lot_size": Vector2(32.0, 28.0),
			"kind": "station"
		},
		{
			"id": "eski_liman",
			"name": "Old Harbor",
			"pos": Vector3(-390.0, 1.5, -420.0),
			"lot_center": Vector3(-387.0, 1.5, -422.0),
			"lot_size": Vector2(34.0, 32.0),
			"kind": "harbor"
		},
		{
			"id": "sahil_feneri",
			"name": "Coastal Lighthouse",
			"pos": Vector3(-220.0, 15.0, -1080.0),
			"lot_center": Vector3(-220.0, 15.0, -1089.0),
			"lot_size": Vector2(40.0, 38.0),
			"kind": "lighthouse"
		},
		{
			"id": "pinecrest_motel",
			"name": "Pinecrest Diner",
			"pos": Vector3(420.0, 24.0, -480.0),
			"lot_center": Vector3(420.0, 24.0, -488.0),
			"lot_size": Vector2(38.0, 34.0),
			"kind": "motel"
		},
		{
			"id": "kereste_deposu",
			"name": "Timber Yard",
			"pos": Vector3(440.0, 42.0, -960.0),
			"lot_center": Vector3(440.0, 42.0, -969.0),
			"lot_size": Vector2(40.0, 36.0),
			"kind": "mill"
		},
		{
			"id": "scenic_overlook",
			"name": "Overlook Coffee",
			"pos": Vector3(215.0, 11.5, -340.0),
			"lot_center": Vector3(215.0, 11.5, -340.0),
			"lot_size": Vector2(14.0, 14.0),
			"kind": "overlook"
		},
		{
			"id": "harbor_lookout",
			"name": "Stone Well",
			"pos": Vector3(-455.0, 7.5, -755.0),
			"lot_center": Vector3(-455.0, 7.5, -755.0),
			"lot_size": Vector2(14.0, 14.0),
			"kind": "overlook"
		}
	]


func _init_roads() -> void:
	var west_pts: Array[Vector3] = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, 0.0, -110.0),
		Vector3(0.0, 1.0, -185.0),
		Vector3(-18.0, 2.0, -242.0),
		Vector3(-108.0, 3.0, -278.0),
		Vector3(-195.0, 2.5, -305.0),
		Vector3(-295.0, 2.2, -342.0),
		Vector3(-390.0, 1.5, -396.0),
		Vector3(-390.0, 1.5, -422.0),
		Vector3(-390.0, 1.5, -448.0),
		Vector3(-438.0, 4.2, -525.0),
		Vector3(-472.0, 6.0, -610.0),
		Vector3(-442.0, 7.0, -685.0),
		Vector3(-455.0, 7.5, -755.0),
		Vector3(-470.0, 9.2, -845.0),
		Vector3(-415.0, 11.2, -920.0),
		Vector3(-345.0, 13.0, -985.0),
		Vector3(-278.0, 14.5, -1032.0),
		Vector3(-220.0, 15.0, -1058.0),
		Vector3(-220.0, 15.0, -1072.0)
	]
	roads["west_coast"] = {
		"points": west_pts.duplicate(),
		"curve": _make_curve(west_pts, 0.24, true),
		"width": 9.0,
		"surface": "asphalt",
		"label": "West Coast Road",
		"keep_start_straight": true
	}

	var east_pts: Array[Vector3] = [
		Vector3(-18.0, 2.0, -242.0),
		Vector3(55.0, 4.5, -262.0),
		Vector3(125.0, 7.2, -295.0),
		Vector3(175.0, 9.6, -318.0),
		Vector3(215.0, 11.5, -340.0),
		Vector3(278.0, 15.2, -365.0),
		Vector3(342.0, 18.8, -408.0),
		Vector3(392.0, 22.0, -438.0),
		Vector3(420.0, 24.0, -462.0),
		Vector3(420.0, 24.0, -488.0),
		Vector3(420.0, 24.0, -514.0),
		Vector3(462.0, 27.5, -580.0),
		Vector3(478.0, 31.2, -655.0),
		Vector3(418.0, 34.5, -735.0),
		Vector3(392.0, 37.5, -812.0),
		Vector3(454.0, 40.0, -885.0),
		Vector3(440.0, 42.0, -942.0),
		Vector3(440.0, 42.0, -960.0)
	]
	roads["east_pass"] = {
		"points": east_pts.duplicate(),
		"curve": _make_curve(east_pts, 0.24, false),
		"width": 9.0,
		"surface": "asphalt",
		"label": "East Pine Pass",
		"keep_start_straight": false
	}

	var north_pts: Array[Vector3] = [
		Vector3(440.0, 42.0, -984.0),
		Vector3(440.0, 42.0, -1012.0),
		Vector3(368.0, 39.0, -1068.0),
		Vector3(288.0, 35.2, -1042.0),
		Vector3(205.0, 31.8, -1104.0),
		Vector3(118.0, 28.5, -1112.0),
		Vector3(28.0, 24.8, -1068.0),
		Vector3(-65.0, 21.5, -1095.0),
		Vector3(-142.0, 17.8, -1085.0),
		Vector3(-186.0, 15.5, -1058.0),
		Vector3(-220.0, 15.0, -1058.0)
	]
	roads["north_ridge"] = {
		"points": north_pts.duplicate(),
		"curve": _make_curve(north_pts, 0.24, false),
		"width": 9.0,
		"surface": "asphalt",
		"label": "North Ridge Road",
		"keep_start_straight": false
	}

	var dirt_pts: Array[Vector3] = [
		Vector3(255.0, 14.0, -356.0),
		Vector3(198.0, 15.8, -438.0),
		Vector3(132.0, 16.5, -512.0),
		Vector3(68.0, 15.5, -565.0),
		Vector3(-18.0, 14.5, -628.0),
		Vector3(-118.0, 12.2, -662.0),
		Vector3(-235.0, 9.8, -692.0),
		Vector3(-348.0, 8.2, -708.0),
		Vector3(-450.0, 7.4, -735.0)
	]
	roads["dirt_shortcut"] = {
		"points": dirt_pts.duplicate(),
		"curve": _make_curve(dirt_pts, 0.25, false),
		"width": 7.2,
		"surface": "dirt",
		"label": "Forest Dirt Shortcut",
		"keep_start_straight": false
	}

	# Signature Overpass #1: Sweeping concrete flyover soaring +9.4m above West Coast Road!
	var cove_fly_pts: Array[Vector3] = [
		Vector3(125.0, 7.2, -295.0),
		Vector3(138.0, 9.2, -238.0),
		Vector3(88.0, 10.6, -182.0),
		Vector3(0.0, 10.4, -172.0),
		Vector3(-86.0, 9.4, -182.0),
		Vector3(-142.0, 6.2, -232.0),
		Vector3(-195.0, 2.5, -305.0)
	]
	roads["cove_flyover_bypass"] = {
		"points": cove_fly_pts.duplicate(),
		"curve": _make_curve(cove_fly_pts, 0.24, false),
		"width": 8.6,
		"surface": "asphalt",
		"label": "Cove Overpass Loop",
		"keep_start_straight": false
	}

	# Signature Overpass #2: High autumn viaduct soaring +9.7m over Forest Dirt Shortcut!
	var pine_viaduct_pts: Array[Vector3] = [
		Vector3(342.0, 18.8, -408.0),
		Vector3(252.0, 22.8, -468.0),
		Vector3(162.0, 25.0, -522.0),
		Vector3(68.0, 25.2, -565.0),
		Vector3(-25.0, 24.5, -625.0),
		Vector3(-95.0, 25.5, -715.0),
		Vector3(-20.0, 26.8, -805.0),
		Vector3(-115.0, 25.8, -895.0),
		Vector3(-45.0, 24.0, -990.0),
		Vector3(-65.0, 21.5, -1095.0)
	]
	roads["pine_valley_viaduct"] = {
		"points": pine_viaduct_pts.duplicate(),
		"curve": _make_curve(pine_viaduct_pts, 0.24, false),
		"width": 8.6,
		"surface": "asphalt",
		"label": "Pine Valley Viaduct",
		"keep_start_straight": false
	}

	# Scenic rally switchback trail overlooking the Aegean west coast
	var hairpin_pts: Array[Vector3] = [
		Vector3(-442.0, 7.0, -685.0),
		Vector3(-358.0, 12.2, -735.0),
		Vector3(-288.0, 16.5, -792.0),
		Vector3(-362.0, 18.8, -858.0),
		Vector3(-278.0, 19.6, -922.0),
		Vector3(-342.0, 17.0, -982.0),
		Vector3(-278.0, 14.5, -1032.0)
	]
	roads["sunset_cliff_hairpins"] = {
		"points": hairpin_pts.duplicate(),
		"curve": _make_curve(hairpin_pts, 0.25, false),
		"width": 7.0,
		"surface": "dirt",
		"label": "Sunset Cliff Hairpins",
		"keep_start_straight": false
	}


func _init_default_scenic_props() -> void:
	# Warm amber sodium lamps framing overpass approaches & major junctions
	var lamp_spots: Array[Vector3] = [
		Vector3(11.0, 0.0, -158.0),
		Vector3(-11.0, 0.0, -188.0),
		Vector3(122.0, 0.0, -280.0),
		Vector3(-188.0, 0.0, -290.0),
		Vector3(60.0, 0.0, -552.0),
		Vector3(78.0, 0.0, -578.0),
		Vector3(334.0, 0.0, -396.0),
		Vector3(-56.0, 0.0, -1080.0),
		Vector3(-432.0, 0.0, -674.0),
		Vector3(-268.0, 0.0, -1020.0)
	]
	for lp: Vector3 in lamp_spots:
		var ly: float = sample_terrain_height(lp.x, lp.z)
		if ly > OCEAN_Y + 0.6 and not is_near_any_lot(lp.x, lp.z, 2.0):
			add_custom_prop("street_lamp", Vector3(lp.x, ly, lp.z), 0.0, 1.0)

	# Small lookout hamlets near new bends
	var cottage_spots: Array = [
		[Vector3(162.0, 0.0, -206.0), -0.9],
		[Vector3(172.0, 0.0, -220.0), -0.6],
		[Vector3(-170.0, 0.0, -228.0), 0.7],
		[Vector3(-254.0, 0.0, -830.0), 1.4],
		[Vector3(-242.0, 0.0, -844.0), 1.1]
	]
	for cs: Array in cottage_spots:
		var cp: Vector3 = cs[0] as Vector3
		var cy: float = sample_terrain_height(cp.x, cp.z)
		if cy > OCEAN_Y + 1.8 and not is_near_any_road(cp.x, cp.z, 5.0) and not is_near_any_lot(cp.x, cp.z, 6.0):
			add_custom_prop("stone_cottage", Vector3(cp.x, cy, cp.z), float(cs[1]), 1.0)

	# Curated nature clusters framing the Cove Flyover, Pine Valley Viaduct & Sunset Hairpins
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 940668
	var zones: Array = [
		{"center": Vector2(46.0, -195.0), "r": 65.0, "count": 18, "autumn": false},
		{"center": Vector2(-56.0, -210.0), "r": 62.0, "count": 16, "autumn": false},
		{"center": Vector2(30.0, -610.0), "r": 95.0, "count": 26, "autumn": true},
		{"center": Vector2(-65.0, -820.0), "r": 95.0, "count": 24, "autumn": true},
		{"center": Vector2(-330.0, -845.0), "r": 88.0, "count": 22, "autumn": true}
	]
	for z: Dictionary in zones:
		var c2: Vector2 = z["center"] as Vector2
		var rad: float = float(z["r"])
		var target_cnt: int = int(z["count"])
		var is_aut: bool = bool(z["autumn"])
		var added: int = 0
		var tries: int = 0
		while added < target_cnt and tries < target_cnt * 4:
			tries += 1
			var ang: float = rng.randf_range(0.0, TAU)
			var rr: float = sqrt(rng.randf()) * rad
			var px: float = c2.x + cos(ang) * rr
			var pz: float = c2.y + sin(ang) * rr
			var py: float = sample_terrain_height(px, pz)
			if py < OCEAN_Y + 1.4 or is_near_any_road(px, pz, 5.2) or is_near_any_lot(px, pz, 6.5):
				continue
			var roll: float = rng.randf()
			var kind: String = "tree_pine"
			if is_aut:
				if roll < 0.36:
					kind = "tree_pine"
				elif roll < 0.62:
					kind = "tree_autumn_gold"
				elif roll < 0.84:
					kind = "tree_autumn_rust"
				else:
					kind = "boulder"
			else:
				if roll < 0.44:
					kind = "tree_olive"
				elif roll < 0.76:
					kind = "tree_cypress"
				elif roll < 0.90:
					kind = "bush_med"
				else:
					kind = "boulder"
			add_custom_prop(kind, Vector3(px, py, pz), rng.randf_range(0.0, TAU), rng.randf_range(0.95, 1.45))
			added += 1


func _init_islands() -> void:
	islands = [
		{"pos": Vector3(-960.0, -4.5, -340.0), "rx": 185.0, "rz": 120.0, "height": 58.0, "col": Color(0.50, 0.49, 0.34)},
		{"pos": Vector3(-900.0, -4.5, -960.0), "rx": 155.0, "rz": 105.0, "height": 46.0, "col": Color(0.38, 0.44, 0.36)},
		{"pos": Vector3(-620.0, -4.5, -1580.0), "rx": 240.0, "rz": 135.0, "height": 74.0, "col": Color(0.32, 0.40, 0.38)},
		{"pos": Vector3(260.0, -4.5, -1680.0), "rx": 265.0, "rz": 145.0, "height": 86.0, "col": Color(0.24, 0.34, 0.32)},
		{"pos": Vector3(1060.0, -4.5, -620.0), "rx": 210.0, "rz": 160.0, "height": 68.0, "col": Color(0.26, 0.36, 0.30)},
		{"pos": Vector3(-240.0, -4.5, 580.0), "rx": 220.0, "rz": 115.0, "height": 48.0, "col": Color(0.54, 0.50, 0.36)}
	]


func _make_curve(pts: Array[Vector3], tangent_scale: float, keep_start_straight: bool) -> Curve3D:
	var curve: Curve3D = Curve3D.new()
	curve.bake_interval = 4.0
	if pts.is_empty():
		return curve
	if pts.size() == 1:
		curve.add_point(pts[0])
		return curve
	for i: int in range(pts.size()):
		var p: Vector3 = pts[i]
		var tangent: Vector3 = Vector3.ZERO
		if keep_start_straight and i == 0:
			tangent = Vector3(0.0, 0.0, -28.0)
		elif keep_start_straight and i == 1:
			tangent = Vector3(0.0, 0.0, -24.0)
		elif i == 0:
			tangent = (pts[1] - pts[0]) * tangent_scale * 1.4
		elif i == pts.size() - 1:
			tangent = (pts[i] - pts[i - 1]) * tangent_scale * 1.4
		else:
			tangent = (pts[i + 1] - pts[i - 1]) * tangent_scale
		curve.add_point(p, -tangent, tangent)
	return curve


func _tangent_scale_for_surface(surface: String) -> float:
	return 0.25 if surface == "dirt" else 0.24


func rebuild_road_curve(road_id: String, rebake_grid: bool = true) -> void:
	if not roads.has(road_id):
		return
	var rd: Dictionary = roads[road_id] as Dictionary
	var pts: Array[Vector3] = _extract_points_array(rd.get("points", []))
	var surface: String = str(rd.get("surface", "asphalt"))
	var keep_straight: bool = bool(rd.get("keep_start_straight", false))
	rd["points"] = pts
	rd["curve"] = _make_curve(pts, _tangent_scale_for_surface(surface), keep_straight)
	if rebake_grid:
		_bake_road_spatial_grid()


func _extract_points_array(raw_pts: Variant) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if raw_pts is Array:
		for item: Variant in (raw_pts as Array):
			if item is Vector3:
				out.append(item as Vector3)
	return out


func _make_unique_road_id(base_id: String) -> String:
	var clean: String = base_id.strip_edges().to_lower().replace(" ", "_")
	if clean.is_empty():
		clean = "custom_road"
	if not roads.has(clean):
		return clean
	var idx: int = 2
	while roads.has("%s_%d" % [clean, idx]):
		idx += 1
	return "%s_%d" % [clean, idx]


func add_road(
	road_id: String,
	surface: String,
	width: float,
	label: String,
	pts: Array[Vector3],
	keep_start_straight: bool = false
) -> String:
	var final_id: String = _make_unique_road_id(road_id)
	var clean_surface: String = "dirt" if surface == "dirt" else "asphalt"
	var clean_w: float = clampf(width, 4.5, 14.0)
	var clean_pts: Array[Vector3] = pts.duplicate()
	roads[final_id] = {
		"points": clean_pts,
		"curve": _make_curve(clean_pts, _tangent_scale_for_surface(clean_surface), keep_start_straight),
		"width": clean_w,
		"surface": clean_surface,
		"label": label if not label.is_empty() else final_id.capitalize(),
		"keep_start_straight": keep_start_straight
	}
	_bake_road_spatial_grid()
	return final_id


func delete_road(road_id: String) -> bool:
	if not roads.has(road_id) or roads.size() <= 0:
		return false
	roads.erase(road_id)
	_bake_road_spatial_grid()
	return true


func append_road_point(road_id: String, pt: Vector3) -> int:
	if not roads.has(road_id):
		return -1
	var rd: Dictionary = roads[road_id] as Dictionary
	var pts: Array[Vector3] = _extract_points_array(rd.get("points", []))
	pts.append(pt)
	rd["points"] = pts
	rebuild_road_curve(road_id, true)
	return pts.size() - 1


func insert_road_point(road_id: String, insert_idx: int, pt: Vector3) -> int:
	if not roads.has(road_id):
		return -1
	var rd: Dictionary = roads[road_id] as Dictionary
	var pts: Array[Vector3] = _extract_points_array(rd.get("points", []))
	var clamped_idx: int = clampi(insert_idx, 0, pts.size())
	pts.insert(clamped_idx, pt)
	rd["points"] = pts
	rebuild_road_curve(road_id, true)
	return clamped_idx


func append_curved_arc(road_id: String, start_pt: Vector3, bend_pt: Vector3, end_pt: Vector3) -> int:
	if not roads.has(road_id):
		return -1
	var rd: Dictionary = roads[road_id] as Dictionary
	var pts: Array[Vector3] = _extract_points_array(rd.get("points", []))
	if pts.is_empty() or pts[pts.size() - 1].distance_to(start_pt) > 0.5:
		pts.append(start_pt)
	for t: float in [0.33, 0.67]:
		var omt: float = 1.0 - t
		var q: Vector3 = start_pt * (omt * omt) + bend_pt * (2.0 * omt * t) + end_pt * (t * t)
		var lin_y: float = lerpf(start_pt.y, end_pt.y, t)
		var terr_y: float = maxf(OCEAN_Y + 0.65, base_island_height(q.x, q.z))
		q.y = maxf(OCEAN_Y + 0.65, lerpf(lin_y, terr_y, 0.35))
		pts.append(q)
	pts.append(end_pt)
	rd["points"] = pts
	rebuild_road_curve(road_id, true)
	return pts.size() - 1


func find_nearest_road_snap(
	world_pos: Vector3,
	max_snap_dist: float = 14.0,
	exclude_road_id: String = "",
	allow_self_loop_start: bool = false
) -> Dictionary:
	var best_score: float = max_snap_dist + 0.001
	var result: Dictionary = {
		"snapped": false,
		"pos": world_pos,
		"tangent": Vector3.FORWARD,
		"road_id": "",
		"road_label": "",
		"road_width": 9.0,
		"surface": "asphalt",
		"is_endpoint": false,
		"dist": INF
	}

	for key: Variant in roads.keys():
		var rid: String = str(key)
		var rd: Dictionary = roads[rid] as Dictionary
		var pts: Array[Vector3] = _extract_points_array(rd.get("points", []))
		if pts.is_empty():
			continue
		var rlabel: String = str(rd.get("label", rid))
		var rwidth: float = float(rd.get("width", 9.0))
		var rsurf: String = str(rd.get("surface", "asphalt"))

		if rid == exclude_road_id:
			if allow_self_loop_start and pts.size() >= 3:
				var p0: Vector3 = pts[0]
				var d0: float = Vector2(world_pos.x - p0.x, world_pos.z - p0.z).length()
				if d0 <= max_snap_dist * 1.15 and (d0 - 2.0) < best_score:
					best_score = d0 - 2.0
					var t0: Vector3 = (pts[1] - p0)
					t0.y = 0.0
					t0 = t0.normalized() if t0.length_squared() > 0.001 else Vector3.FORWARD
					result = {"snapped": true, "pos": p0, "tangent": t0, "road_id": rid, "road_label": rlabel + " (Loop)", "road_width": rwidth, "surface": rsurf, "is_endpoint": true, "dist": d0}
			continue

		# Priority 1: endpoints (small -2m bonus so connectors snap cleanly end-to-end)
		for ep_idx: int in [0, pts.size() - 1]:
			var ep: Vector3 = pts[ep_idx]
			var dep: float = Vector2(world_pos.x - ep.x, world_pos.z - ep.z).length()
			if dep <= max_snap_dist * 1.15 and (dep - 2.0) < best_score:
				best_score = dep - 2.0
				var tan_ep: Vector3 = Vector3.FORWARD
				if pts.size() >= 2:
					tan_ep = (pts[1] - pts[0]) if ep_idx == 0 else (pts[pts.size() - 1] - pts[pts.size() - 2])
					tan_ep.y = 0.0
					tan_ep = tan_ep.normalized() if tan_ep.length_squared() > 0.001 else Vector3.FORWARD
				result = {"snapped": true, "pos": ep, "tangent": tan_ep, "road_id": rid, "road_label": rlabel, "road_width": rwidth, "surface": rsurf, "is_endpoint": true, "dist": dep}

		# Priority 2: closest point along road curve (coarse 6m -> fine 0.5m)
		var curve: Curve3D = rd.get("curve", null) as Curve3D
		if curve == null or curve.get_point_count() < 2:
			continue
		var total_len: float = curve.get_baked_length()
		if total_len < 0.5:
			continue
		var coarse_d: float = 0.0
		var coarse_best_d: float = 0.0
		var coarse_best_xz: float = INF
		while coarse_d <= total_len:
			var cp: Vector3 = curve.sample_baked(coarse_d)
			var dxz: float = Vector2(world_pos.x - cp.x, world_pos.z - cp.z).length()
			if dxz < coarse_best_xz:
				coarse_best_xz = dxz
				coarse_best_d = coarse_d
			coarse_d += 6.0

		if coarse_best_xz > max_snap_dist + 6.5:
			continue

		var f_start: float = maxf(0.0, coarse_best_d - 6.0)
		var f_end: float = minf(total_len, coarse_best_d + 6.0)
		var fd: float = f_start
		while fd <= f_end:
			var fp: Vector3 = curve.sample_baked(fd)
			var fxz: float = Vector2(world_pos.x - fp.x, world_pos.z - fp.z).length()
			if fxz <= max_snap_dist and fxz < best_score:
				best_score = fxz
				var np: Vector3 = curve.sample_baked(minf(total_len, fd + 1.5))
				var bp: Vector3 = curve.sample_baked(maxf(0.0, fd - 1.5))
				var ftan: Vector3 = np - bp
				ftan.y = 0.0
				ftan = ftan.normalized() if ftan.length_squared() > 0.001 else Vector3.FORWARD
				result = {"snapped": true, "pos": fp, "tangent": ftan, "road_id": rid, "road_label": rlabel, "road_width": rwidth, "surface": rsurf, "is_endpoint": false, "dist": fxz}
			fd += 0.5

	return result


func is_inside_junction(x: float, z: float, extra_pad: float = 0.0) -> bool:
	for j: Dictionary in junctions:
		var jp: Vector3 = j["pos"] as Vector3
		var jr: float = float(j["radius"]) + extra_pad
		var dx: float = x - jp.x
		var dz: float = z - jp.z
		if dx * dx + dz * dz <= jr * jr:
			return true
	return false


func move_road_point(road_id: String, pt_idx: int, new_pos: Vector3) -> void:
	if not roads.has(road_id):
		return
	var rd: Dictionary = roads[road_id] as Dictionary
	var pts: Array[Vector3] = _extract_points_array(rd.get("points", []))
	if pt_idx < 0 or pt_idx >= pts.size():
		return
	pts[pt_idx] = new_pos
	rd["points"] = pts
	rebuild_road_curve(road_id, true)


func delete_road_point(road_id: String, pt_idx: int) -> bool:
	if not roads.has(road_id):
		return false
	var rd: Dictionary = roads[road_id] as Dictionary
	var pts: Array[Vector3] = _extract_points_array(rd.get("points", []))
	if pts.size() <= 2 or pt_idx < 0 or pt_idx >= pts.size():
		return false
	pts.remove_at(pt_idx)
	rd["points"] = pts
	rebuild_road_curve(road_id, true)
	return true


func set_road_surface(road_id: String, surface: String) -> void:
	if not roads.has(road_id):
		return
	var rd: Dictionary = roads[road_id] as Dictionary
	rd["surface"] = "dirt" if surface == "dirt" else "asphalt"
	rebuild_road_curve(road_id, false)


func set_road_width(road_id: String, width: float) -> void:
	if not roads.has(road_id):
		return
	var rd: Dictionary = roads[road_id] as Dictionary
	rd["width"] = clampf(width, 4.5, 14.0)
	_bake_road_spatial_grid()


func get_road_points(road_id: String) -> Array[Vector3]:
	if not roads.has(road_id):
		return []
	var rd: Dictionary = roads[road_id] as Dictionary
	return _extract_points_array(rd.get("points", []))


func get_road_bounds_xz(road_id: String) -> Rect2:
	var pts: Array[Vector3] = get_road_points(road_id)
	if pts.is_empty():
		return Rect2()
	var min_x: float = pts[0].x
	var max_x: float = pts[0].x
	var min_z: float = pts[0].z
	var max_z: float = pts[0].z
	for p: Vector3 in pts:
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
		min_z = minf(min_z, p.z)
		max_z = maxf(max_z, p.z)
	return Rect2(Vector2(min_x, min_z), Vector2(maxf(max_x - min_x, 1.0), maxf(max_z - min_z, 1.0)))


func add_custom_prop(kind: String, pos: Vector3, yaw: float, scale_f: float) -> int:
	custom_props.append({
		"kind": kind,
		"pos": pos,
		"yaw": yaw,
		"scale": clampf(scale_f, 0.35, 3.0)
	})
	return custom_props.size() - 1


func remove_custom_props_in_radius(center: Vector3, radius: float) -> int:
	var r2: float = radius * radius
	var removed: int = 0
	var i: int = custom_props.size() - 1
	while i >= 0:
		var cp: Vector3 = custom_props[i]["pos"] as Vector3
		var dx: float = cp.x - center.x
		var dz: float = cp.z - center.z
		if dx * dx + dz * dz <= r2:
			custom_props.remove_at(i)
			removed += 1
		i -= 1
	return removed


func clear_custom_props() -> void:
	custom_props.clear()


func serialize_to_dict() -> Dictionary:
	var road_list: Array[Dictionary] = []
	for key: Variant in roads.keys():
		var rid: String = str(key)
		var rd: Dictionary = roads[key] as Dictionary
		var pts_raw: Array[Vector3] = _extract_points_array(rd.get("points", []))
		var pts_json: Array = []
		for p: Vector3 in pts_raw:
			pts_json.append([snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)])
		road_list.append({
			"id": rid,
			"label": str(rd.get("label", rid)),
			"surface": str(rd.get("surface", "asphalt")),
			"width": snappedf(float(rd.get("width", 9.0)), 0.01),
			"keep_start_straight": bool(rd.get("keep_start_straight", false)),
			"points": pts_json
		})

	var prop_list: Array[Dictionary] = []
	for pr: Dictionary in custom_props:
		var pp: Vector3 = pr.get("pos", Vector3.ZERO) as Vector3
		prop_list.append({
			"kind": str(pr.get("kind", "tree_pine")),
			"pos": [snappedf(pp.x, 0.01), snappedf(pp.y, 0.01), snappedf(pp.z, 0.01)],
			"yaw": snappedf(float(pr.get("yaw", 0.0)), 0.001),
			"scale": snappedf(float(pr.get("scale", 1.0)), 0.01)
		})

	return {
		"version": 1,
		"roads": road_list,
		"custom_props": prop_list
	}


func load_from_dict(data: Dictionary, allow_incomplete_roads: bool = false) -> bool:
	var raw_roads: Variant = data.get("roads", [])
	if not (raw_roads is Array):
		return false
	var parsed_roads: Dictionary = {}
	for entry_v: Variant in (raw_roads as Array):
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v as Dictionary
		var rid: String = str(entry.get("id", "")).strip_edges()
		var raw_pts: Variant = entry.get("points", [])
		if rid.is_empty() or not (raw_pts is Array):
			continue
		var pts: Array[Vector3] = []
		for pv: Variant in (raw_pts as Array):
			if pv is Array and (pv as Array).size() >= 3:
				var pa: Array = pv as Array
				pts.append(Vector3(float(pa[0]), float(pa[1]), float(pa[2])))
		if not allow_incomplete_roads and pts.size() < 2:
			continue
		var surface: String = "dirt" if str(entry.get("surface", "asphalt")) == "dirt" else "asphalt"
		var width: float = clampf(float(entry.get("width", 9.0)), 4.5, 14.0)
		var label: String = str(entry.get("label", rid))
		var keep_straight: bool = bool(entry.get("keep_start_straight", false))
		parsed_roads[rid] = {
			"points": pts,
			"curve": _make_curve(pts, _tangent_scale_for_surface(surface), keep_straight),
			"width": width,
			"surface": surface,
			"label": label,
			"keep_start_straight": keep_straight
		}
	if not allow_incomplete_roads and parsed_roads.is_empty():
		return false

	roads = parsed_roads
	custom_props.clear()
	var raw_props: Variant = data.get("custom_props", [])
	if raw_props is Array:
		for prv: Variant in (raw_props as Array):
			if not (prv is Dictionary):
				continue
			var pr: Dictionary = prv as Dictionary
			var pos_raw: Variant = pr.get("pos", [])
			if not (pos_raw is Array) or (pos_raw as Array).size() < 3:
				continue
			var pa: Array = pos_raw as Array
			custom_props.append({
				"kind": str(pr.get("kind", "tree_pine")),
				"pos": Vector3(float(pa[0]), float(pa[1]), float(pa[2])),
				"yaw": float(pr.get("yaw", 0.0)),
				"scale": clampf(float(pr.get("scale", 1.0)), 0.35, 3.0)
			})
	_bake_road_spatial_grid()
	return true


func save_to_json(path: String = DEFAULT_MAP_PATH) -> bool:
	var abs_path: String = ProjectSettings.globalize_path(path)
	var base_dir: String = abs_path.get_base_dir()
	if not base_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(base_dir)
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("PeninsulaData: failed to save map JSON -> %s (err=%d)" % [path, int(FileAccess.get_open_error())])
		return false
	f.store_string(JSON.stringify(serialize_to_dict(), "\t"))
	f.close()
	return true


func load_from_json(path: String = DEFAULT_MAP_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	return load_from_dict(parsed as Dictionary)


func _bake_road_spatial_grid() -> void:
	_road_samples.clear()
	_road_half_widths.clear()
	_road_sample_rids.clear()
	_road_is_bridge.clear()
	_buckets.clear()

	# Pass 1: Sample all roads into the spatial grid
	for key: Variant in roads.keys():
		var rid: String = str(key)
		var rd: Dictionary = roads[rid] as Dictionary
		var curve: Curve3D = rd["curve"] as Curve3D
		if curve == null or curve.get_point_count() < 2:
			continue
		var hw: float = float(rd["width"]) * 0.5
		var total_len: float = curve.get_baked_length()
		if total_len < 0.5:
			continue
		var d: float = 0.0
		while d <= total_len:
			var p: Vector3 = curve.sample_baked(d)
			var idx: int = _road_samples.size()
			_road_samples.append(p)
			_road_half_widths.append(hw)
			_road_sample_rids.append(rid)
			_road_is_bridge.append(0)
			var cell: Vector2i = _world_to_bucket(p.x, p.z)
			for ox: int in range(-1, 2):
				for oz: int in range(-1, 2):
					var bc: Vector2i = cell + Vector2i(ox, oz)
					if not _buckets.has(bc):
						_buckets[bc] = []
					(_buckets[bc] as Array).append(idx)
			d += 5.0

	# Pass 2: Mark elevated bridge/overpass samples so they NEVER pull terrain upward into underpasses
	var n_samples: int = _road_samples.size()
	for i: int in range(n_samples):
		var p: Vector3 = _road_samples[i]
		if p.y > base_island_height(p.x, p.z) + 3.4:
			_road_is_bridge[i] = 1
			continue
		var rid_i: String = _road_sample_rids[i]
		var hw_i: float = _road_half_widths[i]
		var cell: Vector2i = _world_to_bucket(p.x, p.z)
		if _buckets.has(cell):
			var list: Array = _buckets[cell] as Array
			for jv: Variant in list:
				var j: int = int(jv)
				if _road_sample_rids[j] == rid_i:
					continue
				var q: Vector3 = _road_samples[j]
				if q.y >= p.y - 3.6:
					continue
				var max_r: float = hw_i + _road_half_widths[j] + 15.0
				var dx: float = p.x - q.x
				var dz: float = p.z - q.z
				if dx * dx + dz * dz <= max_r * max_r:
					_road_is_bridge[i] = 1
					break

	_compute_junctions()


func is_on_lower_road(x: float, z: float, max_y: float, margin: float = 2.6) -> bool:
	var cell: Vector2i = _world_to_bucket(x, z)
	if not _buckets.has(cell):
		return false
	var list: Array = _buckets[cell] as Array
	for idx_v: Variant in list:
		var idx: int = int(idx_v)
		var rp: Vector3 = _road_samples[idx]
		if rp.y >= max_y:
			continue
		var max_r: float = _road_half_widths[idx] + margin
		var dx: float = x - rp.x
		var dz: float = z - rp.z
		if dx * dx + dz * dz <= max_r * max_r:
			return true
	return false


func is_point_on_bridge(pos: Vector3) -> bool:
	return pos.y > sample_terrain_height(pos.x, pos.z) + 2.2


func get_junction_blended_y(x: float, z: float, raw_y: float) -> float:
	var y_out: float = raw_y
	for j: Dictionary in junctions:
		var jp: Vector3 = j["pos"] as Vector3
		if absf(raw_y - jp.y) >= 3.0:
			continue
		var jr: float = float(j["radius"])
		var d: float = Vector2(x - jp.x, z - jp.z).length()
		if d <= jr + 1.5:
			return jp.y
		elif d < jr + 12.0:
			var w: float = 1.0 - smoothstep(jr + 1.5, jr + 12.0, d)
			y_out = lerpf(y_out, jp.y, w)
	return y_out


func _compute_junctions() -> void:
	junctions.clear()
	for key: Variant in roads.keys():
		var rid_a: String = str(key)
		var rd_a: Dictionary = roads[rid_a] as Dictionary
		var pts_a: Array[Vector3] = _extract_points_array(rd_a.get("points", []))
		if pts_a.size() < 2:
			continue
		var w_a: float = float(rd_a.get("width", 9.0))
		var surf_a: String = str(rd_a.get("surface", "asphalt"))
		for ep_idx: int in [0, pts_a.size() - 1]:
			var ep: Vector3 = pts_a[ep_idx]
			var snap: Dictionary = find_nearest_road_snap(ep, 10.0, rid_a, false)
			if not bool(snap.get("snapped", false)):
				continue
			var w_b: float = float(snap.get("road_width", 9.0))
			var thresh: float = maxf(w_a, w_b) * 0.65 + 1.8
			if float(snap.get("dist", INF)) > thresh:
				continue
			var sp: Vector3 = snap["pos"] as Vector3
			if absf(ep.y - sp.y) > 2.6:
				continue
			var dup: bool = false
			for ej: Dictionary in junctions:
				var ejp: Vector3 = ej["pos"] as Vector3
				if Vector2(ejp.x - sp.x, ejp.z - sp.z).length() < 5.0:
					dup = true
					break
			if dup:
				continue
			var surf_b: String = str(snap.get("surface", "asphalt"))
			junctions.append({
				"pos": sp,
				"radius": maxf(w_a, w_b) * 0.58,
				"surface": "asphalt" if (surf_a == "asphalt" or surf_b == "asphalt") else "dirt"
			})


func _world_to_bucket(x: float, z: float) -> Vector2i:
	return Vector2i(int(floor(x / BUCKET_SIZE)), int(floor(z / BUCKET_SIZE)))


func get_stop_by_id(stop_id: String) -> Dictionary:
	for s: Dictionary in stops:
		if str(s["id"]) == stop_id:
			return s
	return {}


func is_near_any_lot(x: float, z: float, margin: float = 6.0) -> bool:
	for s: Dictionary in stops:
		var lc: Vector3 = s["lot_center"] as Vector3
		var ls: Vector2 = s["lot_size"] as Vector2
		if absf(x - lc.x) < (ls.x * 0.5 + margin) and absf(z - lc.z) < (ls.y * 0.5 + margin):
			return true
	return false


func is_near_any_road(x: float, z: float, margin: float = 7.0) -> bool:
	var cell: Vector2i = _world_to_bucket(x, z)
	if not _buckets.has(cell):
		return false
	var list: Array = _buckets[cell] as Array
	for idx_v: Variant in list:
		var idx: int = int(idx_v)
		var rp: Vector3 = _road_samples[idx]
		var hw: float = _road_half_widths[idx]
		var dx: float = x - rp.x
		var dz: float = z - rp.z
		var max_r: float = hw + margin
		if dx * dx + dz * dz <= max_r * max_r:
			return true
	return false


func base_island_height(x: float, z: float) -> float:
	# Organic peninsula silhouette centered near (30, -630)
	var dx: float = (x - 30.0) / 570.0
	var dz: float = (z + 625.0) / 610.0
	var r2: float = dx * dx + dz * dz

	# Natural cove indentations & rocky promontories
	var ang: float = atan2(dz, dx)
	var coast_warp: float = 0.08 * sin(ang * 3.0 + 0.5) + 0.05 * cos(ang * 5.0 - 0.8)
	var mask: float = 1.0 - smoothstep(0.68 + coast_warp, 1.08 + coast_warp, sqrt(r2))

	# Carve sunlit Aegean bay right west of Körfez Benzinlik so ocean sparkles in frame 1!
	var korfez_bay: float = exp(-pow((x + 145.0) / 130.0, 2.0) - pow((z + 5.0) / 120.0, 2.0))
	# Carve deep west-facing harbor cove for Eski Liman pier & fishing boats
	var harbor_cove: float = exp(-pow((x + 485.0) / 86.0, 2.0) - pow((z + 422.0) / 115.0, 2.0))
	# Extend dramatic rocky cape for Sahil Feneri lighthouse
	var fener_cape: float = exp(-pow((x + 220.0) / 92.0, 2.0) - pow((z + 1095.0) / 86.0, 2.0))

	var land_f: float = clampf(mask + fener_cape * 0.42 - korfez_bay * 0.92 - harbor_cove * 0.96, 0.0, 1.0)

	# Keep gentle elevation on coast & dramatic Twin Peaks pine ridge toward NE
	var ridge_ne: float = smoothstep(-320.0, 460.0, x) * smoothstep(-160.0, -980.0, z)
	var hills: float = sin(x * 0.0085 + 0.4) * cos(z * 0.0075 - 0.3) * 7.5
	hills += sin((x + z) * 0.017) * 3.2 + cos((x - z * 0.8) * 0.013) * 2.6

	var land_h: float = lerpf(-2.0, 18.0 + ridge_ne * 34.0 + hills, land_f)
	var h: float = lerpf(-11.5, land_h, smoothstep(0.02, 0.30, land_f))

	# Keep deep water under the Eski Liman ferry pier (west of x=-404)
	if x < -404.0 and absf(z + 422.0) < 42.0:
		var pier_t: float = smoothstep(-404.0, -424.0, x)
		h = lerpf(h, -9.8, pier_t)

	# Keep open water right west of Körfez station shore edge (x < -28)
	if x < -26.0 and z > -145.0 and z < 110.0:
		var kb_t: float = smoothstep(-26.0, -78.0, x) * (1.0 - smoothstep(40.0, 145.0, absf(z + 18.0)))
		h = lerpf(h, -8.8, kb_t)

	return h


func sample_terrain_height(x: float, z: float) -> float:
	var h: float = base_island_height(x, z)

	# 1. Blend smoothly toward nearby road beds (carved 0.12m beneath road ribbon)
	var cell: Vector2i = _world_to_bucket(x, z)
	if _buckets.has(cell):
		var best_dist: float = 9999.0
		var best_y: float = h
		var best_hw: float = 4.5
		var list: Array = _buckets[cell] as Array
		for idx_v: Variant in list:
			var idx: int = int(idx_v)
			if idx < _road_is_bridge.size() and _road_is_bridge[idx] == 1:
				continue
			var rp: Vector3 = _road_samples[idx]
			var dx: float = x - rp.x
			var dz: float = z - rp.z
			var d: float = sqrt(dx * dx + dz * dz)
			if d < best_dist:
				best_dist = d
				best_y = rp.y
				best_hw = _road_half_widths[idx]
		var flat_r: float = best_hw + 4.8
		var blend_r: float = best_hw + 26.0
		if best_dist < blend_r:
			var w: float = 1.0 - smoothstep(flat_r, blend_r, best_dist)
			h = lerpf(h, best_y - 0.30, w)

	# 1b. Level terrain cleanly underneath every ground junction so intersecting roads sit flush
	for j: Dictionary in junctions:
		var jp: Vector3 = j["pos"] as Vector3
		var jr: float = float(j["radius"])
		var jd: float = Vector2(x - jp.x, z - jp.z).length()
		if jd <= jr + 2.5:
			h = jp.y - 0.25
		elif jd < jr + 20.0:
			var jw: float = 1.0 - smoothstep(jr + 2.5, jr + 20.0, jd)
			h = lerpf(h, jp.y - 0.25, jw)

	# 2. Enforce strictly flat station lot pads (0.22m beneath asphalt/stone pad across lot + 4m margin)
	for s: Dictionary in stops:
		var lc: Vector3 = s["lot_center"] as Vector3
		var ls: Vector2 = s["lot_size"] as Vector2
		var is_harbor: bool = str(s["id"]) == "eski_liman"
		var is_korfez: bool = str(s["id"]) == "korfez_station"
		# Preserve sharp quay wall drop west of Eski Liman and bay drop west of Körfez
		if is_harbor and x < lc.x - ls.x * 0.5 - 1.5:
			continue
		if is_korfez and x < -26.0:
			continue
		var ex: float = maxf(0.0, absf(x - lc.x) - (ls.x * 0.5 + 4.0))
		var ez: float = maxf(0.0, absf(z - lc.z) - (ls.y * 0.5 + 4.0))
		var lot_d: float = sqrt(ex * ex + ez * ez)
		if lot_d <= 0.001:
			h = lc.y - 0.22
		elif lot_d < 28.0:
			var lw: float = 1.0 - smoothstep(0.0, 28.0, lot_d)
			h = lerpf(h, lc.y - 0.22, lw)

	return h


func get_lot_surface_y_if_inside(x: float, z: float, margin: float = 0.0) -> float:
	for s: Dictionary in stops:
		if str(s["kind"]) == "overlook":
			continue
		var lc: Vector3 = s["lot_center"] as Vector3
		var ls: Vector2 = s["lot_size"] as Vector2
		if absf(x - lc.x) <= (ls.x * 0.5 + margin) and absf(z - lc.z) <= (ls.y * 0.5 + margin):
			return lc.y
	return -9999.0


func get_autumn_weight(pos: Vector3) -> float:
	var elev_t: float = smoothstep(8.5, 22.0, pos.y)
	var geo_t: float = smoothstep(-60.0, 260.0, pos.x) * smoothstep(-230.0, -560.0, pos.z)
	return clampf(maxf(elev_t * 0.85, geo_t * 0.95) + elev_t * geo_t * 0.35, 0.0, 1.0)


func sample_biome_color(pos: Vector3, normal_y: float) -> Color:
	# Locked 4-family palette: Warm Ochre, Rust/Terracotta, Pine/Teal, Stone/Slate (tuned against ACES sun)
	if pos.y < OCEAN_Y - 1.8:
		return Color(0.10, 0.24, 0.28)
	if pos.y < OCEAN_Y + 0.80:
		return Color(0.72, 0.58, 0.34)
	if pos.y < OCEAN_Y + 3.0:
		return Color(0.72, 0.58, 0.34).lerp(Color(0.58, 0.46, 0.22), smoothstep(OCEAN_Y + 0.80, OCEAN_Y + 3.0, pos.y))

	var autumn_w: float = get_autumn_weight(pos)
	if normal_y < 0.78:
		return Color(0.62, 0.56, 0.44).lerp(Color(0.32, 0.34, 0.29), autumn_w)

	# Aegean sunlit hillside: rich golden ochre with olive-sage & terracotta patches
	var olive_patch: float = smoothstep(-0.05, 0.65, sin(pos.x * 0.021 + 0.6) * cos(pos.z * 0.019 - 0.4)) * 0.58
	var terra_patch: float = smoothstep(0.38, 0.86, sin(pos.x * 0.032) * cos(pos.z * 0.028)) * 0.34
	var coast_col: Color = Color(0.58, 0.46, 0.22).lerp(Color(0.32, 0.39, 0.20), olive_patch).lerp(Color(0.54, 0.28, 0.16), terra_patch)

	# Twin Peaks autumn woodland floor: deep pine moss mottled richly with fallen russet & ochre leaves
	var leaf_russet: float = smoothstep(0.02, 0.70, sin(pos.x * 0.028 - 0.3) * cos(pos.z * 0.024 + 0.8)) * 0.72
	var leaf_ochre: float = smoothstep(0.20, 0.80, cos((pos.x + pos.z) * 0.022)) * 0.46
	var autumn_floor: Color = Color(0.11, 0.22, 0.15).lerp(Color(0.46, 0.20, 0.10), leaf_russet).lerp(Color(0.58, 0.36, 0.14), leaf_ochre)

	return coast_col.lerp(autumn_floor, autumn_w)


func get_coastline_polygon_2d(segments: int = 72) -> PackedVector2Array:
	var poly: PackedVector2Array = PackedVector2Array()
	var center: Vector2 = Vector2(20.0, -610.0)
	for i: int in range(segments):
		var ang: float = (float(i) / float(segments)) * TAU
		var dir: Vector2 = Vector2(cos(ang), sin(ang))
		var r: float = 120.0
		var hit_r: float = 420.0
		while r <= 780.0:
			var p: Vector2 = center + dir * r
			var h: float = base_island_height(p.x, p.y)
			if h < OCEAN_Y:
				hit_r = r
				break
			hit_r = r
			r += 18.0
		poly.append(center + dir * hit_r)
	return poly


func get_map_road_polylines() -> Array[Dictionary]:
	var ground_list: Array[Dictionary] = []
	var bridge_list: Array[Dictionary] = []
	for key: Variant in roads.keys():
		var rid: String = str(key)
		var rd: Dictionary = roads[rid] as Dictionary
		var curve: Curve3D = rd["curve"] as Curve3D
		if curve == null or curve.get_point_count() < 2:
			continue
		var pts_2d: PackedVector2Array = PackedVector2Array()
		var bridge_mask: PackedByteArray = PackedByteArray()
		var has_bridge: bool = false
		var total_len: float = curve.get_baked_length()
		if total_len < 0.5:
			continue
		var d: float = 0.0
		while d <= total_len:
			var p: Vector3 = curve.sample_baked(d)
			pts_2d.append(Vector2(p.x, p.z))
			var is_b: bool = is_point_on_bridge(p)
			bridge_mask.append(1 if is_b else 0)
			if is_b:
				has_bridge = true
			d += 14.0
		var end_p: Vector3 = curve.sample_baked(total_len)
		pts_2d.append(Vector2(end_p.x, end_p.z))
		var end_b: bool = is_point_on_bridge(end_p)
		bridge_mask.append(1 if end_b else 0)
		if end_b:
			has_bridge = true
		var entry: Dictionary = {
			"id": rid,
			"surface": str(rd["surface"]),
			"points": pts_2d,
			"bridge_mask": bridge_mask,
			"has_bridge": has_bridge
		}
		if has_bridge:
			bridge_list.append(entry)
		else:
			ground_list.append(entry)
	var result: Array[Dictionary] = []
	result.append_array(ground_list)
	result.append_array(bridge_list)
	return result
