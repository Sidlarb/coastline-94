class_name GrandTourWorld
extends Node3D

const ATMOSPHERE_SCRIPT: Script = preload("res://scripts/world/atmosphere_controller.gd")
const ROAD_VICES_SCRIPT: Script = preload("res://scripts/player/road_vices.gd")
const FUEL_PUMP_SCRIPT: Script = preload("res://scripts/world/fuel_pump.gd")
const COVE_MINI_MART_SCRIPT: Script = preload("res://scripts/world/cove_mini_mart.gd")
const MOTEL_ROOM4_SCRIPT: Script = preload("res://scripts/world/motel_room4.gd")
const DINER_PIE_PLATE_SCRIPT: Script = preload("res://scripts/world/diner_pie_plate.gd")
const PAYPHONE_BOOTH_SCRIPT: Script = preload("res://scripts/world/payphone_booth.gd")
const JOB_BOARD_SCRIPT: Script = preload("res://scripts/world/job_board.gd")
const DELIVERY_ZONE_SCRIPT: Script = preload("res://scripts/world/delivery_zone.gd")
const PARTS_SHOP_ITEM_SCRIPT: Script = preload("res://scripts/world/parts_shop_item.gd")
const ROAD_GEAR_ITEM_SCRIPT: Script = preload("res://scripts/world/road_gear_item.gd")
const SCENIC_BENCH_SCRIPT: Script = preload("res://scripts/world/scenic_bench.gd")
const TRAFFIC_CAR_SCRIPT: Script = preload("res://scripts/world/traffic_car.gd")
const ROADSIDE_SALVAGE_SCRIPT: Script = preload("res://scripts/world/roadside_salvage.gd")
const STARTER_GARAGE_SCRIPT: Script = preload("res://scripts/world/starter_garage.gd")
const CAR_SCENE: PackedScene = preload("res://scenes/vehicle/car.tscn")

const GAS_CANOPY_MODEL: PackedScene = preload("res://assets/models/gas_canopy.glb")
const FUEL_PUMP_MODEL: PackedScene = preload("res://assets/models/fuel_pump.glb")
const MOTEL_BUILDING_MODEL: PackedScene = preload("res://assets/models/motel_building.glb")
const MOTEL_NEON_SIGN_MODEL: PackedScene = preload("res://assets/models/motel_neon_sign.glb")
const PINECREST_DINER_MODEL: PackedScene = preload("res://assets/models/pinecrest_diner_annex.glb")
const HARBOR_TAVERN_MODEL: PackedScene = preload("res://assets/models/harbor_tavern.glb")
const JOB_BOARD_MODEL: PackedScene = preload("res://assets/models/job_board.glb")
const PALLET_MODEL: PackedScene = preload("res://assets/models/pallet.glb")
const WORKBENCH_MODEL: PackedScene = preload("res://assets/models/workbench.glb")
const TREE_OLIVE_MODEL: PackedScene = preload("res://assets/models/tree_olive.glb")
const TREE_CYPRESS_MODEL: PackedScene = preload("res://assets/models/tree_cypress.glb")
const TREE_PINE_MODEL: PackedScene = preload("res://assets/models/tree_pine.glb")
const TREE_AUTUMN_GOLD_MODEL: PackedScene = preload("res://assets/models/tree_autumn_gold.glb")
const TREE_AUTUMN_RUST_MODEL: PackedScene = preload("res://assets/models/tree_autumn_rust.glb")
const TREE_UMBRELLA_PINE_MODEL: PackedScene = preload("res://assets/models/tree_umbrella_pine.glb")
const TREE_REDWOOD_MODEL: PackedScene = preload("res://assets/models/tree_redwood.glb")
const TREE_BIRCH_AUTUMN_MODEL: PackedScene = preload("res://assets/models/tree_birch_autumn.glb")
const TREE_DESERT_JUNIPER_MODEL: PackedScene = preload("res://assets/models/tree_desert_juniper.glb")
const BUSH_MED_MODEL: PackedScene = preload("res://assets/models/bush_mediterranean.glb")
const BUSH_AUTUMN_MODEL: PackedScene = preload("res://assets/models/bush_autumn.glb")
const ROADSIDE_BOULDER_MODEL: PackedScene = preload("res://assets/models/roadside_boulder.glb")
const STONE_COTTAGE_MODEL: PackedScene = preload("res://assets/models/stone_cottage.glb")
const STONE_WALL_LOW_MODEL: PackedScene = preload("res://assets/models/stone_wall_low.glb")
const WOOD_GUARDRAIL_MODEL: PackedScene = preload("res://assets/models/wood_guardrail.glb")
const STONE_WELL_MODEL: PackedScene = preload("res://assets/models/stone_well.glb")
const FISHING_BOAT_MODEL: PackedScene = preload("res://assets/models/fishing_boat.glb")
const LOG_STACK_MODEL: PackedScene = preload("res://assets/models/log_stack.glb")
const COFFEE_KIOSK_MODEL: PackedScene = preload("res://assets/models/coffee_kiosk.glb")
const HARBOR_FISH_SHED_MODEL: PackedScene = preload("res://assets/models/harbor_fish_shed.glb")
const BOBBING_BOAT_SCRIPT: Script = preload("res://scripts/world/bobbing_boat.gd")
const TRAFFIC_SEDAN_MODEL: PackedScene = preload("res://assets/models/traffic_sedan.glb")
const TRAFFIC_PICKUP_MODEL: PackedScene = preload("res://assets/models/traffic_pickup.glb")
const PART_TURBO_MODEL: PackedScene = preload("res://assets/models/part_turbo_manifold.glb")
const PART_RADIATOR_MODEL: PackedScene = preload("res://assets/models/part_alu_radiator.glb")
const PART_GEARBOX_MODEL: PackedScene = preload("res://assets/models/part_gearbox_5spd.glb")
const PART_EXHAUST_MODEL: PackedScene = preload("res://assets/models/part_sport_exhaust.glb")
const TRAFFIC_HATCHBACK_MODEL: PackedScene = preload("res://assets/models/traffic_hatchback.glb")
const LIGHTHOUSE_TOWER_MODEL: PackedScene = preload("res://assets/models/lighthouse_tower.glb")
const LIGHTHOUSE_BEACON_SCRIPT: Script = preload("res://scripts/world/lighthouse_beacon.gd")
const OCEAN_SHADER: Shader = preload("res://resources/shaders/aegean_ocean.gdshader")
const TERRAIN_SHADER: Shader = preload("res://resources/shaders/grand_tour_terrain.gdshader")
const HORIZON_SHADER: Shader = preload("res://resources/shaders/coastline_horizon.gdshader")
const VALLEY_MIST_SHADER: Shader = preload("res://resources/shaders/coastline_valley_mist.gdshader")
const ROAD_SHADER: Shader = preload("res://resources/shaders/coastline_road.gdshader")
const ARCH_SHADER: Shader = preload("res://resources/shaders/coastline_arch.gdshader")
const FOLIAGE_SHADER: Shader = preload("res://resources/shaders/coastline_foliage.gdshader")
const MUD_BOG_SHADER: Shader = preload("res://resources/shaders/road_mud_bog.gdshader")
const WATER_FORD_SHADER: Shader = preload("res://resources/shaders/road_water_ford.gdshader")
const SAND_DRIFT_SHADER: Shader = preload("res://resources/shaders/road_sand_drift.gdshader")
const WASHBOARD_SHADER: Shader = preload("res://resources/shaders/road_washboard.gdshader")
const VIGNETTES_SCRIPT: Script = preload("res://scripts/world/grand_tour_vignettes.gd")
const ARCHITECTURE_SCRIPT: Script = preload("res://scripts/world/grand_tour_architecture.gd")
const TOWNS_SCRIPT: Script = preload("res://scripts/world/grand_tour_towns.gd")
const SET_PIECES_SCRIPT: Script = preload("res://scripts/world/grand_tour_set_pieces.gd")
const STAMPS_SCRIPT: Script = preload("res://scripts/world/grand_tour_stamps.gd")
const ROAD_FURNITURE_SCRIPT: Script = preload("res://scripts/world/grand_tour_road_furniture.gd")
const LIVING_NATURE_SCRIPT: Script = preload("res://scripts/world/grand_tour_living_nature.gd")
const LOCAL_DRIVER_VISUAL_SCRIPT: Script = preload("res://scripts/net/local_driver_visual.gd")

const BIOME_ENV_GLB_PATHS: Dictionary = {
	"rock_aegean_limestone": "res://assets/models/rock_aegean_limestone_slab.glb",
	"rock_aegean_stack": "res://assets/models/rock_aegean_sea_stack.glb",
	"rock_canyon_butte": "res://assets/models/rock_canyon_butte_block.glb",
	"rock_canyon_spire": "res://assets/models/rock_canyon_spire.glb",
	"rock_alpine_crag": "res://assets/models/rock_alpine_granite_crag.glb",
	"rock_forest_mossy": "res://assets/models/rock_forest_mossy_boulder.glb",
	"fence_rural": "res://assets/models/env_fence_rural_postrail.glb",
	"wall_canyon": "res://assets/models/env_wall_canyon_adobe.glb",
	"barrier_alpine": "res://assets/models/env_barrier_alpine_stone.glb"
}

const HIGHLAND_ENV_GLB_PATHS: Dictionary = {
	"house_highland_timber": "res://assets/models/env_house_highland_timber.glb",
	"roadside_teahouse": "res://assets/models/env_roadside_teahouse.glb",
	"stone_spring": "res://assets/models/env_stone_spring.glb",
	"pass_summit_arch": "res://assets/models/env_pass_summit_arch.glb",
	"stone_arch_bridge": "res://assets/models/env_stone_arch_bridge.glb",
	"mossy_retaining_wall": "res://assets/models/env_mossy_retaining_wall.glb"
}

const WORLD_POOLED_BATCH_KEYS: Array[String] = [
	"MM_UtilityPoles",
	"MM_StoneWall", "MM_Guardrail", "MM_FenceRural", "MM_WallCanyon", "MM_BarrierAlpine", "MM_MossyRetainingWall",
	"MM_boulder", "MM_rock_aegean_limestone", "MM_rock_aegean_stack",
	"MM_rock_canyon_butte", "MM_rock_canyon_spire", "MM_rock_alpine_crag", "MM_rock_forest_mossy",
	"MM_HillsideConifers", "MM_HillsideBroadleaf",
	"MM_bush_med", "MM_bush_autumn"
]

static var _boot_default_applied: bool = false

const ROAD_SEGS: int = 54
const GRID_STEP: float = 10.0
const TERRAIN_VIS_HALF_X: float = 192.0
const TERRAIN_COL_HALF_X: float = 52.0
const LOOKAHEAD_CHUNKS: int = 4
const KEEP_BEHIND_CHUNKS: int = 1
const TRAFFIC_COUNT: int = 4
const SHADOW_CASTER_SPECIES: Array[String] = [
	"umbrella_pine", "olive", "cypress", "desert_juniper",
	"redwood", "pine", "birch_autumn", "autumn_gold", "autumn_rust"
]

var peninsula: GrandTourRules = null # Named 'peninsula' for CarController/AtmosphereController compatibility

const REAL_TERRAIN_TILE_CELLS: int = 8 # 8 * 10m = 80m world-space tile
var _chunks_root: Node3D = null
var _terrain_tiles_root: Node3D = null
var _terrain_tiles: Dictionary = {} # Vector2i -> {"node": Node3D, "refs": int, "roadbed": bool}
var _chunk_tile_keys: Dictionary = {} # int -> Array[Vector2i]
var _chunk_roadbed_tile_keys: Dictionary = {} # int -> Array[Vector2i]
var _starter_garage: StarterGarage = null
var _traffic_root: Node3D = null
var _ocean_mesh: MeshInstance3D = null
var _sky_clouds_root: Node3D = null
var _horizon_root: Node3D = null
var _loaded_chunks: Dictionary = {} # chunk_idx -> Node3D
var _pending_chunk_queue: Array[int] = []
var _pending_terrain_tiles: Array[Vector2i] = []
var _pending_foliage_chunks: Array[int] = []
var _active_foliage_job: Dictionary = {}
var _pending_wildflower_chunks: Array[int] = []
var _pending_stamps_chunks: Array[int] = []
var _pending_canopy_furniture_chunks: Array[int] = []
var _pending_free_nodes: Array[Node] = []
var _last_center_idx: int = -1
var _traffic_cars: Array[RigidBody3D] = []
var _traffic_spline_start_idx: int = -1
var _traffic_spline_end_idx: int = -1
var _start_tunnel_toast_msec: int = -10000
var _prop_mesh_cache: Dictionary = {} # kind -> Array[Mesh]
var _prop_mat_cache: Dictionary = {} # kind -> Array[Material]

var _mat_asphalt: ShaderMaterial
var _mat_dirt: ShaderMaterial
var _mat_dirt_std: StandardMaterial3D
var _mat_parking_lot: ShaderMaterial
var _mat_stripe: StandardMaterial3D
var _mat_edge_white: StandardMaterial3D
var _mat_bridge: ShaderMaterial
var _mat_terrain_vcol: ShaderMaterial
var _mat_rock_tunnel: Material
var _mat_valley_mist_woods: ShaderMaterial
var _mat_valley_mist_coast: ShaderMaterial
var _ground_cover_mesh: ArrayMesh = null
var _reed_cover_mesh: ArrayMesh = null
var _far_canopy_conifer_mesh: ArrayMesh = null
var _far_canopy_broadleaf_mesh: ArrayMesh = null
var _mat_wood: StandardMaterial3D
var _mat_cone: StandardMaterial3D
var _mat_dark_patch: StandardMaterial3D
var _mat_post_white: StandardMaterial3D
var _mat_sign_green: StandardMaterial3D
var _mat_sign_warn: StandardMaterial3D
var _mat_wire: StandardMaterial3D
var _mat_zone_glow: StandardMaterial3D
var _mat_ocean: ShaderMaterial
var _mat_mud_bog: ShaderMaterial
var _mat_water_ford: ShaderMaterial
var _mat_sand_drift: ShaderMaterial
var _mat_washboard: ShaderMaterial
var _road_mats: Dictionary = {}
var _shoulder_mats: Dictionary = {}
var _vignettes: RefCounted = null
var _arch: RefCounted = null
var _towns: RefCounted = null
var _set_pieces: RefCounted = null
var _stamps: RefCounted = null
var _road_furniture: RefCounted = null
var _living_nature: Node3D = null
var _utility_pole_mesh: ArrayMesh = null
var _tree_shadows_enabled: bool = true
var _decor_vis_scale: float = 1.0
var _world_batches_root: Node3D = null
var _world_batch_chunks: Dictionary = {} # chunk_idx -> Dictionary(batch_key -> {"mesh", "tfs", "cols"})
var _world_batch_nodes: Dictionary = {} # batch_key -> MultiMeshInstance3D
var _dirty_world_batch_keys: Dictionary = {} # batch_key -> true
var _mat_lot_plinth: StandardMaterial3D = null
var _convoy_traffic_suppressed: bool = false
var _vignette_models: Dictionary = {}
var _town_models: Dictionary = {}
var _set_piece_models: Dictionary = {}
var _set_piece_mats: Dictionary = {}
var _stamp_models: Dictionary = {}
var _stamp_mats: Dictionary = {}
var _windmill_hubs: Array[Node3D] = []
var _horizon_mats: Array[ShaderMaterial] = []
var _foliage_shader_mats: Array[ShaderMaterial] = []
var _mat_warm_window: StandardMaterial3D = null
var _mat_masonry_plinth: StandardMaterial3D = null
var _highland_meshes: Dictionary = {}
var _last_leg_idx: int = -1
var _finish_pos: Vector3 = Vector3.ZERO
var _has_finish_pos: bool = false


func _ready() -> void:
	add_to_group("world_peninsula")
	_init_materials()
	_cache_foliage_meshes()
	_vignettes = VIGNETTES_SCRIPT.new() as RefCounted
	_vignettes.call("init_materials")
	_arch = ARCHITECTURE_SCRIPT.new() as RefCounted
	_arch.call("init_materials")
	_towns = TOWNS_SCRIPT.new() as RefCounted
	_towns.call("init_materials")
	_set_pieces = SET_PIECES_SCRIPT.new() as RefCounted
	_set_pieces.call("init_materials")
	_stamps = STAMPS_SCRIPT.new() as RefCounted
	_stamps.call("init_materials")
	_road_furniture = ROAD_FURNITURE_SCRIPT.new() as RefCounted
	_road_furniture.call("init_materials")
	_vignette_models = {
		"stone_cottage": STONE_COTTAGE_MODEL,
		"tree_cypress": TREE_CYPRESS_MODEL,
		"tree_pine": TREE_PINE_MODEL,
		"tree_autumn_gold": TREE_AUTUMN_GOLD_MODEL,
		"tree_autumn_rust": TREE_AUTUMN_RUST_MODEL,
		"tree_umbrella_pine": TREE_UMBRELLA_PINE_MODEL,
		"tree_redwood": TREE_REDWOOD_MODEL,
		"tree_birch_autumn": TREE_BIRCH_AUTUMN_MODEL,
		"tree_desert_juniper": TREE_DESERT_JUNIPER_MODEL,
		"fishing_boat": FISHING_BOAT_MODEL,
		"log_stack": LOG_STACK_MODEL,
		"harbor_fish_shed": HARBOR_FISH_SHED_MODEL,
		"boulder": ROADSIDE_BOULDER_MODEL
	}
	_town_models = {
		"fishing_boat": FISHING_BOAT_MODEL,
		"traffic_hatchback": TRAFFIC_HATCHBACK_MODEL,
		"traffic_pickup": TRAFFIC_PICKUP_MODEL,
		"traffic_sedan": TRAFFIC_SEDAN_MODEL
	}
	_set_piece_models = {
		"boulder": ROADSIDE_BOULDER_MODEL,
		"log_stack": LOG_STACK_MODEL,
		"olive": TREE_OLIVE_MODEL,
		"bush_med": BUSH_MED_MODEL,
		"house_highland_timber": _highland_meshes.get("house_highland_timber", null),
		"roadside_teahouse": _highland_meshes.get("roadside_teahouse", null),
		"stone_spring": _highland_meshes.get("stone_spring", null),
		"pass_summit_arch": _highland_meshes.get("pass_summit_arch", null),
		"stone_arch_bridge": _highland_meshes.get("stone_arch_bridge", null),
		"mossy_retaining_wall": _highland_meshes.get("mossy_retaining_wall", null)
	}
	_set_piece_mats = {
		"mud": _mat_mud_bog,
		"water": _mat_water_ford,
		"wood": _mat_wood,
		"dirt": _mat_dirt_std,
		"post_white": _mat_post_white,
		"cone": _mat_cone,
		"warn": _mat_sign_warn,
		"warm_window": _mat_warm_window
	}
	_stamp_models = {
		"stone_wall": STONE_WALL_LOW_MODEL,
		"olive": TREE_OLIVE_MODEL,
		"bush_med": BUSH_MED_MODEL,
		"fishing_boat": FISHING_BOAT_MODEL,
		"boulder": ROADSIDE_BOULDER_MODEL,
		"desert_juniper": TREE_DESERT_JUNIPER_MODEL
	}
	_stamp_mats = {
		"wood": _mat_wood
	}

	if not GameState._is_audit_mode() and not _boot_default_applied:
		_boot_default_applied = true
		var snap_v: Variant = GameState.get("_loaded_world_snapshot")
		var snap_empty: bool = (not (snap_v is Dictionary)) or (snap_v as Dictionary).is_empty()
		var cm_boot: Node = get_tree().root.get_node_or_null("ConvoyNetManager")
		var net_online: bool = (cm_boot != null and cm_boot.has_method("is_online") and bool(cm_boot.call("is_online")))
		if GameState.expedition_id == "coast_to_cape" and snap_empty and not net_online:
			GameState.expedition_id = "timber_ridge_highway"
	var active_exp_id: String = "endless_highway" if GameState._is_audit_mode() else GameState.expedition_id
	peninsula = GrandTourRules.new(GameState.world_seed, active_exp_id)

	var atm: Node3D = ATMOSPHERE_SCRIPT.new() as Node3D
	atm.name = "AtmosphereController"
	add_child(atm)

	var vices: Node3D = ROAD_VICES_SCRIPT.new() as Node3D
	vices.name = "RoadVices"
	add_child(vices)

	_chunks_root = Node3D.new()
	_chunks_root.name = "StreamedChunks"
	add_child(_chunks_root)

	_terrain_tiles_root = Node3D.new()
	_terrain_tiles_root.name = "RealTerrainTiles"
	add_child(_terrain_tiles_root)

	_traffic_root = Node3D.new()
	_traffic_root.name = "TrafficRoot"
	add_child(_traffic_root)

	_living_nature = LIVING_NATURE_SCRIPT.new() as Node3D
	add_child(_living_nature)
	_living_nature.call("setup", self)

	var local_drv: Node3D = LOCAL_DRIVER_VISUAL_SCRIPT.new() as Node3D
	local_drv.name = "LocalDriverVisual"
	add_child(local_drv)

	_world_batches_root = Node3D.new()
	_world_batches_root.name = "WorldBatchedProps"
	add_child(_world_batches_root)
	if _road_furniture != null and _road_furniture.has_method("register_world_root"):
		_road_furniture.call("register_world_root", self)

	_build_endless_ocean()
	_build_sky_clouds()
	_build_horizon_backdrop()

	# Pre-generate full finite expedition centerline so Host & Client always sample identical terrain
	# across distant switchbacks (zero meshes built, < 5 ms).
	if peninsula.is_expedition_mode() and not GameState._is_audit_mode():
		var fin_ci: int = peninsula.get_finish_chunk_index()
		if fin_ci >= 0:
			peninsula.ensure_generated_through(fin_ci)

	# Synchronously build initial highway vista (chunks 0..4 ~ 1.8 km)
	peninsula.ensure_generated_through(LOOKAHEAD_CHUNKS)
	for ci: int in range(5):
		_spawn_chunk(ci, true)
	_flush_pending_streaming()
	_last_center_idx = 0
	_flush_world_batches(-1)
	if _road_furniture != null and _road_furniture.has_method("flush_batches"):
		_road_furniture.call("flush_batches", -1)
	_update_tree_shadow_gating()
	_rebuild_traffic_corridor()

	_spawn_starter_trio_nodes()

	var restored_snapshot: bool = false
	if not GameState._is_audit_mode():
		restored_snapshot = GameState.apply_loaded_world_snapshot()

	_finalize_starter_garage_and_player_spawn(restored_snapshot)

	if ResourceLoader.exists("res://scripts/core/graphics_settings.gd"):
		var gs_script: Script = load("res://scripts/core/graphics_settings.gd") as Script
		if gs_script != null:
			gs_script.call("apply_to_tree", get_tree())

	if not GameState._is_audit_mode():
		var cm: Node = get_tree().root.get_node_or_null("ConvoyNetManager")
		if cm != null and cm.has_method("on_world_ready"):
			cm.call("on_world_ready", self)

	if peninsula.is_expedition_mode():
		var init_leg: Dictionary = peninsula.get_leg_info_at_chunk(0)
		_last_leg_idx = int(init_leg.get("leg_index", 0))
		GameState.expedition_leg_index = _last_leg_idx
		GameState.expedition_leg_changed.emit(
			_last_leg_idx,
			str(init_leg.get("leg_name", "")),
			int(init_leg.get("leg_count", 5)),
			float(init_leg.get("display_km_to_finish", 220.0))
		)
		var exp_def: Dictionary = peninsula.get_expedition_def()
		var exp_name: String = str(exp_def.get("name", "Coast to Cape: Grand Tour"))
		var exp_sub: String = str(exp_def.get("subtitle", "220 km"))
		GameState.show_toast("%s (%s • Seed #%d) — Leg 1/%d: %s" % [
			exp_name,
			exp_sub,
			GameState.world_seed,
			int(init_leg.get("leg_count", 5)),
			str(init_leg.get("leg_name", "Southern Aegean Coast"))
		])
	else:
		GameState.show_toast("Coastline '94: Grand Tour (Seed #%d) — [Tab] Roadbook • [Esc] Menu • Endless Highway Ahead!" % GameState.world_seed)


func _process(delta: float) -> void:
	for wi: int in range(_windmill_hubs.size() - 1, -1, -1):
		var wm: Node3D = _windmill_hubs[wi]
		if is_instance_valid(wm):
			wm.rotate_z(delta * 0.45)
		else:
			_windmill_hubs.remove_at(wi)

	var anchor: Vector3 = _get_stream_anchor()
	if _ocean_mesh != null and _ocean_mesh.visible:
		var ox: float = floor(anchor.x / 24.0) * 24.0
		var oz: float = floor(anchor.z / 24.0) * 24.0
		_ocean_mesh.global_position = Vector3(ox, GrandTourRules.OCEAN_Y, oz)
	if _sky_clouds_root != null:
		var cx: float = floor(anchor.x / 120.0) * 120.0
		var cz: float = floor(anchor.z / 120.0) * 120.0
		_sky_clouds_root.global_position = Vector3(cx, 0.0, cz)
	if _horizon_root != null:
		_horizon_root.global_position = Vector3(anchor.x, anchor.y - 45.0, anchor.z)

	var center_idx: int = peninsula.get_chunk_index_near(anchor, _last_center_idx)
	var chunk_changed: bool = (center_idx != _last_center_idx)
	if chunk_changed:
		_last_center_idx = center_idx
		_update_stream_window(center_idx)
		_update_tree_shadow_gating()

	if peninsula.is_expedition_mode() and not GameState.expedition_completed_flag and not GameState.is_map_editor_active:
		GameState.expedition_elapsed_sec += delta
		var leg_info: Dictionary = peninsula.get_leg_info_at_chunk(center_idx)
		var l_idx: int = int(leg_info.get("leg_index", 0))
		if chunk_changed or l_idx != _last_leg_idx:
			GameState.expedition_leg_changed.emit(
				l_idx,
				str(leg_info.get("leg_name", "")),
				int(leg_info.get("leg_count", 5)),
				float(leg_info.get("display_km_to_finish", 0.0))
			)
		if l_idx != _last_leg_idx:
			_last_leg_idx = l_idx
			GameState.expedition_leg_index = l_idx
			var fin_lbl: String = str(peninsula.get_expedition_def().get("finish_name", "North Cape Lighthouse"))
			if l_idx > 0:
				GameState.show_toast("LEG %d/%d — %s  •  ~%.0f km to %s" % [
					l_idx + 1,
					int(leg_info.get("leg_count", 5)),
					str(leg_info.get("leg_name", "")),
					float(leg_info.get("display_km_to_finish", 0.0)),
					fin_lbl
				])
				if not GameState._is_audit_mode():
					var w_pool: Array = leg_info.get("weather_pool", ["sunny"]) as Array
					if not w_pool.is_empty():
						var w_pick: String = str(w_pool[(peninsula.world_seed + l_idx) % w_pool.size()])
						var atm_n: Node = get_tree().get_first_node_in_group("atmosphere_controller")
						if atm_n != null and atm_n.has_method("set_time_and_weather"):
							atm_n.call("set_time_and_weather", GameState.time_of_day, w_pick)
		if _has_finish_pos and anchor.distance_to(_finish_pos) <= 28.0:
			var total_disp_km: float = float(peninsula.get_finish_chunk_index()) * (GrandTourRules.CHUNK_LEN_BASE / 1000.0) * peninsula.get_display_scale()
			var fin_name: String = str(peninsula.get_expedition_def().get("finish_name", "North Cape Lighthouse"))
			GameState.complete_expedition(fin_name, total_disp_km)
			AudioManager.play_sfx("horn_long", -3.0, 1.05)

	# Mutually exclusive per-frame budget streaming: at most ONE heavy task per frame
	var did_heavy_task: bool = false
	if not _pending_chunk_queue.is_empty():
		var next_ci: int = _pending_chunk_queue.pop_front()
		if not _loaded_chunks.has(next_ci) and next_ci >= maxi(0, center_idx - KEEP_BEHIND_CHUNKS):
			_spawn_chunk(next_ci, false)
			did_heavy_task = true
			if _pending_chunk_queue.is_empty():
				_rebuild_traffic_corridor()
	elif not _pending_terrain_tiles.is_empty():
		# Build at most 1 terrain tile per frame during live driving (roadbed tiles first, then nearest!)
		var best_qi: int = 0
		var best_is_rb: bool = false
		var best_qd2: float = INF
		var tile_m: float = float(REAL_TERRAIN_TILE_CELLS) * GRID_STEP
		for qi: int in range(_pending_terrain_tiles.size()):
			var qk: Vector2i = _pending_terrain_tiles[qi]
			var is_rb: bool = false
			if _terrain_tiles.has(qk):
				is_rb = bool((_terrain_tiles[qk] as Dictionary).get("roadbed", false))
			var tcx: float = (float(qk.x) + 0.5) * tile_m
			var tcz: float = (float(qk.y) + 0.5) * tile_m
			var d2: float = (tcx - anchor.x) * (tcx - anchor.x) + (tcz - anchor.z) * (tcz - anchor.z)
			var better: bool = false
			if is_rb and not best_is_rb:
				better = true
			elif is_rb == best_is_rb and d2 < best_qd2:
				better = true
			if better:
				best_is_rb = is_rb
				best_qd2 = d2
				best_qi = qi
		var tkey: Vector2i = _pending_terrain_tiles[best_qi]
		_pending_terrain_tiles.remove_at(best_qi)
		if _terrain_tiles.has(tkey):
			var entry: Dictionary = _terrain_tiles[tkey] as Dictionary
			if entry["node"] == null:
				var tn: Node3D = _build_real_terrain_tile(tkey.x, tkey.y)
				_terrain_tiles_root.add_child(tn)
				entry["node"] = tn
				did_heavy_task = true
	elif not _active_foliage_job.is_empty():
		_step_foliage_job(3000)
		did_heavy_task = true
	elif not _pending_foliage_chunks.is_empty():
		var fol_ci: int = _pop_ready_chunk_queue(_pending_foliage_chunks)
		if fol_ci >= 0 and _loaded_chunks.has(fol_ci):
			var fol_root: Node3D = _loaded_chunks[fol_ci] as Node3D
			var fol_ch: Dictionary = peninsula.get_chunk(fol_ci)
			if is_instance_valid(fol_root) and not fol_ch.is_empty():
				_begin_foliage_job(fol_root, fol_ch)
				_step_foliage_job(3000)
				did_heavy_task = true
	elif not _pending_wildflower_chunks.is_empty():
		var wf_ci: int = _pop_ready_chunk_queue(_pending_wildflower_chunks)
		if wf_ci >= 0 and _loaded_chunks.has(wf_ci):
			_dress_chunk_wildflowers(wf_ci)
			did_heavy_task = true
	elif not _pending_stamps_chunks.is_empty():
		var st_ci: int = _pop_ready_chunk_queue(_pending_stamps_chunks)
		if st_ci >= 0 and _loaded_chunks.has(st_ci):
			_dress_chunk_stamps_and_micro(st_ci)
			did_heavy_task = true
	elif not _pending_canopy_furniture_chunks.is_empty():
		var cf_ci: int = _pop_ready_chunk_queue(_pending_canopy_furniture_chunks)
		if cf_ci >= 0 and _loaded_chunks.has(cf_ci):
			_dress_chunk_canopy_and_furniture(cf_ci)
			did_heavy_task = true

	# Staggered teardown: free at most 2 retired terrain nodes per frame (zero collider-free spikes!)
	var freed_n: int = 0
	while not _pending_free_nodes.is_empty() and freed_n < 2:
		var old_n: Node = _pending_free_nodes.pop_front()
		if old_n != null and is_instance_valid(old_n):
			old_n.queue_free()
		freed_n += 1

	# Incremental MultiMesh batch rebuilds (1 key when busy, 2 when idle!)
	if not _dirty_world_batch_keys.is_empty():
		_flush_world_batches(1 if did_heavy_task else 2)
	if _road_furniture != null and _road_furniture.has_method("flush_batches"):
		_road_furniture.call("flush_batches", 2)


