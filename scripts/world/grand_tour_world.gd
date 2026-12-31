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
const ROAD_SHADER: Shader = preload("res://resources/shaders/coastline_road.gdshader")
const ARCH_SHADER: Shader = preload("res://resources/shaders/coastline_arch.gdshader")
const FOLIAGE_SHADER: Shader = preload("res://resources/shaders/coastline_foliage.gdshader")
const MUD_BOG_SHADER: Shader = preload("res://resources/shaders/road_mud_bog.gdshader")
const WATER_FORD_SHADER: Shader = preload("res://resources/shaders/road_water_ford.gdshader")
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
var _guest_starter_garage: StarterGarage = null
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
var _landmarks: RefCounted = null
var _road_infra: RefCounted = null
var _foliage: RefCounted = null
var _stations: RefCounted = null


func _ready() -> void:
	add_to_group("world_peninsula")
	_landmarks = (load("res://scripts/world/grand_tour_landmarks.gd") as Script).new(self) as RefCounted
	_road_infra = (load("res://scripts/world/grand_tour_road_infra.gd") as Script).new(self) as RefCounted
	_foliage = (load("res://scripts/world/grand_tour_foliage.gd") as Script).new(self) as RefCounted
	_stations = (load("res://scripts/world/grand_tour_stations.gd") as Script).new(self) as RefCounted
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


func _is_convoy_client() -> bool:
	var cm: Node = get_tree().root.get_node_or_null("ConvoyNetManager")
	return (
		cm != null
		and cm.has_method("is_online")
		and cm.has_method("is_host")
		and bool(cm.call("is_online"))
		and not bool(cm.call("is_host"))
	)


func relocate_local_trio_to_guest_garage(force_player_move: bool = true) -> bool:
	if _guest_starter_garage == null or GameState._is_audit_mode():
		return false
	if GameState.is_driving:
		return false
	var player: CharacterBody3D = get_node_or_null("Player") as CharacterBody3D
	var active_car: CarController = GameState.get_active_vehicle()
	var ref_pos: Vector3 = player.global_position if player != null else (active_car.global_position if active_car != null else Vector3.ZERO)
	if Vector2(ref_pos.x, ref_pos.z + 25.0).length() > 95.0:
		return false
	var wagon: CarController = get_node_or_null("Car") as CarController
	var sedan: CarController = get_node_or_null("CarSedan") as CarController
	var c4x4: CarController = get_node_or_null("CarCompact4x4") as CarController
	var trio: Array[CarController] = []
	for cand: CarController in [wagon, sedan, c4x4]:
		if is_instance_valid(cand):
			trio.append(cand)
	_guest_starter_garage.close_all_bays_instant()
	for bi: int in range(mini(trio.size(), 3)):
		_guest_starter_garage.assign_car_to_bay(bi, trio[bi])
	if force_player_move and player != null and not bool(player.get("is_in_remote_vehicle")):
		var sp_g: Dictionary = _guest_starter_garage.get_forecourt_player_spawn()
		player.global_position = sp_g["pos"] as Vector3
		player.rotation.y = float(sp_g["yaw"])
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
	GameState.show_toast("Guest garage ready across the road!")
	return true


