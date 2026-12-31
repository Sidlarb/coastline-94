class_name ExpeditionCatalog
extends RefCounted

# Data-driven expedition catalog for Coastline '94.
# All expeditions are deterministic from (expedition_id, world_seed) so future co-op peers
# generate identical legs, terrain, stops, and finish landmarks without sending meshes.


static func get_expedition_ids() -> Array[String]:
	return ["timber_ridge_highway", "coast_to_cape", "endless_highway"]


static func get_expedition(exp_id: String) -> Dictionary:
	match exp_id:
		"timber_ridge_highway", "safranbolu_bartin":
			var tr_legs: Array[Dictionary] = [
				{
					"index": 0,
					"start_chunk": 0,
					"end_chunk": 11,
					"name": "Old Stone Foothills & Climb",
					"primary_biome": "autumn_orchard",
					"accent_biome": "twin_peaks_woods",
					"target_elev": 0.42,
					"target_arid": 0.34,
					"fuel_gap_m": 2100.0,
					"weather_pool": ["sunny", "sunny", "mist"] as Array[String],
					"difficulty": 2,
					"sub_zones": [
						{"id": "timber_foothills", "name": "Old Stone Foothills", "start_chunk": 0, "end_chunk": 5},
						{"id": "timber_pine_climb", "name": "Red Pine Climb", "start_chunk": 6, "end_chunk": 11}
					] as Array[Dictionary]
				},
				{
					"index": 1,
					"start_chunk": 12,
					"end_chunk": 26,
					"name": "Mistwood Pass (1,030 m)",
					"primary_biome": "alpine_pass",
					"accent_biome": "twin_peaks_woods",
					"target_elev": 0.78,
					"target_arid": 0.30,
					"fuel_gap_m": 2300.0,
					"weather_pool": ["sunny", "mist", "rain"] as Array[String],
					"difficulty": 3,
					"sub_zones": [
						{"id": "mistwood_switchbacks", "name": "Mistwood Switchbacks", "start_chunk": 12, "end_chunk": 19},
						{"id": "mistwood_summit", "name": "Mistwood Ridge Summit", "start_chunk": 20, "end_chunk": 26}
					] as Array[Dictionary]
				},
				{
					"index": 2,
					"start_chunk": 27,
					"end_chunk": 47,
					"name": "Cedar Valley & The Green Tunnel",
					"primary_biome": "twin_peaks_woods",
					"accent_biome": "autumn_orchard",
					"target_elev": 0.48,
					"target_arid": 0.18,
					"fuel_gap_m": 2400.0,
					"weather_pool": ["sunny", "mist", "sunny"] as Array[String],
					"difficulty": 3,
					"sub_zones": [
						{"id": "cedar_valley", "name": "Cedar Creek Valley", "start_chunk": 27, "end_chunk": 36},
						{"id": "green_tree_tunnel", "name": "The Green Tunnel", "start_chunk": 37, "end_chunk": 47}
					] as Array[Dictionary]
				},
				{
					"index": 3,
					"start_chunk": 48,
					"end_chunk": 61,
					"name": "Riverbend Valley & Bridge",
					"primary_biome": "autumn_orchard",
					"accent_biome": "twin_peaks_woods",
					"target_elev": 0.24,
					"target_arid": 0.24,
					"fuel_gap_m": 2200.0,
					"weather_pool": ["sunny", "mist"] as Array[String],
					"difficulty": 2,
					"sub_zones": [
						{"id": "riverbend_road", "name": "Riverbend Winding Valley", "start_chunk": 48, "end_chunk": 55},
						{"id": "riverbend_approach", "name": "Riverbend Bridge Approach", "start_chunk": 56, "end_chunk": 61}
					] as Array[Dictionary]
				}
			]
			return {
				"id": "timber_ridge_highway",
				"name": "Timber Ridge Highway",
				"subtitle": "4 Legs • 76 km Forest & Pass Route",
				"is_endless": false,
				"real_road_path": "res://data/routes/safranbolu_bartin_d755.json",
				"total_chunks": 62,
				"finish_chunk_idx": 61,
				"display_scale": 3.40,
				"finish_name": "Riverbend Stone Bridge",
				"legs": tr_legs,
				"set_pieces": {
					8: "highland_teahouse_stop",
					22: "mistwood_pass_summit",
					33: "cedar_gorge_hamlet",
					61: "finish_riverbend_bridge"
				}
			}
		"endless_highway":
			return {
				"id": "endless_highway",
				"name": "Endless Highway",
				"subtitle": "Free-Roam Seed",
				"is_endless": true,
				"total_chunks": -1,
				"finish_chunk_idx": -1,
				"display_scale": 1.0,
				"finish_name": "",
				"legs": [] as Array[Dictionary],
				"set_pieces": {}
			}
		_:
			var legs: Array[Dictionary] = [
				{
					"index": 0,
					"start_chunk": 0,
					"end_chunk": 17,
					"name": "Southern Aegean Coast",
					"primary_biome": "aegean_coast",
					"accent_biome": "coastal_lagoon",
					"target_elev": 0.16,
					"target_arid": 0.50,
					"fuel_gap_m": 1850.0,
					"weather_pool": ["sunny", "sunny", "mist"] as Array[String],
					"difficulty": 1,
					"sub_zones": [
						{"id": "aegean_olive_villages", "name": "Olive Groves & Stone Villages", "start_chunk": 0, "end_chunk": 5},
						{"id": "aegean_cliff_balcony", "name": "Limestone Cliff Balcony", "start_chunk": 6, "end_chunk": 11},
						{"id": "aegean_limestone_creek", "name": "Dry Limestone Gorge", "start_chunk": 12, "end_chunk": 17}
					] as Array[Dictionary]
				},
				{
					"index": 1,
					"start_chunk": 18,
					"end_chunk": 35,
					"name": "Red Canyon Highway",
					"primary_biome": "terracotta_canyon",
					"accent_biome": "autumn_orchard",
					"target_elev": 0.44,
					"target_arid": 0.84,
					"fuel_gap_m": 2100.0,
					"weather_pool": ["sunny", "sunny"] as Array[String],
					"difficulty": 2,
					"sub_zones": [
						{"id": "canyon_desert_flats", "name": "Sun-Cracked Desert Flats", "start_chunk": 18, "end_chunk": 23},
						{"id": "canyon_slot_narrows", "name": "Towering Red Slot Narrows", "start_chunk": 24, "end_chunk": 29},
						{"id": "canyon_red_wash", "name": "Wind-Blown Red Sand Wash", "start_chunk": 30, "end_chunk": 35}
					] as Array[Dictionary]
				},
				{
					"index": 2,
					"start_chunk": 36,
					"end_chunk": 53,
					"name": "Twin Peaks Timberlands",
					"primary_biome": "twin_peaks_woods",
					"accent_biome": "autumn_orchard",
					"target_elev": 0.50,
					"target_arid": 0.22,
					"fuel_gap_m": 2150.0,
					"weather_pool": ["mist", "rain", "rain"] as Array[String],
					"difficulty": 3,
					"sub_zones": [
						{"id": "woods_autumn_foothills", "name": "Amber Birch Foothills", "start_chunk": 36, "end_chunk": 41},
						{"id": "woods_deep_redwoods", "name": "Deep Redwood Cathedral", "start_chunk": 42, "end_chunk": 47},
						{"id": "woods_misty_creek_climb", "name": "Misty Creek Climb", "start_chunk": 48, "end_chunk": 53}
					] as Array[Dictionary]
				},
				{
					"index": 3,
					"start_chunk": 54,
					"end_chunk": 71,
					"name": "High Alpine Pass",
					"primary_biome": "alpine_pass",
					"accent_biome": "twin_peaks_woods",
					"target_elev": 0.84,
					"target_arid": 0.36,
					"fuel_gap_m": 2250.0,
					"weather_pool": ["mist", "rain", "storm"] as Array[String],
					"difficulty": 4,
					"sub_zones": [
						{"id": "alpine_timberline_climb", "name": "Timberline Switchbacks", "start_chunk": 54, "end_chunk": 59},
						{"id": "alpine_slate_summit", "name": "High Slate Summit & Dam", "start_chunk": 60, "end_chunk": 65},
						{"id": "alpine_descent_gorge", "name": "Granite Gorge Descent", "start_chunk": 66, "end_chunk": 71}
					] as Array[Dictionary]
				},
				{
					"index": 4,
					"start_chunk": 72,
					"end_chunk": 89,
					"name": "Northern Lagoon & Cape",
					"primary_biome": "coastal_lagoon",
					"accent_biome": "aegean_coast",
					"target_elev": 0.12,
					"target_arid": 0.26,
					"fuel_gap_m": 2000.0,
					"weather_pool": ["mist", "storm", "sunny"] as Array[String],
					"difficulty": 3,
					"sub_zones": [
						{"id": "lagoon_reed_estuary", "name": "Reed Marsh Estuary", "start_chunk": 72, "end_chunk": 77},
						{"id": "lagoon_timber_causeway", "name": "Mirror Lagoon Causeway", "start_chunk": 78, "end_chunk": 83},
						{"id": "lagoon_cape_headland", "name": "North Cape Headland", "start_chunk": 84, "end_chunk": 89}
					] as Array[Dictionary]
				}
			]
			var set_pieces: Dictionary = {
				9: "ancient_aqueduct",
				27: "quarry_bypass",
				45: "timber_mud_ford",
				62: "alpine_dam_wall",
				68: "landslide_gallery",
				89: "finish_cape_lighthouse"
			}
			return {
				"id": "coast_to_cape",
				"name": "Coast to Cape: Grand Tour",
				"subtitle": "5 Legs • 210 km Scale",
				"is_endless": false,
				"total_chunks": 90,
				"finish_chunk_idx": 89,
				"display_scale": 6.5,
				"finish_name": "North Cape Lighthouse",
				"legs": legs,
				"set_pieces": set_pieces
			}