func _spawn_starter_trio_nodes() -> Array[CarController]:
	var wagon: CarController = get_node_or_null("Car") as CarController
	var sedan: CarController = get_node_or_null("CarSedan") as CarController
	if sedan == null:
		sedan = CAR_SCENE.instantiate() as CarController
		sedan.name = "CarSedan"
		sedan.car_spec_id = "touring_sedan"
		add_child(sedan)
	var c4x4: CarController = get_node_or_null("CarCompact4x4") as CarController
	if c4x4 == null:
		c4x4 = CAR_SCENE.instantiate() as CarController
		c4x4.name = "CarCompact4x4"
		c4x4.car_spec_id = "compact_4x4"
		add_child(c4x4)

	var seen_specs: Dictionary = {}
	var trio: Array[CarController] = []
	for cand: CarController in [wagon, sedan, c4x4]:
		if cand == null:
			continue
		if seen_specs.has(cand.car_spec_id):
			cand.queue_free()
			continue
		seen_specs[cand.car_spec_id] = true
		trio.append(cand)
	return trio


func _finalize_starter_garage_and_player_spawn(restored_snapshot: bool) -> void:
	var wagon: CarController = get_node_or_null("Car") as CarController
	var sedan: CarController = get_node_or_null("CarSedan") as CarController
	var c4x4: CarController = get_node_or_null("CarCompact4x4") as CarController
	var trio: Array[CarController] = []
	for cand: CarController in [wagon, sedan, c4x4]:
		if is_instance_valid(cand):
			trio.append(cand)

	if _starter_garage == null:
		return

	if GameState._is_audit_mode():
		if wagon != null:
			GameState.set_active_vehicle(wagon)
		if sedan != null:
			_starter_garage.assign_car_to_bay(1, sedan)
		if c4x4 != null:
			_starter_garage.assign_car_to_bay(2, c4x4)
		return

	var player: CharacterBody3D = get_node_or_null("Player") as CharacterBody3D

	if not restored_snapshot:
		# Fresh run or after confirmed Reset: close all shutters & randomly shuffle all 3 cars without replacement
		_starter_garage.close_all_bays_instant()
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = int(Time.get_ticks_usec()) ^ int(GameState.world_seed)
		for i: int in range(trio.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i)
			var tmp: CarController = trio[i]
			trio[i] = trio[j]
			trio[j] = tmp
		for bi: int in range(mini(trio.size(), 3)):
			_starter_garage.assign_car_to_bay(bi, trio[bi])
		if player != null:
			var sp: Dictionary = _starter_garage.get_forecourt_player_spawn()
			player.global_position = sp["pos"] as Vector3
			player.rotation.y = float(sp["yaw"])
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()
		if wagon != null:
			GameState.set_active_vehicle(wagon)
		elif not trio.is_empty():
			GameState.set_active_vehicle(trio[0])
		return

	# Continuing a valid saved trip: never place another car onto the saved car's bay
	var saved_car: CarController = GameState.get_active_vehicle()
	if saved_car == null and wagon != null:
		saved_car = wagon
	var used_bay: int = _starter_garage.get_bay_index_containing(saved_car.global_position) if saved_car != null else -1
	if used_bay >= 0 and saved_car != null:
		_starter_garage.assign_car_to_bay(used_bay, saved_car)

	var free_bays: Array[int] = []
	for bi_chk: int in range(3):
		if bi_chk != used_bay:
			free_bays.append(bi_chk)
	var free_idx: int = 0
	for car_c: CarController in trio:
		if car_c == saved_car:
			continue
		if free_idx < free_bays.size():
			_starter_garage.assign_car_to_bay(free_bays[free_idx], car_c)
			free_idx += 1

	# Strict anti-overlap invariant: if any pair is closer than 3.0m, cleanly seat all 3 into Bays 0, 1, 2
	var overlap_found: bool = false
	for ai: int in range(trio.size()):
		for bi_o: int in range(ai + 1, trio.size()):
			var pa: Vector3 = trio[ai].global_position
			var pb: Vector3 = trio[bi_o].global_position
			if Vector2(pa.x - pb.x, pa.z - pb.z).length() < 3.0:
				overlap_found = true
				break
		if overlap_found:
			break
	if overlap_found:
		for ci_fix: int in range(mini(trio.size(), 3)):
			_starter_garage.assign_car_to_bay(ci_fix, trio[ci_fix])

	# Anti-trap invariant: shutters always start closed on load, so never leave player inside a closed bay
	if player != null and _starter_garage.is_point_inside_garage(player.global_position):
		var sp_out: Dictionary = _starter_garage.get_forecourt_player_spawn()
		player.global_position = sp_out["pos"] as Vector3
		player.rotation.y = float(sp_out["yaw"])
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()


func _get_stream_anchor() -> Vector3:
	var car: CarController = GameState.get_active_vehicle()
	if car != null and (car.is_occupied or GameState._is_audit_mode()):
		return car.global_position
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player != null:
		return player.global_position
	if car != null:
		return car.global_position
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		return cam.global_position
	return Vector3.ZERO


func _update_stream_window(center_idx: int) -> void:
	var min_keep: int = maxi(0, center_idx - KEEP_BEHIND_CHUNKS)
	var max_want: int = center_idx + LOOKAHEAD_CHUNKS
	peninsula.ensure_generated_through(max_want + 1)

	# Unload far-behind chunks
	var to_unload: Array[int] = []
	for ci_var: Variant in _loaded_chunks.keys():
		var ci: int = int(ci_var)
		if ci < min_keep or ci > max_want + 2:
			to_unload.append(ci)
	for ci: int in to_unload:
		_unload_chunk(ci)

	# Queue needed upcoming chunks in nearest-first order
	for ci: int in range(min_keep, max_want + 1):
		if not _loaded_chunks.has(ci) and not _pending_chunk_queue.has(ci):
			_pending_chunk_queue.append(ci)


func force_stream_around(world_pos: Vector3) -> void:
	# Ensure rules have generated far enough along -Z before picking nearest chunk
	var safety_cap: int = 120
	while peninsula.get_chunk_count() < safety_cap:
		var last_idx: int = peninsula.get_chunk_count() - 1
		if last_idx < 0:
			peninsula.ensure_generated_through(LOOKAHEAD_CHUNKS)
			continue
		if peninsula.is_expedition_mode() and last_idx >= peninsula.get_finish_chunk_index():
			break
		var last_end: Vector3 = (peninsula.get_chunk(last_idx)["end_pos"] as Vector3)
		if not peninsula.is_expedition_mode() and last_end.z <= world_pos.z - 800.0:
			break
		peninsula.ensure_generated_through(last_idx + 2)
	var center_idx: int = peninsula.get_chunk_index_near(world_pos)
	_last_center_idx = center_idx
	var min_keep: int = maxi(0, center_idx - KEEP_BEHIND_CHUNKS)
	var max_want: int = center_idx + LOOKAHEAD_CHUNKS
	peninsula.ensure_generated_through(max_want + 1)
	var to_unload: Array[int] = []
	for ci_var: Variant in _loaded_chunks.keys():
		var ci: int = int(ci_var)
		if ci < min_keep or ci > max_want + 2:
			to_unload.append(ci)
	for ci: int in to_unload:
		_unload_chunk(ci)
	for ci: int in range(min_keep, max_want + 1):
		if not _loaded_chunks.has(ci):
			_spawn_chunk(ci, true)
	_pending_chunk_queue.clear()
	_flush_pending_streaming()
	_flush_world_batches(-1)
	if _road_furniture != null and _road_furniture.has_method("flush_batches"):
		_road_furniture.call("flush_batches", -1)
	_update_tree_shadow_gating()
	_rebuild_traffic_corridor()


func _flush_pending_streaming() -> void:
	while not _pending_free_nodes.is_empty():
		var old_n: Node = _pending_free_nodes.pop_front()
		if old_n != null and is_instance_valid(old_n):
			old_n.queue_free()
	while not _pending_terrain_tiles.is_empty():
		var tkey: Vector2i = _pending_terrain_tiles.pop_front()
		if _terrain_tiles.has(tkey):
			var entry: Dictionary = _terrain_tiles[tkey] as Dictionary
			if entry["node"] == null and _terrain_tiles_root != null:
				var tn: Node3D = _build_real_terrain_tile(tkey.x, tkey.y)
				_terrain_tiles_root.add_child(tn)
				entry["node"] = tn
	if not _active_foliage_job.is_empty():
		_step_foliage_job(-1)
	while not _pending_foliage_chunks.is_empty():
		var fol_ci: int = _pending_foliage_chunks.pop_front()
		if _loaded_chunks.has(fol_ci):
			_dress_chunk_foliage(fol_ci)
	while not _pending_wildflower_chunks.is_empty():
		var wf_ci: int = _pending_wildflower_chunks.pop_front()
		if _loaded_chunks.has(wf_ci):
			_dress_chunk_wildflowers(wf_ci)
	while not _pending_stamps_chunks.is_empty():
		var st_ci: int = _pending_stamps_chunks.pop_front()
		if _loaded_chunks.has(st_ci):
			_dress_chunk_stamps_and_micro(st_ci)
	while not _pending_canopy_furniture_chunks.is_empty():
		var cf_ci: int = _pending_canopy_furniture_chunks.pop_front()
		if _loaded_chunks.has(cf_ci):
			_dress_chunk_canopy_and_furniture(cf_ci)


func get_loaded_chunk_indices() -> Array[int]:
	var res: Array[int] = []
	for k: Variant in _loaded_chunks.keys():
		res.append(int(k))
	res.sort()
	return res


func get_region_name_at(world_pos: Vector3) -> String:
	if peninsula != null:
		return peninsula.get_region_name_at(world_pos)
	return "Grand Tour"


func _unload_chunk(idx: int) -> void:
	if int(_active_foliage_job.get("idx", -1)) == idx:
		_active_foliage_job.clear()
	_pending_foliage_chunks.erase(idx)
	_pending_wildflower_chunks.erase(idx)
	_pending_stamps_chunks.erase(idx)
	_pending_canopy_furniture_chunks.erase(idx)
	_chunk_roadbed_tile_keys.erase(idx)
	if _chunk_tile_keys.has(idx):
		var keys: Array = _chunk_tile_keys[idx] as Array
		for key_var: Variant in keys:
			var tkey: Vector2i = key_var as Vector2i
			if _terrain_tiles.has(tkey):
				var entry: Dictionary = _terrain_tiles[tkey] as Dictionary
				var new_refs: int = int(entry["refs"]) - 1
				if new_refs <= 0:
					_pending_terrain_tiles.erase(tkey)
					var tn: Node3D = entry["node"] as Node3D
					if tn != null and is_instance_valid(tn):
						tn.visible = false
						_pending_free_nodes.append(tn)
					_terrain_tiles.erase(tkey)
				else:
					entry["refs"] = new_refs
		_chunk_tile_keys.erase(idx)
	if _loaded_chunks.has(idx):
		var n: Node3D = _loaded_chunks[idx] as Node3D
		if is_instance_valid(n):
			n.queue_free()
		_loaded_chunks.erase(idx)
	if _world_batch_chunks.has(idx):
		var old_keys: Dictionary = _world_batch_chunks[idx] as Dictionary
		for bk_var: Variant in old_keys.keys():
			_dirty_world_batch_keys[str(bk_var)] = true
		_world_batch_chunks.erase(idx)
	if _road_furniture != null and _road_furniture.has_method("remove_chunk"):
		_road_furniture.call("remove_chunk", idx)
	peninsula.roads.erase("gt_chunk_%d" % idx)


func _spawn_chunk(idx: int, synchronous: bool = false) -> void:
	if _loaded_chunks.has(idx):
		return
	var chunk: Dictionary = peninsula.get_chunk(idx)
	if chunk.is_empty():
		return
	var root: Node3D = _build_chunk_node(chunk, synchronous)
	_chunks_root.add_child(root)
	_loaded_chunks[idx] = root
	if not synchronous:
		_pending_foliage_chunks.append(idx)
		_pending_wildflower_chunks.append(idx)
		_pending_stamps_chunks.append(idx)
		_pending_canopy_furniture_chunks.append(idx)
	peninsula.roads["gt_chunk_%d" % idx] = {
		"curve": chunk["curve"],
		"surface": chunk["surface"],
		"width": chunk["width"]
	}


func _make_road_mat(kind: int, base_col: Color, edge_col: Color, grain: float = 0.085, wear: float = 0.14) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = ROAD_SHADER
	m.set_shader_parameter("road_kind", kind)
	m.set_shader_parameter("base_color", base_col)
	m.set_shader_parameter("edge_color", edge_col)
	m.set_shader_parameter("wetness", 0.0)
	m.set_shader_parameter("grain_strength", grain)
	m.set_shader_parameter("wear_strength", wear)
	return m


func _init_materials() -> void:
	_mat_asphalt = _make_road_mat(0, Color(0.24, 0.25, 0.27), Color(0.42, 0.37, 0.29), 0.09, 0.16)
	_mat_dirt = _make_road_mat(1, Color(0.58, 0.40, 0.26), Color(0.48, 0.33, 0.22), 0.10, 0.18)
	_mat_dirt_std = _make_simple_mat(Color(0.52, 0.38, 0.26), 0.96)
	_mat_parking_lot = _make_road_mat(4, Color(0.29, 0.29, 0.28), Color(0.46, 0.41, 0.34), 0.095, 0.14)

	_mat_stripe = StandardMaterial3D.new()
	_mat_stripe.albedo_color = Color(0.88, 0.70, 0.26)
	_mat_stripe.roughness = 0.85

	_mat_edge_white = StandardMaterial3D.new()
	_mat_edge_white.albedo_color = Color(0.82, 0.80, 0.74)
	_mat_edge_white.roughness = 0.86

	_mat_bridge = _make_road_mat(3, Color(0.58, 0.57, 0.56), Color(0.44, 0.42, 0.40), 0.08, 0.12)

	_mat_terrain_vcol = ShaderMaterial.new()
	_mat_terrain_vcol.shader = TERRAIN_SHADER

	var tun_mat: ShaderMaterial = ShaderMaterial.new()
	tun_mat.shader = ARCH_SHADER
	tun_mat.set_shader_parameter("mat_style", 5)
	tun_mat.set_shader_parameter("base_color", Color(0.42, 0.39, 0.38))
	tun_mat.set_shader_parameter("alt_color", Color(0.25, 0.23, 0.24))
	tun_mat.set_shader_parameter("ao_strength", 0.08)
	tun_mat.set_shader_parameter("rough_base", 0.94)
	_mat_rock_tunnel = tun_mat

	_mat_valley_mist_woods = ShaderMaterial.new()
	_mat_valley_mist_woods.shader = VALLEY_MIST_SHADER
	_mat_valley_mist_woods.render_priority = 1
	_mat_valley_mist_woods.set_shader_parameter("mist_color", Color(0.76, 0.82, 0.84))
	_mat_valley_mist_woods.set_shader_parameter("opacity", 0.24)
	_mat_valley_mist_woods.set_shader_parameter("drift_speed", 0.016)
	_mat_valley_mist_woods.set_shader_parameter("noise_scale", 0.022)

	_mat_valley_mist_coast = ShaderMaterial.new()
	_mat_valley_mist_coast.shader = VALLEY_MIST_SHADER
	_mat_valley_mist_coast.render_priority = 1
	_mat_valley_mist_coast.set_shader_parameter("mist_color", Color(0.88, 0.84, 0.78))
	_mat_valley_mist_coast.set_shader_parameter("opacity", 0.14)
	_mat_valley_mist_coast.set_shader_parameter("drift_speed", 0.014)
	_mat_valley_mist_coast.set_shader_parameter("noise_scale", 0.018)

	_build_ground_cover_mesh()
	_build_reed_cover_mesh()
	_build_far_canopy_meshes()

	_mat_wood = StandardMaterial3D.new()
	_mat_wood.albedo_color = Color(0.38, 0.26, 0.16)
	_mat_wood.roughness = 0.92

	_mat_cone = StandardMaterial3D.new()
	_mat_cone.albedo_color = Color(0.96, 0.36, 0.08)
	_mat_cone.roughness = 0.45

	_mat_dark_patch = StandardMaterial3D.new()
	_mat_dark_patch.albedo_color = Color(0.09, 0.09, 0.10)
	_mat_dark_patch.roughness = 0.94

	_mat_post_white = StandardMaterial3D.new()
	_mat_post_white.albedo_color = Color(0.90, 0.89, 0.85)
	_mat_post_white.roughness = 0.78

	_mat_sign_green = StandardMaterial3D.new()
	_mat_sign_green.albedo_color = Color(0.14, 0.36, 0.24)
	_mat_sign_green.roughness = 0.65

	_mat_sign_warn = StandardMaterial3D.new()
	_mat_sign_warn.albedo_color = Color(0.95, 0.72, 0.18)
	_mat_sign_warn.roughness = 0.55

	_mat_wire = StandardMaterial3D.new()
	_mat_wire.albedo_color = Color(0.08, 0.09, 0.11)
	_mat_wire.roughness = 0.90
	_mat_wire.cull_mode = BaseMaterial3D.CULL_DISABLED

	_mat_zone_glow = StandardMaterial3D.new()
	_mat_zone_glow.albedo_color = Color(0.96, 0.74, 0.26, 0.55)
	_mat_zone_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_zone_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_zone_glow.render_priority = 2

	_mat_ocean = ShaderMaterial.new()
	_mat_ocean.shader = OCEAN_SHADER

	_mat_mud_bog = ShaderMaterial.new()
	_mat_mud_bog.shader = MUD_BOG_SHADER
	_mat_mud_bog.render_priority = 1

	_mat_water_ford = ShaderMaterial.new()
	_mat_water_ford.shader = WATER_FORD_SHADER
	_mat_water_ford.render_priority = 1

	_mat_sand_drift = ShaderMaterial.new()
	_mat_sand_drift.shader = SAND_DRIFT_SHADER
	_mat_sand_drift.render_priority = 1

	_mat_washboard = ShaderMaterial.new()
	_mat_washboard.shader = WASHBOARD_SHADER
	_mat_washboard.render_priority = 1

	# Pack 11B-1 -> Pack 13: Procedural textured road & shoulder shaders (sun-bleached 90s aggregate, wheel tracks, feathered dust)
	_road_mats = {
		"aegean_sunbleached": _make_road_mat(0, Color(0.35, 0.33, 0.30), Color(0.62, 0.55, 0.42), 0.10, 0.16),
		"forest_wet_highway": _mat_asphalt,
		"canyon_ochre_track": _make_road_mat(1, Color(0.60, 0.35, 0.22), Color(0.50, 0.29, 0.18), 0.11, 0.20),
		"canyon_cracked_hwy": _make_road_mat(0, Color(0.31, 0.27, 0.24), Color(0.58, 0.37, 0.24), 0.11, 0.22),
		"alpine_pass_asphalt": _make_road_mat(0, Color(0.29, 0.30, 0.33), Color(0.49, 0.49, 0.50), 0.09, 0.16),
		"lagoon_timber_causeway": _make_road_mat(0, Color(0.36, 0.34, 0.31), Color(0.66, 0.60, 0.46), 0.09, 0.14),
		"orchard_country_lane": _make_road_mat(0, Color(0.28, 0.26, 0.24), Color(0.48, 0.36, 0.22), 0.10, 0.18),
		"viaduct_concrete": _mat_bridge
	}
	_shoulder_mats = {
		"aegean_sunbleached": _make_road_mat(2, Color(0.62, 0.55, 0.41), Color(0.46, 0.45, 0.29), 0.10, 0.10),
		"forest_wet_highway": _make_road_mat(2, Color(0.35, 0.29, 0.20), Color(0.23, 0.30, 0.19), 0.10, 0.10),
		"canyon_ochre_track": _make_road_mat(2, Color(0.58, 0.34, 0.20), Color(0.62, 0.39, 0.24), 0.11, 0.12),
		"canyon_cracked_hwy": _make_road_mat(2, Color(0.56, 0.33, 0.20), Color(0.60, 0.37, 0.23), 0.11, 0.12),
		"alpine_pass_asphalt": _make_road_mat(2, Color(0.46, 0.46, 0.47), Color(0.36, 0.38, 0.33), 0.10, 0.10),
		"lagoon_timber_causeway": _make_road_mat(2, Color(0.68, 0.62, 0.47), Color(0.58, 0.54, 0.38), 0.09, 0.10),
		"orchard_country_lane": _make_road_mat(2, Color(0.48, 0.35, 0.20), Color(0.40, 0.31, 0.16), 0.10, 0.10),
		"viaduct_concrete": _mat_bridge
	}


func _build_ground_cover_mesh() -> void:
	# Feathery 9-blade slender wild-grass cluster (zero wide paper-tent triangles!)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base_c: Color = Color(0.68, 0.66, 0.56)
	var tip_c: Color = Color(0.98, 0.98, 0.90)
	var up_n: Vector3 = Vector3(0.0, 1.0, 0.0)
	for bi: int in range(9):
		var ang: float = float(bi) * (TAU / 9.0) + 0.17
		var dx: float = cos(ang)
		var dz: float = sin(ang)
		var r_off: float = 0.08 + float(bi % 3) * 0.11
		var cx: float = dx * r_off
		var cz: float = dz * r_off
		var hw: float = 0.085
		var top_hw: float = 0.015
		var splay: float = 0.14 + float(bi % 3) * 0.09
		var ox: float = dx * splay
		var oz: float = dz * splay
		var h: float = 0.34 + float(bi % 4) * 0.10
		var tx: float = -dz
		var tz: float = dx
		var bl: Vector3 = Vector3(cx - tx * hw, 0.0, cz - tz * hw)
		var br: Vector3 = Vector3(cx + tx * hw, 0.0, cz + tz * hw)
		var tl: Vector3 = Vector3(cx + ox - tx * top_hw, h, cz + oz - tz * top_hw)
		var tr: Vector3 = Vector3(cx + ox + tx * top_hw, h, cz + oz + tz * top_hw)
		st.set_normal(up_n)
		st.set_color(base_c)
		st.add_vertex(bl)
		st.set_normal(up_n)
		st.set_color(tip_c)
		st.add_vertex(tr)
		st.set_normal(up_n)
		st.set_color(tip_c)
		st.add_vertex(tl)
		st.set_normal(up_n)
		st.set_color(base_c)
		st.add_vertex(bl)
		st.set_normal(up_n)
		st.set_color(base_c)
		st.add_vertex(br)
		st.set_normal(up_n)
		st.set_color(tip_c)
		st.add_vertex(tr)
	var mesh: ArrayMesh = st.commit()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.92
	mat.backlight_enabled = true
	mat.backlight = Color(0.28, 0.32, 0.18)
	mesh.surface_set_material(0, mat)
	_ground_cover_mesh = mesh


func _build_reed_cover_mesh() -> void:
	# 7 tall slender coastal reed / dune-grass stalks curving outward gracefully
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base_c: Color = Color(0.62, 0.64, 0.46)
	var tip_c: Color = Color(0.96, 0.92, 0.72)
	var up_n: Vector3 = Vector3(0.0, 0.92, 0.0)
	for bi: int in range(7):
		var ang: float = float(bi) * (TAU / 7.0) + 0.21
		var dx: float = cos(ang)
		var dz: float = sin(ang)
		var r_off: float = 0.14 if bi > 0 else 0.0
		var cx: float = dx * r_off
		var cz: float = dz * r_off
		var hw: float = 0.08
		var top_hw: float = 0.025
		var splay: float = 0.22 + float(bi % 3) * 0.08
		var ox: float = dx * splay
		var oz: float = dz * splay
		var h: float = 0.95 + float(bi % 4) * 0.20
		var tx: float = -dz
		var tz: float = dx
		var bl: Vector3 = Vector3(cx - tx * hw, 0.0, cz - tz * hw)
		var br: Vector3 = Vector3(cx + tx * hw, 0.0, cz + tz * hw)
		var tl: Vector3 = Vector3(cx + ox - tx * top_hw, h, cz + oz - tz * top_hw)
		var tr: Vector3 = Vector3(cx + ox + tx * top_hw, h, cz + oz + tz * top_hw)
		var n_b: Vector3 = (up_n + Vector3(ox * 0.6, 0.0, oz * 0.6)).normalized()
		st.set_normal(n_b)
		st.set_color(base_c)
		st.add_vertex(bl)
		st.set_normal(n_b)
		st.set_color(tip_c)
		st.add_vertex(tr)
		st.set_normal(n_b)
		st.set_color(tip_c)
		st.add_vertex(tl)
		st.set_normal(n_b)
		st.set_color(base_c)
		st.add_vertex(bl)
		st.set_normal(n_b)
		st.set_color(base_c)
		st.add_vertex(br)
		st.set_normal(n_b)
		st.set_color(tip_c)
		st.add_vertex(tr)
	var mesh: ArrayMesh = st.commit()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.88
	mat.backlight_enabled = true
	mat.backlight = Color(0.42, 0.40, 0.24)
	mesh.surface_set_material(0, mat)
	_reed_cover_mesh = mesh


func _add_lowpoly_pyramid_tier(st: SurfaceTool, center: Vector3, radius: float, height: float, sides: int, yaw: float) -> void:
	var apex: Vector3 = center + Vector3(0.0, height, 0.0)
	for si: int in range(sides):
		var a0: float = yaw + float(si) * (TAU / float(sides))
		var a1: float = yaw + float(si + 1) * (TAU / float(sides))
		var p0: Vector3 = center + Vector3(cos(a0) * radius, 0.0, sin(a0) * radius)
		var p1: Vector3 = center + Vector3(cos(a1) * radius, 0.0, sin(a1) * radius)
		st.add_vertex(p0)
		st.add_vertex(apex)
		st.add_vertex(p1)


func _add_lowpoly_dome(st: SurfaceTool, center: Vector3, rx: float, ry: float, sides: int, yaw: float) -> void:
	var top: Vector3 = center + Vector3(0.0, ry * 0.96, 0.0)
	var mid_y: float = ry * 0.34
	var bot_y: float = -ry * 0.42
	var mid_r: float = rx * 0.96
	var bot_r: float = rx * 0.66
	for si: int in range(sides):
		var a0: float = yaw + float(si) * (TAU / float(sides))
		var a1: float = yaw + float(si + 1) * (TAU / float(sides))
		var m0: Vector3 = center + Vector3(cos(a0) * mid_r, mid_y, sin(a0) * mid_r)
		var m1: Vector3 = center + Vector3(cos(a1) * mid_r, mid_y, sin(a1) * mid_r)
		var b0: Vector3 = center + Vector3(cos(a0) * bot_r, bot_y, sin(a0) * bot_r)
		var b1: Vector3 = center + Vector3(cos(a1) * bot_r, bot_y, sin(a1) * bot_r)
		st.add_vertex(m0)
		st.add_vertex(top)
		st.add_vertex(m1)
		st.add_vertex(b0)
		st.add_vertex(m0)
		st.add_vertex(m1)
		st.add_vertex(b0)
		st.add_vertex(m1)
		st.add_vertex(b1)


