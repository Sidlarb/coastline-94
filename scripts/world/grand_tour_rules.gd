class_name GrandTourRules
extends RefCounted

const OCEAN_Y: float = -4.5
const EXPEDITION_CATALOG_SCRIPT: Script = preload("res://scripts/world/expedition_catalog.gd")
const CHUNK_LEN_BASE: float = 360.0
const ROAD_WIDTH_MAIN: float = 9.0
const ROAD_WIDTH_BRIDGE: float = 7.4
const ROAD_WIDTH_FORK: float = 5.4
const MAX_GRADE_RAD: float = deg_to_rad(9.0)

const BIOMES_ALL: Array[String] = [
	"aegean_coast",
	"coastal_lagoon",
	"terracotta_canyon",
	"twin_peaks_woods",
	"autumn_orchard",
	"alpine_pass"
]

const BIOME_CENTROIDS: Dictionary = {
	"aegean_coast": Vector2(0.18, 0.48),
	"coastal_lagoon": Vector2(0.08, 0.22),
	"terracotta_canyon": Vector2(0.46, 0.84),
	"twin_peaks_woods": Vector2(0.48, 0.20),
	"autumn_orchard": Vector2(0.52, 0.50),
	"alpine_pass": Vector2(0.84, 0.36)
}

const VIGNETTES_BY_BIOME: Dictionary = {
	"aegean_coast": ["aegean_village_pass", "aegean_cypress_avenue", "aegean_quarry_cove"],
	"terracotta_canyon": ["canyon_slot_gorge", "canyon_ghost_billboard", "canyon_mesa_buttes"],
	"twin_peaks_woods": ["woods_covered_bridge", "woods_logging_camp", "woods_cathedral_firs"],
	"autumn_orchard": ["orchard_red_barn", "orchard_leaf_tunnel", "orchard_cider_stand"],
	"alpine_pass": ["alpine_chevron_hairpins", "alpine_stone_chalet_pass", "alpine_granite_overlook"],
	"coastal_lagoon": ["lagoon_fishing_stilts", "lagoon_reed_islets", "lagoon_mirror_causeway"]
}

const STOP_NAMES_GAS: Array[String] = [
	"Cypress Bend Gas",
	"Red Rock Service",
	"Saltwind Fuel & Mart",
	"Olive Grove Pump",
	"Juniper Mile Gas"
]

const STOP_NAMES_MOTEL: Array[String] = [
	"Misty Pines Motel",
	"Cedar Creek Diner",
	"Twin Ridge Lodge",
	"Echo Valley Inn",
	"Timberline Rest"
]

const STOP_NAMES_HARBOR: Array[String] = [
	"Old Pier Depot",
	"Kestrel Outpost",
	"Sea Spray Wharf",
	"Amber Cliff Trading",
	"Lantern Point Stop"
]

const TOWN_NAMES_TEA_GARDEN: Array[String] = [
	"Blue Cove Tea Garden",
	"Saltwind Terrace Cafe",
	"Olive Pier Tea House",
	"Sunset Bay Garden"
]

const TOWN_NAMES_PLAZA: Array[String] = [
	"Pinecrest Crossroads",
	"Cedar Mill Square",
	"Red Mesa Junction",
	"Amber Ridge Plaza",
	"Slate Creek Village"
]

var world_seed: int = 1994
var expedition_id: String = "endless_highway"
var _expedition_def: Dictionary = {}
var roads: Dictionary = {} # Compatibility dict for CarController.recover_to_nearest_road()

var _chunks: Array[Dictionary] = []
var _stops: Array[Dictionary] = []
var _cur_pos: Vector3 = Vector3(0.0, 0.0, 20.0)
var _cur_yaw: float = 0.0
var _cur_km: float = 0.0
var _prev_biome: String = "aegean_coast"
var _same_biome_streak: int = 0
var _seen_biomes: Dictionary = {}
var _dist_since_fuel_m: float = 0.0
var _next_fuel_gap_m: float = 2250.0
var _stop_counter: int = 0
var _chunks_since_fork: int = 2
var _last_km_marker_idx: int = 0 # counts 0.5 km steps
var _chunks_since_tunnel: int = 2
var _chunks_since_bridge: int = 3
var _aegean_vista_toggle: int = 0

# Continuous 2D (X, Z) spatial hash grid for tear-free 360-degree real-world & procedural heightfield
const GRID_BUCKET_SIZE: float = 48.0
var _cl_pts: PackedVector3Array = PackedVector3Array()
var _cl_chunk_idx: PackedInt32Array = PackedInt32Array()
var _cl_right: PackedVector3Array = PackedVector3Array()
var _cl_sea: PackedFloat32Array = PackedFloat32Array()
var _cl_autumn: PackedFloat32Array = PackedFloat32Array()
var _cl_elev: PackedFloat32Array = PackedFloat32Array()
var _cl_arid: PackedFloat32Array = PackedFloat32Array()
var _cl_canyon: PackedFloat32Array = PackedFloat32Array()
var _cl_lagoon: PackedFloat32Array = PackedFloat32Array()
var _cl_openness: PackedFloat32Array = PackedFloat32Array()
var _cl_water_side: PackedFloat32Array = PackedFloat32Array()
var _cl_asym: PackedFloat32Array = PackedFloat32Array()
var _cl_half_w: PackedFloat32Array = PackedFloat32Array()
var _cl_flags: PackedByteArray = PackedByteArray() # bit 0=bridge, 1=tunnel, 2=stop_lot, 3=gallery, 4=town_plaza
var _cl_stop_d: PackedFloat32Array = PackedFloat32Array()
var _cl_town_d: PackedFloat32Array = PackedFloat32Array()
var _cl_town_side: PackedFloat32Array = PackedFloat32Array()
var _cl_town_y: PackedFloat32Array = PackedFloat32Array()
var _cl_biome: PackedStringArray = PackedStringArray()
var _cl_phrase: PackedStringArray = PackedStringArray()
var _xz_buckets: Dictionary = {} # Vector2i -> Array[int]
var _fork_pts: PackedVector3Array = PackedVector3Array()
var _fork_xz_buckets: Dictionary = {} # Vector2i -> Array[int]
var _real_road_pts: PackedVector3Array = PackedVector3Array()
var _has_real_road: bool = false
var _coves: Array[Dictionary] = [] # {"cove_pos": Vector3, "headland_pos": Vector3, "radius": float}
var _hero_bluffs: Array[Dictionary] = [] # {"pos": Vector3, "target_y": float, "inner_r": float, "outer_r": float, "coastal": float}

var _prev_sea_open: float = 1.0
var _prev_autumn: float = 0.0
var _prev_elev_f: float = 0.14
var _prev_arid_f: float = 0.48
var _prev_canyon_w: float = 0.0
var _prev_lagoon_w: float = 0.0
var _prev_openness: float = 0.78
var _prev_water_side: float = -1.0
var _prev_asym: float = 0.0
var _cur_water_side: float = -1.0
var _went_inland_since_coast: bool = false
var _coast_flip_count: int = 0
var _prev_end_dy: float = 0.0
var _chunks_since_town: int = 1
var _seen_tea_garden: bool = false
var _seen_town_plaza: bool = false
var _biome_vignette_cursor: Dictionary = {}
var _prev_road_width: float = ROAD_WIDTH_MAIN


func _init(seed_val: int = 1994, exp_id: String = "endless_highway") -> void:
	reset_with_seed(seed_val, exp_id)


func reset_with_seed(seed_val: int, exp_id: String = "") -> void:
	world_seed = seed_val
	if not exp_id.is_empty():
		expedition_id = exp_id
	_expedition_def = EXPEDITION_CATALOG_SCRIPT.call("get_expedition", expedition_id) as Dictionary
	roads.clear()
	_chunks.clear()
	_stops.clear()
	_cur_pos = Vector3(0.0, 0.0, 20.0)
	_cur_yaw = 0.0
	_cur_km = 0.0
	_prev_biome = "aegean_coast"
	_same_biome_streak = 0
	_seen_biomes.clear()
	_dist_since_fuel_m = 0.0
	_next_fuel_gap_m = 2200.0
	_stop_counter = 0
	_chunks_since_fork = 2
	_last_km_marker_idx = 0
	_chunks_since_tunnel = 2
	_chunks_since_bridge = 3
	_aegean_vista_toggle = 0

	_cl_pts.clear()
	_cl_chunk_idx.clear()
	_cl_right.clear()
	_cl_sea.clear()
	_cl_autumn.clear()
	_cl_elev.clear()
	_cl_arid.clear()
	_cl_canyon.clear()
	_cl_lagoon.clear()
	_cl_openness.clear()
	_cl_water_side.clear()
	_cl_asym.clear()
	_cl_half_w.clear()
	_cl_flags.clear()
	_cl_stop_d.clear()
	_cl_town_d.clear()
	_cl_town_side.clear()
	_cl_town_y.clear()
	_cl_biome.clear()
	_cl_phrase.clear()
	_xz_buckets.clear()
	_fork_pts.clear()
	_fork_xz_buckets.clear()
	_real_road_pts.clear()
	_has_real_road = false
	if _expedition_def.has("real_road_path"):
		_load_real_road_spline(str(_expedition_def["real_road_path"]))
	_coves.clear()
	_hero_bluffs.clear()

	_prev_sea_open = 0.0 if _has_real_road else 1.0
	_prev_autumn = 1.0 if _has_real_road else 0.0
	_prev_elev_f = 0.42 if _has_real_road else 0.14
	_prev_arid_f = 0.34 if _has_real_road else 0.48
	_prev_canyon_w = 0.0
	_prev_lagoon_w = 0.0
	_prev_openness = 0.78
	_prev_water_side = -1.0
	_prev_asym = 0.0
	_cur_water_side = -1.0
	_went_inland_since_coast = false
	_coast_flip_count = 0
	_prev_end_dy = 0.0
	_chunks_since_town = 1
	_seen_tea_garden = false
	_seen_town_plaza = false
	_biome_vignette_cursor.clear()
	_prev_road_width = ROAD_WIDTH_MAIN


func _load_real_road_spline(res_path: String) -> void:
	if not FileAccess.file_exists(res_path):
		push_error("GrandTourRules: Real road JSON missing: " + res_path)
		return
	var txt: String = FileAccess.get_file_as_string(res_path)
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		push_error("GrandTourRules: Failed to parse real road JSON: " + res_path)
		return
	var d: Dictionary = parsed as Dictionary
	var pts_var: Variant = d.get("pts", [])
	if not (pts_var is Array):
		return
	var pts_arr: Array = pts_var as Array
	for p_var: Variant in pts_arr:
		if p_var is Array:
			var pa: Array = p_var as Array
			if pa.size() >= 3:
				_real_road_pts.append(Vector3(float(pa[0]), float(pa[1]), float(pa[2])))
	if _real_road_pts.size() >= 61:
		_has_real_road = true
		var avail_chunks: int = int(floor(float(_real_road_pts.size() - 1) / 60.0))
		if int(_expedition_def.get("total_chunks", avail_chunks)) > avail_chunks:
			_expedition_def["total_chunks"] = avail_chunks
			_expedition_def["finish_chunk_idx"] = avail_chunks - 1