static func get_leg_for_chunk(exp_def: Dictionary, chunk_idx: int) -> Dictionary:
	var legs_var: Variant = exp_def.get("legs", [])
	if not (legs_var is Array):
		return {}
	var legs: Array = legs_var as Array
	if legs.is_empty():
		return {}
	for leg_var: Variant in legs:
		var leg: Dictionary = leg_var as Dictionary
		if chunk_idx >= int(leg["start_chunk"]) and chunk_idx <= int(leg["end_chunk"]):
			return leg
	if chunk_idx < int((legs[0] as Dictionary)["start_chunk"]):
		return legs[0] as Dictionary
	return legs[legs.size() - 1] as Dictionary


static func get_sub_zone_for_chunk(exp_def: Dictionary, chunk_idx: int) -> Dictionary:
	var leg: Dictionary = get_leg_for_chunk(exp_def, chunk_idx)
	if leg.is_empty():
		return {}
	var sz_var: Variant = leg.get("sub_zones", [])
	if not (sz_var is Array):
		return {}
	for entry_var: Variant in (sz_var as Array):
		var sz: Dictionary = entry_var as Dictionary
		if chunk_idx >= int(sz.get("start_chunk", -1)) and chunk_idx <= int(sz.get("end_chunk", -1)):
			return sz
	return {}