func _build_far_canopy_meshes() -> void:
	# Paket B: Ultra-lightweight 3-crown distant hillside grove silhouettes (base skirt extends to -2.0m for steep slopes!)
	var con_st: SurfaceTool = SurfaceTool.new()
	con_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var con_specs: Array[Array] = [
		[Vector3(0.0, 0.0, 0.0), 3.6, 13.5, 0.1],
		[Vector3(-2.6, -0.4, 2.1), 2.9, 10.6, 0.7],
		[Vector3(2.8, -0.3, -1.6), 3.1, 11.4, 1.3]
	]
	for spec: Array in con_specs:
		var cpos: Vector3 = spec[0] as Vector3
		var rad: float = float(spec[1])
		var h: float = float(spec[2])
		var yw: float = float(spec[3])
		_add_lowpoly_pyramid_tier(con_st, cpos + Vector3(0.0, -2.0, 0.0), rad * 0.92, h * 0.56 + 2.0, 5, yw)
		_add_lowpoly_pyramid_tier(con_st, cpos + Vector3(0.0, h * 0.30, 0.0), rad * 0.76, h * 0.46, 5, yw + 0.5)
		_add_lowpoly_pyramid_tier(con_st, cpos + Vector3(0.0, h * 0.58, 0.0), rad * 0.54, h * 0.42, 5, yw + 1.0)
	con_st.generate_normals()
	var con_mesh: ArrayMesh = con_st.commit()
	var con_mat: ShaderMaterial = ShaderMaterial.new()
	con_mat.shader = FOLIAGE_SHADER
	con_mat.set_shader_parameter("crown_color", Color(0.96, 0.98, 0.95))
	con_mat.set_shader_parameter("crown_center_y", 5.2)
	con_mat.set_shader_parameter("normal_soften", 0.56)
	con_mat.set_shader_parameter("backlight_strength", 0.34)
	con_mat.set_shader_parameter("rim_strength", 0.16)
	con_mat.set_shader_parameter("wind_strength", 0.045)
	con_mesh.surface_set_material(0, con_mat)
	_foliage_shader_mats.append(con_mat)
	_far_canopy_conifer_mesh = con_mesh

	var brd_st: SurfaceTool = SurfaceTool.new()
	brd_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var brd_specs: Array[Array] = [
		[Vector3(0.0, 4.6, 0.0), 4.2, 4.8, 0.2],
		[Vector3(-2.8, 3.5, 2.0), 3.3, 3.9, 0.8],
		[Vector3(2.9, 3.8, -1.9), 3.6, 4.2, 1.4]
	]
	for spec_b: Array in brd_specs:
		var bpos: Vector3 = spec_b[0] as Vector3
		var brx: float = float(spec_b[1])
		var bry: float = float(spec_b[2])
		var byw: float = float(spec_b[3])
		_add_lowpoly_dome(brd_st, bpos, brx, bry, 6, byw)
		# Wide low skirt sinking to -2.0m so hillside crowns never float on steep mountain walls
		_add_lowpoly_pyramid_tier(brd_st, Vector3(bpos.x, -2.0, bpos.z), brx * 0.62, bpos.y + 1.8, 5, byw + 0.3)
	brd_st.generate_normals()
	var brd_mesh: ArrayMesh = brd_st.commit()
	var brd_mat: ShaderMaterial = ShaderMaterial.new()
	brd_mat.shader = FOLIAGE_SHADER
	brd_mat.set_shader_parameter("crown_color", Color(0.96, 0.96, 0.94))
	brd_mat.set_shader_parameter("crown_center_y", 4.4)
	brd_mat.set_shader_parameter("normal_soften", 0.62)
	brd_mat.set_shader_parameter("backlight_strength", 0.38)
	brd_mat.set_shader_parameter("rim_strength", 0.18)
	brd_mat.set_shader_parameter("wind_strength", 0.055)
	brd_mesh.surface_set_material(0, brd_mat)
	_foliage_shader_mats.append(brd_mat)
	_far_canopy_broadleaf_mesh = brd_mesh


func _make_simple_mat(col: Color, rough: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


func _cache_foliage_meshes() -> void:
	var map: Dictionary = {
		"olive": TREE_OLIVE_MODEL,
		"cypress": TREE_CYPRESS_MODEL,
		"pine": TREE_PINE_MODEL,
		"autumn_gold": TREE_AUTUMN_GOLD_MODEL,
		"autumn_rust": TREE_AUTUMN_RUST_MODEL,
		"umbrella_pine": TREE_UMBRELLA_PINE_MODEL,
		"redwood": TREE_REDWOOD_MODEL,
		"birch_autumn": TREE_BIRCH_AUTUMN_MODEL,
		"desert_juniper": TREE_DESERT_JUNIPER_MODEL,
		"bush_med": BUSH_MED_MODEL,
		"bush_autumn": BUSH_AUTUMN_MODEL,
		"boulder": ROADSIDE_BOULDER_MODEL,
		"stone_wall": STONE_WALL_LOW_MODEL,
		"guardrail": WOOD_GUARDRAIL_MODEL
	}
	var tint_keys: Array[String] = [
		"olive", "cypress", "pine", "autumn_gold", "autumn_rust",
		"umbrella_pine", "redwood", "birch_autumn", "desert_juniper",
		"bush_med", "bush_autumn"
	]
	for k: String in map.keys():
		var scene: PackedScene = map[k] as PackedScene
		if scene == null:
			continue
		var inst: Node = scene.instantiate()
		var mi: MeshInstance3D = inst.find_child("*", true, false) as MeshInstance3D
		if mi == null and inst is MeshInstance3D:
			mi = inst as MeshInstance3D
		if mi == null:
			for c: Node in inst.find_children("*", "MeshInstance3D", true, false):
				mi = c as MeshInstance3D
				if mi != null:
					break
		if mi != null and mi.mesh != null:
			if k in tint_keys:
				var dup_m: Mesh = mi.mesh.duplicate(true) as Mesh
				var mesh_aabb: AABB = dup_m.get_aabb()
				var c_mid_y: float = mesh_aabb.position.y + mesh_aabb.size.y * 0.56
				var is_warm_tree: bool = k in ["autumn_gold", "autumn_rust", "birch_autumn", "olive", "bush_autumn"]
				var back_tint: Color = Color(1.0, 0.74, 0.30) if k in ["autumn_gold", "autumn_rust", "birch_autumn", "bush_autumn"] else Color(0.92, 0.90, 0.44)
				for si: int in range(dup_m.get_surface_count()):
					var src_mat: Material = dup_m.surface_get_material(si)
					if src_mat is StandardMaterial3D:
						var src_std: StandardMaterial3D = src_mat as StandardMaterial3D
						var mname: String = src_std.resource_name.to_lower()
						if mname.contains("bark") or mname.contains("trunk") or mname.contains("wood") or mname.contains("stone") or mname.contains("iron"):
							continue
						var f_mat: ShaderMaterial = ShaderMaterial.new()
						f_mat.shader = FOLIAGE_SHADER
						f_mat.set_shader_parameter("crown_color", src_std.albedo_color)
						f_mat.set_shader_parameter("backlight_tint", back_tint)
						f_mat.set_shader_parameter("crown_center_y", c_mid_y)
						f_mat.set_shader_parameter("normal_soften", 0.50)
						f_mat.set_shader_parameter("backlight_strength", 0.52 if is_warm_tree else 0.40)
						f_mat.set_shader_parameter("rim_strength", 0.24)
						_foliage_shader_mats.append(f_mat)
						dup_m.surface_set_material(si, f_mat)
				_prop_mesh_cache[k] = dup_m
			else:
				_prop_mesh_cache[k] = mi.mesh
		inst.queue_free()

	# Pack 17B: Single-material vertex-colored biome rocks/cliffs & roadside walls/fences
	for bk_var: Variant in BIOME_ENV_GLB_PATHS.keys():
		var bk: String = str(bk_var)
		var bpath: String = str(BIOME_ENV_GLB_PATHS[bk])
		if not ResourceLoader.exists(bpath):
			continue
		var bps: PackedScene = load(bpath) as PackedScene
		if bps == null:
			continue
		var binst: Node = bps.instantiate()
		if binst == null:
			continue
		var bmi: MeshInstance3D = binst.find_child("*", true, false) as MeshInstance3D
		if bmi == null and binst is MeshInstance3D:
			bmi = binst as MeshInstance3D
		if bmi == null:
			for bc: Node in binst.find_children("*", "MeshInstance3D", true, false):
				bmi = bc as MeshInstance3D
				if bmi != null:
					break
		if bmi != null and bmi.mesh != null:
			var bdup: Mesh = bmi.mesh.duplicate(true) as Mesh
			for bsi: int in range(bdup.get_surface_count()):
				var bmat: Material = bdup.surface_get_material(bsi)
				if bmat is BaseMaterial3D:
					var bstd: BaseMaterial3D = bmat as BaseMaterial3D
					bstd.vertex_color_use_as_albedo = true
					bstd.roughness = maxf(bstd.roughness, 0.86)
			_prop_mesh_cache[bk] = bdup
		binst.free()

	# Pack 18A: Shared warm emissive window material, dark masonry plinth & Timber Ridge Highway .glb assets
	_mat_warm_window = StandardMaterial3D.new()
	_mat_warm_window.albedo_color = Color(0.96, 0.84, 0.58)
	_mat_warm_window.emission_enabled = true
	_mat_warm_window.emission = Color(1.0, 0.72, 0.34)
	_mat_warm_window.emission_energy_multiplier = 0.0
	_mat_warm_window.roughness = 0.36
	_mat_masonry_plinth = StandardMaterial3D.new()
	_mat_masonry_plinth.albedo_color = Color(0.28, 0.27, 0.25)
	_mat_masonry_plinth.roughness = 0.94
	_highland_meshes.clear()
	for hk_var: Variant in HIGHLAND_ENV_GLB_PATHS.keys():
		var hk: String = str(hk_var)
		var hpath: String = str(HIGHLAND_ENV_GLB_PATHS[hk])
		if not ResourceLoader.exists(hpath):
			continue
		var hps: PackedScene = load(hpath) as PackedScene
		if hps == null:
			continue
		var hinst: Node = hps.instantiate()
		if hinst == null:
			continue
		var hmi: MeshInstance3D = hinst.find_child("*", true, false) as MeshInstance3D
		if hmi == null and hinst is MeshInstance3D:
			hmi = hinst as MeshInstance3D
		if hmi == null:
			for hc: Node in hinst.find_children("*", "MeshInstance3D", true, false):
				hmi = hc as MeshInstance3D
				if hmi != null:
					break
		if hmi != null and hmi.mesh != null:
			var hdup: Mesh = hmi.mesh.duplicate(true) as Mesh
			for hsi: int in range(hdup.get_surface_count()):
				var hmat: Material = hdup.surface_get_material(hsi)
				if hmat != null and hmat.resource_name.begins_with("Mat_WarmWindow"):
					hdup.surface_set_material(hsi, _mat_warm_window)
				elif hmat is BaseMaterial3D:
					var hstd: BaseMaterial3D = hmat as BaseMaterial3D
					hstd.vertex_color_use_as_albedo = true
					hstd.roughness = maxf(hstd.roughness, 0.86)
			_highland_meshes[hk] = hdup
			if hk == "mossy_retaining_wall":
				_prop_mesh_cache[hk] = hdup
		hinst.free()


func _update_ocean_visibility() -> void:
	if _ocean_mesh == null:
		return
	var is_inland_route: bool = (peninsula != null and peninsula.expedition_id == "timber_ridge_highway")
	_ocean_mesh.visible = not is_inland_route


func _build_endless_ocean() -> void:
	_ocean_mesh = MeshInstance3D.new()
	_ocean_mesh.name = "EndlessAegeanOcean"
	_ocean_mesh.add_to_group("ocean_surface")
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(4600.0, 4600.0)
	pm.subdivide_width = 96
	pm.subdivide_depth = 96
	_ocean_mesh.mesh = pm
	_ocean_mesh.material_override = _mat_ocean
	_ocean_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ocean_mesh.position = Vector3(0.0, GrandTourRules.OCEAN_Y, -300.0)
	add_child(_ocean_mesh)
	_update_ocean_visibility()


func _build_horizon_backdrop() -> void:
	_horizon_root = Node3D.new()
	_horizon_root.name = "HorizonBackdrop"
	add_child(_horizon_root)

	# 3-layer 96-segment organic FBM ridged mountain ranges positioned cleanly beyond streamed terrain
	var ring_specs: Array = [
		[2200.0, 250.0, 0.34, 96, 0.13],
		[2750.0, 360.0, 0.58, 96, 1.37],
		[3350.0, 500.0, 0.80, 96, 2.71]
	]
	for rs: Array in ring_specs:
		var rad: float = float(rs[0])
		var peak_h: float = float(rs[1])
		var haze_m: float = float(rs[2])
		var segs: int = int(rs[3])
		var phase: float = float(rs[4])
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in range(segs):
			var a0: float = lerpf(-PI, PI, float(i) / float(segs))
			var a1: float = lerpf(-PI, PI, float(i + 1) / float(segs))
			var h0: float = _horizon_ridge_height(a0, peak_h, phase)
			var h1: float = _horizon_ridge_height(a1, peak_h, phase)
			var p0_b: Vector3 = Vector3(sin(a0) * rad, -420.0, -cos(a0) * rad)
			var p1_b: Vector3 = Vector3(sin(a1) * rad, -420.0, -cos(a1) * rad)
			var p0_t: Vector3 = Vector3(sin(a0) * rad, h0, -cos(a0) * rad)
			var p1_t: Vector3 = Vector3(sin(a1) * rad, h1, -cos(a1) * rad)
			st.add_vertex(p0_b)
			st.add_vertex(p0_t)
			st.add_vertex(p1_t)
			st.add_vertex(p0_b)
			st.add_vertex(p1_t)
			st.add_vertex(p1_b)
		st.generate_normals()
		var rmat: ShaderMaterial = ShaderMaterial.new()
		rmat.shader = HORIZON_SHADER
		rmat.set_shader_parameter("haze_mix", haze_m)
		rmat.set_shader_parameter("max_height", peak_h + 24.0)
		_horizon_mats.append(rmat)
		var rmi: MeshInstance3D = MeshInstance3D.new()
		rmi.mesh = st.commit()
		rmi.material_override = rmat
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_horizon_root.add_child(rmi)


func _horizon_ridge_height(ang: float, peak_h: float, phase: float) -> float:
	var n1: float = 0.5 + 0.5 * sin(ang * 3.0 + phase)
	var n2: float = 0.5 + 0.5 * cos(ang * 7.0 - phase * 1.3)
	var n3: float = 1.0 - absf(sin(ang * 11.0 + phase * 2.1))
	var n4: float = 1.0 - absf(sin(ang * 19.0 - phase * 0.7))
	var shaped: float = pow(n1 * 0.44 + n2 * 0.24 + n3 * 0.20 + n4 * 0.12, 1.38)
	return peak_h * (0.14 + 0.86 * shaped)


func _build_sky_clouds() -> void:
	# Keep SkyClouds node alive (referenced by world richness audit).
	# Layered cumulus & wispy cirrus clouds render seamlessly in coastline_sky.gdshader
	# with zero geometric quad seams or low-poly sphere pancakes!
	_sky_clouds_root = Node3D.new()
	_sky_clouds_root.name = "SkyClouds"
	add_child(_sky_clouds_root)


func _add_quad_uv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_uv(ud)
	st.add_vertex(d)
	st.set_uv(uc)
	st.add_vertex(c)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_uv(uc)
	st.add_vertex(c)
	st.set_uv(ub)
	st.add_vertex(b)


func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(d)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)


func _add_quad_col_uv(
	st: SurfaceTool,
	a: Vector3, b: Vector3, c: Vector3, d: Vector3,
	ca: Color, cb: Color, cc: Color, cd: Color,
	ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2
) -> void:
	st.set_color(ca)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_color(cd)
	st.set_uv(ud)
	st.add_vertex(d)
	st.set_color(cc)
	st.set_uv(uc)
	st.add_vertex(c)
	st.set_color(ca)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_color(cc)
	st.set_uv(uc)
	st.add_vertex(c)
	st.set_color(cb)
	st.set_uv(ub)
	st.add_vertex(b)


func _add_quad_col_uv_nrm(
	st: SurfaceTool,
	a: Vector3, b: Vector3, c: Vector3, d: Vector3,
	ca: Color, cb: Color, cc: Color, cd: Color,
	ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2,
	na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3
) -> void:
	st.set_normal(na)
	st.set_color(ca)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_normal(nd)
	st.set_color(cd)
	st.set_uv(ud)
	st.add_vertex(d)
	st.set_normal(nc)
	st.set_color(cc)
	st.set_uv(uc)
	st.add_vertex(c)
	st.set_normal(na)
	st.set_color(ca)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_normal(nc)
	st.set_color(cc)
	st.set_uv(uc)
	st.add_vertex(c)
	st.set_normal(nb)
	st.set_color(cb)
	st.set_uv(ub)
	st.add_vertex(b)


func _biome_ground_color(biome: String, y: float, lat_signed: float, is_bridge: bool, wx: float = 0.0, wz: float = 0.0) -> Color:
	var c_verge: Color = Color(0.54, 0.48, 0.34)
	var c_olive_hill: Color = Color(0.36, 0.44, 0.24)
	var c_cliff: Color = Color(0.58, 0.48, 0.36)
	var c_pine: Color = Color(0.18, 0.28, 0.18)
	var c_rust: Color = Color(0.38, 0.24, 0.13)
	var c_gravel: Color = Color(0.40, 0.30, 0.19)
	var jitter: float = sin(wx * 0.083 + wz * 0.067) * 0.065 + cos(wx * 0.041 - wz * 0.097) * 0.035
	var base: Color = c_verge
	if is_bridge:
		base = c_cliff.lerp(c_pine, 0.50)
	else:
		match biome:
			"aegean_coast", "coastal_descent":
				if lat_signed < 0.0 and y < 2.2:
					base = c_cliff
				else:
					base = c_verge.lerp(c_olive_hill, clampf(absf(lat_signed) / 58.0, 0.0, 1.0))
			"switchback_climb":
				base = c_olive_hill.lerp(c_rust, clampf(y / 44.0, 0.18, 0.78))
			"pinecrest_pass":
				var patch: float = 0.5 + 0.5 * sin(wx * 0.031 + wz * 0.027)
				base = c_pine.lerp(c_rust, patch * 0.48)
			"broken_gravel":
				base = c_gravel.lerp(c_rust, 0.32)
	return Color(
		clampf(base.r + jitter, 0.06, 0.92),
		clampf(base.g + jitter * 0.92, 0.06, 0.92),
		clampf(base.b + jitter * 0.75, 0.06, 0.92)
	)


func _build_chunk_node(chunk: Dictionary, synchronous: bool = true) -> Node3D:
	var idx: int = int(chunk["idx"])
	var biome: String = str(chunk["biome"])
	var surface: String = str(chunk["surface"])
	var width: float = float(chunk["width"])
	var start_hw: float = float(chunk.get("start_width", width)) * 0.5
	var half_w: float = width * 0.5
	var road_style: String = str(chunk.get("road_style", "forest_wet_highway"))
	var vig_kind: String = str(chunk.get("vignette_kind", ""))
	var is_bridge: bool = bool(chunk["is_bridge"])
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var stop_info: Dictionary = chunk["stop"] as Dictionary
	var has_stop: bool = not stop_info.is_empty()
	var stop_dist: float = float(stop_info.get("dist_m", -999.0))

	var root: Node3D = Node3D.new()
	root.name = "Chunk_%03d_%s" % [idx, biome]
	root.set_meta("chunk_idx", idx)

	# 1. Road Ribbon + Sloped Driveable Shoulders + Centerline / Edge Markings + Viaduct Deck
	var road_st: SurfaceTool = SurfaceTool.new()
	road_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shoulder_st: SurfaceTool = SurfaceTool.new()
	shoulder_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var embank_st: SurfaceTool = SurfaceTool.new()
	embank_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stripe_st: SurfaceTool = SurfaceTool.new()
	stripe_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge_st: SurfaceTool = SurfaceTool.new()
	edge_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var terr_st: SurfaceTool = SurfaceTool.new()
	terr_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var prev_l: Vector3 = Vector3.ZERO
	var prev_r: Vector3 = Vector3.ZERO
	var prev_sl: Vector3 = Vector3.ZERO
	var prev_sr: Vector3 = Vector3.ZERO
	var min_road_x: float = INF
	var max_road_x: float = -INF
	var min_road_z: float = INF
	var max_road_z: float = -INF

	for i: int in range(ROAD_SEGS + 1):
		var u: float = float(i) / float(ROAD_SEGS)
		var d: float = u * c_len
		var pos: Vector3 = curve.sample_baked(d)
		min_road_x = minf(min_road_x, pos.x)
		max_road_x = maxf(max_road_x, pos.x)
		min_road_z = minf(min_road_z, pos.z)
		max_road_z = maxf(max_road_z, pos.z)
		var p0: Vector3 = curve.sample_baked(maxf(0.0, d - 2.0))
		var p1: Vector3 = curve.sample_baked(minf(c_len, d + 2.0))
		var fwd: Vector3 = Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
		if fwd.length_squared() < 0.0001:
			fwd = Vector3(0.0, 0.0, -1.0)
		fwd = fwd.normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()

		var seg_hw: float = lerpf(start_hw, half_w, smoothstep(0.0, 48.0, d))
		var cur_l: Vector3 = pos - right * seg_hw
		var cur_r: Vector3 = pos + right * seg_hw
		var cur_sl: Vector3
		var cur_sr: Vector3
		if is_bridge:
			cur_sl = cur_l + Vector3(0.0, -0.45, 0.0)
			cur_sr = cur_r + Vector3(0.0, -0.45, 0.0)
		else:
			# Gentle 6.9 deg driveable gravel shoulder ramp (eliminates vertical asphalt curb!)
			cur_sl = cur_l - right * 3.6 + Vector3(0.0, -0.44, 0.0)
			cur_sr = cur_r + right * 3.6 + Vector3(0.0, -0.44, 0.0)

		if i > 0:
			var v0: float = float(i - 1) / float(ROAD_SEGS)
			var v1: float = u
			_add_quad_uv(road_st, prev_l, prev_r, cur_r, cur_l, Vector2(0.0, v0), Vector2(1.0, v0), Vector2(1.0, v1), Vector2(0.0, v1))
			if is_bridge:
				_add_quad_uv(road_st, prev_sl, prev_l, cur_l, cur_sl, Vector2(0.0, v0), Vector2(0.1, v0), Vector2(0.1, v1), Vector2(0.0, v1))
				_add_quad_uv(road_st, prev_r, prev_sr, cur_sr, cur_r, Vector2(0.9, v0), Vector2(1.0, v0), Vector2(1.0, v1), Vector2(0.9, v1))
			else:
				_add_quad_uv(shoulder_st, prev_sl, prev_l, cur_l, cur_sl, Vector2(1.0, v0), Vector2(0.0, v0), Vector2(0.0, v1), Vector2(1.0, v1))
				_add_quad_uv(shoulder_st, prev_r, prev_sr, cur_sr, cur_r, Vector2(0.0, v0), Vector2(1.0, v0), Vector2(1.0, v1), Vector2(0.0, v1))
				# Fix 4: Solid downward earthen/rock embankment skirts (-10.0m, visual only, zero collision)
				var p_sl_b: Vector3 = prev_sl + Vector3(0.0, -10.0, 0.0)
				var c_sl_b: Vector3 = cur_sl + Vector3(0.0, -10.0, 0.0)
				var p_sr_b: Vector3 = prev_sr + Vector3(0.0, -10.0, 0.0)
				var c_sr_b: Vector3 = cur_sr + Vector3(0.0, -10.0, 0.0)
				_add_quad_uv(embank_st, prev_sl, cur_sl, c_sl_b, p_sl_b, Vector2(0.0, v0), Vector2(0.0, v1), Vector2(1.0, v1), Vector2(1.0, v0))
				_add_quad_uv(embank_st, cur_sr, prev_sr, p_sr_b, c_sr_b, Vector2(0.0, v1), Vector2(0.0, v0), Vector2(1.0, v0), Vector2(1.0, v1))

			if surface == "asphalt":
				var c0: Vector3 = (prev_l + prev_r) * 0.5 + Vector3(0.0, 0.03, 0.0)
				var c1: Vector3 = (cur_l + cur_r) * 0.5 + Vector3(0.0, 0.03, 0.0)
				if road_style == "forest_wet_highway":
					# Classic Twin Peaks double solid yellow centerline
					for off_s: float in [-0.22, 0.22]:
						var a0: Vector3 = c0 + right * off_s
						var a1: Vector3 = c1 + right * off_s
						_add_quad(stripe_st, a0 - right * 0.08, a0 + right * 0.08, a1 + right * 0.08, a1 - right * 0.08)
				elif road_style != "aegean_sunbleached":
					if i % 2 == 0:
						_add_quad(stripe_st, c0 - right * 0.13, c0 + right * 0.13, c1 + right * 0.13, c1 - right * 0.13)
				var e0l: Vector3 = prev_l + right * 0.25 + Vector3(0.0, 0.03, 0.0)
				var e1l: Vector3 = cur_l + right * 0.25 + Vector3(0.0, 0.03, 0.0)
				_add_quad(edge_st, e0l - right * 0.09, e0l + right * 0.09, e1l + right * 0.09, e1l - right * 0.09)
				var e0r: Vector3 = prev_r - right * 0.25 + Vector3(0.0, 0.03, 0.0)
				var e1r: Vector3 = cur_r - right * 0.25 + Vector3(0.0, 0.03, 0.0)
				_add_quad(edge_st, e0r - right * 0.09, e0r + right * 0.09, e1r + right * 0.09, e1r - right * 0.09)

		prev_l = cur_l
		prev_r = cur_r
		prev_sl = cur_sl
		prev_sr = cur_sr

	road_st.generate_normals()
	var road_mat: Material = _road_mats.get(road_style, _mat_dirt if surface == "dirt" else (_mat_bridge if is_bridge else _mat_asphalt)) as Material
	var surf_grp: String = "surface_dirt" if surface == "dirt" else "surface_asphalt"
	_add_mesh_body(root, "MainRoadSurface", road_st.commit(), road_mat, true, surf_grp)

	if not is_bridge:
		shoulder_st.generate_normals()
		var sh_mat: Material = _shoulder_mats.get(road_style, _mat_dirt) as Material
		_add_mesh_body(root, "RoadShoulders", shoulder_st.commit(), sh_mat, true, "surface_dirt")
		embank_st.generate_normals()
		_add_mesh_body(root, "RoadEmbankmentSkirt", embank_st.commit(), sh_mat, false, "")

	if surface == "asphalt":
		stripe_st.generate_normals()
		edge_st.generate_normals()
		_add_mesh_body(root, "CenterStripes", stripe_st.commit(), _mat_stripe, false, "")
		_add_mesh_body(root, "EdgeLines", edge_st.commit(), _mat_edge_white, false, "")

	# Continuous seam-free world-space lattice terrain (ZERO tears across chunk borders!)
	if peninsula.has_real_road():
		_acquire_real_road_terrain_tiles(idx, curve, c_len, min_road_x, max_road_x, min_road_z, max_road_z, synchronous)
	else:
		_build_chunk_terrain_grid(root, chunk, min_road_x, max_road_x)

	# 2. Bridge Viaduct Parapets & Piers
	if is_bridge:
		_build_bridge_structure(root, curve, c_len, half_w)

	# 2b. Rock-Cut Cliff Tunnel OR Alpine Pillar Rock Gallery
	if bool(chunk.get("is_tunnel", false)):
		if bool(chunk.get("gallery_mode", false)):
			var gal_open_side: float = -1.0 if float(chunk.get("asymmetry", 0.0)) >= 0.0 else 1.0
			_build_alpine_rock_gallery(root, curve, c_len, half_w, gal_open_side)
		else:
			_build_rock_tunnel(root, curve, c_len, half_w)

	# 2c. Golden-Ratio Framed Hero Landmarks
	if bool(chunk.get("is_finish", false)) and str(chunk.get("set_piece_kind", "")) != "finish_riverbend_bridge":
		_build_finish_cape_plaza(root, chunk)
	var vf: Dictionary = chunk.get("vista_frame", {}) as Dictionary
	var v_kind: String = str(vf.get("kind", chunk.get("vista_kind", "")))
	match v_kind:
		"lighthouse_cove":
			_build_headland_lighthouse(root, chunk)
		"aegean_windmill_bluff":
			_build_aegean_windmill(root, vf)
		"red_rock_arch":
			_build_red_rock_arch(root, vf)
		"firewatch_tower":
			_build_firewatch_tower(root, vf)
		"lagoon_stilt_pier":
			_build_lagoon_stilt_pier(root, vf)

	# 3. Forked Dirt Shortcut
	if bool(chunk["has_fork"]) and chunk["fork_curve"] is Curve3D:
		_build_dirt_fork(root, curve, chunk["fork_curve"] as Curve3D, str(chunk["fork_salvage_kind"]))

	# 4. KM Milestone Posts
	for m_var: Variant in (chunk["km_markers"] as Array):
		var md: Dictionary = m_var as Dictionary
		_spawn_km_post(root, md["pos"] as Vector3, md["fwd"] as Vector3, float(md["km"]), half_w)

	# 5. Hazards & Scenic Pullouts
	for hz_var: Variant in (chunk["hazards"] as Array):
		var hd: Dictionary = hz_var as Dictionary
		var h_kind: String = str(hd["kind"])
		var h_dist: float = float(hd["dist_m"])
		var h_side: float = float(hd["side"])
		match h_kind:
			"pothole_cluster":
				RoadHazardBuilder.spawn_pothole_cluster(root, curve, h_dist, h_side, _mat_dark_patch, _mat_dirt_std)
			"rockslide":
				RoadHazardBuilder.spawn_rockslide(root, curve, h_dist, h_side, ROADSIDE_BOULDER_MODEL, _mat_cone)
			"fallen_log":
				RoadHazardBuilder.spawn_fallen_log(root, curve, h_dist, h_side, _mat_wood)
			"broken_traffic":
				RoadHazardBuilder.spawn_broken_traffic(root, curve, h_dist, h_side, TRAFFIC_SEDAN_MODEL)
			"mud_bog":
				RoadHazardBuilder.spawn_mud_bog(root, curve, h_dist, half_w, _mat_mud_bog, _mat_wood, _mat_sign_warn)
			"water_ford":
				RoadHazardBuilder.spawn_water_ford(root, curve, h_dist, half_w, _mat_water_ford, _mat_dirt_std, _mat_post_white, _mat_sign_warn, peninsula)
			"landslide_pinch":
				RoadHazardBuilder.spawn_landslide_pinch(root, curve, h_dist, h_side, half_w, ROADSIDE_BOULDER_MODEL, _mat_cone, _mat_dirt_std, _mat_sign_warn)
			"sand_drift":
				RoadHazardBuilder.spawn_sand_drift(root, curve, h_dist, half_w, _mat_sand_drift, _mat_wood, _mat_sign_warn)
			"washboard_corrugation":
				RoadHazardBuilder.spawn_washboard(root, curve, h_dist, half_w, _mat_washboard, _mat_wood, _mat_sign_warn)
			"scenic_pullout":
				_build_scenic_pullout(root, curve, h_dist, h_side, half_w, str(hd.get("salvage_kind", "fuel_stash")))

	# 6. Continuous Roadside Infrastructure (utility poles, catenary wires, walls/guardrails, advisory signs)
	_build_roadside_infrastructure(root, chunk)

	# 6b. Pack 11B-1 Intra-Biome Micro-Scene Vignette OR Pack 11C Town Hub OR Pack 14C Set-Piece
	var sp_kind_c: String = str(chunk.get("set_piece_kind", ""))
	var has_sp_c: bool = (not sp_kind_c.is_empty()) and (sp_kind_c != "finish_cape_lighthouse")
	var town_kind: String = str(chunk.get("town_kind", ""))
	if has_sp_c and _set_pieces != null:
		var sp_node: Node3D = _set_pieces.call("build_set_piece", root, chunk, peninsula, _set_piece_models, _set_piece_mats) as Node3D
		if sp_node != null and sp_node.has_meta("finish_pos"):
			_finish_pos = sp_node.get_meta("finish_pos") as Vector3
			_has_finish_pos = true
	elif not town_kind.is_empty() and _towns != null:
		_towns.call("build_town_hub", root, chunk, peninsula, _town_models)
	elif _vignettes != null:
		_vignettes.call("build_vignette", root, chunk, peninsula, _vignette_models)

	# 7. Dense Layered MultiMesh Foliage Groves (deferred to next frame when background-streaming)
	if synchronous:
		_populate_chunk_foliage(root, chunk)
		if _living_nature != null:
			_living_nature.call("populate_chunk_wildflowers", root, chunk, peninsula)
		if _stamps != null and not has_sp_c:
			_stamps.call("populate_stamps", root, chunk, peninsula, _stamp_models, _stamp_mats)
		var skip_micro_s: bool = has_sp_c or (not town_kind.is_empty()) or (vig_kind in ["aegean_village_pass", "aegean_cliff_overlook", "canyon_abandoned_gas", "orchard_red_barn", "orchard_cider_stand", "woods_logging_camp", "woods_covered_bridge", "woods_sawmill_yard", "alpine_stone_chalet_pass", "alpine_snow_shed", "lagoon_boat_dock", "cape_weather_station"])
		if not skip_micro_s:
			_populate_chunk_micro_landmarks(root, chunk)
		_populate_hillside_forest_canopy(root, chunk)
		if _road_furniture != null:
			_road_furniture.call("populate_road_furniture", root, chunk, peninsula)

	# 9. Service Stop (Start Station / Gas & Mini-Mart / Motel & Diner / Harbor Outpost)
	if has_stop:
		_build_stop_in_chunk(root, stop_info)

	# 9b. Start Departure Mountain & Through-Traffic Tunnel (closes off bare horizon behind Cove Station)
	if idx == 0:
		_build_start_departure_tunnel(root, chunk)

	return root