func _finalize_starter_garage_and_player_spawn(restored_snapshot: bool) -> void:
	var wagon: CarController = get_node_or_null("Car") as CarController
	var sedan: CarController = get_node_or_null("CarSedan") as CarController
	var c4x4: CarController = get_node_or_null("CarCompact4x4") as CarController
	var trio: Array[CarController] = []
	for cand: CarController in [wagon, sedan, c4x4]:
		if is_instance_valid(cand):
			trio.append(cand)

	var active_garage: StarterGarage = _guest_starter_garage if (_is_convoy_client() and _guest_starter_garage != null) else _starter_garage
	if active_garage == null:
		return

	if GameState._is_audit_mode():
		if wagon != null:
			GameState.set_active_vehicle(wagon)
		if sedan != null:
			active_garage.assign_car_to_bay(1, sedan)
		if c4x4 != null:
			active_garage.assign_car_to_bay(2, c4x4)
		return

	var player: CharacterBody3D = get_node_or_null("Player") as CharacterBody3D

	if not restored_snapshot:
		# Fresh run or after confirmed Reset: close all shutters & randomly shuffle all 3 cars without replacement
		active_garage.close_all_bays_instant()
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = int(Time.get_ticks_usec()) ^ int(GameState.world_seed)
		for i: int in range(trio.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i)
			var tmp: CarController = trio[i]
			trio[i] = trio[j]
			trio[j] = tmp
		for bi: int in range(mini(trio.size(), 3)):
			active_garage.assign_car_to_bay(bi, trio[bi])
		if player != null:
			var sp: Dictionary = active_garage.get_forecourt_player_spawn()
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
	var used_bay: int = active_garage.get_bay_index_containing(saved_car.global_position) if saved_car != null else -1
	if used_bay >= 0 and saved_car != null:
		active_garage.assign_car_to_bay(used_bay, saved_car)

	var free_bays: Array[int] = []
	for bi_chk: int in range(3):
		if bi_chk != used_bay:
			free_bays.append(bi_chk)
	var free_idx: int = 0
	for car_c: CarController in trio:
		if car_c == saved_car:
			continue
		if free_idx < free_bays.size():
			active_garage.assign_car_to_bay(free_bays[free_idx], car_c)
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
			active_garage.assign_car_to_bay(ci_fix, trio[ci_fix])

	# Anti-trap invariant: shutters always start closed on load, so never leave player inside either closed bay
	var trapped_in_host: bool = (_starter_garage != null and _starter_garage.is_point_inside_garage(player.global_position)) if player != null else false
	var trapped_in_guest: bool = (_guest_starter_garage != null and _guest_starter_garage.is_point_inside_garage(player.global_position)) if player != null else false
	if player != null and (trapped_in_host or trapped_in_guest):
		var exit_garage: StarterGarage = _guest_starter_garage if trapped_in_guest else _starter_garage
		var sp_out: Dictionary = exit_garage.get_forecourt_player_spawn()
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


func _on_start_tunnel_barrier_entered(body: Node3D) -> void:
	if body == null or body.is_in_group("traffic_cars"):
		return
	var now_msec: int = Time.get_ticks_msec()
	if now_msec - _start_tunnel_toast_msec < 4000:
		return
	_start_tunnel_toast_msec = now_msec
	GameState.show_toast("Cove Pass Tunnel — Through Traffic Only. Head north for the expedition!")


# --- Delegated Module Forwarders (Landmarks / RoadInfra / Foliage / Stations) ---

func _build_rock_tunnel(parent: Node3D, curve: Curve3D, c_len: float, half_w: float) -> void:
	_landmarks.call("_build_rock_tunnel", parent, curve, c_len, half_w)

func _build_alpine_rock_gallery(parent: Node3D, curve: Curve3D, c_len: float, half_w: float, open_side: float = -1.0) -> void:
	_landmarks.call("_build_alpine_rock_gallery", parent, curve, c_len, half_w, open_side)

func _build_aegean_windmill(parent: Node3D, vf: Dictionary) -> void:
	_landmarks.call("_build_aegean_windmill", parent, vf)

func _build_red_rock_arch(parent: Node3D, vf: Dictionary) -> void:
	_landmarks.call("_build_red_rock_arch", parent, vf)

func _build_firewatch_tower(parent: Node3D, vf: Dictionary) -> void:
	_landmarks.call("_build_firewatch_tower", parent, vf)

func _build_lagoon_stilt_pier(parent: Node3D, vf: Dictionary) -> void:
	_landmarks.call("_build_lagoon_stilt_pier", parent, vf)

func _build_finish_cape_plaza(parent: Node3D, chunk: Dictionary) -> void:
	_landmarks.call("_build_finish_cape_plaza", parent, chunk)

func _build_headland_lighthouse(parent: Node3D, chunk: Dictionary) -> void:
	_landmarks.call("_build_headland_lighthouse", parent, chunk)

func _build_start_departure_tunnel(parent: Node3D, chunk: Dictionary) -> void:
	_landmarks.call("_build_start_departure_tunnel", parent, chunk)