func _chunk_rng(idx: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int((world_seed * 73856093) ^ (idx * 19349663) ^ 83492791)
	return rng


func is_expedition_mode() -> bool:
	return not bool(_expedition_def.get("is_endless", true))


func has_real_road() -> bool:
	return _has_real_road


func get_expedition_def() -> Dictionary:
	return _expedition_def


func get_finish_chunk_index() -> int:
	return int(_expedition_def.get("finish_chunk_idx", -1))


func get_display_scale() -> float:
	return float(_expedition_def.get("display_scale", 1.0))


func get_leg_info_at_chunk(ci: int) -> Dictionary:
	if not is_expedition_mode():
		return {
			"leg_index": 0,
			"leg_count": 0,
			"leg_name": "",
			"difficulty": 1,
			"weather_pool": ["sunny"] as Array[String],
			"real_km_to_finish": -1.0,
			"display_km_to_finish": -1.0,
			"is_finish": false
		}
	var legs: Array = _expedition_def.get("legs", []) as Array
	var leg: Dictionary = EXPEDITION_CATALOG_SCRIPT.call("get_leg_for_chunk", _expedition_def, ci) as Dictionary
	var finish_ci: int = get_finish_chunk_index()
	var rem_real_km: float = maxf(0.0, float(finish_ci - ci) * (CHUNK_LEN_BASE / 1000.0))
	if finish_ci >= 0 and finish_ci < _chunks.size() and ci >= 0 and ci < _chunks.size():
		rem_real_km = maxf(0.0, float((_chunks[finish_ci] as Dictionary)["end_km"]) - float((_chunks[ci] as Dictionary)["start_km"]))
	var scale: float = get_display_scale()
	return {
		"leg_index": int(leg.get("index", 0)),
		"leg_count": legs.size(),
		"leg_name": str(leg.get("name", "")),
		"difficulty": int(leg.get("difficulty", 1)),
		"weather_pool": leg.get("weather_pool", ["sunny"] as Array[String]),
		"real_km_to_finish": rem_real_km,
		"display_km_to_finish": rem_real_km * scale,
		"is_finish": (ci >= finish_ci and finish_ci >= 0)
	}


func get_leg_info_at_pos(world_pos: Vector3) -> Dictionary:
	return get_leg_info_at_chunk(get_chunk_index_near(world_pos))


func get_chunk(idx: int) -> Dictionary:
	if idx < 0:
		return {}
	ensure_generated_through(idx)
	if idx >= _chunks.size():
		return {}
	return _chunks[idx]


func get_chunk_count() -> int:
	return _chunks.size()


func get_stops() -> Array[Dictionary]:
	return _stops


func ensure_generated_through(target_idx: int) -> void:
	var cap_idx: int = target_idx
	if is_expedition_mode():
		var fin_ci: int = get_finish_chunk_index()
		if fin_ci >= 0:
			cap_idx = mini(target_idx, fin_ci)
	while _chunks.size() <= cap_idx:
		_generate_next_chunk()


func sample_climate_macro(km_val: float) -> Vector2:
	var s0: float = float(world_seed % 997) * 0.17
	var s1: float = float((world_seed * 31) % 883) * 0.23
	var e_raw: float = 0.50 + 0.34 * sin(km_val * 0.52 + s0) + 0.16 * cos(km_val * 0.23 - s1 * 0.7)
	var a_raw: float = 0.50 + 0.34 * cos(km_val * 0.41 + s1) + 0.16 * sin(km_val * 0.29 + s0 * 1.3)
	return Vector2(clampf(e_raw, 0.0, 1.0), clampf(a_raw, 0.0, 1.0))


func sample_openness_macro(km_val: float) -> float:
	var s2: float = float((world_seed * 17) % 769) * 0.19
	var raw: float = 0.56 + 0.26 * sin(km_val * 0.88 + s2) + 0.14 * cos(km_val * 0.43 - s2 * 0.6)
	return clampf(raw, 0.18, 0.96)


func _classify_whittaker_raw(elev_f: float, arid_f: float) -> String:
	if elev_f >= 0.66:
		return "alpine_pass"
	if elev_f < 0.24 and arid_f < 0.38:
		return "coastal_lagoon"
	if elev_f < 0.36 and arid_f <= 0.68:
		return "aegean_coast"
	if arid_f > 0.66:
		return "terracotta_canyon"
	if arid_f < 0.38:
		return "twin_peaks_woods"
	return "autumn_orchard"


func _pick_biome_and_climate(idx: int, rng: RandomNumberGenerator) -> Dictionary:
	if idx == 0:
		if _has_real_road and is_expedition_mode():
			var leg0: Dictionary = EXPEDITION_CATALOG_SCRIPT.call("get_leg_for_chunk", _expedition_def, 0) as Dictionary
			var b0: String = str(leg0.get("primary_biome", "autumn_orchard"))
			var e0: float = float(leg0.get("target_elev", 0.42))
			var a0: float = float(leg0.get("target_arid", 0.34))
			_prev_biome = b0
			_same_biome_streak = 1
			_seen_biomes[b0] = true
			return {"biome": b0, "elev_f": e0, "arid_f": a0}
		_prev_biome = "aegean_coast"
		_same_biome_streak = 1
		_seen_biomes["aegean_coast"] = true
		return {"biome": "aegean_coast", "elev_f": 0.14, "arid_f": 0.48}
	if is_expedition_mode():
		var fin_ci: int = get_finish_chunk_index()
		var leg: Dictionary = EXPEDITION_CATALOG_SCRIPT.call("get_leg_for_chunk", _expedition_def, idx) as Dictionary
		var leg_start: int = int(leg.get("start_chunk", 0))
		var leg_end: int = int(leg.get("end_chunk", 0))
		var leg_span: int = maxi(1, leg_end - leg_start)
		var leg_pos: int = idx - leg_start
		var t_elev: float = float(leg.get("target_elev", 0.25))
		var t_arid: float = float(leg.get("target_arid", 0.45))
		if leg_start > 0 and leg_pos < 3:
			var prev_leg: Dictionary = EXPEDITION_CATALOG_SCRIPT.call("get_leg_for_chunk", _expedition_def, leg_start - 1) as Dictionary
			var blend: float = smoothstep(0.0, 3.0, float(leg_pos + 1))
			t_elev = lerpf(float(prev_leg.get("target_elev", t_elev)), t_elev, blend)
			t_arid = lerpf(float(prev_leg.get("target_arid", t_arid)), t_arid, blend)
		var elev_exp: float = clampf(t_elev + sin(float(idx) * 0.47 + float(world_seed % 71)) * 0.05, 0.04, 0.94)
		var arid_exp: float = clampf(t_arid + cos(float(idx) * 0.39 + float(world_seed % 53)) * 0.05, 0.04, 0.94)
		var chosen_exp: String = str(leg.get("primary_biome", "aegean_coast"))
		var accent_b: String = str(leg.get("accent_biome", chosen_exp))
		var sz_pick: Dictionary = EXPEDITION_CATALOG_SCRIPT.call("get_sub_zone_for_chunk", _expedition_def, idx) as Dictionary
		var sz_id_p: String = str(sz_pick.get("id", ""))
		var in_mid_third: bool = leg_pos > leg_span / 3 and leg_pos < (leg_span * 2) / 3
		if sz_id_p.is_empty() and idx >= 3 and idx != fin_ci and in_mid_third and rng.randf() < 0.22:
			chosen_exp = accent_b
		if idx == fin_ci:
			if _has_real_road:
				chosen_exp = str(leg.get("primary_biome", "autumn_orchard"))
				elev_exp = float(leg.get("target_elev", 0.24))
				arid_exp = float(leg.get("target_arid", 0.24))
			else:
				chosen_exp = "coastal_lagoon"
				elev_exp = 0.12
				arid_exp = 0.26
		if chosen_exp == _prev_biome:
			_same_biome_streak += 1
		else:
			_prev_biome = chosen_exp
			_same_biome_streak = 1
		_seen_biomes[chosen_exp] = true
		return {"biome": chosen_exp, "elev_f": elev_exp, "arid_f": arid_exp}
	if idx == 1:
		_prev_biome = "aegean_coast"
		_same_biome_streak = 2
		_seen_biomes["aegean_coast"] = true
		return {"biome": "aegean_coast", "elev_f": 0.18, "arid_f": 0.50}

	var macro: Vector2 = sample_climate_macro(_cur_km + 0.18)
	var elev_f: float = macro.x
	var arid_f: float = macro.y
	var chosen: String = _classify_whittaker_raw(elev_f, arid_f)

	# Guarantee all 6 distinct biomes appear cleanly inside early journey (chunks 2..14)
	var unseen: Array[String] = []
	for b: String in BIOMES_ALL:
		if not _seen_biomes.has(b):
			unseen.append(b)

	var force_new: bool = false
	if not unseen.is_empty() and idx <= 14 and (idx % 2 == 0 or idx >= 9 or not _seen_biomes.has(chosen)):
		if not _seen_biomes.has(chosen) and idx < 11:
			force_new = false
		else:
			force_new = true
			var next_b: String = unseen[0]
			var cent: Vector2 = BIOME_CENTROIDS[next_b] as Vector2
			elev_f = clampf(cent.x + rng.randf_range(-0.04, 0.04), 0.02, 0.96)
			arid_f = clampf(cent.y + rng.randf_range(-0.04, 0.04), 0.02, 0.96)
			chosen = next_b

	# Anti-repetition rule: never stay in the exact same biome > 2 consecutive chunks
	if not force_new and chosen == _prev_biome and _same_biome_streak >= 2:
		var alts: Array[String] = []
		for b: String in BIOMES_ALL:
			if b != _prev_biome:
				alts.append(b)
		var alt_b: String = alts[rng.randi_range(0, alts.size() - 1)]
		var cent2: Vector2 = BIOME_CENTROIDS[alt_b] as Vector2
		elev_f = clampf(cent2.x + rng.randf_range(-0.05, 0.05), 0.02, 0.96)
		arid_f = clampf(cent2.y + rng.randf_range(-0.05, 0.05), 0.02, 0.96)
		chosen = alt_b

	if chosen == _prev_biome:
		_same_biome_streak += 1
	else:
		_prev_biome = chosen
		_same_biome_streak = 1
	_seen_biomes[chosen] = true
	return {"biome": chosen, "elev_f": elev_f, "arid_f": arid_f}


func _pick_stop_name(kind: String, idx: int) -> String:
	match kind:
		"gas_mart":
			return STOP_NAMES_GAS[idx % STOP_NAMES_GAS.size()]
		"motel_diner":
			return STOP_NAMES_MOTEL[idx % STOP_NAMES_MOTEL.size()]
		"harbor_outpost":
			return STOP_NAMES_HARBOR[idx % STOP_NAMES_HARBOR.size()]
		_:
			return "Cove Departure Station"


func _biome_sea_openness(biome_id: String) -> float:
	match biome_id:
		"aegean_coast":
			return 1.0
		"coastal_lagoon":
			return 1.0
		"autumn_orchard", "terracotta_canyon", "twin_peaks_woods", "alpine_pass":
			return 0.0
		_:
			return 0.0


func _biome_autumn_weight(biome_id: String) -> float:
	match biome_id:
		"autumn_orchard":
			return 1.0
		"twin_peaks_woods":
			return 0.36
		"alpine_pass":
			return 0.18
		"terracotta_canyon":
			return 0.15
		_:
			return 0.0


func _biome_canyon_weight(biome_id: String) -> float:
	return 1.0 if biome_id == "terracotta_canyon" else 0.0


func _biome_lagoon_weight(biome_id: String) -> float:
	return 1.0 if biome_id == "coastal_lagoon" else 0.0


func _generate_next_chunk() -> void:
	var idx: int = _chunks.size()
	var rng: RandomNumberGenerator = _chunk_rng(idx)
	var bdata: Dictionary = _pick_biome_and_climate(idx, rng)
	var biome: String = str(bdata["biome"])
	var elev_f: float = float(bdata["elev_f"])
	var arid_f: float = float(bdata["arid_f"])

	var is_start_chunk: bool = (idx == 0)
	var is_finish_chunk: bool = is_expedition_mode() and idx == get_finish_chunk_index()
	var set_pieces_map: Dictionary = _expedition_def.get("set_pieces", {}) as Dictionary if is_expedition_mode() else {}
	var raw_sp: String = str(set_pieces_map.get(idx, ""))
	var set_piece_kind: String = raw_sp if (not raw_sp.is_empty() and raw_sp != "finish_cape_lighthouse") else ""
	var has_set_piece: bool = not set_piece_kind.is_empty()
	var active_leg: Dictionary = EXPEDITION_CATALOG_SCRIPT.call("get_leg_for_chunk", _expedition_def, idx) as Dictionary if is_expedition_mode() else {}
	var active_sub_zone: Dictionary = EXPEDITION_CATALOG_SCRIPT.call("get_sub_zone_for_chunk", _expedition_def, idx) as Dictionary if is_expedition_mode() else {}
	var sub_zone_id: String = str(active_sub_zone.get("id", ""))
	var sub_zone_name: String = str(active_sub_zone.get("name", ""))
	if sub_zone_id == "aegean_limestone_creek":
		var t_in_arid: float = smoothstep(12.0, 16.0, float(idx))
		arid_f = lerpf(0.54, 0.74, t_in_arid)
	elif sub_zone_id == "canyon_red_wash":
		var t_out_arid: float = smoothstep(30.0, 35.0, float(idx))
		arid_f = lerpf(0.82, 0.56, t_out_arid)
	elif sub_zone_id == "woods_autumn_foothills":
		arid_f = lerpf(0.46, 0.24, smoothstep(36.0, 41.0, float(idx)))
	elif sub_zone_id == "woods_deep_redwoods":
		arid_f = 0.14
	elif sub_zone_id == "woods_misty_creek_climb":
		elev_f = lerpf(0.54, 0.72, smoothstep(48.0, 53.0, float(idx)))
	elif sub_zone_id == "alpine_slate_summit":
		elev_f = 0.88
		arid_f = 0.34
	elif sub_zone_id == "alpine_descent_gorge":
		elev_f = lerpf(0.82, 0.36, smoothstep(66.0, 71.0, float(idx)))
	elif sub_zone_id == "lagoon_cape_headland" and not is_finish_chunk:
		elev_f = lerpf(0.14, 0.28, smoothstep(84.0, 88.0, float(idx)))
	var wants_stop: bool = is_start_chunk or ((not is_finish_chunk) and (not has_set_piece) and _dist_since_fuel_m >= _next_fuel_gap_m)
	var is_water_biome: bool = (biome == "aegean_coast" or biome == "coastal_lagoon")

	var chunk_water_side: float = _cur_water_side
	if idx <= 1 or wants_stop or is_finish_chunk:
		chunk_water_side = -1.0
		if idx <= 1:
			_cur_water_side = -1.0
	elif not is_water_biome:
		_went_inland_since_coast = true
		chunk_water_side = _cur_water_side
	else:
		if _went_inland_since_coast:
			_cur_water_side = -_cur_water_side
			_went_inland_since_coast = false
			_coast_flip_count += 1
		chunk_water_side = _cur_water_side

	var bridge_cd: int = 13 if is_expedition_mode() else 4
	var tunnel_cd: int = 12 if is_expedition_mode() else 3
	var can_be_bridge: bool = (not _has_real_road) and (not wants_stop) and (not is_finish_chunk) and (not has_set_piece) and (biome == "alpine_pass" or biome == "twin_peaks_woods" or biome == "terracotta_canyon")
	if is_expedition_mode() and idx < 10:
		can_be_bridge = false
	var is_bridge: bool = can_be_bridge and _chunks_since_bridge >= bridge_cd
	if not is_expedition_mode() and not is_bridge and (not wants_stop) and (not has_set_piece) and idx == 5 and _chunks_since_bridge >= 3:
		is_bridge = true
	if is_bridge:
		_chunks_since_bridge = 0
	else:
		_chunks_since_bridge += 1

	var can_be_tunnel: bool = (not _has_real_road) and (not wants_stop) and (not is_finish_chunk) and (not has_set_piece) and (not is_bridge) and (biome == "alpine_pass" or biome == "twin_peaks_woods" or biome == "terracotta_canyon")
	if is_expedition_mode() and _chunks_since_bridge < 4:
		can_be_tunnel = false
	var is_tunnel: bool = can_be_tunnel and _chunks_since_tunnel >= tunnel_cd
	if is_tunnel:
		_chunks_since_tunnel = 0
	else:
		_chunks_since_tunnel += 1
	var gallery_mode: bool = is_tunnel and biome == "alpine_pass"
	if set_piece_kind == "landslide_gallery":
		is_tunnel = true
		gallery_mode = true
		_chunks_since_tunnel = 0
	elif has_set_piece:
		is_tunnel = false
		gallery_mode = false

	# Pack 11B-1: Intra-biome sub-scene vignette (18 rotating micro-scenes) & road character
	var vignette_kind: String = ""
	if is_start_chunk:
		vignette_kind = "departure_station"
	elif is_finish_chunk:
		vignette_kind = "finish_cape_lighthouse"
	elif has_set_piece:
		vignette_kind = "set_piece_" + set_piece_kind
	elif wants_stop:
		vignette_kind = "service_stop"
	elif is_bridge:
		vignette_kind = "viaduct_crossing"
	else:
		var v_list: Array = VIGNETTES_BY_BIOME.get(biome, ["aegean_cypress_avenue"]) as Array
		match sub_zone_id:
			"aegean_olive_villages":
				v_list = ["aegean_village_pass", "aegean_cypress_avenue"]
			"aegean_cliff_balcony":
				v_list = ["aegean_cliff_overlook", "aegean_quarry_cove"]
			"aegean_limestone_creek":
				v_list = ["aegean_dry_creek_arch", "aegean_quarry_cove"]
			"canyon_desert_flats":
				v_list = ["canyon_abandoned_gas", "canyon_ghost_billboard", "canyon_mesa_buttes"]
			"canyon_slot_narrows":
				v_list = ["canyon_rock_overhang", "canyon_slot_gorge"]
			"canyon_red_wash":
				v_list = ["canyon_dry_riverbed", "canyon_mesa_buttes"]
			"woods_autumn_foothills":
				v_list = ["orchard_leaf_tunnel", "orchard_red_barn", "orchard_cider_stand"]
			"woods_deep_redwoods":
				v_list = ["woods_sawmill_yard", "woods_cathedral_firs", "woods_covered_bridge"]
			"woods_misty_creek_climb":
				v_list = ["woods_misty_hollow", "woods_logging_camp", "woods_covered_bridge"]
			"alpine_timberline_climb":
				v_list = ["alpine_stone_chalet_pass", "alpine_chevron_hairpins"]
			"alpine_slate_summit":
				v_list = ["alpine_snow_shed", "alpine_granite_overlook"]
			"alpine_descent_gorge":
				v_list = ["alpine_chevron_hairpins", "alpine_granite_overlook"]
			"lagoon_reed_estuary":
				v_list = ["lagoon_boat_dock", "lagoon_reed_islets"]
			"lagoon_timber_causeway":
				v_list = ["lagoon_mirror_causeway", "lagoon_fishing_stilts"]
			"lagoon_cape_headland":
				v_list = ["cape_weather_station", "aegean_cliff_overlook"]
		var vig_key: String = sub_zone_id if not sub_zone_id.is_empty() else biome
		var cur_vi: int = int(_biome_vignette_cursor.get(vig_key, 0 if not sub_zone_id.is_empty() else (world_seed + idx) % v_list.size()))
		vignette_kind = str(v_list[cur_vi % v_list.size()])
		_biome_vignette_cursor[vig_key] = cur_vi + 1

	# Prevent covered bridge and avalanche snow shed from colliding with enclosed rock tunnel
	if (vignette_kind == "woods_covered_bridge" or vignette_kind == "alpine_snow_shed") and is_tunnel:
		is_tunnel = false
		gallery_mode = false

	# Pack 11B-2: Corridor Openness O(s) & Left/Right Asymmetry A_lr(s)
	var macro_open: float = sample_openness_macro(_cur_km + 0.18)
	var chunk_openness: float = clampf(macro_open, 0.22, 0.94)
	if (is_tunnel and not gallery_mode) or vignette_kind in ["canyon_slot_gorge", "woods_cathedral_firs", "orchard_leaf_tunnel", "aegean_village_pass"]:
		chunk_openness = clampf(rng.randf_range(0.18, 0.32), 0.18, 0.32)
	elif wants_stop or biome == "coastal_lagoon" or vignette_kind in ["canyon_mesa_buttes", "orchard_red_barn", "alpine_granite_overlook"]:
		chunk_openness = clampf(rng.randf_range(0.76, 0.96), 0.76, 0.96)
	elif biome == "aegean_coast":
		chunk_openness = clampf(maxf(macro_open, 0.72), 0.72, 0.96)
	if not wants_stop and not is_finish_chunk:
		match sub_zone_id:
			"aegean_olive_villages":
				chunk_openness = rng.randf_range(0.74, 0.88)
			"aegean_cliff_balcony":
				chunk_openness = rng.randf_range(0.84, 0.95)
			"aegean_limestone_creek":
				chunk_openness = rng.randf_range(0.42, 0.62)
			"canyon_desert_flats":
				chunk_openness = rng.randf_range(0.84, 0.96)
			"canyon_slot_narrows":
				chunk_openness = rng.randf_range(0.16, 0.26)
			"canyon_red_wash":
				chunk_openness = rng.randf_range(0.62, 0.76)
			"woods_autumn_foothills":
				chunk_openness = rng.randf_range(0.46, 0.64)
			"woods_deep_redwoods":
				chunk_openness = rng.randf_range(0.16, 0.26)
			"woods_misty_creek_climb":
				chunk_openness = rng.randf_range(0.28, 0.44)
			"alpine_timberline_climb":
				chunk_openness = rng.randf_range(0.42, 0.62)
			"alpine_slate_summit":
				chunk_openness = rng.randf_range(0.76, 0.92)
			"alpine_descent_gorge":
				chunk_openness = rng.randf_range(0.36, 0.56)
			"lagoon_reed_estuary":
				chunk_openness = rng.randf_range(0.68, 0.84)
			"lagoon_timber_causeway":
				chunk_openness = rng.randf_range(0.88, 0.96)
			"lagoon_cape_headland":
				chunk_openness = rng.randf_range(0.82, 0.94)
	var chunk_asym: float = 0.0
	if not wants_stop and biome != "coastal_lagoon":
		chunk_asym = clampf(sin(_cur_km * 0.65 + float(world_seed % 503) * 0.11) * 0.58 + rng.randf_range(-0.12, 0.12), -0.62, 0.62)

	# Pack 11C: Settlement Hubs (Seaside Aegean Tea Gardens & Country Crossroads Town Plazas)
	var town_kind: String = ""
	var town_name: String = ""
	var town_dist_m: float = -999.0
	var town_side: float = 1.0
	var prev_vignette_kind: String = vignette_kind
	var prev_seen_tea: bool = _seen_tea_garden
	var prev_seen_plaza: bool = _seen_town_plaza
	var prev_since_town: int = _chunks_since_town
	var can_have_town: bool = (not wants_stop) and (not is_finish_chunk) and (not has_set_piece) and (not is_bridge) and (not is_tunnel) and idx >= 2
	if can_have_town:
		if biome in ["aegean_coast", "coastal_lagoon"] and ((not _seen_tea_garden) or _chunks_since_town >= 3):
			town_kind = "aegean_tea_garden"
			town_side = chunk_water_side
			town_name = TOWN_NAMES_TEA_GARDEN[(idx + world_seed) % TOWN_NAMES_TEA_GARDEN.size()]
			_seen_tea_garden = true
			_chunks_since_town = 0
		elif biome in ["twin_peaks_woods", "autumn_orchard", "terracotta_canyon", "alpine_pass"] and ((not _seen_town_plaza) or _chunks_since_town >= 3):
			town_kind = "crossroads_town_plaza"
			town_side = -1.0 if chunk_asym > 0.15 else 1.0
			town_name = TOWN_NAMES_PLAZA[(idx + world_seed) % TOWN_NAMES_PLAZA.size()]
			_seen_town_plaza = true
			_chunks_since_town = 0
		else:
			_chunks_since_town += 1
	else:
		_chunks_since_town += 1

	if not town_kind.is_empty():
		vignette_kind = "town_" + town_kind
		chunk_openness = maxf(chunk_openness, 0.78)
		if not sub_zone_id.is_empty() and _biome_vignette_cursor.has(sub_zone_id):
			_biome_vignette_cursor[sub_zone_id] = maxi(0, int(_biome_vignette_cursor[sub_zone_id]) - 1)

	var surface: String = "asphalt"
	var road_style: String = "forest_wet_highway"
	var width: float = ROAD_WIDTH_MAIN
	if is_start_chunk or wants_stop or is_finish_chunk:
		road_style = "forest_wet_highway"
		width = 9.0
	elif is_bridge:
		road_style = "viaduct_concrete"
		width = ROAD_WIDTH_BRIDGE
	else:
		match biome:
			"aegean_coast":
				if sub_zone_id == "aegean_limestone_creek":
					road_style = "canyon_cracked_hwy"
					surface = "asphalt"
					width = 7.4
				elif sub_zone_id == "aegean_cliff_balcony":
					road_style = "aegean_sunbleached"
					width = 6.8
				elif sub_zone_id == "aegean_olive_villages":
					road_style = "aegean_sunbleached"
					width = 7.6
				else:
					road_style = "aegean_sunbleached"
					width = 7.4 if vignette_kind == "aegean_village_pass" else 7.8
			"terracotta_canyon":
				if sub_zone_id == "canyon_desert_flats":
					road_style = "canyon_cracked_hwy"
					width = 8.2
					surface = "asphalt"
				elif sub_zone_id == "canyon_slot_narrows":
					road_style = "canyon_ochre_track" if (idx % 2 == 1) else "canyon_cracked_hwy"
					surface = "dirt" if (idx % 2 == 1) else "asphalt"
					width = 6.8
				elif sub_zone_id == "canyon_red_wash":
					road_style = "canyon_ochre_track"
					width = 7.4
					surface = "dirt"
				elif vignette_kind == "canyon_ghost_billboard":
					road_style = "canyon_cracked_hwy"
					width = 8.4
					surface = "asphalt"
				else:
					road_style = "canyon_ochre_track"
					width = 7.6
					surface = "dirt"
			"twin_peaks_woods":
				if sub_zone_id == "woods_autumn_foothills":
					road_style = "orchard_country_lane"
					width = 8.0
				elif sub_zone_id == "woods_deep_redwoods":
					road_style = "forest_wet_highway"
					width = 8.2 if vignette_kind == "woods_covered_bridge" else 7.4
				elif sub_zone_id == "woods_misty_creek_climb":
					road_style = "forest_wet_highway"
					width = 7.6
				else:
					road_style = "forest_wet_highway"
					width = 8.4 if vignette_kind == "woods_covered_bridge" else 9.2
			"autumn_orchard":
				road_style = "orchard_country_lane"
				width = 7.4 if vignette_kind == "orchard_leaf_tunnel" else 8.0
			"alpine_pass":
				if sub_zone_id == "alpine_timberline_climb" or sub_zone_id == "alpine_descent_gorge":
					road_style = "alpine_pass_asphalt"
					width = 7.2
				elif sub_zone_id == "alpine_slate_summit":
					road_style = "alpine_pass_asphalt"
					width = 7.4
				else:
					road_style = "alpine_pass_asphalt"
					width = 7.4
			"coastal_lagoon":
				if sub_zone_id == "lagoon_cape_headland":
					road_style = "aegean_sunbleached"
					width = 7.4
				else:
					road_style = "lagoon_timber_causeway"
					width = 7.8
			_:
				road_style = "forest_wet_highway"
				width = ROAD_WIDTH_MAIN
	var start_width: float = _prev_road_width

	# Select composed Clothoid Driving Phrase
	var phrase_kind: String = "coastal_balcony_sweep"
	if is_start_chunk:
		phrase_kind = "departure_straight"
	elif wants_stop or is_finish_chunk:
		phrase_kind = "service_approach"
	elif is_bridge:
		phrase_kind = "viaduct_leap"
	elif is_tunnel:
		phrase_kind = "alpine_rock_gallery" if gallery_mode else "tunnel_crest_reveal"
	elif set_piece_kind == "alpine_dam_wall":
		phrase_kind = "coastal_balcony_sweep"
	elif set_piece_kind == "ancient_aqueduct":
		phrase_kind = "coastal_balcony_sweep"
	elif set_piece_kind == "timber_mud_ford":
		phrase_kind = "service_approach"
	elif set_piece_kind == "quarry_bypass":
		phrase_kind = "forest_sweeper"
	else:
		match biome:
			"alpine_pass":
				if sub_zone_id == "alpine_timberline_climb" or sub_zone_id == "alpine_descent_gorge":
					phrase_kind = "alpine_hairpin_ladder" if (idx % 2 == 0) else "canyon_switchback_gorge"
				elif sub_zone_id == "alpine_slate_summit":
					phrase_kind = "canyon_s_chicane" if (vignette_kind == "alpine_snow_shed") else "alpine_hairpin_ladder"
				else:
					phrase_kind = "alpine_hairpin_ladder"
			"terracotta_canyon":
				if sub_zone_id == "canyon_desert_flats":
					phrase_kind = "canyon_s_chicane"
				elif sub_zone_id == "canyon_slot_narrows":
					phrase_kind = "canyon_switchback_gorge"
					width = 6.8
				elif sub_zone_id == "canyon_red_wash":
					phrase_kind = "canyon_switchback_gorge" if (idx % 2 == 1) else "canyon_s_chicane"
				elif is_expedition_mode() and idx % 2 == 0:
					phrase_kind = "canyon_switchback_gorge"
					width = 6.8
				else:
					phrase_kind = "canyon_s_chicane"
			"coastal_lagoon":
				if sub_zone_id == "lagoon_cape_headland":
					phrase_kind = "coastal_balcony_sweep"
				else:
					phrase_kind = "lagoon_causeway"
			"aegean_coast":
				if sub_zone_id == "aegean_olive_villages":
					phrase_kind = "coastal_cliff_tight" if (idx == 5) else "coastal_balcony_sweep"
				elif sub_zone_id == "aegean_cliff_balcony":
					phrase_kind = "coastal_cliff_tight"
					width = 6.8
				elif sub_zone_id == "aegean_limestone_creek":
					phrase_kind = "canyon_s_chicane" if (idx % 2 == 1) else "coastal_cliff_tight"
				elif is_expedition_mode() and idx >= 3 and idx % 2 == 1:
					phrase_kind = "coastal_cliff_tight"
					width = 6.8
				else:
					phrase_kind = "coastal_balcony_sweep"
			"twin_peaks_woods":
				if sub_zone_id == "woods_autumn_foothills":
					phrase_kind = "forest_sweeper"
				elif sub_zone_id == "woods_deep_redwoods":
					phrase_kind = "forest_sweeper" if (vignette_kind == "woods_covered_bridge") else "forest_logging_track"
				elif sub_zone_id == "woods_misty_creek_climb":
					phrase_kind = "forest_logging_track" if (idx % 2 == 1) else "forest_sweeper"
				elif is_expedition_mode() and idx % 2 == 1:
					phrase_kind = "forest_logging_track"
					width = 7.2
				elif idx % 5 == 4:
					phrase_kind = "alpine_hairpin_ladder"
				else:
					phrase_kind = "forest_sweeper"
			"autumn_orchard":
				phrase_kind = "forest_sweeper"
			_:
				phrase_kind = "coastal_balcony_sweep"

	var start_pos: Vector3 = _cur_pos
	var start_yaw: float = _cur_yaw
	var ds: float = 6.0
	var total_steps: int = int(round(CHUNK_LEN_BASE / ds)) # 60 fine clothoid integration steps
	var ctrl_stride: int = 5 # 13 control points (every 30m)
	var max_dy: float = ds * tan(MAX_GRADE_RAD)
	var turn_sign: float = 1.0 if rng.randf() >= 0.5 else -1.0

	var fine_pts: Array[Vector3] = []
	var fine_yaws: Array[float] = []
	var p: Vector3 = start_pos
	var yaw: float = start_yaw
	var min_yaw: float = start_yaw
	var max_yaw: float = start_yaw
	fine_pts.append(p)
	fine_yaws.append(yaw)

	var stop_kind: String = ""
	var stop_name: String = ""
	var stop_id: String = ""
	var lot_center_t: float = 0.50
	if is_start_chunk:
		stop_kind = "start_station"
		stop_name = "Cove Departure Station"
		stop_id = "gt_stop_0"
		lot_center_t = 0.14
	elif wants_stop:
		var cycle_kinds: Array[String] = ["gas_mart", "motel_diner", "harbor_outpost"]
		stop_kind = cycle_kinds[(_stop_counter - 1) % cycle_kinds.size()]
		stop_name = _pick_stop_name(stop_kind, _stop_counter)
		stop_id = "gt_stop_%d" % _stop_counter
		lot_center_t = 0.50

	var target_y_end: float = start_pos.y
	match biome:
		"aegean_coast":
			target_y_end = rng.randf_range(4.0, 12.0)
		"coastal_lagoon":
			target_y_end = rng.randf_range(2.1, 3.2)
		"terracotta_canyon":
			target_y_end = rng.randf_range(18.0, 34.0)
		"twin_peaks_woods":
			target_y_end = rng.randf_range(28.0, 48.0)
		"autumn_orchard":
			target_y_end = rng.randf_range(24.0, 44.0)
		"alpine_pass":
			target_y_end = rng.randf_range(58.0, 82.0)
	if is_bridge or set_piece_kind == "alpine_dam_wall":
		target_y_end = start_pos.y
	elif is_start_chunk:
		target_y_end = 0.0
	else:
		match sub_zone_id:
			"aegean_olive_villages":
				target_y_end = rng.randf_range(4.0, 10.5)
			"aegean_cliff_balcony":
				target_y_end = rng.randf_range(16.0, 26.0)
			"aegean_limestone_creek":
				target_y_end = rng.randf_range(16.0, 28.0)
			"canyon_desert_flats":
				target_y_end = rng.randf_range(18.0, 26.0)
			"canyon_slot_narrows":
				target_y_end = rng.randf_range(22.0, 34.0)
			"canyon_red_wash":
				target_y_end = rng.randf_range(26.0, 42.0)
			"woods_autumn_foothills":
				target_y_end = rng.randf_range(28.0, 38.0)
			"woods_deep_redwoods":
				target_y_end = rng.randf_range(32.0, 44.0)
			"woods_misty_creek_climb":
				target_y_end = lerpf(42.0, 58.0, smoothstep(48.0, 53.0, float(idx)))
			"alpine_timberline_climb":
				target_y_end = lerpf(58.0, 74.0, smoothstep(54.0, 59.0, float(idx)))
			"alpine_slate_summit":
				target_y_end = rng.randf_range(72.0, 82.0)
			"alpine_descent_gorge":
				target_y_end = lerpf(68.0, 18.0, smoothstep(66.0, 71.0, float(idx)))
			"lagoon_reed_estuary":
				target_y_end = rng.randf_range(2.2, 3.2)
			"lagoon_timber_causeway":
				target_y_end = rng.randf_range(2.1, 2.9)
			"lagoon_cape_headland":
				if is_finish_chunk:
					target_y_end = start_pos.y
				elif idx == 88:
					target_y_end = rng.randf_range(2.8, 3.4)
				else:
					target_y_end = rng.randf_range(4.0, 7.5)

	var base_dy: float = clampf((target_y_end - start_pos.y) / float(total_steps), -max_dy * 0.72, max_dy * 0.72)
	var last_step_dy: float = 0.0

	if _has_real_road:
		var base_ri: int = idx * total_steps
		var max_ri: int = _real_road_pts.size() - 1
		for s: int in range(1, total_steps + 1):
			var rp_cur: Vector3 = _real_road_pts[mini(base_ri + s, max_ri)]
			var rp_prev: Vector3 = _real_road_pts[maxi(0, mini(base_ri + s - 1, max_ri))]
			var rp_next: Vector3 = _real_road_pts[mini(base_ri + s + 1, max_ri)]
			var tang_xz: Vector3 = Vector3(rp_next.x - rp_prev.x, 0.0, rp_next.z - rp_prev.z)
			if tang_xz.length_squared() < 0.0001:
				tang_xz = Vector3(rp_cur.x - rp_prev.x, 0.0, rp_cur.z - rp_prev.z)
			if tang_xz.length_squared() >= 0.0001:
				yaw = atan2(-tang_xz.x, -tang_xz.z)
			last_step_dy = rp_cur.y - rp_prev.y
			min_yaw = minf(min_yaw, yaw)
			max_yaw = maxf(max_yaw, yaw)
			fine_pts.append(rp_cur)
			fine_yaws.append(yaw)
		_prev_end_dy = last_step_dy
		p = fine_pts[fine_pts.size() - 1]
	else:
		for s: int in range(1, total_steps + 1):
			var u: float = float(s) / float(total_steps)
			var env_ends: float = smoothstep(0.0, 0.10, u) * smoothstep(1.0, 0.90, u)
			var step_dy: float = base_dy

			if phrase_kind == "departure_straight":
				yaw = start_yaw
				step_dy = 0.0
			elif phrase_kind == "service_approach":
				yaw = lerpf(start_yaw, 0.0, smoothstep(0.0, 0.42, u) * 0.85)
				if u >= 0.28 and u <= 0.74:
					step_dy = 0.0
			elif phrase_kind == "viaduct_leap":
				yaw = lerpf(start_yaw, 0.0, smoothstep(0.0, 0.22, u))
				step_dy = 0.0
			elif phrase_kind == "tunnel_crest_reveal" or phrase_kind == "alpine_rock_gallery":
				if u <= 0.44:
					yaw = lerpf(start_yaw, clampf(start_yaw, -0.35, 0.35), smoothstep(0.0, 0.15, u))
					step_dy = base_dy * 0.45
				else:
					var exit_u: float = (u - 0.44) / 0.56
					yaw = clampf(start_yaw * 0.55 + sin(exit_u * PI) * 0.52 * turn_sign, -1.05, 1.05)
					step_dy = base_dy * 0.75 + cos(exit_u * PI) * 0.14
			elif phrase_kind == "alpine_hairpin_ladder":
				# True clothoid double hairpin: ~146 deg yaw reversal while strictly progressing -Z (|yaw| <= 1.28 rad)
				var swing: float = sin(TAU * u) * 1.26 * (0.72 + 0.28 * sin(PI * u)) * turn_sign
				var anchor_yaw: float = lerpf(start_yaw, 0.0, smoothstep(0.0, 1.0, u) * 0.65)
				yaw = clampf(anchor_yaw + swing * env_ends, -1.28, 1.28)
				step_dy = clampf(max_dy * 0.62 if start_pos.y < 68.0 else base_dy, -max_dy * 0.74, max_dy * 0.74)
			elif phrase_kind == "canyon_s_chicane":
				var c_swing: float = sin(u * PI * 3.0) * 0.86 * env_ends * turn_sign
				yaw = clampf(lerpf(start_yaw, 0.0, u * 0.5) + c_swing, -1.10, 1.10)
				step_dy = base_dy + sin(u * TAU) * 0.10
			elif phrase_kind == "canyon_switchback_gorge":
				var cg_swing: float = sin(u * PI * 4.0) * 1.14 * env_ends * turn_sign
				yaw = clampf(lerpf(start_yaw, 0.0, u * 0.45) + cg_swing, -1.24, 1.24)
				step_dy = base_dy + sin(u * PI * 3.0) * 0.24
			elif phrase_kind == "coastal_cliff_tight":
				var cc_swing: float = sin(u * PI * 3.5) * 1.15 * env_ends * turn_sign
				yaw = clampf(lerpf(start_yaw, 0.0, u * 0.4) + cc_swing, -1.22, 1.22)
				step_dy = base_dy + sin(u * PI * 2.5) * 0.20
			elif phrase_kind == "forest_logging_track":
				var fl_swing: float = sin(u * PI * 3.0) * 1.05 * env_ends * turn_sign
				yaw = clampf(lerpf(start_yaw, 0.0, u * 0.42) + fl_swing, -1.16, 1.16)
				step_dy = base_dy + cos(u * PI * 3.0) * 0.22
			elif phrase_kind == "lagoon_causeway":
				yaw = clampf(lerpf(start_yaw, 0.0, smoothstep(0.0, 0.5, u)) + sin(u * PI) * 0.34 * turn_sign, -0.72, 0.72)
				var target_lag_y: float = 2.55 + sin(u * PI) * 0.55
				step_dy = clampf((target_lag_y - p.y) * 0.18, -max_dy * 0.55, max_dy * 0.55)
			elif phrase_kind == "coastal_balcony_sweep":
				yaw = clampf(lerpf(start_yaw, 0.0, smoothstep(0.0, 0.4, u) * 0.45) + sin(u * TAU * 0.75) * 0.56 * env_ends * turn_sign, -0.88, 0.88)
				step_dy = base_dy + sin(u * PI) * 0.16
			else: # "forest_sweeper"
				yaw = clampf(lerpf(start_yaw, 0.0, u * 0.4) + sin(u * TAU) * 0.64 * env_ends * turn_sign, -0.98, 0.98)
				step_dy = base_dy + cos(u * TAU) * 0.14

			step_dy = clampf(step_dy, -max_dy * 0.80, max_dy * 0.76)
			if not is_start_chunk:
				step_dy = lerpf(_prev_end_dy, step_dy, smoothstep(0.0, 0.16, u))
			last_step_dy = step_dy
			var fwd: Vector3 = Vector3(-sin(yaw), 0.0, -cos(yaw))
			p = p + fwd * ds
			if is_start_chunk:
				p.y = 0.0
			else:
				p.y = clampf(p.y + step_dy, 1.8, 86.0)
			min_yaw = minf(min_yaw, yaw)
			max_yaw = maxf(max_yaw, yaw)
			fine_pts.append(p)
			fine_yaws.append(yaw)
		_prev_end_dy = 0.0 if is_start_chunk else last_step_dy

	# Decimate into smooth C1-continuous Curve3D (13 control points, exact endpoint tangents)
	var pts: Array[Vector3] = []
	var yaws: Array[float] = []
	for i: int in range(0, fine_pts.size(), ctrl_stride):
		pts.append(fine_pts[i])
		yaws.append(fine_yaws[i])
	if pts[pts.size() - 1].distance_squared_to(fine_pts[fine_pts.size() - 1]) > 0.01:
		pts.append(fine_pts[fine_pts.size() - 1])
		yaws.append(fine_yaws[fine_yaws.size() - 1])

	var ctrl_len: float = ds * float(ctrl_stride)
	var curve: Curve3D = Curve3D.new()
	curve.bake_interval = 4.0
	for i: int in range(pts.size()):
		var pt: Vector3 = pts[i]
		var tang: Vector3
		if i == 0:
			var dy0: float = (pts[1].y - pts[0].y) * 0.34 if pts.size() > 1 else 0.0
			tang = Vector3(-sin(yaws[0]), 0.0, -cos(yaws[0])) * (ctrl_len * 0.34) + Vector3(0.0, dy0, 0.0)
		elif i == pts.size() - 1:
			var dy1: float = (pts[i].y - pts[i - 1].y) * 0.34
			tang = Vector3(-sin(yaws[i]), 0.0, -cos(yaws[i])) * (ctrl_len * 0.34) + Vector3(0.0, dy1, 0.0)
		else:
			tang = (pts[i + 1] - pts[i - 1]) * 0.25
		curve.add_point(pt, -tang, tang)

	var chunk_len: float = curve.get_baked_length()
	var start_km: float = _cur_km
	var end_km: float = _cur_km + chunk_len / 1000.0
	var yaw_span_deg: float = rad_to_deg(max_yaw - min_yaw)
	if not town_kind.is_empty():
		var best_t_dist: float = chunk_len * 0.50
		var best_t_span: float = INF
		for u_cand: float in [0.50, 0.36, 0.64]:
			var d_cand: float = chunk_len * u_cand
			var y_a: float = curve.sample_baked(maxf(0.0, d_cand - 12.0)).y
			var y_b: float = curve.sample_baked(minf(chunk_len, d_cand + 12.0)).y
			var span: float = absf(y_b - y_a)
			if span < best_t_span:
				best_t_span = span
				best_t_dist = d_cand
		if best_t_span > 1.4:
			town_kind = ""
			town_name = ""
			town_dist_m = -999.0
			vignette_kind = prev_vignette_kind
			_seen_tea_garden = prev_seen_tea
			_seen_town_plaza = prev_seen_plaza
			_chunks_since_town = prev_since_town + 1
		else:
			town_dist_m = best_t_dist

	# Register stop metadata & link previous stop forward!
	var stop_info: Dictionary = {}
	if not stop_kind.is_empty():
		var stop_dist_m: float = chunk_len * lot_center_t
		if is_start_chunk:
			stop_dist_m = 20.0
		var sp: Vector3 = curve.sample_baked(stop_dist_m)
		var sfwd: Vector3 = _sample_fwd_xz(curve, stop_dist_m, chunk_len)
		stop_info = {
			"id": stop_id,
			"name": stop_name,
			"kind": stop_kind,
			"chunk_idx": idx,
			"dist_m": stop_dist_m,
			"km": start_km + stop_dist_m / 1000.0,
			"pos": sp,
			"fwd": sfwd,
			"next_stop_id": "",
			"next_stop_name": ""
		}
		if not _stops.is_empty():
			var prev_stop: Dictionary = _stops[_stops.size() - 1]
			prev_stop["next_stop_id"] = stop_id
			prev_stop["next_stop_name"] = stop_name
			var prev_ci: int = int(prev_stop["chunk_idx"])
			if prev_ci >= 0 and prev_ci < _chunks.size():
				(_chunks[prev_ci]["stop"] as Dictionary)["next_stop_id"] = stop_id
				(_chunks[prev_ci]["stop"] as Dictionary)["next_stop_name"] = stop_name
		_stops.append(stop_info)
		_stop_counter += 1
		if not is_start_chunk:
			_dist_since_fuel_m = 0.0
			if is_expedition_mode() and not active_leg.is_empty():
				var base_gap: float = float(active_leg.get("fuel_gap_m", 2400.0))
				_next_fuel_gap_m = rng.randf_range(base_gap * 0.88, base_gap * 1.12)
			else:
				_next_fuel_gap_m = rng.randf_range(2150.0, 3250.0)
	else:
		_dist_since_fuel_m += chunk_len

	# Forked dirt shortcut rule (force early discovery on chunk 2, then every 4+ eligible chunks)
	var has_fork: bool = false
	var fork_curve: Curve3D = null
	var fork_salvage_kind: String = "fuel_stash"
	var eligible_fork: bool = (not _has_real_road) and (not wants_stop) and (not is_finish_chunk) and (not has_set_piece) and (not is_bridge) and (not is_tunnel) and town_kind.is_empty() and biome != "coastal_lagoon" and idx >= 2
	if eligible_fork and (idx == 2 or _chunks_since_fork >= 4):
		has_fork = true
		_chunks_since_fork = 0
		fork_curve = Curve3D.new()
		fork_curve.bake_interval = 4.0
		var fork_side: float = -chunk_water_side # Always inland side opposite coast water
		var f_start_d: float = chunk_len * 0.14
		var f_end_d: float = chunk_len * 0.86
		var f_offset_peak: float = rng.randf_range(28.0, 40.0)
		var f_pts: int = 7
		for fi: int in range(f_pts):
			var fu: float = float(fi) / float(f_pts - 1)
			var fd: float = lerpf(f_start_d, f_end_d, fu)
			var base_p: Vector3 = curve.sample_baked(fd)
			var f_fwd: Vector3 = _sample_fwd_xz(curve, fd, chunk_len)
			var f_right: Vector3 = f_fwd.cross(Vector3.UP).normalized()
			var bow: float = sin(PI * fu)
			var bump_y: float = sin(fu * PI * 2.0) * 1.4 * bow
			fork_curve.add_point(base_p + f_right * (f_offset_peak * bow * fork_side) + Vector3(0.0, bump_y, 0.0))
		var skinds: Array[String] = ["fuel_stash", "repair_kit", "cash_tin", "supply_crate"]
		fork_salvage_kind = skinds[rng.randi_range(0, skinds.size() - 1)]
	else:
		_chunks_since_fork += 1

	# Grand Tour hazards & scenic pullouts on non-stop chunks
	var hazards: Array[Dictionary] = []
	if not wants_stop and not is_finish_chunk and not has_set_piece and idx >= 1:
		var h_count: int = 2 if (surface == "dirt" or biome == "twin_peaks_woods" or biome == "alpine_pass") else 1
		if is_expedition_mode() and idx >= 2 and not is_bridge and not is_tunnel and town_kind.is_empty():
			h_count = 2
		var h_types: Array[String] = ["pothole_cluster", "rockslide", "fallen_log", "broken_traffic", "scenic_pullout"]
		if is_expedition_mode() and idx >= 2 and not is_bridge and not is_tunnel and town_kind.is_empty():
			match sub_zone_id:
				"aegean_olive_villages":
					h_types = ["washboard_corrugation", "broken_traffic", "pothole_cluster", "rockslide"]
				"aegean_cliff_balcony":
					h_types = ["landslide_pinch", "washboard_corrugation", "rockslide", "broken_traffic"]
				"aegean_limestone_creek":
					h_types = ["washboard_corrugation", "rockslide", "landslide_pinch", "pothole_cluster"]
				"canyon_desert_flats":
					h_types = ["washboard_corrugation", "broken_traffic", "pothole_cluster", "sand_drift"]
				"canyon_slot_narrows":
					h_types = ["landslide_pinch", "rockslide", "washboard_corrugation"]
				"canyon_red_wash":
					h_types = ["sand_drift", "sand_drift", "washboard_corrugation", "rockslide"]
				"woods_autumn_foothills":
					h_types = ["washboard_corrugation", "mud_bog", "fallen_log", "broken_traffic"]
				"woods_deep_redwoods":
					h_types = ["mud_bog", "mud_bog", "water_ford", "fallen_log", "washboard_corrugation"]
				"woods_misty_creek_climb":
					h_types = ["water_ford", "mud_bog", "fallen_log", "washboard_corrugation"]
				"alpine_timberline_climb":
					h_types = ["washboard_corrugation", "rockslide", "landslide_pinch", "pothole_cluster"]
				"alpine_slate_summit":
					h_types = ["landslide_pinch", "landslide_pinch", "rockslide", "washboard_corrugation"]
				"alpine_descent_gorge":
					h_types = ["landslide_pinch", "washboard_corrugation", "rockslide", "pothole_cluster"]
				"lagoon_reed_estuary":
					h_types = ["water_ford", "sand_drift", "washboard_corrugation", "pothole_cluster"]
				"lagoon_timber_causeway":
					h_types = ["water_ford", "sand_drift", "pothole_cluster"]
				"lagoon_cape_headland":
					h_types = ["sand_drift", "washboard_corrugation", "rockslide", "pothole_cluster"]
				_:
					match biome:
						"aegean_coast":
							h_types = ["landslide_pinch", "washboard_corrugation", "rockslide", "broken_traffic", "pothole_cluster"]
						"terracotta_canyon":
							h_types = ["sand_drift", "landslide_pinch", "washboard_corrugation", "rockslide", "broken_traffic"]
						"twin_peaks_woods":
							h_types = ["mud_bog", "water_ford", "washboard_corrugation", "fallen_log", "pothole_cluster"]
						"autumn_orchard":
							h_types = ["mud_bog", "washboard_corrugation", "fallen_log", "broken_traffic"]
						"alpine_pass":
							h_types = ["landslide_pinch", "washboard_corrugation", "rockslide", "pothole_cluster"]
						"coastal_lagoon":
							h_types = ["water_ford", "sand_drift", "washboard_corrugation", "pothole_cluster"]
		elif idx >= 3 and not is_bridge and not is_tunnel and town_kind.is_empty():
			match biome:
				"twin_peaks_woods":
					h_types = ["mud_bog", "mud_bog", "water_ford", "water_ford", "fallen_log", "pothole_cluster", "scenic_pullout"]
				"autumn_orchard":
					h_types = ["mud_bog", "mud_bog", "pothole_cluster", "fallen_log", "broken_traffic", "scenic_pullout"]
				"terracotta_canyon":
					h_types = ["landslide_pinch", "landslide_pinch", "rockslide", "pothole_cluster", "broken_traffic", "scenic_pullout"]
				"alpine_pass":
					h_types = ["landslide_pinch", "landslide_pinch", "rockslide", "pothole_cluster", "scenic_pullout"]
				"coastal_lagoon":
					if idx >= 4:
						h_types = ["water_ford", "pothole_cluster"]
					else:
						h_types = ["pothole_cluster"]
				"aegean_coast":
					h_types = ["pothole_cluster", "broken_traffic", "rockslide", "scenic_pullout"]
		var spawned_road_span: bool = false
		var used_h_dists: Array[float] = []
		for hi: int in range(h_count):
			var h_kind: String = h_types[rng.randi_range(0, h_types.size() - 1)]
			if idx == 1 and hi == 0:
				h_kind = "scenic_pullout"
			if h_kind in ["mud_bog", "water_ford", "landslide_pinch", "sand_drift", "washboard_corrugation"]:
				if spawned_road_span:
					h_kind = "pothole_cluster"
				else:
					spawned_road_span = true
			if (is_bridge or biome == "coastal_lagoon") and (h_kind == "scenic_pullout" or h_kind == "rockslide" or h_kind == "fallen_log" or h_kind == "broken_traffic" or h_kind == "mud_bog" or h_kind == "landslide_pinch"):
				h_kind = "pothole_cluster"
			if (is_bridge or is_tunnel or vignette_kind == "woods_covered_bridge") and (h_kind == "mud_bog" or h_kind == "water_ford" or h_kind == "landslide_pinch" or h_kind == "sand_drift" or h_kind == "washboard_corrugation"):
				h_kind = "pothole_cluster"
			var h_dist: float = chunk_len * (0.34 if hi == 0 else 0.68) + rng.randf_range(-16.0, 16.0)
			if not town_kind.is_empty() and absf(h_dist - town_dist_m) < 42.0:
				h_dist = chunk_len * 0.18
			# Slope-Checked Water Ford Guard: NEVER spawn a creek crossing on a sloped hill!
			if h_kind == "water_ford":
				var best_fd: float = h_dist
				var best_dy: float = 999.0
				for cu_f: float in [0.30, 0.44, 0.56, 0.68]:
					var cand_d: float = chunk_len * cu_f
					if not town_kind.is_empty() and absf(cand_d - town_dist_m) < 42.0:
						continue
					var near_other: bool = false
					for ud_h: float in used_h_dists:
						if absf(cand_d - ud_h) < 38.0:
							near_other = true
							break
					if near_other:
						continue
					var y_lo: float = curve.sample_baked(maxf(0.0, cand_d - 9.0)).y
					var y_hi: float = curve.sample_baked(minf(chunk_len, cand_d + 9.0)).y
					var dy_f: float = absf(y_hi - y_lo)
					if dy_f < best_dy:
						best_dy = dy_f
						best_fd = cand_d
				if best_dy <= 0.45:
					h_dist = best_fd
				else:
					if biome in ["twin_peaks_woods", "autumn_orchard"]:
						h_kind = "mud_bog"
					else:
						h_kind = "washboard_corrugation"
			var h_side: float = 1.0 if rng.randf() > 0.45 else -1.0
			var salv_list: Array[String] = ["fuel_stash", "cash_tin", "supply_crate", "repair_kit"]
			var final_d: float = clampf(h_dist, 48.0, chunk_len - 48.0)
			used_h_dists.append(final_d)
			hazards.append({
				"kind": h_kind,
				"dist_m": final_d,
				"side": h_side,
				"salvage_kind": salv_list[rng.randi_range(0, salv_list.size() - 1)]
			})

	# Exact 0.5 km roadside milestone markers
	var km_markers: Array[Dictionary] = []
	while float(_last_km_marker_idx) * 0.5 <= end_km:
		var target_km: float = float(_last_km_marker_idx) * 0.5
		if target_km >= start_km and _last_km_marker_idx > 0:
			var md: float = clampf((target_km - start_km) * 1000.0, 4.0, chunk_len - 4.0)
			var mp: Vector3 = curve.sample_baked(md)
			var mf: Vector3 = _sample_fwd_xz(curve, md, chunk_len)
			km_markers.append({"km": target_km, "pos": mp, "fwd": mf})
		_last_km_marker_idx += 1

	# Golden-Ratio Vista Framing Engine & Hero Landmarks
	var cove_pos: Vector3 = Vector3.ZERO
	var headland_pos: Vector3 = Vector3.ZERO
	var vista_kind: String = ""
	var vista_frame: Dictionary = {}

	if (not wants_stop) and (not is_finish_chunk) and (not is_bridge):
		vista_frame = _compute_vista_frame(idx, biome, is_tunnel, curve, chunk_len, rng, chunk_water_side)
		vista_kind = str(vista_frame.get("kind", ""))
		if vista_kind == "lighthouse_cove":
			var cv_d: float = chunk_len * 0.42
			var hl_d: float = chunk_len * 0.66
			var cv_p: Vector3 = curve.sample_baked(cv_d)
			var cv_r: Vector3 = _sample_fwd_xz(curve, cv_d, chunk_len).cross(Vector3.UP).normalized()
			cove_pos = cv_p + cv_r * (chunk_water_side * 40.0)
			cove_pos.y = OCEAN_Y + 0.5
			var hl_p: Vector3 = curve.sample_baked(hl_d)
			var hl_r: Vector3 = _sample_fwd_xz(curve, hl_d, chunk_len).cross(Vector3.UP).normalized()
			headland_pos = hl_p + hl_r * (chunk_water_side * 52.0)
			headland_pos.y = 9.0
			vista_frame["pos"] = headland_pos
			_coves.append({"cove_pos": cove_pos, "headland_pos": headland_pos, "radius": 38.0})
		elif vista_kind == "aegean_windmill_bluff" or vista_kind == "firewatch_tower":
			var lm_p: Vector3 = vista_frame["pos"] as Vector3
			_hero_bluffs.append({
				"pos": lm_p,
				"target_y": lm_p.y,
				"inner_r": 12.0,
				"outer_r": 38.0,
				"coastal": 1.0 if vista_kind == "aegean_windmill_bluff" else 0.0
			})

	var target_sea: float = 0.0 if _has_real_road else _biome_sea_openness(biome)
	if not _has_real_road:
		if sub_zone_id == "aegean_cliff_balcony":
			target_sea = 1.0
		elif sub_zone_id == "aegean_limestone_creek":
			target_sea = lerpf(1.0, 0.0, smoothstep(12.0, 16.0, float(idx)))
		elif sub_zone_id == "lagoon_cape_headland" and not is_finish_chunk:
			target_sea = 1.0
		if wants_stop and idx > 0 and _prev_water_side > 0.0 and is_water_biome:
			target_sea = 0.0 # Keep service stop plaza landlocked when flipping off a right-side coast
	var target_autumn: float = _biome_autumn_weight(biome)
	if sub_zone_id == "canyon_red_wash" and idx >= 33:
		target_autumn = lerpf(target_autumn, 0.35, smoothstep(32.0, 35.0, float(idx)))
	elif sub_zone_id == "woods_autumn_foothills":
		target_autumn = lerpf(0.82, 0.58, smoothstep(36.0, 41.0, float(idx)))
	elif sub_zone_id == "woods_deep_redwoods":
		target_autumn = 0.22
	elif sub_zone_id == "woods_misty_creek_climb":
		target_autumn = 0.18
	var target_canyon: float = _biome_canyon_weight(biome)
	var target_lagoon: float = _biome_lagoon_weight(biome)
	if sub_zone_id == "lagoon_cape_headland" and not is_finish_chunk:
		target_lagoon = lerpf(0.85, 0.25, smoothstep(84.0, 88.0, float(idx)))
	if target_sea == 0.0 and biome == "coastal_lagoon":
		target_lagoon = 0.0

	var chunk: Dictionary = {
		"idx": idx,
		"biome": biome,
		"phrase_kind": phrase_kind,
		"is_finish": is_finish_chunk,
		"leg_index": int(active_leg.get("index", 0)),
		"leg_name": str(active_leg.get("name", "")),
		"sub_zone_id": sub_zone_id,
		"sub_zone_name": sub_zone_name,
		"elev_f": elev_f,
		"arid_f": arid_f,
		"yaw_span_deg": yaw_span_deg,
		"surface": surface,
		"width": width,
		"start_width": start_width,
		"road_style": road_style,
		"vignette_kind": vignette_kind,
		"set_piece_kind": set_piece_kind,
		"town_kind": town_kind,
		"town_name": town_name,
		"town_dist_m": town_dist_m,
		"town_side": town_side,
		"water_side": chunk_water_side,
		"openness": chunk_openness,
		"asymmetry": chunk_asym,
		"is_bridge": is_bridge,
		"is_tunnel": is_tunnel,
		"gallery_mode": gallery_mode,
		"vista_kind": vista_kind,
		"vista_frame": vista_frame,
		"cove_pos": cove_pos,
		"headland_pos": headland_pos,
		"start_pos": start_pos,
		"end_pos": pts[pts.size() - 1],
		"start_yaw": start_yaw,
		"end_yaw": yaws[yaws.size() - 1],
		"start_km": start_km,
		"end_km": end_km,
		"length_m": chunk_len,
		"curve": curve,
		"stop": stop_info,
		"has_fork": has_fork,
		"fork_curve": fork_curve,
		"fork_salvage_kind": fork_salvage_kind,
		"hazards": hazards,
		"km_markers": km_markers,
		"autumn_weight": target_autumn
	}
	_chunks.append(chunk)

	_register_chunk_centerline(
		curve, chunk_len, width * 0.5, is_bridge, is_tunnel, gallery_mode,
		not stop_info.is_empty(), float(stop_info.get("dist_m", -999.0)),
		_prev_sea_open, target_sea,
		_prev_autumn, target_autumn,
		_prev_elev_f, elev_f,
		_prev_arid_f, arid_f,
		_prev_canyon_w, target_canyon,
		_prev_lagoon_w, target_lagoon,
		_prev_openness, chunk_openness,
		_prev_water_side, chunk_water_side,
		_prev_asym, chunk_asym,
		not town_kind.is_empty(), town_dist_m, town_side,
		biome, phrase_kind,
		fork_curve,
		set_piece_kind == "alpine_dam_wall",
		idx
	)
	_prev_sea_open = target_sea
	_prev_autumn = target_autumn
	_prev_elev_f = elev_f
	_prev_arid_f = arid_f
	_prev_canyon_w = target_canyon
	_prev_lagoon_w = target_lagoon
	_prev_openness = chunk_openness
	_prev_water_side = chunk_water_side
	_prev_asym = chunk_asym
	_prev_road_width = width

	_cur_pos = pts[pts.size() - 1]
	_cur_yaw = yaws[yaws.size() - 1]
	_cur_km = end_km


func _compute_vista_frame(
	idx: int,
	biome: String,
	is_tunnel: bool,
	curve: Curve3D,
	chunk_len: float,
	rng: RandomNumberGenerator,
	water_side: float = -1.0
) -> Dictionary:
	var reveal_u: float = 0.46 if is_tunnel else 0.36
	var kind: String = ""
	var side: float = water_side
	var elev_boost: float = 10.0

	match biome:
		"aegean_coast":
			if idx == 1 or (_aegean_vista_toggle % 2 == 0):
				kind = "lighthouse_cove"
				side = water_side
				elev_boost = 9.0
			else:
				kind = "aegean_windmill_bluff"
				side = water_side
				elev_boost = 13.0
			_aegean_vista_toggle += 1
		"coastal_lagoon":
			kind = "lagoon_stilt_pier"
			side = -1.0 if rng.randf() < 0.65 else 1.0
			elev_boost = 0.0
		"terracotta_canyon":
			kind = "red_rock_arch"
			side = 1.0 if rng.randf() < 0.5 else -1.0
			elev_boost = 0.0
		"twin_peaks_woods", "autumn_orchard":
			kind = "firewatch_tower"
			side = 1.0 if rng.randf() < 0.6 else -1.0
			elev_boost = 18.0
		"alpine_pass":
			kind = "firewatch_tower"
			side = -1.0
			elev_boost = 20.0
		_:
			return {}

	var p_rev: Vector3 = curve.sample_baked(reveal_u * chunk_len)
	var fwd_r: Vector3 = _sample_fwd_xz(curve, reveal_u * chunk_len, chunk_len)
	var right_r: Vector3 = fwd_r.cross(Vector3.UP).normalized()
	# Golden-ratio horizontal framing angle (~14 deg off camera center) at 110–155m distance
	var theta: float = deg_to_rad(14.0 + rng.randf_range(-2.5, 2.5))
	var dist_fwd: float = rng.randf_range(95.0, 140.0)
	var lat_from_road: float = clampf(dist_fwd * tan(theta), 28.0, 54.0)
	var sample_d: float = clampf(reveal_u * chunk_len + dist_fwd * 0.65, 24.0, chunk_len - 24.0)
	var road_at_lm: Vector3 = curve.sample_baked(sample_d)
	var r_at_lm: Vector3 = _sample_fwd_xz(curve, sample_d, chunk_len).cross(Vector3.UP).normalized()
	var lm_pos: Vector3 = road_at_lm + r_at_lm * (side * lat_from_road)

	if kind == "lagoon_stilt_pier":
		lm_pos.y = OCEAN_Y + 0.6
	elif kind == "red_rock_arch":
		lm_pos = road_at_lm + r_at_lm * (side * 34.0)
		lm_pos.y = road_at_lm.y - 1.5
	else:
		lm_pos.y = road_at_lm.y + elev_boost

	# Numerical vista composition score (angle golden-ratio alignment + sightline clearance)
	var to_lm: Vector3 = Vector3(lm_pos.x - p_rev.x, 0.0, lm_pos.z - p_rev.z)
	var actual_angle: float = acos(clampf(fwd_r.dot(to_lm.normalized()), -1.0, 1.0)) if to_lm.length_squared() > 1.0 else theta
	var angle_score: float = clampf(1.0 - absf(actual_angle - deg_to_rad(14.0)) / deg_to_rad(18.0), 0.25, 1.0)
	var elev_score: float = 0.85 if kind == "lagoon_stilt_pier" else clampf(0.55 + (lm_pos.y - p_rev.y) / 36.0, 0.55, 1.0)
	var vista_score: float = clampf(angle_score * 0.6 + elev_score * 0.4, 0.52, 0.99)

	return {
		"kind": kind,
		"pos": lm_pos,
		"reveal_u": reveal_u,
		"side": side,
		"yaw": atan2(-fwd_r.x, -fwd_r.z),
		"score": vista_score,
		"road_dist_m": sample_d,
		"right": right_r
	}


func _register_chunk_centerline(
	curve: Curve3D,
	c_len: float,
	half_w: float,
	is_bridge: bool,
	is_tunnel: bool,
	gallery_mode: bool,
	has_stop: bool,
	stop_dist: float,
	sea_start: float,
	sea_end: float,
	aut_start: float,
	aut_end: float,
	elev_start: float,
	elev_end: float,
	arid_start: float,
	arid_end: float,
	can_start: float,
	can_end: float,
	lag_start: float,
	lag_end: float,
	open_start: float,
	open_end: float,
	wside_start: float,
	wside_end: float,
	asym_start: float,
	asym_end: float,
	has_town: bool,
	town_dist_m: float,
	town_side: float,
	biome_id: String,
	phrase_kind: String,
	fork_curve: Curve3D,
	is_dam: bool = false,
	chunk_idx: int = 0
) -> void:
	var step: float = 10.0
	var count: int = int(ceil(c_len / step))
	var town_center_y: float = curve.sample_baked(clampf(town_dist_m, 0.0, c_len)).y if has_town else 0.0
	for i: int in range(count + 1):
		var d: float = minf(c_len, float(i) * step)
		var pt: Vector3 = curve.sample_baked(d)
		var fwd: Vector3 = _sample_fwd_xz(curve, d, c_len)
		var rvec: Vector3 = fwd.cross(Vector3.UP).normalized()
		var blend_in: float = smoothstep(0.0, 200.0, d)
		var flags: int = 0
		if is_bridge:
			flags |= 1
		if is_tunnel and d >= c_len * 0.16 and d <= c_len * 0.44:
			flags |= 2
		if gallery_mode and d >= c_len * 0.16 and d <= c_len * 0.44:
			flags |= 8
		var stop_d_rel: float = absf(d - stop_dist) if has_stop else 9999.0
		var stop_flag_rad: float = 40.0 if (has_stop and stop_dist <= 20.1 and d <= 75.0) else 24.0
		if has_stop and stop_d_rel < stop_flag_rad:
			flags |= 4
		var town_d_rel: float = absf(d - town_dist_m) if has_town else 9999.0
		if has_town and town_d_rel < 30.0:
			flags |= 16
		if is_dam and d >= c_len * 0.22 and d <= c_len * 0.78:
			flags |= 32
		var si: int = _cl_pts.size()
		_cl_pts.append(pt)
		_cl_chunk_idx.append(chunk_idx)
		_cl_right.append(rvec)
		_cl_sea.append(lerpf(sea_start, sea_end, blend_in))
		_cl_autumn.append(lerpf(aut_start, aut_end, blend_in))
		_cl_elev.append(lerpf(elev_start, elev_end, blend_in))
		_cl_arid.append(lerpf(arid_start, arid_end, blend_in))
		_cl_canyon.append(lerpf(can_start, can_end, blend_in))
		_cl_lagoon.append(lerpf(lag_start, lag_end, blend_in))
		_cl_openness.append(lerpf(open_start, open_end, blend_in))
		# Snap coastal water side cleanly at inland->coast entry so water never flips mid-coast
		var wside_val: float = wside_end if (sea_start < 0.05 and sea_end >= 0.5) else lerpf(wside_start, wside_end, blend_in)
		_cl_water_side.append(wside_val)
		_cl_asym.append(lerpf(asym_start, asym_end, blend_in))
		_cl_half_w.append(half_w)
		_cl_flags.append(flags)
		_cl_stop_d.append(stop_d_rel)
		_cl_town_d.append(town_d_rel)
		_cl_town_side.append(town_side)
		_cl_town_y.append(town_center_y)
		_cl_biome.append(biome_id)
		_cl_phrase.append(phrase_kind)
		var bkey: Vector2i = Vector2i(int(floor(pt.x / GRID_BUCKET_SIZE)), int(floor(pt.z / GRID_BUCKET_SIZE)))
		if not _xz_buckets.has(bkey):
			_xz_buckets[bkey] = []
		(_xz_buckets[bkey] as Array).append(si)

	if fork_curve != null:
		var flen: float = fork_curve.get_baked_length()
		var fcnt: int = int(ceil(flen / 10.0))
		for fi: int in range(fcnt + 1):
			var fp: Vector3 = fork_curve.sample_baked(minf(flen, float(fi) * 10.0))
			var fsi: int = _fork_pts.size()
			_fork_pts.append(fp)
			var fbkey: Vector2i = Vector2i(int(floor(fp.x / GRID_BUCKET_SIZE)), int(floor(fp.z / GRID_BUCKET_SIZE)))
			if not _fork_xz_buckets.has(fbkey):
				_fork_xz_buckets[fbkey] = []
			(_fork_xz_buckets[fbkey] as Array).append(fsi)


func _sample_fwd_xz(curve: Curve3D, dist_m: float, total_len: float) -> Vector3:
	var p0: Vector3 = curve.sample_baked(maxf(0.0, dist_m - 2.0))
	var p1: Vector3 = curve.sample_baked(minf(total_len, dist_m + 2.0))
	var f: Vector3 = Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
	if f.length_squared() < 0.0001:
		return Vector3(0.0, 0.0, -1.0)
	return f.normalized()


func get_biome_label(biome_id: String) -> String:
	match biome_id:
		"aegean_coast":
			return "Aegean Coast"
		"coastal_lagoon":
			return "Salt Lagoon Causeway"
		"terracotta_canyon":
			return "Terracotta Gorge"
		"twin_peaks_woods":
			return "Twin Peaks Valley"
		"autumn_orchard":
			return "Autumn Ridge"
		"alpine_pass":
			return "Alpine Slate Pass"
		_:
			return "Grand Tour Highway"


func _ridged(x: float, z: float, s: float) -> float:
	var wx: float = x + sin(z * 0.0045 + s) * 28.0
	var wz: float = z + cos(x * 0.0042 - s * 0.6) * 28.0
	var r1: float = 1.0 - absf(sin(wx * 0.0080 + wz * 0.0060 + s))
	var r2: float = 1.0 - absf(sin(wx * -0.016 + wz * 0.018 - s * 0.7))
	var r3: float = 1.0 - absf(sin((wx + wz) * 0.032 + s * 1.4))
	var r4: float = 0.5 + 0.5 * sin(wx * 0.0048 - wz * 0.0052 + s * 0.35)
	return r1 * r1 * 0.46 + r2 * r2 * 0.26 + r3 * 0.12 + r4 * 0.16


func _find_nearest_cl_idx(wx: float, wz: float) -> int:
	var bx: int = int(floor(wx / GRID_BUCKET_SIZE))
	var bz: int = int(floor(wz / GRID_BUCKET_SIZE))
	var best_i: int = -1
	var best_d2: float = INF
	# Pass 1: 3x3 ring (exact if best_d2 <= GRID_BUCKET_SIZE^2)
	for dz: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var key: Vector2i = Vector2i(bx + dx, bz + dz)
			if not _xz_buckets.has(key):
				continue
			for idx_var: Variant in (_xz_buckets[key] as Array):
				var si: int = int(idx_var)
				var cp: Vector3 = _cl_pts[si]
				var ddx: float = wx - cp.x
				var ddz: float = wz - cp.z
				var d2: float = ddx * ddx + ddz * ddz
				if d2 < best_d2:
					best_d2 = d2
					best_i = si
	if best_i >= 0 and best_d2 <= GRID_BUCKET_SIZE * GRID_BUCKET_SIZE:
		return best_i
	# Pass 2: 5x5 outer shell (exact if best_d2 <= (2 * GRID_BUCKET_SIZE)^2)
	for dz: int in range(-2, 3):
		for dx: int in range(-2, 3):
			if absi(dx) <= 1 and absi(dz) <= 1:
				continue
			var key: Vector2i = Vector2i(bx + dx, bz + dz)
			if not _xz_buckets.has(key):
				continue
			for idx_var: Variant in (_xz_buckets[key] as Array):
				var si: int = int(idx_var)
				var cp: Vector3 = _cl_pts[si]
				var ddx: float = wx - cp.x
				var ddz: float = wz - cp.z
				var d2: float = ddx * ddx + ddz * ddz
				if d2 < best_d2:
					best_d2 = d2
					best_i = si
	var r2_max: float = 2.0 * GRID_BUCKET_SIZE
	if best_i >= 0 and best_d2 <= r2_max * r2_max:
		return best_i
	# Pass 3: 9x9 outer shell
	for dz: int in range(-4, 5):
		for dx: int in range(-4, 5):
			if absi(dx) <= 2 and absi(dz) <= 2:
				continue
			var key: Vector2i = Vector2i(bx + dx, bz + dz)
			if not _xz_buckets.has(key):
				continue
			for idx_var: Variant in (_xz_buckets[key] as Array):
				var si: int = int(idx_var)
				var cp: Vector3 = _cl_pts[si]
				var ddx: float = wx - cp.x
				var ddz: float = wz - cp.z
				var d2: float = ddx * ddx + ddz * ddz
				if d2 < best_d2:
					best_d2 = d2
					best_i = si
	if best_i >= 0:
		return best_i
	# Pass 4: 13x13 fallback for distant outer corners of 80m tiles
	for dz2: int in range(-6, 7):
		for dx2: int in range(-6, 7):
			if absi(dx2) <= 4 and absi(dz2) <= 4:
				continue
			var key2: Vector2i = Vector2i(bx + dx2, bz + dz2)
			if not _xz_buckets.has(key2):
				continue
			for idx_var2: Variant in (_xz_buckets[key2] as Array):
				var si2: int = int(idx_var2)
				var cp2: Vector3 = _cl_pts[si2]
				var ddx2: float = wx - cp2.x
				var ddz2: float = wz - cp2.z
				var d2_2: float = ddx2 * ddx2 + ddz2 * ddz2
				if d2_2 < best_d2:
					best_d2 = d2_2
					best_i = si2
	return best_i


func get_climate_at(world_pos: Vector3) -> Dictionary:
	var si: int = _find_nearest_cl_idx(world_pos.x, world_pos.z)
	if si < 0:
		return {
			"elevation": 0.14,
			"aridity": 0.48,
			"coastal": 1.0,
			"autumn": 0.0,
			"lagoon": 0.0,
			"canyon": 0.0,
			"openness": 0.78,
			"water_side": -1.0,
			"asymmetry": 0.0,
			"biome": "aegean_coast",
			"phrase": "departure_straight"
		}
	return {
		"elevation": _cl_elev[si],
		"aridity": _cl_arid[si],
		"coastal": _cl_sea[si],
		"autumn": _cl_autumn[si],
		"lagoon": _cl_lagoon[si],
		"canyon": _cl_canyon[si],
		"openness": _cl_openness[si],
		"water_side": _cl_water_side[si],
		"asymmetry": _cl_asym[si],
		"biome": _cl_biome[si],
		"phrase": _cl_phrase[si]
	}


func sample_world_terrain(wx: float, wz: float) -> Dictionary:
	var best_i: int = _find_nearest_cl_idx(wx, wz)
	var seed_off: float = float(world_seed % 997) * 0.13
	var ridge: float = _ridged(wx, wz, seed_off)
	var swell: float = sin(wx * 0.014 + seed_off) * cos(wz * 0.012 - seed_off * 0.5)

	if best_i < 0:
		return {
			"y": OCEAN_Y - 5.0 + ridge * 18.0,
			"color": Color(0.28, 0.40, 0.19),
			"coastal_mask": 0.5,
			"aridity": 0.45,
			"elevation": 0.25,
			"d_road": 9999.0
		}

	var ref_p: Vector3 = _cl_pts[best_i]
	var ref_r: Vector3 = _cl_right[best_i]
	var d_road: float = Vector2(wx - ref_p.x, wz - ref_p.z).length()
	var lat_signed: float = (wx - ref_p.x) * ref_r.x + (wz - ref_p.z) * ref_r.z
	var side_dist: float = maxf(0.0, absf(lat_signed) - _cl_half_w[best_i])
	var half_w: float = _cl_half_w[best_i]
	var sea_open: float = _cl_sea[best_i]
	var aut_w: float = _cl_autumn[best_i]
	var elev_f: float = _cl_elev[best_i]
	var arid_f: float = _cl_arid[best_i]
	var canyon_w: float = _cl_canyon[best_i]
	var lagoon_w: float = _cl_lagoon[best_i]
	var openness: float = _cl_openness[best_i]
	var water_side: float = _cl_water_side[best_i]
	var asym: float = _cl_asym[best_i]
	var flags: int = _cl_flags[best_i]
	var is_br: bool = (flags & 1) != 0
	var is_tun: bool = (flags & 2) != 0
	var is_stop: bool = (flags & 4) != 0
	var is_gal: bool = (flags & 8) != 0

	# Archetype 1: Dynamic Coastal Balcony (water left -X OR right +X, opposite hillside)
	var to_water: float = lat_signed * water_side
	var coast_curve: float = lerpf(22.0, 48.0, openness) + sin(wz * 0.0085 + seed_off) * 14.0 + sin(wz * 0.021 - seed_off) * 8.0
	var coastal_y: float
	if to_water > 0.0:
		var sea_t: float = smoothstep(half_w + 1.5, coast_curve + 16.0, to_water)
		coastal_y = lerpf(ref_p.y - 1.2, OCEAN_Y - 5.2, sea_t) + (ridge - 0.35) * 4.2 * (1.0 - sea_t * 0.55)
	else:
		var to_hill: float = maxf(0.0, -to_water - half_w)
		var hill_scale: float = lerpf(1.16, 0.70, openness)
		var hill_rise: float = (38.0 * (1.0 - exp(-to_hill / 78.0)) + to_hill * 0.065) * hill_scale
		coastal_y = ref_p.y + hill_rise + (ridge * 19.0 + swell * 5.0) * smoothstep(half_w, half_w + 34.0, -to_water)

	# Archetype 2: Landlocked Inland Valley / Woods / Orchard / Alpine Slate (Openness + Asymmetry)
	var side_sign: float = 1.0 if lat_signed >= 0.0 else -1.0
	var wall_scale: float = clampf(1.0 + side_sign * asym, 0.30, 1.62)
	var open_pad: float = lerpf(2.0, 32.0, openness)
	var eff_d: float = maxf(0.0, side_dist - open_pad * 0.45)
	var wall_amp: float = lerpf(56.0, 26.0, openness) * wall_scale
	var mtn_wall: float = wall_amp * (1.0 - exp(-eff_d / lerpf(42.0, 92.0, openness))) + eff_d * lerpf(0.10, 0.04, openness)
	var valley_dip: float = maxf(0.0, -(side_sign * asym) - 0.12) * openness * minf(12.0, side_dist * 0.14)
	var mtn_y: float = ref_p.y + mtn_wall - valley_dip + (ridge * 24.0 + swell * 6.0) * smoothstep(half_w, half_w + 26.0, absf(lat_signed)) - 1.5
	mtn_y = maxf(mtn_y, OCEAN_Y + 3.8)

	# Archetype 3: Terracotta Canyon Mesa (smooth terraced walls, openness-driven width)
	var mesa_in: float = lerpf(half_w + 4.5, half_w + 18.0, openness)
	var mesa_out: float = lerpf(half_w + 28.0, half_w + 68.0, openness)
	var mesa_ramp: float = smoothstep(mesa_in, mesa_out, absf(lat_signed))
	var mesa_step: float = mesa_ramp + sin(mesa_ramp * TAU) * 0.055
	var canyon_y: float = maxf(OCEAN_Y + 4.0, ref_p.y + clampf(mesa_step * 40.0 + (ridge - 0.3) * 12.0, -2.0, 46.0))

	# Archetype 4: Coastal Salt Lagoon Causeway (shallow glassy water on BOTH sides + low sandbars!)
	var lag_drop: float = smoothstep(half_w + 4.2, half_w + 18.0, absf(lat_signed))
	var sandbar: float = maxf(0.0, sin(wx * 0.032 + seed_off) * cos(wz * 0.026 - seed_off) - 0.56) * 5.0
	var lagoon_y: float = lerpf(ref_p.y - 0.38, OCEAN_Y - 2.6 + sandbar, lag_drop)

	# Smoothly blend all 4 landforms across chunk borders
	var y: float = lerpf(mtn_y, coastal_y, sea_open)
	y = lerpf(y, canyon_y, canyon_w)
	y = lerpf(y, lagoon_y, lagoon_w)

	var coastal_mask: float = maxf(sea_open, lagoon_w)

	# Sculpted crescent sandy coves & lighthouse headlands
	for cv_d: Dictionary in _coves:
		var c_pos: Vector3 = cv_d["cove_pos"] as Vector3
		var d_cove: float = Vector2(wx - c_pos.x, wz - c_pos.z).length()
		if d_cove < 52.0:
			var cw: float = 1.0 - smoothstep(14.0, 52.0, d_cove)
			y = lerpf(y, OCEAN_Y + 0.35, cw * 0.85)
			coastal_mask = maxf(coastal_mask, cw)
		var h_pos: Vector3 = cv_d["headland_pos"] as Vector3
		var d_head: float = Vector2(wx - h_pos.x, wz - h_pos.z).length()
		if d_head < 34.0:
			var hw_t: float = 1.0 - smoothstep(9.0, 34.0, d_head)
			y = lerpf(y, 9.2, hw_t)
			coastal_mask = maxf(coastal_mask, hw_t)

	# Sculpted elevated bluffs beneath Windmills & Firewatch Lookout Towers
	for hb: Dictionary in _hero_bluffs:
		var b_pos: Vector3 = hb["pos"] as Vector3
		if absf(wz - b_pos.z) > 48.0:
			continue
		var d_hb: float = Vector2(wx - b_pos.x, wz - b_pos.z).length()
		var outer_r: float = float(hb["outer_r"])
		if d_hb < outer_r:
			var inner_r: float = float(hb["inner_r"])
			var bwt: float = 1.0 - smoothstep(inner_r, outer_r, d_hb)
			y = lerpf(y, float(hb["target_y"]), bwt)
			coastal_mask = maxf(coastal_mask, float(hb["coastal"]) * bwt)

	# Bridge canyon gorge carving
	if is_br:
		var gorge_w: float = 1.0 - smoothstep(12.0, 58.0, absf(lat_signed))
		y = lerpf(y, ref_p.y - 30.0 + ridge * 6.5, gorge_w)

	# Pack 14C Alpine Dam Wall: deep valley gorge on drop_side + glacial reservoir basin on opposite side
	if (flags & 32) != 0:
		var dam_drop_s: float = -1.0 if asym >= 0.0 else 1.0
		var side_along_drop: float = lat_signed * dam_drop_s
		if side_along_drop > half_w + 1.5:
			var d_gorge: float = smoothstep(half_w + 2.0, half_w + 18.0, side_along_drop) * (1.0 - smoothstep(42.0, 95.0, side_along_drop))
			y = lerpf(y, ref_p.y - 36.0 + ridge * 5.0, d_gorge)
		elif side_along_drop < -(half_w + 1.5):
			var res_dist: float = -side_along_drop
			var r_basin: float = smoothstep(half_w + 2.0, half_w + 16.0, res_dist) * (1.0 - smoothstep(68.0, 130.0, res_dist))
			y = lerpf(y, ref_p.y - 16.0 + ridge * 3.0, r_basin)

	# Tunnel / Alpine rock gallery mountainside massif
	if is_tun and d_road > half_w + 1.2:
		if not is_gal or (lat_signed * (-1.0 if asym < 0.0 else 1.0)) > 0.0:
			var tun_bump: float = (1.0 - smoothstep(half_w + 4.0, 48.0, d_road)) * 24.0
			y += tun_bump

	# Smooth cut-and-fill roadbed carving (gentler rolling hillside transition, zero sheer wall right off shoulder!)
	if not is_br and (flags & 32) == 0:
		if d_road <= half_w + 6.4:
			y = ref_p.y - 0.38
		else:
			var carve_w: float = 1.0 - smoothstep(half_w + 6.4, half_w + 30.0, d_road)
			y = lerpf(y, ref_p.y - 0.38, carve_w * carve_w)

	# Flatten clean service stop apron on +X & -X shoulders
	if is_stop:
		var in_apron: bool = (lat_signed >= -15.0 and lat_signed <= 38.0)
		if in_apron:
			var is_start_apron: bool = (wz > -75.0 and wz < 15.0 and absf(wx) < 60.0)
			var fw: float = (1.0 - smoothstep(32.0, 44.0, _cl_stop_d[best_i])) if is_start_apron else (1.0 - smoothstep(20.0, 34.0, _cl_stop_d[best_i]))
			y = lerpf(y, ref_p.y - 0.32, clampf(fw, 0.0, 1.0))

	# Flatten clean town plaza / tea garden terrace apron strictly BELOW flat hub elevation
	if (flags & 16) != 0:
		var tside: float = _cl_town_side[best_i]
		var tlat: float = lat_signed * tside
		if tlat >= half_w - 0.5 and tlat <= 34.0:
			var tw: float = 1.0 - smoothstep(20.0, 32.0, _cl_town_d[best_i])
			var lat_w: float = smoothstep(half_w - 0.5, half_w + 1.8, tlat) * (1.0 - smoothstep(27.0, 34.0, tlat))
			var blend_t: float = clampf(tw * lat_w, 0.0, 1.0)
			var target_ty: float = minf(ref_p.y - 0.34, _cl_town_y[best_i] - 0.38)
			y = lerpf(y, target_ty, blend_t)

	# Carve forked dirt shortcuts smoothly into the hillside
	var fbx: int = int(floor(wx / GRID_BUCKET_SIZE))
	var fbz: int = int(floor(wz / GRID_BUCKET_SIZE))
	var best_fd2: float = 99999.0
	var best_fy: float = y
	for fdz: int in range(-1, 2):
		for fdx: int in range(-1, 2):
			var fkey: Vector2i = Vector2i(fbx + fdx, fbz + fdz)
			if not _fork_xz_buckets.has(fkey):
				continue
			for fi_var: Variant in (_fork_xz_buckets[fkey] as Array):
				var fp: Vector3 = _fork_pts[int(fi_var)]
				var fd2: float = (wx - fp.x) * (wx - fp.x) + (wz - fp.z) * (wz - fp.z)
				if fd2 < best_fd2:
					best_fd2 = fd2
					best_fy = fp.y
	if best_fd2 < 15.0 * 15.0:
		var fd: float = sqrt(best_fd2)
		var f_carve: float = 1.0 - smoothstep(4.2, 14.0, fd)
		y = lerpf(y, best_fy - 0.28, f_carve)

	# Distinct 6-Biome Vertex Ground Palette
	var c_coast_verge: Color = Color(0.42, 0.44, 0.24)
	var c_olive: Color = Color(0.22, 0.36, 0.16)
	var c_lagoon_sand: Color = Color(0.68, 0.62, 0.44)
	var c_terracotta: Color = Color(0.64, 0.34, 0.20)
	var c_twin_peaks: Color = Color(0.14, 0.27, 0.17)
	var c_autumn_gold: Color = Color(0.46, 0.27, 0.12)
	var c_alpine_tundra: Color = Color(0.32, 0.35, 0.30)

	var col_coast: Color = c_coast_verge.lerp(c_olive, smoothstep(6.0, 38.0, maxf(0.0, -lat_signed * water_side)))
	var aut_patch: float = 0.5 + 0.5 * sin(wx * 0.029 + wz * 0.023 + seed_off)
	var col_woods: Color = c_twin_peaks.lerp(c_autumn_gold, clampf(aut_w * (0.42 + aut_patch * 0.52), 0.0, 1.0))
	var final_col: Color = col_woods.lerp(col_coast, clampf(sea_open, 0.0, 1.0))
	final_col = final_col.lerp(c_terracotta, clampf(canyon_w, 0.0, 1.0))
	final_col = final_col.lerp(c_lagoon_sand, clampf(lagoon_w * 0.85, 0.0, 1.0))
	var alpine_mask: float = smoothstep(0.60, 0.82, elev_f)
	final_col = final_col.lerp(c_alpine_tundra, alpine_mask * (1.0 - canyon_w * 0.5))

	return {
		"y": y,
		"color": final_col,
		"coastal_mask": clampf(coastal_mask, 0.0, 1.0),
		"aridity": clampf(arid_f, 0.0, 1.0),
		"elevation": clampf(elev_f, 0.0, 1.0),
		"d_road": d_road
	}


func sample_side_terrain_y(
	wx: float,
	wz: float,
	_road_y: float,
	_lat_signed: float,
	_half_road: float,
	_biome: String,
	_is_bridge: bool,
	_lot_flatten: float
) -> float:
	return float(sample_world_terrain(wx, wz)["y"])


func sample_terrain_y(wx: float, wz: float) -> float:
	return float(sample_world_terrain(wx, wz)["y"])


func sample_terrain_slope_and_rim(wx: float, wz: float, probe_r: float = 2.8) -> Dictionary:
	var yc: float = sample_terrain_y(wx, wz)
	var y_px: float = sample_terrain_y(wx + probe_r, wz)
	var y_pz: float = sample_terrain_y(wx, wz + probe_r)
	var gx: float = (y_px - yc) / probe_r
	var gz: float = (y_pz - yc) / probe_r
	var normal: Vector3 = Vector3(-gx, 1.0, -gz).normalized()
	var slope_deg: float = rad_to_deg(acos(clampf(normal.y, 0.0, 1.0)))
	var max_drop: float = maxf(yc - y_px, yc - y_pz)
	var max_rise: float = maxf(y_px - yc, y_pz - yc)
	var relief: float = maxf(max_drop, max_rise)
	return {
		"y": yc,
		"slope_deg": slope_deg,
		"max_drop": max_drop,
		"relief": relief,
		"normal": normal
	}


func dist_to_nearest_road_xz(wx: float, wz: float) -> float:
	var best_clear: float = 999.0
	var si: int = _find_nearest_cl_idx(wx, wz)
	if si >= 0:
		var cp: Vector3 = _cl_pts[si]
		best_clear = Vector2(wx - cp.x, wz - cp.z).length() - _cl_half_w[si]
	var xb: int = int(floor(wx / GRID_BUCKET_SIZE))
	var zb: int = int(floor(wz / GRID_BUCKET_SIZE))
	var fork_hw: float = ROAD_WIDTH_FORK * 0.5
	for bz: int in range(zb - 1, zb + 2):
		for bx: int in range(xb - 1, xb + 2):
			var fkey2: Vector2i = Vector2i(bx, bz)
			if not _fork_xz_buckets.has(fkey2):
				continue
			var idxs: Array = _fork_xz_buckets[fkey2] as Array
			for fi_var: Variant in idxs:
				var fi: int = int(fi_var)
				var fp: Vector3 = _fork_pts[fi]
				var fd: float = Vector2(wx - fp.x, wz - fp.z).length() - fork_hw
				if fd < best_clear:
					best_clear = fd
	return best_clear


func get_chunk_index_near(world_pos: Vector3, hint_ci: int = -1) -> int:
	if _chunks.is_empty():
		return 0
	if not _cl_pts.is_empty():
		var bx: int = int(floor(world_pos.x / GRID_BUCKET_SIZE))
		var bz: int = int(floor(world_pos.z / GRID_BUCKET_SIZE))
		var best_ci: int = -1
		var best_d2: float = INF
		var best_near_ci: int = -1
		var best_near_d2: float = INF
		for dz: int in range(-3, 4):
			for dx: int in range(-3, 4):
				var key: Vector2i = Vector2i(bx + dx, bz + dz)
				if not _xz_buckets.has(key):
					continue
				for idx_var: Variant in (_xz_buckets[key] as Array):
					var si: int = int(idx_var)
					var cp: Vector3 = _cl_pts[si]
					var ddx: float = world_pos.x - cp.x
					var ddz: float = world_pos.z - cp.z
					var d2: float = ddx * ddx + ddz * ddz
					var ci: int = _cl_chunk_idx[si]
					if d2 < best_d2:
						best_d2 = d2
						best_ci = ci
					if hint_ci >= 0 and absi(ci - hint_ci) <= 2 and d2 < best_near_d2:
						best_near_d2 = d2
						best_near_ci = ci
		if best_near_ci >= 0 and (best_near_d2 <= 1600.0 or best_near_d2 <= best_d2 * 2.25):
			return best_near_ci
		if best_ci >= 0:
			return best_ci
	var best_idx: int = 0
	var best_d_sq: float = INF
	for i: int in range(_chunks.size()):
		var ch: Dictionary = _chunks[i]
		var s_pos: Vector3 = ch["start_pos"] as Vector3
		var e_pos: Vector3 = ch["end_pos"] as Vector3
		var mid: Vector3 = (s_pos + e_pos) * 0.5
		var d_sq: float = Vector2(world_pos.x - mid.x, world_pos.z - mid.z).length_squared()
		if d_sq < best_d_sq:
			best_d_sq = d_sq
			best_idx = i
	return best_idx


func get_autumn_weight(world_pos: Vector3) -> float:
	if _chunks.is_empty():
		return 0.0
	var ci: int = get_chunk_index_near(world_pos)
	return float((_chunks[ci] as Dictionary).get("autumn_weight", 0.0))


func get_region_name_at(world_pos: Vector3) -> String:
	if _chunks.is_empty():
		return "Aegean Coast"
	for st: Dictionary in _stops:
		if world_pos.distance_to(st["pos"] as Vector3) < 68.0:
			return str(st["name"])
	var ci: int = get_chunk_index_near(world_pos)
	var ch: Dictionary = _chunks[ci]
	if is_expedition_mode():
		var sz_nm: String = str(ch.get("sub_zone_name", ""))
		if not sz_nm.is_empty():
			return sz_nm
	var si: int = _find_nearest_cl_idx(world_pos.x, world_pos.z)
	if si >= 0 and si < _cl_biome.size():
		return get_biome_label(_cl_biome[si])
	return get_biome_label(str(ch["biome"]))


func get_roadbook_window(start_km: float, span_km: float = 10.0) -> Dictionary:
	var end_km: float = start_km + span_km
	var est_idx: int = int(ceil((end_km * 1000.0) / CHUNK_LEN_BASE)) + 3
	ensure_generated_through(est_idx)
	var fin_ci_rb: int = get_finish_chunk_index()
	while (_chunks[_chunks.size() - 1] as Dictionary)["end_km"] < end_km:
		if is_expedition_mode() and _chunks.size() > fin_ci_rb:
			break
		_generate_next_chunk()

	var route_pts: Array[Dictionary] = []
	var forks: Array[Dictionary] = []
	var hazards: Array[Dictionary] = []
	var stops_in_win: Array[Dictionary] = []
	var towns_in_win: Array[Dictionary] = []
	var set_pieces_in_win: Array[Dictionary] = []
	var finish_km: float = -1.0
	var mid_leg_info: Dictionary = get_leg_info_at_chunk(int(clampf(floor((start_km + span_km * 0.5) * 1000.0 / CHUNK_LEN_BASE), 0.0, float(maxi(0, _chunks.size() - 1)))))

	for ch: Dictionary in _chunks:
		var c_s: float = float(ch["start_km"])
		var c_e: float = float(ch["end_km"])
		if c_e < start_km or c_s > end_km:
			continue
		if bool(ch.get("is_finish", false)):
			var fk: float = c_e - 0.028
			if fk >= start_km and fk <= end_km:
				finish_km = fk
		var c: Curve3D = ch["curve"] as Curve3D
		var c_len: float = float(ch["length_m"])
		var segs: int = 10
		for si: int in range(segs + 1):
			var u: float = float(si) / float(segs)
			var km_val: float = lerpf(c_s, c_e, u)
			if km_val < start_km or km_val > end_km:
				continue
			route_pts.append({
				"km": km_val,
				"pos": c.sample_baked(u * c_len),
				"surface": str(ch["surface"]),
				"biome": str(ch["biome"]),
				"is_bridge": bool(ch["is_bridge"]),
				"phrase_kind": str(ch.get("phrase_kind", ""))
			})
		if bool(ch["has_fork"]):
			forks.append({
				"km_start": lerpf(c_s, c_e, 0.14),
				"km_end": lerpf(c_s, c_e, 0.86),
				"side": 1.0
			})
		for h: Dictionary in (ch["hazards"] as Array):
			var h_km: float = c_s + float(h["dist_m"]) / 1000.0
			if h_km >= start_km and h_km <= end_km and str(h["kind"]) != "scenic_pullout":
				hazards.append({"km": h_km, "kind": str(h["kind"])})
		var stop: Dictionary = ch["stop"] as Dictionary
		if not stop.is_empty():
			var s_km: float = float(stop["km"])
			if s_km >= start_km and s_km <= end_km:
				stops_in_win.append({
					"km": s_km,
					"name": str(stop["name"]),
					"kind": str(stop["kind"])
				})
		var tk_w: String = str(ch.get("town_kind", ""))
		if not tk_w.is_empty():
			var t_km: float = c_s + float(ch.get("town_dist_m", 0.0)) / 1000.0
			if t_km >= start_km and t_km <= end_km:
				towns_in_win.append({
					"km": t_km,
					"name": str(ch.get("town_name", "")),
					"kind": tk_w
				})
		var sp_w: String = str(ch.get("set_piece_kind", ""))
		if not sp_w.is_empty():
			var sp_km: float = lerpf(c_s, c_e, 0.50)
			if sp_km >= start_km and sp_km <= end_km:
				var sp_lbl: String = sp_w.replace("_", " ").to_upper()
				set_pieces_in_win.append({
					"km": sp_km,
					"kind": sp_w,
					"label": sp_lbl
				})

	return {
		"seed": world_seed,
		"start_km": start_km,
		"end_km": end_km,
		"points": route_pts,
		"forks": forks,
		"hazards": hazards,
		"stops": stops_in_win,
		"towns": towns_in_win,
		"set_pieces": set_pieces_in_win,
		"expedition_id": expedition_id,
		"expedition_name": str(_expedition_def.get("name", "Endless Highway")),
		"is_expedition": is_expedition_mode(),
		"display_scale": get_display_scale(),
		"leg_index": int(mid_leg_info.get("leg_index", 0)),
		"leg_count": int(mid_leg_info.get("leg_count", 0)),
		"leg_name": str(mid_leg_info.get("leg_name", "")),
		"finish_km": finish_km,
		"finish_name": str(_expedition_def.get("finish_name", "")),
		"max_real_km": float((_chunks[_chunks.size() - 1] as Dictionary)["end_km"]) if (is_expedition_mode() and _chunks.size() > fin_ci_rb) else -1.0
	}