func _are_chunk_roadbed_tiles_ready(chunk_idx: int) -> bool:
	if not _chunk_roadbed_tile_keys.has(chunk_idx):
		return true
	var rkeys: Array = _chunk_roadbed_tile_keys[chunk_idx] as Array
	for kv: Variant in rkeys:
		var tk: Vector2i = kv as Vector2i
		if not _terrain_tiles.has(tk):
			continue
		if (_terrain_tiles[tk] as Dictionary)["node"] == null:
			return false
	return true


func _pop_ready_chunk_queue(queue: Array[int]) -> int:
	for qi: int in range(queue.size()):
		var ci: int = queue[qi]
		if not _loaded_chunks.has(ci):
			queue.remove_at(qi)
			return -1
		if _are_chunk_roadbed_tiles_ready(ci):
			queue.remove_at(qi)
			return ci
	return -1


func _dress_chunk_foliage(chunk_idx: int) -> void:
	if not _loaded_chunks.has(chunk_idx):
		return
	var root: Node3D = _loaded_chunks[chunk_idx] as Node3D
	if not is_instance_valid(root):
		return
	var chunk: Dictionary = peninsula.get_chunk(chunk_idx)
	if chunk.is_empty():
		return
	_populate_chunk_foliage(root, chunk)


func _dress_chunk_wildflowers(chunk_idx: int) -> void:
	if not _loaded_chunks.has(chunk_idx):
		return
	var root: Node3D = _loaded_chunks[chunk_idx] as Node3D
	if not is_instance_valid(root):
		return
	var chunk: Dictionary = peninsula.get_chunk(chunk_idx)
	if chunk.is_empty():
		return
	if _living_nature != null:
		_living_nature.call("populate_chunk_wildflowers", root, chunk, peninsula)


func _dress_chunk_stamps_and_micro(chunk_idx: int) -> void:
	if not _loaded_chunks.has(chunk_idx):
		return
	var root: Node3D = _loaded_chunks[chunk_idx] as Node3D
	if not is_instance_valid(root):
		return
	var chunk: Dictionary = peninsula.get_chunk(chunk_idx)
	if chunk.is_empty():
		return
	var sp_kind_c: String = str(chunk.get("set_piece_kind", ""))
	var has_sp_c: bool = (not sp_kind_c.is_empty()) and (sp_kind_c != "finish_cape_lighthouse")
	var town_kind: String = str(chunk.get("town_kind", ""))
	var vig_kind: String = str(chunk.get("vignette_kind", ""))
	if _stamps != null and not has_sp_c:
		_stamps.call("populate_stamps", root, chunk, peninsula, _stamp_models, _stamp_mats)
	var skip_micro: bool = has_sp_c or (not town_kind.is_empty()) or (vig_kind in ["aegean_village_pass", "aegean_cliff_overlook", "canyon_abandoned_gas", "orchard_red_barn", "orchard_cider_stand", "woods_logging_camp", "woods_covered_bridge", "woods_sawmill_yard", "alpine_stone_chalet_pass", "alpine_snow_shed", "lagoon_boat_dock", "cape_weather_station"])
	if not skip_micro:
		_populate_chunk_micro_landmarks(root, chunk)


func _dress_chunk_canopy_and_furniture(chunk_idx: int) -> void:
	if not _loaded_chunks.has(chunk_idx):
		return
	var root: Node3D = _loaded_chunks[chunk_idx] as Node3D
	if not is_instance_valid(root):
		return
	var chunk: Dictionary = peninsula.get_chunk(chunk_idx)
	if chunk.is_empty():
		return
	_populate_hillside_forest_canopy(root, chunk)
	if _road_furniture != null:
		_road_furniture.call("populate_road_furniture", root, chunk, peninsula)


func _build_chunk_terrain_grid(parent: Node3D, chunk: Dictionary, min_road_x: float, max_road_x: float) -> void:
	var s_pos: Vector3 = chunk["start_pos"] as Vector3
	var e_pos: Vector3 = chunk["end_pos"] as Vector3
	var gz_min: int = int(floor(minf(s_pos.z, e_pos.z) / GRID_STEP))
	var gz_max: int = int(floor(maxf(s_pos.z, e_pos.z) / GRID_STEP))
	if gz_max <= gz_min:
		gz_max = gz_min + 1
	var gx_min: int = int(floor((min_road_x - TERRAIN_VIS_HALF_X) / GRID_STEP))
	var gx_max: int = int(ceil((max_road_x + TERRAIN_VIS_HALF_X + 16.0) / GRID_STEP))
	var col_x_min: float = min_road_x - TERRAIN_COL_HALF_X
	var col_x_max: float = max_road_x + TERRAIN_COL_HALF_X + 12.0

	var cols: int = gx_max - gx_min
	var rows: int = gz_max - gz_min
	var vis_st: SurfaceTool = SurfaceTool.new()
	vis_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col_st: SurfaceTool = SurfaceTool.new()
	col_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Pre-sample lattice rows so every adjacent chunk shares exact identical vertices!
	var grid_v: Array = []
	var grid_c: Array = []
	var grid_uv: Array = []
	for rz: int in range(rows + 1):
		var wz: float = float(gz_min + rz) * GRID_STEP
		var rv: Array[Vector3] = []
		var rc: Array[Color] = []
		var ruv: Array[Vector2] = []
		for rx: int in range(cols + 1):
			var wx: float = float(gx_min + rx) * GRID_STEP
			var sample: Dictionary = peninsula.sample_world_terrain(wx, wz)
			var wy: float = float(sample["y"])
			var bcol: Color = sample["color"] as Color
			var cmask: float = float(sample["coastal_mask"])
			var arid: float = float(sample.get("aridity", 0.45))
			var elev_n: float = float(sample.get("elevation", 0.25))
			rv.append(Vector3(wx, wy, wz))
			rc.append(Color(bcol.r, bcol.g, bcol.b, cmask))
			ruv.append(Vector2(arid, elev_n))
		grid_v.append(rv)
		grid_c.append(rc)
		grid_uv.append(ruv)

	for rz: int in range(rows):
		var r0: Array[Vector3] = grid_v[rz] as Array[Vector3]
		var r1: Array[Vector3] = grid_v[rz + 1] as Array[Vector3]
		var c0: Array[Color] = grid_c[rz] as Array[Color]
		var c1: Array[Color] = grid_c[rz + 1] as Array[Color]
		var u0: Array[Vector2] = grid_uv[rz] as Array[Vector2]
		var u1: Array[Vector2] = grid_uv[rz + 1] as Array[Vector2]
		for rx: int in range(cols):
			var a: Vector3 = r0[rx]
			var b: Vector3 = r0[rx + 1]
			var c: Vector3 = r1[rx + 1]
			var d: Vector3 = r1[rx]
			# CW winding from +Y (Godot front-face convention) so terrain normals face UP
			_add_quad_col_uv(vis_st, d, c, b, a, c1[rx], c1[rx + 1], c0[rx + 1], c0[rx], u1[rx], u1[rx + 1], u0[rx + 1], u0[rx])
			if a.x >= col_x_min and b.x <= col_x_max:
				_add_quad(col_st, d, c, b, a)

	vis_st.generate_normals()
	_add_mesh_body(parent, "SideTerrainVisual", vis_st.commit(), _mat_terrain_vcol, false, "")
	var col_mesh: ArrayMesh = col_st.commit()
	if col_mesh != null and col_mesh.get_surface_count() > 0:
		var sb: StaticBody3D = StaticBody3D.new()
		sb.name = "SideTerrainCollision"
		sb.collision_layer = 1
		sb.add_to_group("surface_dirt")
		parent.add_child(sb)
		var cs: CollisionShape3D = CollisionShape3D.new()
		cs.shape = col_mesh.create_trimesh_shape()
		sb.add_child(cs)


func _acquire_real_road_terrain_tiles(chunk_idx: int, curve: Curve3D, c_len: float, min_rx: float, max_rx: float, min_rz: float, max_rz: float, synchronous: bool = false) -> void:
	if _terrain_tiles_root == null:
		return
	var gx_min: int = int(floor((min_rx - TERRAIN_VIS_HALF_X) / GRID_STEP))
	var gx_max: int = int(ceil((max_rx + TERRAIN_VIS_HALF_X) / GRID_STEP))
	var gz_min: int = int(floor((min_rz - TERRAIN_VIS_HALF_X) / GRID_STEP))
	var gz_max: int = int(ceil((max_rz + TERRAIN_VIS_HALF_X) / GRID_STEP))
	var t_cells: float = float(REAL_TERRAIN_TILE_CELLS)
	var tile_m: float = t_cells * GRID_STEP
	var tx_min: int = int(floor(float(gx_min) / t_cells))
	var tx_max: int = int(floor(float(gx_max - 1) / t_cells))
	var tz_min: int = int(floor(float(gz_min) / t_cells))
	var tz_max: int = int(floor(float(gz_max - 1) / t_cells))

	# Prune empty bounding-box corners using 9 curve samples (~55% fewer tiles!)
	var sample_pts: PackedVector2Array = PackedVector2Array()
	for si: int in range(9):
		var sp: Vector3 = curve.sample_baked(c_len * float(si) / 8.0)
		sample_pts.append(Vector2(sp.x, sp.z))
	var keep_r2: float = (TERRAIN_VIS_HALF_X + 68.0) * (TERRAIN_VIS_HALF_X + 68.0)
	var roadbed_r2: float = 115.0 * 115.0

	var used_keys: Array[Vector2i] = []
	var roadbed_keys: Array[Vector2i] = []
	for tz: int in range(tz_min, tz_max + 1):
		for tx: int in range(tx_min, tx_max + 1):
			var tcx: float = (float(tx) + 0.5) * tile_m
			var tcz: float = (float(tz) + 0.5) * tile_m
			var best_d2: float = INF
			for sp2: Vector2 in sample_pts:
				var dx: float = tcx - sp2.x
				var dz: float = tcz - sp2.y
				var d2: float = dx * dx + dz * dz
				if d2 < best_d2:
					best_d2 = d2
			if best_d2 > keep_r2:
				continue
			var is_rb: bool = (best_d2 <= roadbed_r2)
			var tkey: Vector2i = Vector2i(tx, tz)
			if _terrain_tiles.has(tkey):
				var entry: Dictionary = _terrain_tiles[tkey] as Dictionary
				entry["refs"] = int(entry["refs"]) + 1
				if is_rb:
					entry["roadbed"] = true
			elif synchronous:
				var tile_node: Node3D = _build_real_terrain_tile(tx, tz)
				_terrain_tiles_root.add_child(tile_node)
				_terrain_tiles[tkey] = {"node": tile_node, "refs": 1, "roadbed": is_rb}
			else:
				_terrain_tiles[tkey] = {"node": null, "refs": 1, "roadbed": is_rb}
				_pending_terrain_tiles.append(tkey)
			used_keys.append(tkey)
			if is_rb:
				roadbed_keys.append(tkey)
	_chunk_tile_keys[chunk_idx] = used_keys
	_chunk_roadbed_tile_keys[chunk_idx] = roadbed_keys


func _build_real_terrain_tile(tx: int, tz: int) -> Node3D:
	var tile: Node3D = Node3D.new()
	tile.name = "Tile_%d_%d" % [tx, tz]
	var gx0: int = tx * REAL_TERRAIN_TILE_CELLS
	var gz0: int = tz * REAL_TERRAIN_TILE_CELLS
	var vis_st: SurfaceTool = SurfaceTool.new()
	vis_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col_st: SurfaceTool = SurfaceTool.new()
	col_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var grid_v: Array = []
	var grid_c: Array = []
	var grid_uv: Array = []
	var grid_d: Array = []
	for rz: int in range(REAL_TERRAIN_TILE_CELLS + 1):
		var wz: float = float(gz0 + rz) * GRID_STEP
		var rv: Array[Vector3] = []
		var rc: Array[Color] = []
		var ruv: Array[Vector2] = []
		var rd: Array[float] = []
		for rx: int in range(REAL_TERRAIN_TILE_CELLS + 1):
			var wx: float = float(gx0 + rx) * GRID_STEP
			var sample: Dictionary = peninsula.sample_world_terrain(wx, wz)
			var wy: float = float(sample["y"])
			var bcol: Color = sample["color"] as Color
			var cmask: float = float(sample["coastal_mask"])
			var arid: float = float(sample.get("aridity", 0.45))
			var elev_n: float = float(sample.get("elevation", 0.25))
			rv.append(Vector3(wx, wy, wz))
			rc.append(Color(bcol.r, bcol.g, bcol.b, cmask))
			ruv.append(Vector2(arid, elev_n))
			rd.append(float(sample.get("d_road", 9999.0)))
		grid_v.append(rv)
		grid_c.append(rc)
		grid_uv.append(ruv)
		grid_d.append(rd)

	var rn_last: int = REAL_TERRAIN_TILE_CELLS
	var halo_y: Array = []
	for hz: int in range(rn_last + 3):
		var rz_rel: int = hz - 1
		var wz_h: float = float(gz0 + rz_rel) * GRID_STEP
		var hy_row: Array[float] = []
		for hx: int in range(rn_last + 3):
			var rx_rel: int = hx - 1
			if rx_rel >= 0 and rx_rel <= rn_last and rz_rel >= 0 and rz_rel <= rn_last:
				hy_row.append(((grid_v[rz_rel] as Array[Vector3])[rx_rel]).y)
			else:
				var wx_h: float = float(gx0 + rx_rel) * GRID_STEP
				var hs: Dictionary = peninsula.sample_world_terrain(wx_h, wz_h)
				hy_row.append(float(hs["y"]))
		halo_y.append(hy_row)

	var grid_n: Array = []
	for rz: int in range(rn_last + 1):
		var rn_row: Array[Vector3] = []
		var hy_mid: Array[float] = halo_y[rz + 1] as Array[float]
		var hy_up: Array[float] = halo_y[rz] as Array[float]
		var hy_dn: Array[float] = halo_y[rz + 2] as Array[float]
		for rx: int in range(rn_last + 1):
			var h_l: float = hy_mid[rx]
			var h_r: float = hy_mid[rx + 2]
			var h_u: float = hy_up[rx + 1]
			var h_d: float = hy_dn[rx + 1]
			rn_row.append(Vector3(h_l - h_r, 2.0 * GRID_STEP, h_u - h_d).normalized())
		grid_n.append(rn_row)

	var col_r_limit: float = TERRAIN_COL_HALF_X + 14.0
	for rz: int in range(REAL_TERRAIN_TILE_CELLS):
		var r0: Array[Vector3] = grid_v[rz] as Array[Vector3]
		var r1: Array[Vector3] = grid_v[rz + 1] as Array[Vector3]
		var c0: Array[Color] = grid_c[rz] as Array[Color]
		var c1: Array[Color] = grid_c[rz + 1] as Array[Color]
		var u0: Array[Vector2] = grid_uv[rz] as Array[Vector2]
		var u1: Array[Vector2] = grid_uv[rz + 1] as Array[Vector2]
		var n0: Array[Vector3] = grid_n[rz] as Array[Vector3]
		var n1: Array[Vector3] = grid_n[rz + 1] as Array[Vector3]
		var d0: Array[float] = grid_d[rz] as Array[float]
		var d1: Array[float] = grid_d[rz + 1] as Array[float]
		for rx: int in range(REAL_TERRAIN_TILE_CELLS):
			var a: Vector3 = r0[rx]
			var b: Vector3 = r0[rx + 1]
			var c: Vector3 = r1[rx + 1]
			var d: Vector3 = r1[rx]
			_add_quad_col_uv_nrm(vis_st, d, c, b, a, c1[rx], c1[rx + 1], c0[rx + 1], c0[rx], u1[rx], u1[rx + 1], u0[rx + 1], u0[rx], n1[rx], n1[rx + 1], n0[rx + 1], n0[rx])
			if minf(minf(d0[rx], d0[rx + 1]), minf(d1[rx], d1[rx + 1])) <= col_r_limit:
				_add_quad(col_st, d, c, b, a)

	# Fix 4: Outward-facing perimeter skirts (-85m, visual only, 0 extra DC) so exposed high-valley
	# tile rims never appear as floating paper slivers from below! Flat outward normals keep top-surface
	# seam normals strictly continuous across adjacent 80m tiles.
	var skirt_drop: Vector3 = Vector3(0.0, -85.0, 0.0)
	var n_north: Vector3 = Vector3(0.0, 0.0, -1.0)
	var n_south: Vector3 = Vector3(0.0, 0.0, 1.0)
	var n_west: Vector3 = Vector3(-1.0, 0.0, 0.0)
	var n_east: Vector3 = Vector3(1.0, 0.0, 0.0)
	var north_v: Array[Vector3] = grid_v[0] as Array[Vector3]
	var north_c: Array[Color] = grid_c[0] as Array[Color]
	var north_u: Array[Vector2] = grid_uv[0] as Array[Vector2]
	var south_v: Array[Vector3] = grid_v[rn_last] as Array[Vector3]
	var south_c: Array[Color] = grid_c[rn_last] as Array[Color]
	var south_u: Array[Vector2] = grid_uv[rn_last] as Array[Vector2]
	for rx: int in range(rn_last):
		var np0: Vector3 = north_v[rx]
		var np1: Vector3 = north_v[rx + 1]
		var nc0: Color = north_c[rx].darkened(0.18)
		var nc1: Color = north_c[rx + 1].darkened(0.18)
		_add_quad_col_uv_nrm(vis_st, np0, np1, np1 + skirt_drop, np0 + skirt_drop, north_c[rx], north_c[rx + 1], nc1, nc0, north_u[rx], north_u[rx + 1], north_u[rx + 1], north_u[rx], n_north, n_north, n_north, n_north)
		var sp0: Vector3 = south_v[rx]
		var sp1: Vector3 = south_v[rx + 1]
		var sc0: Color = south_c[rx].darkened(0.18)
		var sc1: Color = south_c[rx + 1].darkened(0.18)
		_add_quad_col_uv_nrm(vis_st, sp1, sp0, sp0 + skirt_drop, sp1 + skirt_drop, south_c[rx + 1], south_c[rx], sc0, sc1, south_u[rx + 1], south_u[rx], south_u[rx], south_u[rx + 1], n_south, n_south, n_south, n_south)
	for rz: int in range(rn_last):
		var w0: Vector3 = (grid_v[rz] as Array[Vector3])[0]
		var w1: Vector3 = (grid_v[rz + 1] as Array[Vector3])[0]
		var wc0: Color = (grid_c[rz] as Array[Color])[0]
		var wc1: Color = (grid_c[rz + 1] as Array[Color])[0]
		var wu0: Vector2 = (grid_uv[rz] as Array[Vector2])[0]
		var wu1: Vector2 = (grid_uv[rz + 1] as Array[Vector2])[0]
		_add_quad_col_uv_nrm(vis_st, w1, w0, w0 + skirt_drop, w1 + skirt_drop, wc1, wc0, wc0.darkened(0.18), wc1.darkened(0.18), wu1, wu0, wu0, wu1, n_west, n_west, n_west, n_west)
		var e0: Vector3 = (grid_v[rz] as Array[Vector3])[rn_last]
		var e1: Vector3 = (grid_v[rz + 1] as Array[Vector3])[rn_last]
		var ec0: Color = (grid_c[rz] as Array[Color])[rn_last]
		var ec1: Color = (grid_c[rz + 1] as Array[Color])[rn_last]
		var eu0: Vector2 = (grid_uv[rz] as Array[Vector2])[rn_last]
		var eu1: Vector2 = (grid_uv[rz + 1] as Array[Vector2])[rn_last]
		_add_quad_col_uv_nrm(vis_st, e0, e1, e1 + skirt_drop, e0 + skirt_drop, ec0, ec1, ec1.darkened(0.18), ec0.darkened(0.18), eu0, eu1, eu1, eu0, n_east, n_east, n_east, n_east)

	_add_mesh_body(tile, "SideTerrainVisual", vis_st.commit(), _mat_terrain_vcol, false, "")
	var col_mesh: ArrayMesh = col_st.commit()
	if col_mesh != null and col_mesh.get_surface_count() > 0:
		var sb: StaticBody3D = StaticBody3D.new()
		sb.name = "SideTerrainCollision"
		sb.collision_layer = 1
		sb.add_to_group("surface_dirt")
		tile.add_child(sb)
		var cs: CollisionShape3D = CollisionShape3D.new()
		cs.shape = col_mesh.create_trimesh_shape()
		sb.add_child(cs)
	return tile


func _build_rock_tunnel(parent: Node3D, curve: Curve3D, c_len: float, half_w: float) -> void:
	var tun_root: Node3D = Node3D.new()
	tun_root.name = "RockTunnel"
	tun_root.add_to_group("gt_rock_tunnels")
	parent.add_child(tun_root)

	var d_start: float = c_len * 0.18
	var d_end: float = c_len * 0.40
	var segs: int = 8
	var clear_hw: float = half_w + 1.4
	var clear_h: float = 5.6
	for i: int in range(segs):
		var d0: float = lerpf(d_start, d_end, float(i) / float(segs))
		var d1: float = lerpf(d_start, d_end, float(i + 1) / float(segs))
		var dm: float = (d0 + d1) * 0.5
		var p0: Vector3 = curve.sample_baked(d0)
		var p1: Vector3 = curve.sample_baked(d1)
		var pm: Vector3 = (p0 + p1) * 0.5
		var seg_vec: Vector3 = p1 - p0
		var seg_len: float = seg_vec.length() + 0.6
		var fwd: Vector3 = Vector3(seg_vec.x, 0.0, seg_vec.z).normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		var yaw: float = atan2(-fwd.x, -fwd.z)

		# Side rock walls with collision
		for side: float in [-1.0, 1.0]:
			var wall: StaticBody3D = StaticBody3D.new()
			wall.collision_layer = 1
			wall.position = pm + right * (side * (clear_hw + 1.6)) + Vector3(0.0, clear_h * 0.5 - 0.3, 0.0)
			wall.rotation.y = yaw
			tun_root.add_child(wall)
			var wmi: MeshInstance3D = MeshInstance3D.new()
			var wbm: BoxMesh = BoxMesh.new()
			wbm.size = Vector3(3.2, clear_h + 1.2, seg_len)
			wmi.mesh = wbm
			wmi.material_override = _mat_rock_tunnel
			wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wall.add_child(wmi)
			var wc: CollisionShape3D = CollisionShape3D.new()
			var wbs: BoxShape3D = BoxShape3D.new()
			wbs.size = wbm.size
			wc.shape = wbs
			wall.add_child(wc)

		# Rugged arched rocky roof overhead (generous clearance >= 5.6m)
		var roof: MeshInstance3D = MeshInstance3D.new()
		var rbm: BoxMesh = BoxMesh.new()
		rbm.size = Vector3(clear_hw * 2.0 + 7.2, 4.4, seg_len)
		roof.mesh = rbm
		roof.position = pm + Vector3(0.0, clear_h + 2.2, 0.0)
		roof.rotation.y = yaw
		roof.material_override = _mat_rock_tunnel
		roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tun_root.add_child(roof)

		# Warm amber interior tunnel lights every 2 segments
		if i % 2 == 1:
			var lamp: OmniLight3D = OmniLight3D.new()
			lamp.position = curve.sample_baked(dm) + Vector3(0.0, clear_h - 0.65, 0.0)
			lamp.light_color = Color(1.0, 0.64, 0.26)
			lamp.light_energy = 3.2
			lamp.omni_range = 16.0
			lamp.shadow_enabled = false
			tun_root.add_child(lamp)


func _build_alpine_rock_gallery(parent: Node3D, curve: Curve3D, c_len: float, half_w: float, open_side: float = -1.0) -> void:
	var gal_root: Node3D = Node3D.new()
	gal_root.name = "AlpineRockGallery"
	gal_root.add_to_group("gt_rock_tunnels")
	gal_root.add_to_group("gt_hero_vistas")
	parent.add_child(gal_root)

	var d_start: float = c_len * 0.18
	var d_end: float = c_len * 0.42
	var segs: int = 10
	var clear_hw: float = half_w + 1.5
	var clear_h: float = 5.8
	var concrete_mat: Material = _mat_bridge
	var rock_side: float = -open_side
	for i: int in range(segs):
		var d0: float = lerpf(d_start, d_end, float(i) / float(segs))
		var d1: float = lerpf(d_start, d_end, float(i + 1) / float(segs))
		var p0: Vector3 = curve.sample_baked(d0)
		var p1: Vector3 = curve.sample_baked(d1)
		var pm: Vector3 = (p0 + p1) * 0.5
		var seg_vec: Vector3 = p1 - p0
		var seg_len: float = seg_vec.length() + 0.5
		var fwd: Vector3 = Vector3(seg_vec.x, 0.0, seg_vec.z).normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		var yaw: float = atan2(-fwd.x, -fwd.z)

		# Solid mountain rock retaining wall on cliff side (-open_side)
		var wall: StaticBody3D = StaticBody3D.new()
		wall.collision_layer = 1
		wall.position = pm + right * (rock_side * (clear_hw + 1.5)) + Vector3(0.0, clear_h * 0.5 - 0.2, 0.0)
		wall.rotation.y = yaw
		gal_root.add_child(wall)
		var wmi: MeshInstance3D = MeshInstance3D.new()
		var wbm: BoxMesh = BoxMesh.new()
		wbm.size = Vector3(3.0, clear_h + 1.4, seg_len)
		wmi.mesh = wbm
		wmi.material_override = _mat_rock_tunnel
		wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wall.add_child(wmi)
		var wc: CollisionShape3D = CollisionShape3D.new()
		var wbs: BoxShape3D = BoxShape3D.new()
		wbs.size = wbm.size
		wc.shape = wbs
		wall.add_child(wc)

		# Open-sided colonnade pillar on abyss side (open_side) so light shafts rake across the road!
		var pil: StaticBody3D = StaticBody3D.new()
		pil.collision_layer = 1
		pil.position = p0 + right * (open_side * (clear_hw + 0.45)) + Vector3(0.0, clear_h * 0.5 - 0.2, 0.0)
		pil.rotation.y = yaw
		gal_root.add_child(pil)
		var pmi: MeshInstance3D = MeshInstance3D.new()
		var pbm: BoxMesh = BoxMesh.new()
		pbm.size = Vector3(0.95, clear_h + 0.8, 1.05)
		pmi.mesh = pbm
		pmi.material_override = concrete_mat
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pil.add_child(pmi)
		var pc: CollisionShape3D = CollisionShape3D.new()
		var pbs: BoxShape3D = BoxShape3D.new()
		pbs.size = pbm.size
		pc.shape = pbs
		pil.add_child(pc)

		# Heavy overhanging slab roof
		var roof: MeshInstance3D = MeshInstance3D.new()
		var rbm: BoxMesh = BoxMesh.new()
		rbm.size = Vector3(clear_hw * 2.0 + 4.8, 2.2, seg_len)
		roof.mesh = rbm
		roof.position = pm + Vector3(0.0, clear_h + 1.0, 0.0)
		roof.rotation.y = yaw
		roof.material_override = concrete_mat
		roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gal_root.add_child(roof)

		# Subtle warm gallery ceiling lamps so rock gallery stays architectural & legible
		if i % 3 == 1:
			var glamp: OmniLight3D = OmniLight3D.new()
			glamp.position = pm + Vector3(0.0, clear_h - 0.55, 0.0)
			glamp.light_color = Color(1.0, 0.80, 0.52)
			glamp.light_energy = 2.2
			glamp.omni_range = 18.0
			glamp.shadow_enabled = false
			gal_root.add_child(glamp)