func _build_bridge_structure(parent: Node3D, curve: Curve3D, c_len: float, half_w: float) -> void:
	_road_infra.call("_build_bridge_structure", parent, curve, c_len, half_w)

func _build_dirt_fork(parent: Node3D, main_curve: Curve3D, fork_curve: Curve3D, salvage_kind: String) -> void:
	_road_infra.call("_build_dirt_fork", parent, main_curve, fork_curve, salvage_kind)

func _spawn_km_post(parent: Node3D, pos: Vector3, fwd: Vector3, km_val: float, half_w: float) -> void:
	_road_infra.call("_spawn_km_post", parent, pos, fwd, km_val, half_w)

func _build_scenic_pullout(parent: Node3D, curve: Curve3D, dist_m: float, side_sign: float, half_w: float, salvage_kind: String) -> void:
	_road_infra.call("_build_scenic_pullout", parent, curve, dist_m, side_sign, half_w, salvage_kind)

func _add_catenary_wire(st: SurfaceTool, a: Vector3, b: Vector3, sag: float, half_thick: float) -> void:
	_road_infra.call("_add_catenary_wire", st, a, b, sag, half_thick)

func _build_roadside_infrastructure(parent: Node3D, chunk: Dictionary) -> void:
	_road_infra.call("_build_roadside_infrastructure", parent, chunk)

func _build_utility_pole_mesh() -> ArrayMesh:
	return _road_infra.call("_build_utility_pole_mesh") as ArrayMesh

func _ecology_density(wx: float, wz: float, seed_i: int) -> float:
	return _foliage.call("_ecology_density", wx, wz, seed_i) as float

func _populate_chunk_foliage(parent: Node3D, chunk: Dictionary) -> void:
	_foliage.call("_populate_chunk_foliage", parent, chunk)

func _begin_foliage_job(parent: Node3D, chunk: Dictionary) -> void:
	_foliage.call("_begin_foliage_job", parent, chunk)

func _step_foliage_job(budget_usec: int = 3000) -> void:
	_foliage.call("_step_foliage_job", budget_usec)

func _populate_hillside_forest_canopy(parent: Node3D, chunk: Dictionary) -> void:
	_foliage.call("_populate_hillside_forest_canopy", parent, chunk)

func _populate_chunk_micro_landmarks(parent: Node3D, chunk: Dictionary) -> void:
	_foliage.call("_populate_chunk_micro_landmarks", parent, chunk)

func _build_flat_lot(parent: Node3D, local_pos: Vector3, lot_size: Vector2, mat: Material) -> StaticBody3D:
	return _stations.call("_build_flat_lot", parent, local_pos, lot_size, mat) as StaticBody3D

func _build_fuel_pump(parent: Node3D, local_pos: Vector3, yaw: float) -> void:
	_stations.call("_build_fuel_pump", parent, local_pos, yaw)

func _build_job_board(parent: Node3D, local_pos: Vector3, yaw: float, board_id: String, dest_id: String, dest_label: String) -> void:
	_stations.call("_build_job_board", parent, local_pos, yaw, board_id, dest_id, dest_label)

func _build_delivery_zone(parent: Node3D, local_pos: Vector3, zone_id: String, zone_label: String) -> void:
	_stations.call("_build_delivery_zone", parent, local_pos, zone_id, zone_label)

func _build_parts_workbench(parent: Node3D, local_pos: Vector3, yaw: float) -> void:
	_stations.call("_build_parts_workbench", parent, local_pos, yaw)

func _build_gear_table(parent: Node3D, local_pos: Vector3) -> void:
	_stations.call("_build_gear_table", parent, local_pos)

func _add_ambient_emitter_3d(parent: Node3D, node_name: String, local_pos: Vector3, sfx_key: String, vol_db: float, max_dist: float) -> void:
	_stations.call("_add_ambient_emitter_3d", parent, node_name, local_pos, sfx_key, vol_db, max_dist)

func _build_stop_in_chunk(parent: Node3D, stop_info: Dictionary) -> void:
	_stations.call("_build_stop_in_chunk", parent, stop_info)