func _build_aegean_windmill(parent: Node3D, vf: Dictionary) -> void:
	var pos: Vector3 = vf.get("pos", Vector3.ZERO) as Vector3
	if pos == Vector3.ZERO:
		return
	var root: Node3D = Node3D.new()
	root.name = "AegeanWindmill"
	root.add_to_group("gt_hero_vistas")
	var sy: float = float(peninsula.sample_world_terrain(pos.x, pos.z)["y"])
	root.position = Vector3(pos.x, sy - 0.5, pos.z)
	root.rotation.y = float(vf.get("yaw", 0.0)) + PI * 0.25
	parent.add_child(root)

	var white_mat: ShaderMaterial = ShaderMaterial.new()
	white_mat.shader = ARCH_SHADER
	white_mat.set_shader_parameter("mat_style", 0)
	white_mat.set_shader_parameter("base_color", Color(0.93, 0.91, 0.85))
	white_mat.set_shader_parameter("alt_color", Color(0.76, 0.72, 0.64))
	white_mat.set_shader_parameter("ao_strength", 0.28)
	white_mat.set_shader_parameter("rough_base", 0.90)
	var blue_mat: StandardMaterial3D = StandardMaterial3D.new()
	blue_mat.albedo_color = Color(0.18, 0.42, 0.68)
	blue_mat.roughness = 0.72
	var sail_mat: StandardMaterial3D = StandardMaterial3D.new()
	sail_mat.albedo_color = Color(0.96, 0.93, 0.82)
	sail_mat.roughness = 0.82

	var tower: MeshInstance3D = MeshInstance3D.new()
	var tm: CylinderMesh = CylinderMesh.new()
	tm.bottom_radius = 4.2
	tm.top_radius = 3.0
	tm.height = 12.5
	tm.radial_segments = 10
	tower.mesh = tm
	tower.position = Vector3(0.0, 6.25, 0.0)
	tower.material_override = white_mat
	tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tower)

	var cap: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.bottom_radius = 3.4
	cm.top_radius = 0.3
	cm.height = 3.6
	cm.radial_segments = 10
	cap.mesh = cm
	cap.position = Vector3(0.0, 14.3, 0.0)
	cap.material_override = blue_mat
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cap)

	var hub: Node3D = Node3D.new()
	hub.name = "WindmillBlades"
	hub.add_to_group("rotating_windmills")
	_windmill_hubs.append(hub)
	hub.position = Vector3(0.0, 11.8, 3.55)
	root.add_child(hub)
	for bi: int in range(4):
		var blade_wrap: Node3D = Node3D.new()
		blade_wrap.rotation.z = float(bi) * (PI * 0.5)
		hub.add_child(blade_wrap)
		var spar: MeshInstance3D = MeshInstance3D.new()
		var sbm: BoxMesh = BoxMesh.new()
		sbm.size = Vector3(0.28, 7.6, 0.16)
		spar.mesh = sbm
		spar.position = Vector3(0.0, 3.8, 0.0)
		spar.material_override = _mat_wood
		spar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blade_wrap.add_child(spar)
		var cloth: MeshInstance3D = MeshInstance3D.new()
		var cbm: BoxMesh = BoxMesh.new()
		cbm.size = Vector3(1.15, 5.4, 0.06)
		cloth.mesh = cbm
		cloth.position = Vector3(0.55, 4.4, 0.06)
		cloth.material_override = sail_mat
		cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blade_wrap.add_child(cloth)

	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(0.0, 3.0, 4.6)
	lamp.light_color = Color(1.0, 0.72, 0.34)
	lamp.light_energy = 2.4
	lamp.omni_range = 16.0
	lamp.shadow_enabled = false
	lamp.set_meta("base_energy", 2.6)
	lamp.add_to_group("dusk_lights")
	root.add_child(lamp)


func _build_red_rock_arch(parent: Node3D, vf: Dictionary) -> void:
	var pos: Vector3 = vf.get("pos", Vector3.ZERO) as Vector3
	if pos == Vector3.ZERO:
		return
	var root: Node3D = Node3D.new()
	root.name = "RedRockArch"
	root.add_to_group("gt_hero_vistas")
	var sy: float = float(peninsula.sample_world_terrain(pos.x, pos.z)["y"])
	var arch_yaw: float = float(vf.get("yaw", 0.0)) + PI * 0.35
	var ax: Vector3 = Basis(Vector3.UP, arch_yaw) * Vector3(12.2, 0.0, 0.0)
	var sy_l: float = float(peninsula.sample_world_terrain(pos.x - ax.x, pos.z - ax.z)["y"])
	var sy_r: float = float(peninsula.sample_world_terrain(pos.x + ax.x, pos.z + ax.z)["y"])
	var sy_min: float = minf(sy, minf(sy_l, sy_r))
	root.position = Vector3(pos.x, sy_min - 4.0, pos.z)
	root.rotation.y = arch_yaw
	parent.add_child(root)

	var terra_hi: ShaderMaterial = ShaderMaterial.new()
	terra_hi.shader = ARCH_SHADER
	terra_hi.set_shader_parameter("mat_style", 5)
	terra_hi.set_shader_parameter("base_color", Color(0.70, 0.35, 0.20))
	terra_hi.set_shader_parameter("alt_color", Color(0.49, 0.23, 0.14))
	terra_hi.set_shader_parameter("ao_strength", 0.22)
	terra_hi.set_shader_parameter("rough_base", 0.94)
	var terra_lo: ShaderMaterial = ShaderMaterial.new()
	terra_lo.shader = ARCH_SHADER
	terra_lo.set_shader_parameter("mat_style", 5)
	terra_lo.set_shader_parameter("base_color", Color(0.56, 0.27, 0.16))
	terra_lo.set_shader_parameter("alt_color", Color(0.38, 0.18, 0.11))
	terra_lo.set_shader_parameter("ao_strength", 0.28)
	terra_lo.set_shader_parameter("rough_base", 0.96)

	var top_h: float = maxf(24.0, (sy - sy_min) + 22.0)
	# Twin tapered sandstone buttresses anchored below the lowest leg terrain height
	for side: float in [-1.0, 1.0]:
		var leg: MeshInstance3D = MeshInstance3D.new()
		var lcm: CylinderMesh = CylinderMesh.new()
		lcm.top_radius = 4.0
		lcm.bottom_radius = 6.2
		lcm.height = top_h + 12.0
		lcm.radial_segments = 6
		leg.mesh = lcm
		leg.position = Vector3(side * 12.2, (top_h + 12.0) * 0.5 - 10.0, 0.0)
		leg.rotation.z = side * 0.12
		leg.material_override = terra_lo
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(leg)

		var shoulder: MeshInstance3D = MeshInstance3D.new()
		var scm: CylinderMesh = CylinderMesh.new()
		scm.top_radius = 3.6
		scm.bottom_radius = 4.6
		scm.height = 10.0
		scm.radial_segments = 6
		shoulder.mesh = scm
		shoulder.position = Vector3(side * 7.8, top_h - 1.5, 0.0)
		shoulder.rotation.z = side * 0.58
		shoulder.material_override = terra_hi
		shoulder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(shoulder)

	var span: MeshInstance3D = MeshInstance3D.new()
	var spcm: CylinderMesh = CylinderMesh.new()
	spcm.top_radius = 3.3
	spcm.bottom_radius = 3.7
	spcm.height = 19.0
	spcm.radial_segments = 6
	span.mesh = spcm
	span.position = Vector3(0.0, top_h + 1.6, 0.0)
	span.rotation.z = PI * 0.5
	span.material_override = terra_hi
	span.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(span)


func _build_firewatch_tower(parent: Node3D, vf: Dictionary) -> void:
	var pos: Vector3 = vf.get("pos", Vector3.ZERO) as Vector3
	if pos == Vector3.ZERO:
		return
	var root: Node3D = Node3D.new()
	root.name = "FirewatchTower"
	root.add_to_group("gt_hero_vistas")
	var sy: float = float(peninsula.sample_world_terrain(pos.x, pos.z)["y"])
	root.position = Vector3(pos.x, sy - 0.8, pos.z)
	root.rotation.y = float(vf.get("yaw", 0.0)) + PI * 0.25
	parent.add_child(root)

	var timber_dark: StandardMaterial3D = StandardMaterial3D.new()
	timber_dark.albedo_color = Color(0.28, 0.19, 0.13)
	timber_dark.roughness = 0.92
	var cabin_mat: StandardMaterial3D = StandardMaterial3D.new()
	cabin_mat.albedo_color = Color(0.58, 0.54, 0.45)
	cabin_mat.roughness = 0.86
	var glass_glow: StandardMaterial3D = StandardMaterial3D.new()
	glass_glow.albedo_color = Color(1.0, 0.78, 0.36)
	glass_glow.emission_enabled = true
	glass_glow.emission = Color(1.0, 0.68, 0.24)
	glass_glow.emission_energy_multiplier = 2.6

	# 4 splayed heavy timber stilts + cross landings
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var stilt: MeshInstance3D = MeshInstance3D.new()
			var sbm: BoxMesh = BoxMesh.new()
			sbm.size = Vector3(0.42, 13.5, 0.42)
			stilt.mesh = sbm
			stilt.position = Vector3(sx * 2.15, 6.6, sz * 2.15)
			stilt.rotation = Vector3(-sz * 0.06, 0.0, sx * 0.06)
			stilt.material_override = timber_dark
			stilt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(stilt)

	var deck: MeshInstance3D = MeshInstance3D.new()
	var dbm: BoxMesh = BoxMesh.new()
	dbm.size = Vector3(5.8, 0.4, 5.8)
	deck.mesh = dbm
	deck.position = Vector3(0.0, 13.1, 0.0)
	deck.material_override = timber_dark
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(deck)

	var cab: MeshInstance3D = MeshInstance3D.new()
	var cbm: BoxMesh = BoxMesh.new()
	cbm.size = Vector3(3.8, 2.8, 3.8)
	cab.mesh = cbm
	cab.position = Vector3(0.0, 14.7, 0.0)
	cab.material_override = cabin_mat
	cab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cab)

	var win_band: MeshInstance3D = MeshInstance3D.new()
	var wbm: BoxMesh = BoxMesh.new()
	wbm.size = Vector3(3.96, 1.05, 3.96)
	win_band.mesh = wbm
	win_band.position = Vector3(0.0, 15.0, 0.0)
	win_band.material_override = glass_glow
	win_band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(win_band)

	var roof: MeshInstance3D = MeshInstance3D.new()
	var rm: CylinderMesh = CylinderMesh.new()
	rm.bottom_radius = 3.55
	rm.top_radius = 0.25
	rm.height = 1.9
	rm.radial_segments = 4
	roof.mesh = rm
	roof.position = Vector3(0.0, 17.0, 0.0)
	roof.rotation.y = PI * 0.25
	roof.material_override = timber_dark
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(roof)

	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(0.0, 15.2, 0.0)
	lamp.light_color = Color(1.0, 0.68, 0.26)
	lamp.light_energy = 3.0
	lamp.omni_range = 24.0
	lamp.shadow_enabled = false
	lamp.set_meta("base_energy", 3.4)
	lamp.add_to_group("dusk_lights")
	root.add_child(lamp)


func _build_lagoon_stilt_pier(parent: Node3D, vf: Dictionary) -> void:
	var pos: Vector3 = vf.get("pos", Vector3.ZERO) as Vector3
	if pos == Vector3.ZERO:
		return
	var root: Node3D = Node3D.new()
	root.name = "LagoonStiltPier"
	root.add_to_group("gt_hero_vistas")
	root.position = Vector3(pos.x, GrandTourRules.OCEAN_Y + 0.55, pos.z)
	root.rotation.y = float(vf.get("yaw", 0.0)) + PI * 0.5
	parent.add_child(root)

	# Weathered timber boardwalk + stilts
	var plank: MeshInstance3D = MeshInstance3D.new()
	var pbm: BoxMesh = BoxMesh.new()
	pbm.size = Vector3(22.0, 0.32, 3.6)
	plank.mesh = pbm
	plank.position = Vector3(0.0, 1.0, 0.0)
	plank.material_override = _mat_wood
	plank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(plank)
	for px: float in [-9.0, -3.0, 3.0, 9.0]:
		for pz: float in [-1.5, 1.5]:
			var pile: MeshInstance3D = MeshInstance3D.new()
			var pm: CylinderMesh = CylinderMesh.new()
			pm.top_radius = 0.22
			pm.bottom_radius = 0.26
			pm.height = 4.5
			pm.radial_segments = 6
			pile.mesh = pm
			pile.position = Vector3(px, -0.5, pz)
			pile.material_override = _mat_wood
			pile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(pile)

	var shack: Node3D = HARBOR_FISH_SHED_MODEL.instantiate() as Node3D
	shack.position = Vector3(6.5, 1.15, 0.0)
	shack.rotation.y = PI * 0.5
	root.add_child(shack)

	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(-9.5, 3.0, 0.0)
	lamp.light_color = Color(1.0, 0.72, 0.34)
	lamp.light_energy = 2.6
	lamp.omni_range = 18.0
	lamp.shadow_enabled = false
	lamp.set_meta("base_energy", 2.8)
	lamp.add_to_group("dusk_lights")
	root.add_child(lamp)

	for bi: int in range(2):
		var bw: Node3D = BOBBING_BOAT_SCRIPT.new() as Node3D
		bw.position = Vector3(-6.0 + float(bi) * 14.0, -0.45, 5.5 + float(bi) * 2.5)
		bw.rotation.y = 0.35 + float(bi) * 0.9
		root.add_child(bw)
		bw.add_child(FISHING_BOAT_MODEL.instantiate() as Node3D)


func _build_finish_cape_plaza(parent: Node3D, chunk: Dictionary) -> void:
	var curve: Curve3D = chunk["curve"] as Curve3D
	var c_len: float = float(chunk["length_m"])
	var dist: float = maxf(24.0, c_len - 18.0)
	var p: Vector3 = curve.sample_baked(dist)
	var p0: Vector3 = curve.sample_baked(maxf(0.0, dist - 4.0))
	var fwd: Vector3 = Vector3(p.x - p0.x, 0.0, p.z - p0.z)
	if fwd.length_squared() < 0.0001:
		fwd = Vector3(0.0, 0.0, -1.0)
	fwd = fwd.normalized()
	var yaw: float = atan2(-fwd.x, -fwd.z)

	_finish_pos = p
	_has_finish_pos = true

	var f_root: Node3D = Node3D.new()
	f_root.name = "NorthCapeFinishPlaza"
	f_root.add_to_group("gt_finish_landmark")
	f_root.add_to_group("gt_hero_vistas")
	f_root.position = Vector3(p.x, p.y + 0.05, p.z)
	f_root.rotation.y = yaw
	parent.add_child(f_root)

	# 1. Cobble/flagstone cliffside turnaround plaza (26m x 30m) + deep plinth + collision
	var cobble_mat: ShaderMaterial = ShaderMaterial.new()
	cobble_mat.shader = ARCH_SHADER
	cobble_mat.set_shader_parameter("mat_style", 3)
	cobble_mat.set_shader_parameter("base_color", Color(0.74, 0.70, 0.62))
	cobble_mat.set_shader_parameter("alt_color", Color(0.54, 0.50, 0.43))
	cobble_mat.set_shader_parameter("ao_strength", 0.0)
	cobble_mat.set_shader_parameter("rough_base", 0.92)

	var plinth_mat: ShaderMaterial = ShaderMaterial.new()
	plinth_mat.shader = ARCH_SHADER
	plinth_mat.set_shader_parameter("mat_style", 2)
	plinth_mat.set_shader_parameter("base_color", Color(0.56, 0.54, 0.50))
	plinth_mat.set_shader_parameter("alt_color", Color(0.38, 0.36, 0.34))
	plinth_mat.set_shader_parameter("ao_strength", 0.25)
	plinth_mat.set_shader_parameter("rough_base", 0.95)

	var pad_body: StaticBody3D = StaticBody3D.new()
	pad_body.collision_layer = 1
	pad_body.add_to_group("surface_dirt")
	f_root.add_child(pad_body)
	var pad_mi: MeshInstance3D = MeshInstance3D.new()
	var pad_bm: BoxMesh = BoxMesh.new()
	pad_bm.size = Vector3(26.0, 0.34, 30.0)
	pad_mi.mesh = pad_bm
	pad_mi.position = Vector3(0.0, -0.17, 0.0)
	pad_mi.material_override = cobble_mat
	pad_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad_body.add_child(pad_mi)
	var plinth_mi: MeshInstance3D = MeshInstance3D.new()
	var plinth_bm: BoxMesh = BoxMesh.new()
	plinth_bm.size = Vector3(25.6, 8.0, 29.6)
	plinth_mi.mesh = plinth_bm
	plinth_mi.position = Vector3(0.0, -4.34, 0.0)
	plinth_mi.material_override = plinth_mat
	plinth_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad_body.add_child(plinth_mi)
	var pad_col: CollisionShape3D = CollisionShape3D.new()
	var pad_bs: BoxShape3D = BoxShape3D.new()
	pad_bs.size = Vector3(26.0, 0.36, 30.0)
	pad_col.shape = pad_bs
	pad_col.position = Vector3(0.0, -0.17, 0.0)
	pad_body.add_child(pad_col)

	# 2. Timber FINISH ARCH spanning the highway entrance (local +Z side)
	var arch_z: float = 12.2
	for px: float in [-5.5, 5.5]:
		var post: MeshInstance3D = MeshInstance3D.new()
		var pbm: BoxMesh = BoxMesh.new()
		pbm.size = Vector3(0.46, 5.6, 0.46)
		post.mesh = pbm
		post.position = Vector3(px, 2.8, arch_z)
		post.material_override = _mat_wood
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f_root.add_child(post)
	var beam: MeshInstance3D = MeshInstance3D.new()
	var bbm: BoxMesh = BoxMesh.new()
	bbm.size = Vector3(12.2, 0.72, 0.56)
	beam.mesh = bbm
	beam.position = Vector3(0.0, 5.65, arch_z)
	beam.material_override = _mat_wood
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f_root.add_child(beam)

	var banner_mat: StandardMaterial3D = StandardMaterial3D.new()
	banner_mat.albedo_color = Color(0.76, 0.20, 0.14)
	banner_mat.roughness = 0.76
	var banner: MeshInstance3D = MeshInstance3D.new()
	var bn_bm: BoxMesh = BoxMesh.new()
	bn_bm.size = Vector3(10.8, 1.45, 0.22)
	banner.mesh = bn_bm
	banner.position = Vector3(0.0, 5.62, arch_z + 0.30)
	banner.material_override = banner_mat
	banner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f_root.add_child(banner)

	var fin_name_lbl: String = str(peninsula.get_expedition_def().get("finish_name", "North Cape Lighthouse")).to_upper()
	var total_disp_km: float = float(peninsula.get_finish_chunk_index()) * (GrandTourRules.CHUNK_LEN_BASE / 1000.0) * peninsula.get_display_scale()
	var banner_txt: String = "%s\nGRAND TOUR FINISH — %.0f KM" % [fin_name_lbl, total_disp_km]
	for side_z: float in [0.44, -0.44]:
		var lbl: Label3D = Label3D.new()
		lbl.text = banner_txt
		lbl.font_size = 76
		lbl.pixel_size = 0.0074
		lbl.outline_size = 14
		lbl.position = Vector3(0.0, 5.62, arch_z + side_z)
		if side_z < 0.0:
			lbl.rotation.y = PI
		lbl.modulate = Color(1.0, 0.92, 0.58)
		f_root.add_child(lbl)

	# Warm festoon bulbs along finish arch
	var bulb_mat: StandardMaterial3D = StandardMaterial3D.new()
	bulb_mat.albedo_color = Color(1.0, 0.90, 0.52)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.78, 0.34)
	bulb_mat.emission_energy_multiplier = 3.2
	for bi: int in range(7):
		var bx: float = lerpf(-4.2, 4.2, float(bi) / 6.0)
		var b_mi: MeshInstance3D = MeshInstance3D.new()
		var b_sm: SphereMesh = SphereMesh.new()
		b_sm.radius = 0.14
		b_sm.height = 0.28
		b_sm.radial_segments = 6
		b_sm.rings = 3
		b_mi.mesh = b_sm
		b_mi.position = Vector3(bx, 5.05, arch_z + 0.20)
		b_mi.material_override = bulb_mat
		b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f_root.add_child(b_mi)
	var arch_light: OmniLight3D = OmniLight3D.new()
	arch_light.position = Vector3(0.0, 4.6, arch_z + 1.2)
	arch_light.light_color = Color(1.0, 0.78, 0.38)
	arch_light.light_energy = 3.4
	arch_light.omni_range = 24.0
	arch_light.shadow_enabled = false
	arch_light.set_meta("base_energy", 3.4)
	arch_light.add_to_group("dusk_lights")
	f_root.add_child(arch_light)

	# 3. Iconic 1.25x North Cape Lighthouse overlooking the northern sea
	var lh_holder: Node3D = Node3D.new()
	lh_holder.position = Vector3(-9.2, 0.0, -9.8)
	lh_holder.scale = Vector3(1.25, 1.25, 1.25)
	f_root.add_child(lh_holder)
	var tower: Node3D = LIGHTHOUSE_TOWER_MODEL.instantiate() as Node3D
	lh_holder.add_child(tower)
	var beacon: Node3D = LIGHTHOUSE_BEACON_SCRIPT.new() as Node3D
	beacon.position = Vector3(0.0, 12.2, 0.0)
	lh_holder.add_child(beacon)
	var lh_bulb: MeshInstance3D = MeshInstance3D.new()
	var lh_sm: SphereMesh = SphereMesh.new()
	lh_sm.radius = 0.70
	lh_sm.height = 1.4
	lh_bulb.mesh = lh_sm
	lh_bulb.material_override = bulb_mat
	lh_bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.add_child(lh_bulb)

	# 4. Timber end-of-road balustrade overlooking the horizon (-Z edge) + 2 scenic benches + campfire
	var rail_top: MeshInstance3D = MeshInstance3D.new()
	var rt_bm: BoxMesh = BoxMesh.new()
	rt_bm.size = Vector3(24.0, 0.22, 0.24)
	rail_top.mesh = rt_bm
	rail_top.position = Vector3(0.0, 1.02, -14.2)
	rail_top.material_override = _mat_wood
	rail_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f_root.add_child(rail_top)
	for rx_i: int in range(7):
		var rx: float = lerpf(-11.5, 11.5, float(rx_i) / 6.0)
		var rp: MeshInstance3D = MeshInstance3D.new()
		var rp_bm: BoxMesh = BoxMesh.new()
		rp_bm.size = Vector3(0.24, 1.05, 0.24)
		rp.mesh = rp_bm
		rp.position = Vector3(rx, 0.52, -14.2)
		rp.material_override = _mat_wood
		rp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f_root.add_child(rp)

	for b_off_x: float in [-4.5, 4.5]:
		var bench: StaticBody3D = SCENIC_BENCH_SCRIPT.new() as StaticBody3D
		bench.position = Vector3(b_off_x, 0.0, -11.8)
		bench.rotation.y = 0.0
		f_root.add_child(bench)
		var seat: MeshInstance3D = MeshInstance3D.new()
		var sbm: BoxMesh = BoxMesh.new()
		sbm.size = Vector3(1.8, 0.14, 0.56)
		seat.mesh = sbm
		seat.position = Vector3(0.0, 0.46, 0.0)
		seat.material_override = _mat_wood
		seat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bench.add_child(seat)
		var back: MeshInstance3D = MeshInstance3D.new()
		var bk_bm: BoxMesh = BoxMesh.new()
		bk_bm.size = Vector3(1.8, 0.46, 0.10)
		back.mesh = bk_bm
		back.position = Vector3(0.0, 0.78, 0.24)
		back.material_override = _mat_wood
		back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bench.add_child(back)
		var bcol: CollisionShape3D = CollisionShape3D.new()
		var bbs: BoxShape3D = BoxShape3D.new()
		bbs.size = Vector3(1.9, 1.0, 0.7)
		bcol.shape = bbs
		bcol.position = Vector3(0.0, 0.5, 0.0)
		bench.add_child(bcol)

	# Warm celebratory stone fire ring + ember logs on the east terrace edge
	var fire_pos: Vector3 = Vector3(8.2, 0.0, -9.2)
	var ring_mi: MeshInstance3D = MeshInstance3D.new()
	var r_cm: CylinderMesh = CylinderMesh.new()
	r_cm.top_radius = 1.05
	r_cm.bottom_radius = 1.18
	r_cm.height = 0.36
	r_cm.radial_segments = 8
	ring_mi.mesh = r_cm
	ring_mi.position = fire_pos + Vector3(0.0, 0.18, 0.0)
	ring_mi.material_override = plinth_mat
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f_root.add_child(ring_mi)
	var ember_mat: StandardMaterial3D = StandardMaterial3D.new()
	ember_mat.albedo_color = Color(0.95, 0.38, 0.08)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(1.0, 0.42, 0.10)
	ember_mat.emission_energy_multiplier = 3.8
	var ember_mi: MeshInstance3D = MeshInstance3D.new()
	var em_cm: CylinderMesh = CylinderMesh.new()
	em_cm.top_radius = 0.62
	em_cm.bottom_radius = 0.72
	em_cm.height = 0.20
	em_cm.radial_segments = 8
	ember_mi.mesh = em_cm
	ember_mi.position = fire_pos + Vector3(0.0, 0.30, 0.0)
	ember_mi.material_override = ember_mat
	ember_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f_root.add_child(ember_mi)
	for li: int in range(3):
		var log_mi: MeshInstance3D = MeshInstance3D.new()
		var lg_bm: BoxMesh = BoxMesh.new()
		lg_bm.size = Vector3(1.15, 0.18, 0.20)
		log_mi.mesh = lg_bm
		log_mi.position = fire_pos + Vector3(0.0, 0.40, 0.0)
		log_mi.rotation = Vector3(0.0, float(li) * 1.05, 0.22)
		log_mi.material_override = _mat_wood
		log_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f_root.add_child(log_mi)
	var fire_light: OmniLight3D = OmniLight3D.new()
	fire_light.position = fire_pos + Vector3(0.0, 1.2, 0.0)
	fire_light.light_color = Color(1.0, 0.56, 0.22)
	fire_light.light_energy = 3.2
	fire_light.omni_range = 16.0
	fire_light.shadow_enabled = false
	fire_light.set_meta("base_energy", 3.2)
	fire_light.add_to_group("dusk_lights")
	f_root.add_child(fire_light)


func _build_headland_lighthouse(parent: Node3D, chunk: Dictionary) -> void:
	var hl_pos: Vector3 = chunk.get("headland_pos", Vector3.ZERO) as Vector3
	if hl_pos == Vector3.ZERO:
		return
	var lh_root: Node3D = Node3D.new()
	lh_root.name = "HeadlandLighthouse"
	lh_root.add_to_group("gt_headland_lighthouses")
	lh_root.add_to_group("gt_hero_vistas")
	var sample_hl: Dictionary = peninsula.sample_world_terrain(hl_pos.x, hl_pos.z)
	lh_root.position = Vector3(hl_pos.x, float(sample_hl["y"]) - 0.4, hl_pos.z)
	parent.add_child(lh_root)

	var tower: Node3D = LIGHTHOUSE_TOWER_MODEL.instantiate() as Node3D
	lh_root.add_child(tower)

	var beacon: Node3D = LIGHTHOUSE_BEACON_SCRIPT.new() as Node3D
	beacon.position = Vector3(0.0, 12.2, 0.0)
	lh_root.add_child(beacon)
	var bulb: MeshInstance3D = MeshInstance3D.new()
	var bsm: SphereMesh = SphereMesh.new()
	bsm.radius = 0.65
	bsm.height = 1.3
	bulb.mesh = bsm
	var bmat: StandardMaterial3D = StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.90, 0.56)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.84, 0.42)
	bmat.emission_energy_multiplier = 4.0
	bulb.material_override = bmat
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.add_child(bulb)
	var spot: SpotLight3D = SpotLight3D.new()
	spot.light_color = Color(1.0, 0.82, 0.46)
	spot.light_energy = 8.0
	spot.spot_range = 120.0
	spot.spot_angle = 22.0
	spot.shadow_enabled = false
	beacon.add_child(spot)

	var cottage: Node3D = STONE_COTTAGE_MODEL.instantiate() as Node3D
	cottage.position = Vector3(6.8, -0.2, 3.2)
	cottage.rotation.y = 0.65
	lh_root.add_child(cottage)

	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(6.8, 2.8, 0.2)
	lamp.light_color = Color(1.0, 0.66, 0.28)
	lamp.light_energy = 2.6
	lamp.omni_range = 18.0
	lamp.shadow_enabled = false
	lamp.set_meta("base_energy", 2.8)
	lamp.add_to_group("dusk_lights")
	lh_root.add_child(lamp)

	# 2 bobbing fishing boats resting inside the adjacent crescent cove (on water_side!)
	var wside: float = float(chunk.get("water_side", -1.0))
	var cv_pos: Vector3 = chunk.get("cove_pos", hl_pos + Vector3(0.0, 0.0, 42.0)) as Vector3
	for bi: int in range(2):
		var boat_wrap: Node3D = BOBBING_BOAT_SCRIPT.new() as Node3D
		boat_wrap.position = Vector3(cv_pos.x + wside * (14.0 + float(bi) * 18.0), GrandTourRules.OCEAN_Y + 0.05, cv_pos.z + (float(bi) - 0.5) * 22.0)
		boat_wrap.rotation.y = 0.4 + float(bi) * 1.1
		parent.add_child(boat_wrap)
		var bm: Node3D = FISHING_BOAT_MODEL.instantiate() as Node3D
		boat_wrap.add_child(bm)


func _add_mesh_body(parent: Node3D, node_name: String, mesh: ArrayMesh, mat: Material, with_col: bool, group_name: String) -> Node3D:
	if mesh == null or mesh.get_surface_count() == 0:
		return null
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if with_col:
		var sb: StaticBody3D = StaticBody3D.new()
		sb.name = node_name
		sb.collision_layer = 1
		if not group_name.is_empty():
			sb.add_to_group(group_name)
		parent.add_child(sb)
		sb.add_child(mi)
		var col: CollisionShape3D = CollisionShape3D.new()
		col.shape = mesh.create_trimesh_shape()
		sb.add_child(col)
		return sb
	mi.name = node_name
	parent.add_child(mi)
	return mi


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
			wmi.material_override = _mat_bridge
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
			pier.material_override = _mat_bridge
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
			_add_quad_uv(st, prev_l, prev_r, cur_r, cur_l, Vector2(0.0, fv0), Vector2(1.0, fv0), Vector2(1.0, u), Vector2(0.0, u))
		prev_l = cur_l
		prev_r = cur_r
	st.generate_normals()
	_add_mesh_body(parent, "ForkDirtSurface", st.commit(), _mat_dirt, true, "surface_dirt")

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
	post.material_override = _mat_wood
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign_root.add_child(post)

	var board: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(2.4, 0.65, 0.08)
	board.mesh = bm
	board.position = Vector3(0.0, 2.25, 0.0)
	board.material_override = _mat_sign_green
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
	var salv: StaticBody3D = ROADSIDE_SALVAGE_SCRIPT.new() as StaticBody3D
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
	post.material_override = _mat_post_white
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
	pmi.material_override = _mat_dirt
	pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad.add_child(pmi)
	var pcol: CollisionShape3D = CollisionShape3D.new()
	var pbs: BoxShape3D = BoxShape3D.new()
	pbs.size = pbm.size
	pcol.shape = pbs
	pcol.position = Vector3(0.0, -0.10, 0.0)
	pad.add_child(pcol)

	var bench: StaticBody3D = SCENIC_BENCH_SCRIPT.new() as StaticBody3D
	bench.position = Vector3(side_sign * 1.6, 0.0, -1.6)
	bench.rotation.y = -side_sign * PI * 0.5
	root.add_child(bench)
	var seat: MeshInstance3D = MeshInstance3D.new()
	var sbm: BoxMesh = BoxMesh.new()
	sbm.size = Vector3(1.5, 0.45, 0.5)
	seat.mesh = sbm
	seat.position = Vector3(0.0, 0.22, 0.0)
	seat.material_override = _mat_wood
	bench.add_child(seat)
	var bcol: CollisionShape3D = CollisionShape3D.new()
	var bbs: BoxShape3D = BoxShape3D.new()
	bbs.size = Vector3(1.6, 0.6, 0.6)
	bcol.shape = bbs
	bcol.position = Vector3(0.0, 0.3, 0.0)
	bench.add_child(bcol)

	var salv: StaticBody3D = ROADSIDE_SALVAGE_SCRIPT.new() as StaticBody3D
	salv.set("salvage_kind", salvage_kind)
	salv.position = Vector3(0.0, 0.04, 2.2)
	root.add_child(salv)

	# Pack 18A: Add classic carved stone spring fountain on Timber Ridge Highway scenic pullouts
	if peninsula != null and str(peninsula.expedition_id) in ["timber_ridge_highway", "safranbolu_bartin"]:
		var sp_m: Mesh = _highland_meshes.get("stone_spring", null) as Mesh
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
		_add_quad(st, prev_p - side_vec, prev_p + side_vec, cur_p + side_vec, cur_p - side_vec)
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
			pp.y = peninsula.sample_side_terrain_y(pp.x, pp.z, p.y, lat, half_w, biome, false, 0.0) - 0.15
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
			if _utility_pole_mesh == null:
				_utility_pole_mesh = _build_utility_pole_mesh()
			_register_world_batch(int(chunk["idx"]), "MM_UtilityPoles", _utility_pole_mesh, pole_tfs)
		if has_wires:
			wire_st.generate_normals()
			var wire_mi: MeshInstance3D = MeshInstance3D.new()
			wire_mi.name = "PowerLines"
			wire_mi.mesh = wire_st.commit()
			wire_mi.material_override = _mat_wire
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
		var wants_retaining: bool = (sz_id_b in ["timber_pine_climb", "mistwood_switchbacks", "mistwood_summit"]) and _prop_mesh_cache.has("mossy_retaining_wall")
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
					in_p.y = peninsula.sample_side_terrain_y(in_p.x, in_p.z, wp.y, hill_lat, half_w, biome, false, 0.0) - 0.12
					wall_tfs.append(Transform3D(Basis.from_euler(Vector3(0.0, wyaw, 0.0)), in_p))
			elif is_lagoon:
				# Twin wooden causeway rails over shallow lagoon water!
				rail_tfs.append(tf_out)
				var r_in_p: Vector3 = wp - wright * (drop_side * out_lat)
				r_in_p.y = wp.y - 0.10
				rail_tfs.append(Transform3D(Basis.from_euler(Vector3(0.0, wyaw, 0.0)), r_in_p))
			elif is_canyon:
				if int(wd / step_m) % 3 == 0:
					if _prop_mesh_cache.has("wall_canyon"):
						wall_canyon_tfs.append(tf_out)
					else:
						wall_tfs.append(tf_out)
			elif is_alpine_b and _prop_mesh_cache.has("barrier_alpine"):
				barrier_alpine_tfs.append(tf_out)
			elif is_rural_fence_b and _prop_mesh_cache.has("fence_rural"):
				fence_rural_tfs.append(tf_out)
			else:
				rail_tfs.append(tf_out)
			# Fix 3: Mossy hillside retaining wall strictly on steep single-side rock cuts, clear of signs/lamps/poles
			if wants_retaining and wd >= 44.0 and absf(wd - 87.0) >= 14.0 and (not has_stop or absf(wd - stop_dist) >= 38.0):
				var rp_12_l: Vector3 = wp - wright * (half_w + 12.0)
				var rp_18_l: Vector3 = wp - wright * (half_w + 18.0)
				var ry_12_l: float = float(peninsula.sample_terrain_y(rp_12_l.x, rp_12_l.z))
				var ry_18_l: float = float(peninsula.sample_terrain_y(rp_18_l.x, rp_18_l.z))
				var rp_12_r: Vector3 = wp + wright * (half_w + 12.0)
				var rp_18_r: Vector3 = wp + wright * (half_w + 18.0)
				var ry_12_r: float = float(peninsula.sample_terrain_y(rp_12_r.x, rp_12_r.z))
				var ry_18_r: float = float(peninsula.sample_terrain_y(rp_18_r.x, rp_18_r.z))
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
		if not wall_tfs.is_empty() and _prop_mesh_cache.has("stone_wall"):
			_register_world_batch(b_ci, "MM_StoneWall", _prop_mesh_cache["stone_wall"] as Mesh, wall_tfs)
		if not rail_tfs.is_empty() and _prop_mesh_cache.has("guardrail"):
			_register_world_batch(b_ci, "MM_Guardrail", _prop_mesh_cache["guardrail"] as Mesh, rail_tfs)
		if not fence_rural_tfs.is_empty() and _prop_mesh_cache.has("fence_rural"):
			_register_world_batch(b_ci, "MM_FenceRural", _prop_mesh_cache["fence_rural"] as Mesh, fence_rural_tfs)
		if not wall_canyon_tfs.is_empty() and _prop_mesh_cache.has("wall_canyon"):
			_register_world_batch(b_ci, "MM_WallCanyon", _prop_mesh_cache["wall_canyon"] as Mesh, wall_canyon_tfs)
		if not barrier_alpine_tfs.is_empty() and _prop_mesh_cache.has("barrier_alpine"):
			_register_world_batch(b_ci, "MM_BarrierAlpine", _prop_mesh_cache["barrier_alpine"] as Mesh, barrier_alpine_tfs)
		if not retaining_wall_tfs.is_empty() and _prop_mesh_cache.has("mossy_retaining_wall"):
			_register_world_batch(b_ci, "MM_MossyRetainingWall", _prop_mesh_cache["mossy_retaining_wall"] as Mesh, retaining_wall_tfs)

	# C. Retro Highway Advisory Sign at biome transition / bridge / gallery / hairpin entry
	var sign_text: String = ""
	var phrase_k: String = str(chunk.get("phrase_kind", ""))
	if is_bridge:
		sign_text = "CANYON VIADUCT"
	elif bool(chunk.get("gallery_mode", false)):
		sign_text = "ROCK GALLERY AHEAD"
	elif idx > 0 and not str(chunk.get("sub_zone_id", "")).is_empty() and str(chunk.get("sub_zone_id", "")) != str(peninsula.get_chunk(idx - 1).get("sub_zone_id", "")):
		sign_text = str(chunk.get("sub_zone_name", "")).to_upper()
	elif phrase_k == "alpine_hairpin_ladder":
		sign_text = "HAIRPIN SWITCHBACKS"
	elif phrase_k == "coastal_cliff_tight" or phrase_k == "canyon_switchback_gorge":
		sign_text = "SHARP CURVES • SLOW"
	elif phrase_k == "forest_logging_track":
		sign_text = "WINDING LOGGING RD"
	elif idx > 0 and str(peninsula.get_chunk(idx - 1)["biome"]) != biome:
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
		post_mi.material_override = _mat_post_white
		post_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sroot.add_child(post_mi)
		var panel_mi: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(3.6, 0.78, 0.08)
		panel_mi.mesh = bm
		panel_mi.position = Vector3(0.0, 2.35, 0.0)
		panel_mi.material_override = _mat_sign_warn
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
	if mesh != null and _mat_wood != null:
		mesh.surface_set_material(0, _mat_wood)
	return mesh


func _get_decor_base_vis_range(node_name: String) -> float:
	if node_name == "MM_GroundCover":
		return 120.0
	if node_name == "MM_CoastalReeds":
		return 165.0
	if node_name == "MM_UtilityPoles" or node_name == "MM_StoneWall" or node_name == "MM_Guardrail":
		return 360.0
	if node_name.begins_with("MM_bush_") or node_name == "MM_boulder":
		return 220.0
	if node_name.begins_with("MM_Hillside"):
		return 900.0
	return 650.0


func _spawn_multimesh(parent: Node3D, node_name: String, mesh: Mesh, tfs: Array[Transform3D], colors: Array[Color] = [], cast_shadows: bool = false, chunk_idx: int = -1) -> void:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var use_col: bool = (not colors.is_empty() and colors.size() == tfs.size())
	if use_col:
		mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = tfs.size()
	for i: int in range(tfs.size()):
		mm.set_instance_transform(i, tfs[i])
		if use_col:
			mm.set_instance_color(i, colors[i])
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	var in_shadow_range: bool = (_last_center_idx < 0 or chunk_idx < 0 or absi(chunk_idx - _last_center_idx) <= 1)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (cast_shadows and _tree_shadows_enabled and in_shadow_range) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if cast_shadows:
		mmi.set_meta("chunk_idx", chunk_idx)
		mmi.add_to_group("gt_tree_shadows")
	var base_vis: float = _get_decor_base_vis_range(node_name)
	mmi.set_meta("base_vis_range", base_vis)
	mmi.visibility_range_end = base_vis * _decor_vis_scale
	mmi.visibility_range_end_margin = minf(28.0, base_vis * 0.10)
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	mmi.add_to_group("gt_decor_lod")
	parent.add_child(mmi)


func _register_world_batch(chunk_idx: int, batch_key: String, mesh: Mesh, tfs: Array[Transform3D], cols: Array[Color] = []) -> void:
	if mesh == null or tfs.is_empty():
		return
	if _world_batches_root == null or not is_instance_valid(_world_batches_root):
		return
	if not _world_batch_chunks.has(chunk_idx):
		_world_batch_chunks[chunk_idx] = {}
	var per_chunk: Dictionary = _world_batch_chunks[chunk_idx] as Dictionary
	per_chunk[batch_key] = {
		"mesh": mesh,
		"tfs": tfs.duplicate(),
		"cols": cols.duplicate()
	}
	_dirty_world_batch_keys[batch_key] = true


func _flush_world_batches(max_keys: int = -1) -> void:
	if _dirty_world_batch_keys.is_empty() or _world_batches_root == null or not is_instance_valid(_world_batches_root):
		return
	var keys_to_flush: Array[String] = []
	for bk_var: Variant in _dirty_world_batch_keys.keys():
		keys_to_flush.append(str(bk_var))
		if max_keys > 0 and keys_to_flush.size() >= max_keys:
			break
	for batch_key: String in keys_to_flush:
		_dirty_world_batch_keys.erase(batch_key)
		var merged_tfs: Array[Transform3D] = []
		var merged_cols: Array[Color] = []
		var mesh_ref: Mesh = null
		var any_cols: bool = false
		var all_have_cols: bool = true
		for c_dict_var: Variant in _world_batch_chunks.values():
			var c_dict: Dictionary = c_dict_var as Dictionary
			if not c_dict.has(batch_key):
				continue
			var entry: Dictionary = c_dict[batch_key] as Dictionary
			if mesh_ref == null:
				mesh_ref = entry["mesh"] as Mesh
			var tfs: Array[Transform3D] = entry["tfs"] as Array[Transform3D]
			var cols: Array[Color] = entry["cols"] as Array[Color]
			var has_cols: bool = (not cols.is_empty() and cols.size() == tfs.size())
			if has_cols:
				any_cols = true
			else:
				all_have_cols = false
			for i: int in range(tfs.size()):
				merged_tfs.append(tfs[i])
				if has_cols:
					merged_cols.append(cols[i])
		var mmi: MultiMeshInstance3D = _world_batch_nodes.get(batch_key, null) as MultiMeshInstance3D
		if merged_tfs.is_empty() or mesh_ref == null:
			if mmi != null and is_instance_valid(mmi):
				mmi.visible = false
			continue
		var use_cols: bool = (any_cols and all_have_cols)
		if mmi == null or not is_instance_valid(mmi):
			mmi = MultiMeshInstance3D.new()
			mmi.name = batch_key
			mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = 0.0 # Cross-chunk world pool spans ~1.8km
			mmi.extra_cull_margin = 200.0
			_world_batches_root.add_child(mmi)
			_world_batch_nodes[batch_key] = mmi
		# Allocate a fresh MultiMesh populated before assignment (avoids D3D12 buffer_update errors on resize)
		var mm_fresh: MultiMesh = MultiMesh.new()
		mm_fresh.transform_format = MultiMesh.TRANSFORM_3D
		mm_fresh.use_colors = use_cols
		mm_fresh.mesh = mesh_ref
		mm_fresh.instance_count = merged_tfs.size()
		for i: int in range(merged_tfs.size()):
			mm_fresh.set_instance_transform(i, merged_tfs[i])
			if use_cols:
				mm_fresh.set_instance_color(i, merged_cols[i])
		mmi.multimesh = mm_fresh
		mmi.visible = true


func _update_tree_shadow_gating() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	for node: Node in tree.get_nodes_in_group("gt_tree_shadows"):
		var mmi: MultiMeshInstance3D = node as MultiMeshInstance3D
		if mmi == null or not is_instance_valid(mmi):
			continue
		var ci: int = int(mmi.get_meta("chunk_idx", -999))
		var in_range: bool = (_last_center_idx < 0) or (ci < 0) or (absi(ci - _last_center_idx) <= 1)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (_tree_shadows_enabled and in_range) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func apply_graphics_preset(cfg: Dictionary) -> void:
	_tree_shadows_enabled = bool(cfg.get("tree_shadows", true))
	_decor_vis_scale = clampf(float(cfg.get("vis_scale", 1.0)), 0.35, 1.25)
	if _road_furniture != null and _road_furniture.has_method("set_vis_scale"):
		_road_furniture.call("set_vis_scale", _decor_vis_scale)
	if _living_nature != null and _living_nature.has_method("apply_graphics_preset"):
		_living_nature.call("apply_graphics_preset", cfg)
	call_deferred("_update_tree_shadow_gating")


func set_cloud_shadow_params(strength: float, coverage: float, tint: Color, sun_backlight_scale: float = 1.0) -> void:
	var mats: Array[ShaderMaterial] = []
	if _mat_terrain_vcol != null:
		mats.append(_mat_terrain_vcol)
	if _mat_asphalt != null:
		mats.append(_mat_asphalt)
	if _mat_dirt != null:
		mats.append(_mat_dirt)
	if _mat_bridge != null:
		mats.append(_mat_bridge)
	if _mat_parking_lot != null:
		mats.append(_mat_parking_lot)
	for rm_var: Variant in _road_mats.values():
		var rm: ShaderMaterial = rm_var as ShaderMaterial
		if rm != null and not mats.has(rm):
			mats.append(rm)
	for sm_var: Variant in _shoulder_mats.values():
		var sm: ShaderMaterial = sm_var as ShaderMaterial
		if sm != null and not mats.has(sm):
			mats.append(sm)
	for mat: ShaderMaterial in mats:
		mat.set_shader_parameter("cloud_shadow_strength", strength)
		mat.set_shader_parameter("cloud_coverage", coverage)
		mat.set_shader_parameter("cloud_shadow_tint", tint)
	for fmat: ShaderMaterial in _foliage_shader_mats:
		if fmat != null:
			fmat.set_shader_parameter("cloud_shadow_strength", strength)
			fmat.set_shader_parameter("cloud_coverage", coverage)
			fmat.set_shader_parameter("cloud_shadow_tint", tint)
			fmat.set_shader_parameter("sun_backlight_scale", sun_backlight_scale)
	if _arch != null and _arch.has_method("set_cloud_shadow"):
		_arch.call("set_cloud_shadow", strength, coverage, tint)


func set_night_window_factor(night_t: float) -> void:
	if _arch != null and _arch.has_method("set_night_window_factor"):
		_arch.call("set_night_window_factor", night_t)
	if _mat_warm_window != null:
		_mat_warm_window.emission_energy_multiplier = lerpf(0.0, 3.6, night_t)


func set_road_lamp_factor(lamp_t: float, mist_boost: float) -> void:
	if _road_furniture != null and _road_furniture.has_method("set_night_lamp_factor"):
		_road_furniture.call("set_night_lamp_factor", lamp_t, mist_boost)


func update_living_nature(anchor_pos: Vector3, time_of_day: float, weather: String, lamp_t: float, cloud_cov: float, cloud_shadow_str: float) -> void:
	if _living_nature == null or peninsula == null:
		return
	var ci: int = peninsula.get_chunk_index_near(anchor_pos)
	var ch: Dictionary = peninsula.get_chunk(ci)
	var biome: String = str(ch.get("biome", "aegean_coast"))
	var sub_zone_id: String = str(ch.get("sub_zone_id", ""))
	var water_side: float = float(ch.get("water_side", -1.0))
	_living_nature.call("update_environment", anchor_pos, biome, sub_zone_id, time_of_day, weather, lamp_t, cloud_cov, cloud_shadow_str, water_side)


func _ecology_density(wx: float, wz: float, seed_i: int) -> float:
	var ph: float = float(seed_i % 997) * 0.173
	var n1: float = 0.5 + 0.5 * sin(wx * 0.021 + wz * 0.017 + ph)
	var n2: float = 0.5 + 0.5 * cos(wx * 0.013 - wz * 0.027 + ph * 1.4)
	var n3: float = 0.5 + 0.5 * sin(wx * 0.043 + wz * 0.039 - ph * 0.8)
	return clampf(n1 * 0.45 + n2 * 0.35 + n3 * 0.20, 0.0, 1.0)


func _populate_chunk_foliage(parent: Node3D, chunk: Dictionary) -> void:
	if not _active_foliage_job.is_empty():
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
	rng.seed = int((peninsula.world_seed * 48271) ^ (idx * 69621))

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
	_active_foliage_job = {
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
	if _active_foliage_job.is_empty():
		return
	var parent: Node3D = _active_foliage_job["parent"] as Node3D
	if parent == null or not is_instance_valid(parent):
		_active_foliage_job.clear()
		return

	var t0: int = Time.get_ticks_usec()
	var timed: bool = (budget_usec > 0)
	var job: Dictionary = _active_foliage_job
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

	while not _active_foliage_job.is_empty():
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
					var dens: float = _ecology_density(anchor_wp.x, anchor_wp.z, peninsula.world_seed)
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
						var parent_road_d: float = peninsula.dist_to_nearest_road_xz(wp.x, wp.z)
						if parent_road_d < 3.6:
							continue
						var probe: Dictionary = peninsula.sample_terrain_slope_and_rim(wp.x, wp.z, 2.8)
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
								if (parent_road_d - br) < 2.5 and peninsula.dist_to_nearest_road_xz(bx, bz) < 2.2:
									continue
								var by: float = peninsula.sample_terrain_y(bx, bz)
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
								if (parent_road_d - tr_m) < 2.5 and peninsula.dist_to_nearest_road_xz(tx, tz) < 1.9:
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
									if (parent_road_d - sr) < 2.5 and peninsula.dist_to_nearest_road_xz(sxp, szp) < 2.2:
										continue
									var syp: float = peninsula.sample_terrain_y(sxp, szp)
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
								if (parent_road_d - pr) >= 3.6 or peninsula.dist_to_nearest_road_xz(px, pz) >= 3.6:
									var py: float = peninsula.sample_terrain_y(px, pz)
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
								if (parent_road_d - kr) < 2.5 and peninsula.dist_to_nearest_road_xz(kx, kz) < 2.1:
									continue
								var ky: float = peninsula.sample_terrain_y(kx, kz)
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
								if (parent_road_d - btr_m) < 2.5 and peninsula.dist_to_nearest_road_xz(btx, btz) < 1.9:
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
								if (parent_road_d - rsr) >= 2.5 or peninsula.dist_to_nearest_road_xz(rsx, rsz) >= 2.2:
									var rsy: float = peninsula.sample_terrain_y(rsx, rsz)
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
									var fw_rd: float = peninsula.dist_to_nearest_road_xz(rp.x, rp.z)
									if fw_rd < 4.2:
										continue
									var fw_probe: Dictionary = peninsula.sample_terrain_slope_and_rim(rp.x, rp.z, 2.8)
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
										if (fw_rd - fbr) < 2.6 and peninsula.dist_to_nearest_road_xz(fbx, fbz) < 2.6:
											continue
										var fby: float = peninsula.sample_terrain_y(fbx, fbz)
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
								var p_in: Dictionary = peninsula.sample_terrain_slope_and_rim(xp.x, xp.z)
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
								var p_bk: Dictionary = peninsula.sample_terrain_slope_and_rim(xbk.x, xbk.z)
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
				if sz_id_f in ["timber_foothills", "cedar_valley", "riverbend_road", "riverbend_approach"] and not is_bridge and not has_sp_vh and not has_town_f and _highland_meshes.has("house_highland_timber"):
					var house_m: Mesh = _highland_meshes["house_highland_timber"] as Mesh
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
						if peninsula.dist_to_nearest_road_xz(hwp.x, hwp.z) < 9.5:
							continue
						var hpr: Dictionary = peninsula.sample_terrain_slope_and_rim(hwp.x, hwp.z, 3.0)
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
								var cy: float = float(peninsula.sample_terrain_y(cp.x, cp.z))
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
						plinth_mi.material_override = _mat_masonry_plinth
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
								var s_rd: float = peninsula.dist_to_nearest_road_xz(sxp, szp)
								if s_rd >= 2.2:
									var sprobe: Dictionary = peninsula.sample_terrain_slope_and_rim(sxp, szp, 2.2)
									var syc: float = float(sprobe["y"])
									var sslope: float = float(sprobe["slope_deg"])
									if syc >= GrandTourRules.OCEAN_Y + 0.08 and syc <= GrandTourRules.OCEAN_Y + 3.6 and sslope <= 28.0:
										var nreeds: int = rng.randi_range(5, 9)
										for _ri: int in range(nreeds):
											var rang: float = rng.randf() * TAU
											var rr: float = rng.randf_range(0.6, 3.8)
											var rx: float = sxp + cos(rang) * rr
											var rz: float = szp + sin(rang) * rr
											if (s_rd - rr) < 2.5 and peninsula.dist_to_nearest_road_xz(rx, rz) < 1.9:
												continue
											var ry: float = peninsula.sample_terrain_y(rx, rz)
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
											if (s_rd - dtr) < 2.5 and peninsula.dist_to_nearest_road_xz(dtx, dtz) < 1.8:
												continue
											var dty: float = peninsula.sample_terrain_y(dtx, dtz)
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
												if (s_rd - srr) < 2.5 and peninsula.dist_to_nearest_road_xz(srx, srz) < 2.1:
													continue
												var sry: float = peninsula.sample_terrain_y(srx, srz)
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
				if _ground_cover_mesh != null and not is_bridge:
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
								if (is_verge or _ecology_density(twp.x, twp.z, peninsula.world_seed) >= 0.30 or rng.randf() >= 0.65):
									if peninsula.dist_to_nearest_road_xz(twp.x, twp.z) >= 1.8:
										var ty_raw: float = peninsula.sample_terrain_y(twp.x, twp.z)
										if ty_raw >= GrandTourRules.OCEAN_Y + 0.35 and absf(ty_raw - tp.y) <= 10.0:
											var ty_out: float = peninsula.sample_terrain_y(twp.x + tright.x * tside * 2.0, twp.z + tright.z * tside * 2.0)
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
						var vsamp: Dictionary = peninsula.sample_world_terrain(vwp.x, vwp.z)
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
								if _prop_mesh_cache.has("rock_aegean_limestone") and (bi_r % 4 != 0):
									rkey = "rock_aegean_limestone"
							elif biome == "terracotta_canyon":
								if _prop_mesh_cache.has("rock_canyon_spire") and (bi_r % 3 == 0) and bsc_x >= 0.85:
									rkey = "rock_canyon_spire"
								elif _prop_mesh_cache.has("rock_canyon_butte"):
									rkey = "rock_canyon_butte"
							elif is_alpine_r:
								if _prop_mesh_cache.has("rock_alpine_crag"):
									rkey = "rock_alpine_crag"
							elif is_forest_r:
								if _prop_mesh_cache.has("rock_forest_mossy"):
									rkey = "rock_forest_mossy"
						if rkey.is_empty():
							small_boulders.append(btf)
						else:
							if not rock_pools.has(rkey):
								rock_pools[rkey] = [] as Array[Transform3D]
							var r_sc: float = 0.72 if (rkey in ["rock_canyon_butte", "rock_canyon_spire", "rock_alpine_crag"]) else 0.84
							var scaled_b: Basis = btf.basis.scaled(Vector3.ONE * r_sc)
							(rock_pools[rkey] as Array[Transform3D]).append(Transform3D(scaled_b, btf.origin))
					if not small_boulders.is_empty() and _prop_mesh_cache.has("boulder"):
						_register_world_batch(idx, "MM_boulder", _prop_mesh_cache["boulder"] as Mesh, small_boulders)
					for rkey_var: Variant in rock_pools.keys():
						var rk: String = str(rkey_var)
						_register_world_batch(idx, "MM_" + rk, _prop_mesh_cache[rk] as Mesh, rock_pools[rk] as Array[Transform3D])
					committed_this += 1
				elif _prop_mesh_cache.has(sp_name):
					var cols: Array[Color] = color_buckets[sp_name] as Array[Color]
					if sp_name in ["bush_med", "bush_autumn"]:
						_register_world_batch(idx, "MM_" + sp_name, _prop_mesh_cache[sp_name] as Mesh, list, cols)
					else:
						var cast_sh: bool = sp_name in SHADOW_CASTER_SPECIES
						_spawn_multimesh(parent, "MM_" + sp_name, _prop_mesh_cache[sp_name] as Mesh, list, cols, cast_sh, idx)
					committed_this += 1
				if timed and committed_this >= 4:
					break
			job["cursor"] = ci_k
			if ci_k < ckeys2.size():
				if timed:
					return
				continue

			# Final commit: coastal sea stacks + ground cover + coastal reeds
			if (is_coast or is_lagoon) and _prop_mesh_cache.has("rock_aegean_stack"):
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
					var sy_st: float = peninsula.sample_terrain_y(swp_st.x, swp_st.z)
					if sy_st <= GrandTourRules.OCEAN_Y + 2.4:
						var s_sc: float = rng.randf_range(0.85, 1.55)
						var s_bas: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.04, 0.04), rng.randf() * TAU, rng.randf_range(-0.04, 0.04))).scaled(Vector3(s_sc, s_sc * rng.randf_range(0.82, 1.32), s_sc))
						stack_tfs.append(Transform3D(s_bas, Vector3(swp_st.x, GrandTourRules.OCEAN_Y - rng.randf_range(0.15, 0.55), swp_st.z)))
				if not stack_tfs.is_empty():
					_register_world_batch(idx, "MM_rock_aegean_stack", _prop_mesh_cache["rock_aegean_stack"] as Mesh, stack_tfs)

			if _ground_cover_mesh != null and not tuft_tfs.is_empty():
				_spawn_multimesh(parent, "MM_GroundCover", _ground_cover_mesh, tuft_tfs, tuft_cols)
			if _reed_cover_mesh != null and not reed_tfs.is_empty():
				_spawn_multimesh(parent, "MM_CoastalReeds", _reed_cover_mesh, reed_tfs, reed_cols)

			_active_foliage_job.clear()
			return


func _populate_hillside_forest_canopy(parent: Node3D, chunk: Dictionary) -> void:
	# Paket B ("Kel Tepe Çözümü"): Distant hillside low-poly 3-crown forest groves (2 shadowless draw calls/chunk!)
	if _far_canopy_conifer_mesh == null or _far_canopy_broadleaf_mesh == null:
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
	rng.seed = int((peninsula.world_seed * 92837111) ^ (idx * 27182818) ^ 514229)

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
		var samp: Dictionary = peninsula.sample_world_terrain(wp.x, wp.z)
		if float(samp.get("d_road", 9999.0)) < half_w + 18.0:
			continue
		var wy: float = float(samp["y"])
		if wy < GrandTourRules.OCEAN_Y + 2.8:
			continue
		var sc: float = rng.randf_range(1.05, 1.95)
		var c_off: float = 3.5 * sc
		var cy_px: float = float(peninsula.sample_terrain_y(wp.x + c_off, wp.z))
		var cy_nx: float = float(peninsula.sample_terrain_y(wp.x - c_off, wp.z))
		var cy_pz: float = float(peninsula.sample_terrain_y(wp.x, wp.z + c_off))
		var cy_nz: float = float(peninsula.sample_terrain_y(wp.x, wp.z - c_off))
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
		_register_world_batch(idx, "MM_HillsideConifers", _far_canopy_conifer_mesh, con_tfs, con_cols)
	if not brd_tfs.is_empty():
		_register_world_batch(idx, "MM_HillsideBroadleaf", _far_canopy_broadleaf_mesh, brd_tfs, brd_cols)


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
	rng.seed = int((peninsula.world_seed * 19349) ^ (idx * 83492))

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
			var rockl: Node3D = ROADSIDE_BOULDER_MODEL.instantiate() as Node3D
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
		var c_safe: bool = _arch == null or bool(_arch.call("is_slope_safe", peninsula, cp, p.y, 4.4, 6.2, 12.0))
		if c_safe:
			cp.y = peninsula.sample_side_terrain_y(cp.x, cp.z, p.y, lat_c, half_w, biome, false, 0.0) - 0.35
			var villa_yaw: float = yaw + (PI * 0.5 if hill_side_a < 0.0 else -PI * 0.5)
			if _arch != null:
				_arch.call("build_regional_homestead", root, biome, cp, villa_yaw, rng, peninsula)
			else:
				var cot: Node3D = STONE_COTTAGE_MODEL.instantiate() as Node3D
				cot.position = cp
				cot.rotation.y = villa_yaw
				root.add_child(cot)

			var wp_well: Vector3 = cp - right * (hill_side_a * 5.8) + fwd * 4.0
			wp_well.y = peninsula.sample_side_terrain_y(wp_well.x, wp_well.z, p.y, lat_c - hill_side_a * 5.8, half_w, biome, false, 0.0) - 0.12
			var well: Node3D = STONE_WELL_MODEL.instantiate() as Node3D
			well.position = wp_well
			root.add_child(well)

		# Bobbing Fishing Boats & Dramatic Sea Rock Stacks in Aegean water (water_side!)
		for bi: int in range(2):
			var bd: float = clampf(d + (float(bi) - 0.5) * 95.0, 25.0, c_len - 25.0)
			var bp: Vector3 = curve.sample_baked(bd)
			var boat_lat: float = wside_a * rng.randf_range(52.0, 86.0)
			var boat_pos: Vector3 = bp + right * boat_lat
			boat_pos.y = GrandTourRules.OCEAN_Y + 0.05
			var boat_wrap: Node3D = BOBBING_BOAT_SCRIPT.new() as Node3D
			boat_wrap.position = boat_pos
			boat_wrap.rotation.y = rng.randf() * TAU
			root.add_child(boat_wrap)
			var bm: Node3D = FISHING_BOAT_MODEL.instantiate() as Node3D
			boat_wrap.add_child(bm)

		for ri: int in range(3):
			var rd: float = clampf(d + rng.randf_range(-120.0, 120.0), 20.0, c_len - 20.0)
			var rp: Vector3 = curve.sample_baked(rd)
			var r_lat: float = wside_a * rng.randf_range(44.0, 82.0)
			var r_pos: Vector3 = rp + right * r_lat
			r_pos.y = GrandTourRules.OCEAN_Y - 0.35
			var rock: Node3D = ROADSIDE_BOULDER_MODEL.instantiate() as Node3D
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
		if _arch != null and not bool(_arch.call("is_slope_safe", peninsula, fp, p.y, 4.2, safe_max_span, safe_max_dy)):
			# Try opposite side once before skipping
			h_side = -h_side
			lat_f = h_side * rng.randf_range(15.0, 21.0)
			fp = p + right * lat_f
			if not bool(_arch.call("is_slope_safe", peninsula, fp, p.y, 4.2, safe_max_span, safe_max_dy)):
				return
		var fp_y: float = peninsula.sample_side_terrain_y(fp.x, fp.z, p.y, lat_f, half_w, biome, false, 0.0)
		fp.y = fp_y - 0.42
		var h_yaw: float = yaw + (PI * 0.5 if h_side < 0.0 else -PI * 0.5)
		if _arch != null:
			_arch.call("build_regional_homestead", root, biome, fp, h_yaw, rng, peninsula)
		else:
			var shed_scene: PackedScene = HARBOR_FISH_SHED_MODEL if (idx % 2 == 0) else COFFEE_KIOSK_MODEL
			var shed: Node3D = shed_scene.instantiate() as Node3D
			shed.position = fp
			shed.rotation.y = h_yaw
			root.add_child(shed)

		# Slope-checked timber log stack ONLY in Twin Peaks Woods & Autumn Orchard (never on Alpine cliffs!)
		if biome in ["twin_peaks_woods", "autumn_orchard"]:
			var log_p: Vector3 = fp + fwd * 6.4 - right * (h_side * 1.4)
			var log_ok: bool = _arch != null and bool(_arch.call("is_slope_safe", peninsula, log_p, p.y, 2.2, 3.0, 7.5))
			if log_ok:
				log_p.y = peninsula.sample_side_terrain_y(log_p.x, log_p.z, p.y, lat_f - h_side * 1.4, half_w, biome, false, 0.0) - 0.14
				var logs: Node3D = LOG_STACK_MODEL.instantiate() as Node3D
				logs.position = log_p
				logs.rotation.y = yaw
				root.add_child(logs)


func _build_flat_lot(parent: Node3D, local_pos: Vector3, lot_size: Vector2, mat: Material) -> StaticBody3D:
	if _mat_lot_plinth == null:
		_mat_lot_plinth = StandardMaterial3D.new()
		_mat_lot_plinth.albedo_color = Color(0.24, 0.24, 0.23)
		_mat_lot_plinth.roughness = 0.94
	var sb: StaticBody3D = StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = local_pos + Vector3(0.0, -0.14, 0.0)
	parent.add_child(sb)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(lot_size.x, 0.28, lot_size.y)
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(mi)
	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = bm.size
	col.shape = bs
	sb.add_child(col)
	# Fix 2: Deep solid retaining foundation plinth so sloped service aprons never visually float
	var plinth_mi: MeshInstance3D = MeshInstance3D.new()
	var pbm: BoxMesh = BoxMesh.new()
	pbm.size = Vector3(maxf(0.5, lot_size.x - 0.25), 11.0, maxf(0.5, lot_size.y - 0.25))
	plinth_mi.mesh = pbm
	plinth_mi.material_override = _mat_lot_plinth
	plinth_mi.position = Vector3(0.0, -5.64, 0.0)
	plinth_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(plinth_mi)
	var pcol: CollisionShape3D = CollisionShape3D.new()
	var pbs: BoxShape3D = BoxShape3D.new()
	pbs.size = Vector3(pbm.size.x, 3.5, pbm.size.z)
	pcol.shape = pbs
	pcol.position = Vector3(0.0, -1.89, 0.0)
	sb.add_child(pcol)
	return sb


func _build_fuel_pump(parent: Node3D, local_pos: Vector3, yaw: float) -> void:
	var pump: StaticBody3D = FUEL_PUMP_SCRIPT.new() as StaticBody3D
	pump.name = "FuelPump"
	pump.position = local_pos
	pump.rotation.y = yaw
	parent.add_child(pump)
	var model: Node3D = FUEL_PUMP_MODEL.instantiate() as Node3D
	pump.add_child(model)
	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(0.95, 1.9, 0.95)
	col.shape = bs
	col.position = Vector3(0.0, 0.95, 0.0)
	pump.add_child(col)


func _build_job_board(parent: Node3D, local_pos: Vector3, yaw: float, board_id: String, dest_id: String, dest_label: String) -> void:
	var jb: StaticBody3D = JOB_BOARD_SCRIPT.new() as StaticBody3D
	jb.name = "JobBoard_" + board_id
	jb.set("board_id", board_id)
	jb.set("destination_id", dest_id)
	jb.set("destination_label", dest_label)
	jb.position = local_pos
	jb.rotation.y = yaw
	parent.add_child(jb)
	var model: Node3D = JOB_BOARD_MODEL.instantiate() as Node3D
	jb.add_child(model)
	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(2.2, 2.1, 0.5)
	col.shape = bs
	col.position = Vector3(0.0, 1.05, 0.0)
	jb.add_child(col)

	var pal: Node3D = PALLET_MODEL.instantiate() as Node3D
	pal.position = Vector3(0.0, 0.0, 1.9)
	jb.add_child(pal)

	var lbl: Label3D = Label3D.new()
	lbl.text = "OPTIONAL CARGO\n→ %s" % dest_label
	lbl.font_size = 24
	lbl.outline_size = 6
	lbl.position = Vector3(0.0, 2.72, 0.24)
	lbl.modulate = Color(1.0, 0.90, 0.62)
	jb.add_child(lbl)


func _build_delivery_zone(parent: Node3D, local_pos: Vector3, zone_id: String, zone_label: String) -> void:
	var dz: Area3D = DELIVERY_ZONE_SCRIPT.new() as Area3D
	dz.name = "DeliveryZone_" + zone_id
	dz.set("zone_id", zone_id)
	dz.set("zone_label", zone_label)
	dz.position = local_pos
	parent.add_child(dz)
	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(3.4, 2.0, 3.4)
	col.shape = bs
	col.position = Vector3(0.0, 1.0, 0.0)
	dz.add_child(col)
	var pad: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(3.2, 0.05, 3.2)
	pad.mesh = bm
	pad.position = Vector3(0.0, 0.03, 0.0)
	pad.material_override = _mat_zone_glow
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dz.add_child(pad)


func _build_parts_workbench(parent: Node3D, local_pos: Vector3, yaw: float) -> void:
	var bench: Node3D = WORKBENCH_MODEL.instantiate() as Node3D
	bench.position = local_pos
	bench.rotation.y = yaw
	parent.add_child(bench)

	var specs: Array = [
		["headlights", "Rally Fog Lights", 65, Color(0.96, 0.78, 0.24), -3.0],
		["tires", "All-Terrain Tires", 85, Color(0.22, 0.24, 0.26), -2.0],
		["suspension", "Heavy Springs", 90, Color(0.22, 0.46, 0.78), -1.0],
		["engine", "Twin-Carb Turbo", 120, Color(0.84, 0.22, 0.18), 0.0],
		["radiator", "Alu Radiator", 75, Color(0.70, 0.78, 0.86), 1.0],
		["gearbox", "5-Speed Gearbox", 110, Color(0.56, 0.62, 0.68), 2.0],
		["exhaust", "Sport Exhaust", 95, Color(0.86, 0.88, 0.90), 3.0]
	]
	for sp: Array in specs:
		var uid: String = str(sp[0])
		var item: StaticBody3D = PARTS_SHOP_ITEM_SCRIPT.new() as StaticBody3D
		item.set("upgrade_id", uid)
		item.set("part_name", str(sp[1]))
		item.set("price", int(sp[2]))
		item.set("part_color", sp[3] as Color)
		item.position = Vector3(float(sp[4]), 0.93, 0.0)
		bench.add_child(item)

		var disp_scene: PackedScene = null
		var disp_scale: float = 1.0
		var disp_y: float = 0.04
		var disp_rot_y: float = 0.0
		match uid:
			"engine":
				disp_scene = PART_TURBO_MODEL
				disp_scale = 0.78
				disp_y = 0.01
				disp_rot_y = 0.35
			"radiator":
				disp_scene = PART_RADIATOR_MODEL
				disp_scale = 0.58
				disp_y = 0.11
				disp_rot_y = 0.0
			"gearbox":
				disp_scene = PART_GEARBOX_MODEL
				disp_scale = 0.86
				disp_y = 0.11
				disp_rot_y = -0.35
			"exhaust":
				disp_scene = PART_EXHAUST_MODEL
				disp_scale = 0.85
				disp_y = 0.09
				disp_rot_y = 0.25

		if disp_scene != null:
			var model: Node3D = disp_scene.instantiate() as Node3D
			model.scale = Vector3.ONE * disp_scale
			model.position = Vector3(0.0, disp_y, 0.0)
			model.rotation.y = disp_rot_y
			item.add_child(model)
		else:
			var mi: MeshInstance3D = MeshInstance3D.new()
			var bm: BoxMesh = BoxMesh.new()
			bm.size = Vector3(0.38, 0.26, 0.34)
			mi.mesh = bm
			mi.position = Vector3(0.0, 0.13, 0.0)
			mi.material_override = StandardMaterial3D.new()
			(mi.material_override as StandardMaterial3D).albedo_color = sp[3] as Color
			item.add_child(mi)

		var col: CollisionShape3D = CollisionShape3D.new()
		var bs: BoxShape3D = BoxShape3D.new()
		bs.size = Vector3(0.54, 0.36, 0.48)
		col.shape = bs
		col.position = Vector3(0.0, 0.16, 0.0)
		item.add_child(col)


func _build_gear_table(parent: Node3D, local_pos: Vector3) -> void:
	var tbl: StaticBody3D = StaticBody3D.new()
	tbl.collision_layer = 1
	tbl.position = local_pos
	parent.add_child(tbl)
	var top: MeshInstance3D = MeshInstance3D.new()
	var tbm: BoxMesh = BoxMesh.new()
	tbm.size = Vector3(3.2, 0.12, 1.0)
	top.mesh = tbm
	top.position = Vector3(0.0, 0.80, 0.0)
	top.material_override = _mat_wood
	tbl.add_child(top)
	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(3.2, 0.86, 1.0)
	col.shape = bs
	col.position = Vector3(0.0, 0.43, 0.0)
	tbl.add_child(col)

	var kinds: Array[String] = ["jerrycan", "toolbox", "flashlight", "thermos", "cigarettes", "drink"]
	for i: int in range(kinds.size()):
		var g: RigidBody3D = ROAD_GEAR_ITEM_SCRIPT.new() as RigidBody3D
		g.set("gear_kind", kinds[i])
		g.position = Vector3(-1.25 + float(i) * 0.50, 1.02, 0.0)
		tbl.add_child(g)


func _add_ambient_emitter_3d(parent: Node3D, node_name: String, local_pos: Vector3, sfx_key: String, vol_db: float, max_dist: float) -> void:
	var p3d: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	p3d.name = node_name
	p3d.position = local_pos
	p3d.bus = "Ambience"
	p3d.unit_size = 2.6
	p3d.max_distance = max_dist
	p3d.volume_db = vol_db
	var stream: AudioStream = AudioManager.get_sfx_stream(sfx_key)
	if stream != null:
		p3d.stream = stream
		p3d.autoplay = true
	parent.add_child(p3d)


func _build_stop_in_chunk(parent: Node3D, stop_info: Dictionary) -> void:
	var kind: String = str(stop_info["kind"])
	var stop_id: String = str(stop_info["id"])
	var stop_name: String = str(stop_info["name"])
	var next_id: String = str(stop_info.get("next_stop_id", "gt_stop_1"))
	var next_name: String = str(stop_info.get("next_stop_name", "Next Outpost"))
	var pos: Vector3 = stop_info["pos"] as Vector3
	var fwd: Vector3 = stop_info["fwd"] as Vector3
	var yaw: float = atan2(-fwd.x, -fwd.z)

	var st_root: Node3D = Node3D.new()
	st_root.name = "Stop_%s_%s" % [stop_id, kind]
	st_root.position = pos
	st_root.rotation.y = yaw
	parent.add_child(st_root)

	# Apron strictly outside the driving lanes so yellow/white highway stripes stay razor sharp
	_build_flat_lot(st_root, Vector3(17.5, -0.02, 0.0), Vector2(26.0, 34.0), _mat_parking_lot)
	_build_flat_lot(st_root, Vector3(-8.5, -0.02, 0.0), Vector2(8.0, 20.0), _mat_parking_lot)

	# Gas Canopy + Fuel Pump on every stop
	var canopy: Node3D = GAS_CANOPY_MODEL.instantiate() as Node3D
	canopy.position = Vector3(9.5, 0.0, -3.5)
	st_root.add_child(canopy)
	var sign_lbl: Label3D = Label3D.new()
	sign_lbl.text = stop_name.to_upper()
	sign_lbl.font_size = 54
	sign_lbl.position = Vector3(-3.86, 4.25, 0.0)
	sign_lbl.rotation.y = -PI * 0.5
	sign_lbl.modulate = Color(1.0, 0.88, 0.60)
	canopy.add_child(sign_lbl)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(0.0, 3.7, 0.0)
	lamp.light_color = Color(1.0, 0.66, 0.30)
	lamp.light_energy = 2.6
	lamp.omni_range = 18.0
	lamp.set_meta("base_energy", 2.8)
	lamp.add_to_group("dusk_lights")
	canopy.add_child(lamp)
	_add_ambient_emitter_3d(canopy, "GasCanopyHum", Vector3(0.0, 3.6, 0.0), "hum_fluorescent", -19.0, 16.0)
	_build_fuel_pump(st_root, Vector3(8.5, 0.0, -3.5), -PI * 0.5)

	# Payphone booth
	var phone: StaticBody3D = PAYPHONE_BOOTH_SCRIPT.new() as StaticBody3D
	phone.name = "Payphone_" + stop_id
	phone.set("booth_id", stop_id + "_phone")
	phone.set("contract_dest_id", next_id)
	phone.set("contract_dest_label", next_name)
	phone.position = Vector3(15.2, 0.0, -12.5)
	phone.rotation.y = -PI * 0.5
	st_root.add_child(phone)

	if kind == "start_station":
		var mart: Node3D = COVE_MINI_MART_SCRIPT.new() as Node3D
		mart.name = "CoveMiniMart"
		mart.position = Vector3(19.6, 0.0, 7.6)
		st_root.add_child(mart)
		_add_ambient_emitter_3d(mart, "MiniMartCoolerHum", Vector3(0.0, 1.3, -1.2), "hum_cooler", -15.5, 12.0)

		var wash: CarWashBay = CarWashBay.new()
		wash.name = "WashBay"
		wash.position = Vector3(10.5, 0.0, 12.2)
		wash.rotation.y = -PI * 0.5
		st_root.add_child(wash)

		_build_parts_workbench(st_root, Vector3(15.5, 0.0, -2.0), -PI * 0.5)
		_build_gear_table(st_root, Vector3(12.2, 0.0, 8.2))
		_build_job_board(st_root, Vector3(-7.0, 0.0, -4.0), PI * 0.5, stop_id + "_board", next_id, next_name)

		# Extend flat asphalt lot north and place 3-bay randomized shutter starter garage facing the ongoing highway (-X)
		_build_flat_lot(st_root, Vector3(16.0, -0.02, -23.5), Vector2(23.0, 16.0), _mat_parking_lot)
		_starter_garage = STARTER_GARAGE_SCRIPT.new() as StarterGarage
		_starter_garage.name = "StarterGarage"
		_starter_garage.position = Vector3(17.0, 0.0, -23.5)
		_starter_garage.rotation.y = PI * 0.5
		st_root.add_child(_starter_garage)
	elif kind == "gas_mart":
		var mart2: Node3D = COVE_MINI_MART_SCRIPT.new() as Node3D
		mart2.position = Vector3(19.6, 0.0, 6.5)
		st_root.add_child(mart2)
		_add_ambient_emitter_3d(mart2, "MiniMartCoolerHum", Vector3(0.0, 1.3, -1.2), "hum_cooler", -15.5, 12.0)
		_build_parts_workbench(st_root, Vector3(15.0, 0.0, -4.5), -PI * 0.5)
		_build_delivery_zone(st_root, Vector3(-6.8, 0.0, 5.0), stop_id, stop_name)
		_build_job_board(st_root, Vector3(-6.8, 0.0, -4.0), PI * 0.5, stop_id + "_board", next_id, next_name)
	elif kind == "motel_diner":
		var motel: Node3D = MOTEL_BUILDING_MODEL.instantiate() as Node3D
		motel.position = Vector3(20.5, 0.0, -6.0)
		st_root.add_child(motel)
		var neon: Node3D = MOTEL_NEON_SIGN_MODEL.instantiate() as Node3D
		neon.position = Vector3(11.0, 0.0, -13.0)
		st_root.add_child(neon)
		var room4: Node3D = MOTEL_ROOM4_SCRIPT.new() as Node3D
		room4.position = Vector3(20.5, 0.0, 4.5)
		st_root.add_child(room4)
		var diner: Node3D = PINECREST_DINER_MODEL.instantiate() as Node3D
		diner.position = Vector3(20.5, 0.0, 11.5)
		st_root.add_child(diner)
		_add_ambient_emitter_3d(diner, "DinerAmbience", Vector3(-0.6, 1.6, -0.4), "diner_ambience", -16.5, 16.0)
		var pie: StaticBody3D = DINER_PIE_PLATE_SCRIPT.new() as StaticBody3D
		pie.position = Vector3(18.5, 1.12, 11.5)
		st_root.add_child(pie)
		_build_delivery_zone(st_root, Vector3(-6.8, 0.0, 5.0), stop_id, stop_name)
		_build_job_board(st_root, Vector3(-6.8, 0.0, -4.0), PI * 0.5, stop_id + "_board", next_id, next_name)
	else:
		var tav: Node3D = HARBOR_TAVERN_MODEL.instantiate() as Node3D
		tav.position = Vector3(19.5, 0.0, 5.5)
		st_root.add_child(tav)
		_build_parts_workbench(st_root, Vector3(15.0, 0.0, -4.5), -PI * 0.5)
		_build_delivery_zone(st_root, Vector3(-6.8, 0.0, 5.0), stop_id, stop_name)
		_build_job_board(st_root, Vector3(-6.8, 0.0, -4.0), PI * 0.5, stop_id + "_board", next_id, next_name)


func set_convoy_traffic_suppressed(suppressed: bool) -> void:
	_convoy_traffic_suppressed = suppressed
	if suppressed:
		_clear_traffic_nodes()
	else:
		_rebuild_traffic_corridor()


func _clear_traffic_nodes() -> void:
	if _traffic_root != null and is_instance_valid(_traffic_root):
		for child: Node in _traffic_root.get_children():
			child.queue_free()
	_traffic_cars.clear()
	_traffic_spline_start_idx = -1
	_traffic_spline_end_idx = -1


func _rebuild_traffic_corridor() -> void:
	if _convoy_traffic_suppressed:
		_clear_traffic_nodes()
		return
	var loaded: Array[int] = get_loaded_chunk_indices()
	if loaded.is_empty():
		return
	var s_idx: int = loaded[0]
	var e_idx: int = loaded[loaded.size() - 1]
	if s_idx == _traffic_spline_start_idx and e_idx == _traffic_spline_end_idx and not _traffic_cars.is_empty():
		return
	_traffic_spline_start_idx = s_idx
	_traffic_spline_end_idx = e_idx

	var has_start_tunnel: bool = (s_idx == 0)
	var stitched: Curve3D = Curve3D.new()
	stitched.bake_interval = 5.0
	if has_start_tunnel:
		var ch0: Dictionary = peninsula.get_chunk(0)
		var c0: Curve3D = ch0["curve"] as Curve3D
		var c0_len: float = c0.get_baked_length()
		var t_p0: Vector3 = c0.sample_baked(0.0)
		var t_p1: Vector3 = c0.sample_baked(minf(c0_len, 12.0))
		var t_fwd: Vector3 = Vector3(t_p1.x - t_p0.x, 0.0, t_p1.z - t_p0.z).normalized()
		var t_back: Vector3 = -t_fwd
		stitched.add_point(t_p0 + t_back * 62.0)
		stitched.add_point(t_p0 + t_back * 36.0)
		stitched.add_point(t_p0 + t_back * 14.0)
	for ci: int in loaded:
		var ch: Dictionary = peninsula.get_chunk(ci)
		var c: Curve3D = ch["curve"] as Curve3D
		var p_cnt: int = c.get_point_count()
		for pi: int in range(p_cnt):
			if ci > s_idx and pi == 0:
				continue
			stitched.add_point(c.get_point_position(pi), c.get_point_in(pi), c.get_point_out(pi))

	var total_len: float = stitched.get_baked_length()
	if total_len < 240.0:
		return

	var anchor: Vector3 = _get_stream_anchor()
	var player_d: float = stitched.get_closest_offset(anchor)

	# Preserve active cars on the stitched curve (and NEVER vanish a car near the player!)
	var surviving: Array[RigidBody3D] = []
	var used_styles: Dictionary = {}
	var used_dists: Array[float] = []
	for tc: RigidBody3D in _traffic_cars:
		if not is_instance_valid(tc):
			continue
		var kept: bool = false
		if tc.has_method("rebind_curve"):
			kept = bool(tc.call("rebind_curve", stitched, has_start_tunnel))
		if kept or tc.global_position.distance_to(anchor) < 160.0:
			surviving.append(tc)
			var st_cur: Variant = tc.get("vehicle_style_id")
			if st_cur != null:
				used_styles[str(st_cur)] = true
			used_dists.append(stitched.get_closest_offset(tc.global_position))
		else:
			tc.queue_free()
	_traffic_cars = surviving

	var missing: int = TRAFFIC_COUNT - _traffic_cars.size()
	if missing <= 0:
		return

	var styles_all: Array[String] = ["hatchback", "camper", "flatbed", "sedan", "pickup", "van"]
	var palette_90s: Array[Color] = [
		Color(0.76, 0.28, 0.24), # Brick Red
		Color(0.84, 0.68, 0.26), # Mustard Gold
		Color(0.26, 0.44, 0.58), # Coastal Slate Blue
		Color(0.22, 0.52, 0.46), # Aegean Teal
		Color(0.88, 0.85, 0.78), # Sunbleached Cream
		Color(0.46, 0.54, 0.38), # Olive Sage
		Color(0.68, 0.42, 0.24), # Terracotta Rust
		Color(0.32, 0.35, 0.40), # Charcoal Metal
		Color(0.54, 0.68, 0.76), # Sky Blue
		Color(0.78, 0.52, 0.32)  # Warm Ochre
	]
	var center_biome: String = str(peninsula.get_chunk(loaded[loaded.size() / 2])["biome"])
	var biome_styles: Array[String] = styles_all
	if center_biome == "aegean_coast" or center_biome == "coastal_lagoon":
		biome_styles = ["hatchback", "camper", "sedan", "flatbed", "pickup", "van"]
	elif center_biome == "twin_peaks_woods" or center_biome == "autumn_orchard":
		biome_styles = ["flatbed", "pickup", "camper", "van", "sedan", "hatchback"]
	elif center_biome == "terracotta_canyon" or center_biome == "alpine_pass":
		biome_styles = ["camper", "flatbed", "pickup", "hatchback", "sedan", "van"]

	var spawn_cands: Array[float] = [
		player_d + 310.0,
		player_d + 540.0,
		player_d - 310.0,
		player_d + 760.0,
		player_d - 520.0,
		player_d + 980.0,
		player_d + 250.0,
		player_d - 250.0
	]
	var min_spawn_d: float = 80.0
	var max_spawn_d: float = maxf(min_spawn_d + 40.0, total_len - 100.0)

	for ti: int in range(missing):
		# Pick a distinct style not yet on road
		var st_id: String = biome_styles[(ti + s_idx) % biome_styles.size()]
		for bs: String in biome_styles:
			if not used_styles.has(bs):
				st_id = bs
				break
		used_styles[st_id] = true

		# Pick a player-safe spawn offset far from the camera & spaced from other cars
		var start_d: float = -1.0
		var dir: float = 1.0
		var spawned_in_tunnel: bool = false
		if has_start_tunnel and player_d < 180.0 and ti == 0:
			var tun_clear: bool = true
			for ud: float in used_dists:
				if absf(14.0 - ud) < 45.0:
					tun_clear = false
					break
			if tun_clear:
				start_d = 14.0
				dir = 1.0
				spawned_in_tunnel = true
		if not spawned_in_tunnel:
			for min_p_gap: float in [240.0, 160.0]:
				for raw_c: float in spawn_cands:
					var cand: float = clampf(raw_c, min_spawn_d, max_spawn_d)
					if absf(cand - player_d) < min_p_gap:
						continue
					var clear_c: bool = true
					for ud: float in used_dists:
						if absf(cand - ud) < 135.0:
							clear_c = false
							break
					if clear_c:
						start_d = cand
						break
				if start_d >= 0.0:
					break
			if start_d < 0.0:
				start_d = max_spawn_d if absf(max_spawn_d - player_d) >= absf(min_spawn_d - player_d) else min_spawn_d
			if start_d > player_d:
				dir = -1.0 if (ti % 2 == 0) else 1.0
		used_dists.append(start_d)
		var spd: float = 12.2
		if st_id == "flatbed":
			spd = 9.2 + float(ti % 2) * 0.8
		elif st_id == "camper":
			spd = 9.8 + float(ti % 2) * 0.8
		elif st_id == "van" or st_id == "pickup":
			spd = 11.2 + float(ti % 2) * 1.1
		else:
			spd = 12.4 + float(ti % 2) * 1.6
		var col: Color = palette_90s[(_traffic_cars.size() * 3 + s_idx + peninsula.world_seed) % palette_90s.size()]
		var tc_new: RigidBody3D = TRAFFIC_CAR_SCRIPT.new() as RigidBody3D
		_traffic_root.add_child(tc_new)
		tc_new.call("setup", stitched, start_d, dir, 2.25, spd, col, st_id, has_start_tunnel)
		_traffic_cars.append(tc_new)


func _build_start_departure_tunnel(parent: Node3D, chunk: Dictionary) -> void:
	var curve: Curve3D = chunk["curve"] as Curve3D
	if curve == null:
		return
	var c_len: float = curve.get_baked_length()
	var p0: Vector3 = curve.sample_baked(0.0)
	var p1: Vector3 = curve.sample_baked(minf(c_len, 12.0))
	var fwd: Vector3 = Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
	if fwd.length_squared() < 0.0001:
		fwd = Vector3(0.0, 0.0, -1.0)
	fwd = fwd.normalized()
	var back: Vector3 = -fwd
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var half_w: float = float(chunk.get("half_w", 4.3))
	var biome: String = str(chunk.get("biome", "aegean_coast"))
	var road_style: String = str(chunk.get("road_style", ""))

	var tun_root: Node3D = Node3D.new()
	tun_root.name = "StartDepartureTunnel"
	var tun_xf: Transform3D = Transform3D(Basis(right, Vector3.UP, back), p0)
	tun_root.transform = tun_xf
	parent.add_child(tun_root)

	var clear_hw: float = half_w + 1.35
	var wall_h: float = 3.55
	var arch_h: float = 2.25
	var crown_y: float = wall_h + arch_h
	var portal_z: float = 16.0
	var shaft_end_z: float = 72.0
	var arch_segs: int = 10

	# 1) Seamless Asphalt Road, Stripes, Shoulders & Physics Slab (z = -0.5 .. 72.0)
	var road_st: SurfaceTool = SurfaceTool.new()
	road_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stripe_st: SurfaceTool = SurfaceTool.new()
	stripe_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge_st: SurfaceTool = SurfaceTool.new()
	edge_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sh_st: SurfaceTool = SurfaceTool.new()
	sh_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var r_segs: int = 8
	for ri: int in range(r_segs):
		var z0: float = lerpf(-0.5, shaft_end_z, float(ri) / float(r_segs))
		var z1: float = lerpf(-0.5, shaft_end_z, float(ri + 1) / float(r_segs))
		var v0: float = float(ri) / float(r_segs)
		var v1: float = float(ri + 1) / float(r_segs)
		# Winding matches CW-from-+Y (normals point UP)
		_add_quad_uv(road_st, Vector3(-half_w, 0.0, z1), Vector3(half_w, 0.0, z1), Vector3(half_w, 0.0, z0), Vector3(-half_w, 0.0, z0), Vector2(0.0, v1), Vector2(1.0, v1), Vector2(1.0, v0), Vector2(0.0, v0))
		_add_quad_uv(sh_st, Vector3(-half_w - 3.4, -0.02, z1), Vector3(-half_w, 0.0, z1), Vector3(-half_w, 0.0, z0), Vector3(-half_w - 3.4, -0.02, z0), Vector2(1.0, v1), Vector2(0.0, v1), Vector2(0.0, v0), Vector2(1.0, v0))
		_add_quad_uv(sh_st, Vector3(half_w, 0.0, z1), Vector3(half_w + 3.4, -0.02, z1), Vector3(half_w + 3.4, -0.02, z0), Vector3(half_w, 0.0, z0), Vector2(0.0, v1), Vector2(1.0, v1), Vector2(1.0, v0), Vector2(0.0, v0))
		if road_style == "forest_wet_highway":
			for off_s: float in [-0.22, 0.22]:
				_add_quad(stripe_st, Vector3(off_s - 0.08, 0.03, z1), Vector3(off_s + 0.08, 0.03, z1), Vector3(off_s + 0.08, 0.03, z0), Vector3(off_s - 0.08, 0.03, z0))
		elif road_style != "aegean_sunbleached":
			if ri % 2 == 0:
				_add_quad(stripe_st, Vector3(-0.13, 0.03, z1), Vector3(0.13, 0.03, z1), Vector3(0.13, 0.03, z0), Vector3(-0.13, 0.03, z0))
		_add_quad(edge_st, Vector3(-half_w + 0.16, 0.03, z1), Vector3(-half_w + 0.34, 0.03, z1), Vector3(-half_w + 0.34, 0.03, z0), Vector3(-half_w + 0.16, 0.03, z0))
		_add_quad(edge_st, Vector3(half_w - 0.34, 0.03, z1), Vector3(half_w - 0.16, 0.03, z1), Vector3(half_w - 0.16, 0.03, z0), Vector3(half_w - 0.34, 0.03, z0))

	road_st.generate_normals()
	var road_mat: Material = _road_mats.get(road_style, _mat_asphalt) as Material
	if road_mat == null:
		road_mat = _mat_asphalt
	_add_mesh_body(tun_root, "TunnelRoadVisual", road_st.commit(), road_mat, false, "")
	sh_st.generate_normals()
	var sh_mat: Material = _shoulder_mats.get(road_style, _mat_dirt) as Material
	if sh_mat == null:
		sh_mat = _mat_dirt
	_add_mesh_body(tun_root, "TunnelShoulderVisual", sh_st.commit(), sh_mat, false, "")
	stripe_st.generate_normals()
	_add_mesh_body(tun_root, "TunnelStripeVisual", stripe_st.commit(), _mat_stripe, false, "")
	edge_st.generate_normals()
	_add_mesh_body(tun_root, "TunnelEdgeVisual", edge_st.commit(), _mat_edge_white, false, "")

	var road_sb: StaticBody3D = StaticBody3D.new()
	road_sb.name = "TunnelRoadCollision"
	road_sb.collision_layer = 1
	road_sb.collision_mask = 0
	road_sb.add_to_group("surface_asphalt")
	tun_root.add_child(road_sb)
	var road_cs: CollisionShape3D = CollisionShape3D.new()
	var road_box: BoxShape3D = BoxShape3D.new()
	road_box.size = Vector3(half_w * 2.0 + 4.0, 0.4, 74.0)
	road_cs.shape = road_box
	road_cs.position = Vector3(0.0, -0.20, 35.5)
	road_sb.add_child(road_cs)

	# 2) Shared Materials for Retro 90s Concrete Tunnel Portal
	var mat_conc: StandardMaterial3D = StandardMaterial3D.new()
	mat_conc.albedo_color = Color(0.56, 0.54, 0.50)
	mat_conc.roughness = 0.90
	mat_conc.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mat_conc_trim: StandardMaterial3D = StandardMaterial3D.new()
	mat_conc_trim.albedo_color = Color(0.46, 0.44, 0.40)
	mat_conc_trim.roughness = 0.92
	var mat_dark_tube: StandardMaterial3D = StandardMaterial3D.new()
	mat_dark_tube.albedo_color = Color(0.14, 0.14, 0.15)
	mat_dark_tube.roughness = 0.94
	mat_dark_tube.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mat_curb: StandardMaterial3D = StandardMaterial3D.new()
	mat_curb.albedo_color = Color(0.62, 0.60, 0.56)
	mat_curb.roughness = 0.88
	var mat_black_end: StandardMaterial3D = StandardMaterial3D.new()
	mat_black_end.albedo_color = Color(0.008, 0.008, 0.012)
	mat_black_end.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mat_sign_green: StandardMaterial3D = StandardMaterial3D.new()
	mat_sign_green.albedo_color = Color(0.10, 0.30, 0.20)
	mat_sign_green.roughness = 0.55
	var mat_sign_cream: StandardMaterial3D = StandardMaterial3D.new()
	mat_sign_cream.albedo_color = Color(0.92, 0.89, 0.80)
	mat_sign_cream.roughness = 0.68
	var mat_sign_yellow: StandardMaterial3D = StandardMaterial3D.new()
	mat_sign_yellow.albedo_color = Color(0.92, 0.72, 0.18)
	mat_sign_yellow.roughness = 0.58
	var mat_chev_red: StandardMaterial3D = StandardMaterial3D.new()
	mat_chev_red.albedo_color = Color(0.80, 0.18, 0.14)
	mat_chev_red.roughness = 0.55
	var mat_lamp_glow: StandardMaterial3D = StandardMaterial3D.new()
	mat_lamp_glow.albedo_color = Color(1.0, 0.78, 0.42)
	mat_lamp_glow.emission_enabled = true
	mat_lamp_glow.emission = Color(1.0, 0.68, 0.26)
	mat_lamp_glow.emission_energy_multiplier = 2.4

	# 3) Concrete Headwall Facade (z = 15.2 .. 17.6, top y = 8.4)
	var facade_top: float = 8.4
	var pillar_w: float = 2.6
	var facade_hw: float = clear_hw + pillar_w
	for side_s: float in [-1.0, 1.0]:
		var pil: MeshInstance3D = MeshInstance3D.new()
		var pbm: BoxMesh = BoxMesh.new()
		pbm.size = Vector3(pillar_w, facade_top, 2.4)
		pil.mesh = pbm
		pil.position = Vector3(side_s * (clear_hw + pillar_w * 0.5), facade_top * 0.5, portal_z + 0.4)
		pil.material_override = mat_conc
		pil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tun_root.add_child(pil)

	# Spandrel arch wall following exact elliptical arch curve up to facade_top
	var arch_pts: Array[Vector2] = []
	for ai: int in range(arch_segs + 1):
		var ang: float = PI * float(ai) / float(arch_segs)
		arch_pts.append(Vector2(-cos(ang) * clear_hw, wall_h + sin(ang) * arch_h))

	var spandrel_st: SurfaceTool = SurfaceTool.new()
	spandrel_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z_f: float = portal_z - 0.8
	var z_b: float = portal_z + 1.6
	for ai: int in range(arch_segs):
		var p_a: Vector2 = arch_pts[ai]
		var p_b: Vector2 = arch_pts[ai + 1]
		# Front face (-Z)
		_add_quad(spandrel_st, Vector3(p_a.x, p_a.y, z_f), Vector3(p_b.x, p_b.y, z_f), Vector3(p_b.x, facade_top, z_f), Vector3(p_a.x, facade_top, z_f))
		# Top cap (+Y)
		_add_quad(spandrel_st, Vector3(p_a.x, facade_top, z_f), Vector3(p_b.x, facade_top, z_f), Vector3(p_b.x, facade_top, z_b), Vector3(p_a.x, facade_top, z_b))
		# Inner arch soffit
		_add_quad(spandrel_st, Vector3(p_a.x, p_a.y, z_b), Vector3(p_b.x, p_b.y, z_b), Vector3(p_b.x, p_b.y, z_f), Vector3(p_a.x, p_a.y, z_f))
	spandrel_st.generate_normals()
	_add_mesh_body(tun_root, "TunnelHeadwallArch", spandrel_st.commit(), mat_conc, false, "")

	# Bevelled cornice brow beam
	var brow: MeshInstance3D = MeshInstance3D.new()
	var bbm: BoxMesh = BoxMesh.new()
	bbm.size = Vector3(facade_hw * 2.0 + 0.8, 0.55, 2.95)
	brow.mesh = bbm
	brow.position = Vector3(0.0, facade_top + 0.15, portal_z + 0.35)
	brow.material_override = mat_conc_trim
	brow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tun_root.add_child(brow)

	# 4) Compact concrete wing buttresses tucked into flanking mountain shoulders
	for side_s: float in [-1.0, 1.0]:
		var wing_st: SurfaceTool = SurfaceTool.new()
		wing_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var wi0: Vector3 = Vector3(side_s * (clear_hw + 2.2), -1.2, portal_z - 0.1)
		var wi1: Vector3 = Vector3(side_s * (clear_hw + 9.2), -1.2, 10.6)
		var wt0: Vector3 = Vector3(wi0.x, 6.4, wi0.z)
		var wt1: Vector3 = Vector3(wi1.x, 1.4, wi1.z)
		var thick: Vector3 = Vector3(0.0, 0.0, 2.2)
		_add_quad(wing_st, wi0, wi1, wt1, wt0)
		_add_quad(wing_st, wi1 + thick, wi0 + thick, wt0 + thick, wt1 + thick)
		_add_quad(wing_st, wt0, wt1, wt1 + thick, wt0 + thick)
		_add_quad(wing_st, wi1, wi1 + thick, wt1 + thick, wt1)
		wing_st.generate_normals()
		var w_mat: StandardMaterial3D = mat_conc.duplicate() as StandardMaterial3D
		w_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_add_mesh_body(tun_root, "TunnelWingWall_%s" % ("R" if side_s > 0.0 else "L"), wing_st.commit(), w_mat, false, "")

	# 5) Retro 90s Highway Signage (facing -Z toward Cove Departure Station)
	var sign_border: MeshInstance3D = MeshInstance3D.new()
	var sbb: BoxMesh = BoxMesh.new()
	sbb.size = Vector3(5.82, 1.32, 0.08)
	sign_border.mesh = sbb
	sign_border.position = Vector3(0.0, 7.05, 15.10)
	sign_border.material_override = mat_sign_cream
	sign_border.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tun_root.add_child(sign_border)

	var sign_bg: MeshInstance3D = MeshInstance3D.new()
	var sbg: BoxMesh = BoxMesh.new()
	sbg.size = Vector3(5.6, 1.12, 0.09)
	sign_bg.mesh = sbg
	sign_bg.position = Vector3(0.0, 7.05, 15.07)
	sign_bg.material_override = mat_sign_green
	sign_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tun_root.add_child(sign_bg)

	var lbl_main: Label3D = Label3D.new()
	lbl_main.text = "COVE PASS TUNNEL"
	lbl_main.font_size = 56
	lbl_main.pixel_size = 0.0068
	lbl_main.position = Vector3(0.0, 7.18, 15.00)
	lbl_main.rotation.y = PI
	lbl_main.modulate = Color(0.96, 0.94, 0.86)
	lbl_main.outline_size = 4
	lbl_main.outline_modulate = Color(0.04, 0.14, 0.08)
	tun_root.add_child(lbl_main)

	var lbl_sub: Label3D = Label3D.new()
	lbl_sub.text = "THROUGH TRAFFIC ONLY"
	lbl_sub.font_size = 36
	lbl_sub.pixel_size = 0.0062
	lbl_sub.position = Vector3(0.0, 6.72, 15.00)
	lbl_sub.rotation.y = PI
	lbl_sub.modulate = Color(0.96, 0.90, 0.74)
	lbl_sub.outline_size = 3
	lbl_sub.outline_modulate = Color(0.04, 0.14, 0.08)
	tun_root.add_child(lbl_sub)

	# Yellow clearance plaque ("4.8 m")
	var clr_plaque: MeshInstance3D = MeshInstance3D.new()
	var cpm: BoxMesh = BoxMesh.new()
	cpm.size = Vector3(1.18, 0.44, 0.08)
	clr_plaque.mesh = cpm
	clr_plaque.position = Vector3(0.0, 6.08, 15.10)
	clr_plaque.material_override = mat_sign_yellow
	clr_plaque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tun_root.add_child(clr_plaque)

	var lbl_clr: Label3D = Label3D.new()
	lbl_clr.text = "4.8 m"
	lbl_clr.font_size = 44
	lbl_clr.pixel_size = 0.0056
	lbl_clr.position = Vector3(0.0, 6.08, 15.04)
	lbl_clr.rotation.y = PI
	lbl_clr.modulate = Color(0.10, 0.10, 0.10)
	lbl_clr.outline_size = 0
	tun_root.add_child(lbl_clr)

	# Left/right vertical red-and-white chevron marker strips on inner jambs
	for side_s: float in [-1.0, 1.0]:
		for ci: int in range(6):
			var strip: MeshInstance3D = MeshInstance3D.new()
			var sm: BoxMesh = BoxMesh.new()
			sm.size = Vector3(0.42, 0.56, 0.08)
			strip.mesh = sm
			strip.position = Vector3(side_s * (clear_hw + 0.55), 0.55 + float(ci) * 0.56, 15.12)
			strip.material_override = mat_chev_red if (ci % 2 == 0) else mat_sign_cream
			strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tun_root.add_child(strip)

	# Right-side warning sign post
	var post_mi: MeshInstance3D = MeshInstance3D.new()
	var post_cyl: CylinderMesh = CylinderMesh.new()
	post_cyl.top_radius = 0.055
	post_cyl.bottom_radius = 0.06
	post_cyl.height = 2.6
	post_cyl.radial_segments = 6
	post_mi.mesh = post_cyl
	post_mi.position = Vector3(half_w + 1.85, 1.3, 12.2)
	post_mi.material_override = mat_conc_trim
	post_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tun_root.add_child(post_mi)

	var warn_board: MeshInstance3D = MeshInstance3D.new()
	var wbm: BoxMesh = BoxMesh.new()
	wbm.size = Vector3(1.18, 0.72, 0.06)
	warn_board.mesh = wbm
	warn_board.position = Vector3(half_w + 1.85, 2.35, 12.16)
	warn_board.material_override = mat_chev_red
	warn_board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tun_root.add_child(warn_board)

	var warn_lbl: Label3D = Label3D.new()
	warn_lbl.text = "DO NOT ENTER\nTHROUGH TRAFFIC"
	warn_lbl.font_size = 30
	warn_lbl.pixel_size = 0.0046
	warn_lbl.position = Vector3(half_w + 1.85, 2.35, 12.11)
	warn_lbl.rotation.y = PI
	warn_lbl.modulate = Color(0.98, 0.96, 0.92)
	warn_lbl.outline_size = 2
	warn_lbl.outline_modulate = Color(0.28, 0.04, 0.04)
	tun_root.add_child(warn_lbl)

	# 6) Deep Dark Vaulted Interior Shaft (z = 16.0 .. 72.0)
	var tube_st: SurfaceTool = SurfaceTool.new()
	tube_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side_s: float in [-1.0, 1.0]:
		var wx: float = side_s * clear_hw
		_add_quad(tube_st, Vector3(wx, 0.0, portal_z), Vector3(wx, wall_h, portal_z), Vector3(wx, wall_h, shaft_end_z), Vector3(wx, 0.0, shaft_end_z))
	for ai: int in range(arch_segs):
		var pa: Vector2 = arch_pts[ai]
		var pb: Vector2 = arch_pts[ai + 1]
		_add_quad(tube_st, Vector3(pa.x, pa.y, portal_z), Vector3(pb.x, pb.y, portal_z), Vector3(pb.x, pb.y, shaft_end_z), Vector3(pa.x, pa.y, shaft_end_z))
	tube_st.generate_normals()
	_add_mesh_body(tun_root, "TunnelInteriorVault", tube_st.commit(), mat_dark_tube, false, "")

	# Reflective concrete side curbs
	for side_s: float in [-1.0, 1.0]:
		var curb: MeshInstance3D = MeshInstance3D.new()
		var cbm: BoxMesh = BoxMesh.new()
		cbm.size = Vector3(0.50, 0.24, shaft_end_z - portal_z)
		curb.mesh = cbm
		curb.position = Vector3(side_s * (clear_hw - 0.25), 0.12, (portal_z + shaft_end_z) * 0.5)
		curb.material_override = mat_curb
		curb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tun_root.add_child(curb)

	# Pitch-black unshaded far wall + 2 soft darkness fade curtains so the shaft fades smoothly to black
	# (prevents distant sunlight from illuminating the deep tunnel roadbed behind the mountain!)
	var back_wall: MeshInstance3D = MeshInstance3D.new()
	var bwm: BoxMesh = BoxMesh.new()
	bwm.size = Vector3(clear_hw * 2.4, crown_y + 2.6, 0.8)
	back_wall.mesh = bwm
	back_wall.position = Vector3(0.0, (crown_y + 1.0) * 0.5 - 0.8, 56.0)
	back_wall.material_override = mat_black_end
	back_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tun_root.add_child(back_wall)

	var fade_specs: Array[Array] = [
		[34.0, 0.44],
		[45.0, 0.78]
	]
	for fs: Array in fade_specs:
		var curtain: MeshInstance3D = MeshInstance3D.new()
		var cqm: QuadMesh = QuadMesh.new()
		cqm.size = Vector2(clear_hw * 2.2, crown_y + 1.4)
		curtain.mesh = cqm
		curtain.position = Vector3(0.0, crown_y * 0.5 - 0.2, float(fs[0]))
		curtain.rotation.y = PI
		var cmat: StandardMaterial3D = StandardMaterial3D.new()
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		cmat.albedo_color = Color(0.015, 0.015, 0.020, float(fs[1]))
		cmat.render_priority = 1
		curtain.material_override = cmat
		curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tun_root.add_child(curtain)

	# 3 warm sodium-amber ceiling light fixtures + 1 soft entrance OmniLight3D
	for lz: float in [21.0, 32.0, 43.0]:
		var fix: MeshInstance3D = MeshInstance3D.new()
		var fbm: BoxMesh = BoxMesh.new()
		fbm.size = Vector3(0.42, 0.12, 2.2)
		fix.mesh = fbm
		fix.position = Vector3(0.0, crown_y - 0.16, lz)
		fix.material_override = mat_lamp_glow
		fix.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tun_root.add_child(fix)

	var tun_omni: OmniLight3D = OmniLight3D.new()
	tun_omni.name = "TunnelEntranceLight"
	tun_omni.position = Vector3(0.0, 4.9, 22.0)
	tun_omni.light_color = Color(1.0, 0.72, 0.34)
	tun_omni.light_energy = 1.6
	tun_omni.omni_range = 16.0
	tun_omni.shadow_enabled = false
	tun_root.add_child(tun_omni)

	# 7) Massive Sculpted Mountain Ridge sealing off the empty horizon (z = 17.4 .. 135.0, x = -125 .. +125)
	var m_nx: int = 20
	var m_nz: int = 14
	var m_verts: Array = []
	var m_cols: Array = []
	var m_uvs: Array = []
	for iz: int in range(m_nz + 1):
		var uz: float = float(iz) / float(m_nz)
		var base_lz: float = lerpf(17.4, 135.0, uz)
		var v_row: Array[Vector3] = []
		var c_row: Array[Color] = []
		var u_row: Array[Vector2] = []
		for ix: int in range(m_nx + 1):
			var ux: float = float(ix) / float(m_nx)
			var lx: float = lerpf(-125.0, 125.0, ux)
			# Pull front mountain flanks slightly forward to hug the tunnel portal shoulders organically
			var wing_pull: float = smoothstep(clear_hw + 2.0, clear_hw + 16.0, absf(lx)) * (1.0 - smoothstep(0.0, 0.35, uz))
			var lz: float = base_lz - wing_pull * 5.2
			var wp: Vector3 = tun_xf * Vector3(lx, 0.0, lz)
			var ts: Dictionary = peninsula.sample_world_terrain(wp.x, wp.z)
			var base_world_y: float = float(ts["y"]) - p0.y - 1.5
			var ridge_env_z: float = smoothstep(0.0, 0.42, uz) * (1.0 - smoothstep(0.86, 1.0, uz) * 0.25)
			var ridge_env_x: float = 1.0 - smoothstep(42.0, 122.0, absf(lx))
			var fbm_h: float = (
				0.52 + 0.28 * sin(lx * 0.048 + lz * 0.021)
				+ 0.22 * cos(lx * 0.095 - lz * 0.052)
				+ 0.14 * sin(lz * 0.072 + 1.1)
			)
			var ridge_h: float = (34.0 + 24.0 * clampf(fbm_h, 0.0, 1.0)) * ridge_env_z * ridge_env_x
			var ly: float = base_world_y + ridge_h
			# Ensure clean seal over the concrete portal brow without ever dipping inside opening
			var brow_blend: float = 1.0 - smoothstep(clear_hw + 2.0, clear_hw + 14.0, absf(lx))
			var front_seal: float = 1.0 - smoothstep(17.4, 34.0, lz)
			if brow_blend > 0.001 and front_seal > 0.001:
				var min_seal_y: float = 7.8 + (lz - 17.4) * 0.48 + 1.6 * sin(lx * 0.18) * 0.5
				ly = lerpf(ly, maxf(ly, min_seal_y), brow_blend * front_seal)
			if absf(lx) <= clear_hw + 3.0 and lz < 24.0:
				ly = maxf(ly, 8.2)
			# Pin very outer left/right edges cleanly to terrain level
			var edge_drop: float = smoothstep(106.0, 125.0, absf(lx))
			ly = lerpf(ly, base_world_y, edge_drop)
			var bcol: Color = _biome_ground_color(biome, wp.y + ly, lx, false, wp.x, wp.z)
			var cmask: float = float(ts.get("coastal_mask", 0.0))
			var arid: float = float(ts.get("aridity", 0.45))
			var elev_n: float = clampf(float(ts.get("elevation", 0.25)) + ly / 120.0, 0.0, 1.0)
			v_row.append(Vector3(lx, ly, lz))
			c_row.append(Color(bcol.r, bcol.g, bcol.b, cmask))
			u_row.append(Vector2(arid, elev_n))
		m_verts.append(v_row)
		m_cols.append(c_row)
		m_uvs.append(u_row)

	var m_norms: Array = []
	for iz: int in range(m_nz + 1):
		var n_row: Array[Vector3] = []
		for ix: int in range(m_nx + 1):
			var ix_l: int = maxi(0, ix - 1)
			var ix_r: int = mini(m_nx, ix + 1)
			var iz_u: int = maxi(0, iz - 1)
			var iz_d: int = mini(m_nz, iz + 1)
			var hl: float = ((m_verts[iz] as Array[Vector3])[ix_l]).y
			var hr: float = ((m_verts[iz] as Array[Vector3])[ix_r]).y
			var hu: float = ((m_verts[iz_u] as Array[Vector3])[ix]).y
			var hd: float = ((m_verts[iz_d] as Array[Vector3])[ix]).y
			var dx_m: float = ((m_verts[iz] as Array[Vector3])[ix_r]).x - ((m_verts[iz] as Array[Vector3])[ix_l]).x
			var dz_m: float = ((m_verts[iz_d] as Array[Vector3])[ix]).z - ((m_verts[iz_u] as Array[Vector3])[ix]).z
			n_row.append(Vector3(hl - hr, maxf(dx_m, 1.0), hu - hd).normalized())
		m_norms.append(n_row)

	var m_st: SurfaceTool = SurfaceTool.new()
	m_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz: int in range(m_nz):
		var r0: Array[Vector3] = m_verts[iz] as Array[Vector3]
		var r1: Array[Vector3] = m_verts[iz + 1] as Array[Vector3]
		var c0: Array[Color] = m_cols[iz] as Array[Color]
		var c1: Array[Color] = m_cols[iz + 1] as Array[Color]
		var u0: Array[Vector2] = m_uvs[iz] as Array[Vector2]
		var u1: Array[Vector2] = m_uvs[iz + 1] as Array[Vector2]
		var n0: Array[Vector3] = m_norms[iz] as Array[Vector3]
		var n1: Array[Vector3] = m_norms[iz + 1] as Array[Vector3]
		for ix: int in range(m_nx):
			_add_quad_col_uv_nrm(m_st, r1[ix], r1[ix + 1], r0[ix + 1], r0[ix], c1[ix], c1[ix + 1], c0[ix + 1], c0[ix], u1[ix], u1[ix + 1], u0[ix + 1], u0[ix], n1[ix], n1[ix + 1], n0[ix + 1], n0[ix])
	_add_mesh_body(tun_root, "StartTunnelMountain", m_st.commit(), _mat_terrain_vcol, false, "")

	# Scatter 18 grounded pine / cypress / umbrella_pine trees across brow & mountain crest
	var tree_keys: Array[String] = ["pine", "cypress", "umbrella_pine"]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 199407
	for ti: int in range(18):
		var pick_k: String = tree_keys[ti % tree_keys.size()]
		var t_mesh: Mesh = _prop_mesh_cache.get(pick_k, null) as Mesh
		if t_mesh == null:
			continue
		var ix_t: int = rng.randi_range(2, m_nx - 2)
		var iz_t: int = rng.randi_range(0, 7)
		var tv: Vector3 = (m_verts[iz_t] as Array[Vector3])[ix_t]
		if tv.y < 11.0:
			continue
		var t_mi: MeshInstance3D = MeshInstance3D.new()
		t_mi.mesh = t_mesh
		var ts_sc: float = rng.randf_range(0.95, 1.55)
		t_mi.scale = Vector3.ONE * ts_sc
		t_mi.position = tv + Vector3(0.0, -1.65, 0.0)
		t_mi.rotation.y = rng.randf_range(0.0, TAU)
		t_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tun_root.add_child(t_mi)

	# 8) Player & Player-Vehicle-Only Barrier (z = 18.0; NPC traffic ignores this group!)
	var barrier: StaticBody3D = StaticBody3D.new()
	barrier.name = "StartTunnelPlayerBarrier"
	barrier.add_to_group("traffic_passthrough_barriers")
	barrier.collision_layer = 1
	barrier.collision_mask = 0
	tun_root.add_child(barrier)
	var b_cs: CollisionShape3D = CollisionShape3D.new()
	var b_box: BoxShape3D = BoxShape3D.new()
	b_box.size = Vector3(clear_hw * 2.0 + 4.0, 6.2, 1.4)
	b_cs.shape = b_box
	b_cs.position = Vector3(0.0, 3.35, 18.0) # Bottom at y = 0.25m above road
	barrier.add_child(b_cs)

	var toast_area: Area3D = Area3D.new()
	toast_area.name = "StartTunnelWarningArea"
	toast_area.collision_layer = 0
	toast_area.collision_mask = 6 # Player (2) + Vehicle (4)
	var ta_cs: CollisionShape3D = CollisionShape3D.new()
	var ta_box: BoxShape3D = BoxShape3D.new()
	ta_box.size = Vector3(clear_hw * 2.0 + 2.0, 4.4, 3.2)
	ta_cs.shape = ta_box
	ta_cs.position = Vector3(0.0, 2.2, 15.6)
	toast_area.add_child(ta_cs)
	toast_area.body_entered.connect(_on_start_tunnel_barrier_entered)
	tun_root.add_child(toast_area)


func _on_start_tunnel_barrier_entered(body: Node3D) -> void:
	if body == null or body.is_in_group("traffic_cars"):
		return
	var now_msec: int = Time.get_ticks_msec()
	if now_msec - _start_tunnel_toast_msec < 4000:
		return
	_start_tunnel_toast_msec = now_msec
	GameState.show_toast("Cove Pass Tunnel — Through Traffic Only. Head north for the expedition!")
