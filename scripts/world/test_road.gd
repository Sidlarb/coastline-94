extends Node3D

const ROAD_WIDTH: float = 9.0
const HALF_ROAD: float = ROAD_WIDTH * 0.5
const SHOULDER_WIDTH: float = 4.2
const SAMPLE_COUNT: int = 130

const JOB_BOARD_SCRIPT: Script = preload("res://scripts/world/job_board.gd")
const DELIVERY_ZONE_SCRIPT: Script = preload("res://scripts/world/delivery_zone.gd")
const FUEL_PUMP_SCRIPT: Script = preload("res://scripts/world/fuel_pump.gd")
const TRAFFIC_CAR_SCRIPT: Script = preload("res://scripts/world/traffic_car.gd")
const PARTS_SHOP_ITEM_SCRIPT: Script = preload("res://scripts/world/parts_shop_item.gd")
const ATMOSPHERE_SCRIPT: Script = preload("res://scripts/world/atmosphere_controller.gd")
const MOTEL_DOOR_SCRIPT: Script = preload("res://scripts/world/motel_door.gd")
const COFFEE_STAND_SCRIPT: Script = preload("res://scripts/world/coffee_stand.gd")
const CASSETTE_PICKUP_SCRIPT: Script = preload("res://scripts/world/cassette_pickup.gd")
const STAGE_GATE_SCRIPT: Script = preload("res://scripts/world/stage_gate.gd")
const PAINT_CAN_SCRIPT: Script = preload("res://scripts/world/paint_can.gd")
const CHARM_PICKUP_SCRIPT: Script = preload("res://scripts/world/charm_pickup.gd")
const BOBBING_BOAT_SCRIPT: Script = preload("res://scripts/world/bobbing_boat.gd")
const LIGHTHOUSE_BEACON_SCRIPT: Script = preload("res://scripts/world/lighthouse_beacon.gd")
const ROAD_GEAR_ITEM_SCRIPT: Script = preload("res://scripts/world/road_gear_item.gd")
const ROAD_VICES_SCRIPT: Script = preload("res://scripts/player/road_vices.gd")
const SCENIC_BENCH_SCRIPT: Script = preload("res://scripts/world/scenic_bench.gd")
const LOCAL_NPC_SCRIPT: Script = preload("res://scripts/world/local_npc.gd")
const ROADSIDE_SHOP_ITEM_SCRIPT: Script = preload("res://scripts/world/roadside_shop_item.gd")
const DINER_STOOL_SCRIPT: Script = preload("res://scripts/world/diner_stool.gd")
const MOTEL_ROOM4_SCRIPT: Script = preload("res://scripts/world/motel_room4.gd")
const COVE_MINI_MART_SCRIPT: Script = preload("res://scripts/world/cove_mini_mart.gd")
const PAYPHONE_BOOTH_SCRIPT: Script = preload("res://scripts/world/payphone_booth.gd")
const DINER_PIE_PLATE_SCRIPT: Script = preload("res://scripts/world/diner_pie_plate.gd")

const FUEL_PUMP_MODEL: PackedScene = preload("res://assets/models/fuel_pump.glb")
const TREE_OLIVE_MODEL: PackedScene = preload("res://assets/models/tree_olive.glb")
const TREE_PINE_MODEL: PackedScene = preload("res://assets/models/tree_pine.glb")
const TREE_CYPRESS_MODEL: PackedScene = preload("res://assets/models/tree_cypress.glb")
const STONE_COTTAGE_MODEL: PackedScene = preload("res://assets/models/stone_cottage.glb")
const JOB_BOARD_MODEL: PackedScene = preload("res://assets/models/job_board.glb")
const PALLET_MODEL: PackedScene = preload("res://assets/models/pallet.glb")
const WORKBENCH_MODEL: PackedScene = preload("res://assets/models/workbench.glb")
const FISHING_BOAT_MODEL: PackedScene = preload("res://assets/models/fishing_boat.glb")
const GAS_CANOPY_MODEL: PackedScene = preload("res://assets/models/gas_canopy.glb")
const MOTEL_BUILDING_MODEL: PackedScene = preload("res://assets/models/motel_building.glb")
const MOTEL_NEON_SIGN_MODEL: PackedScene = preload("res://assets/models/motel_neon_sign.glb")
const TIMBER_MILL_MODEL: PackedScene = preload("res://assets/models/timber_mill.glb")
const LOG_STACK_MODEL: PackedScene = preload("res://assets/models/log_stack.glb")
const LIGHTHOUSE_TOWER_MODEL: PackedScene = preload("res://assets/models/lighthouse_tower.glb")
const COFFEE_KIOSK_MODEL: PackedScene = preload("res://assets/models/coffee_kiosk.glb")
const STONE_WELL_MODEL: PackedScene = preload("res://assets/models/stone_well.glb")
const HARBOR_TAVERN_MODEL: PackedScene = preload("res://assets/models/harbor_tavern.glb")
const TREE_AUTUMN_GOLD_MODEL: PackedScene = preload("res://assets/models/tree_autumn_gold.glb")
const TREE_AUTUMN_RUST_MODEL: PackedScene = preload("res://assets/models/tree_autumn_rust.glb")
const BUSH_AUTUMN_MODEL: PackedScene = preload("res://assets/models/bush_autumn.glb")
const BUSH_MEDITERRANEAN_MODEL: PackedScene = preload("res://assets/models/bush_mediterranean.glb")
const ROADSIDE_BOULDER_MODEL: PackedScene = preload("res://assets/models/roadside_boulder.glb")
const STONE_WALL_LOW_MODEL: PackedScene = preload("res://assets/models/stone_wall_low.glb")
const WOOD_GUARDRAIL_MODEL: PackedScene = preload("res://assets/models/wood_guardrail.glb")
const KORFEZ_SHOP_GARAGE_MODEL: PackedScene = preload("res://assets/models/korfez_shop_garage.glb")
const PINECREST_DINER_MODEL: PackedScene = preload("res://assets/models/pinecrest_diner_annex.glb")
const HARBOR_FISH_SHED_MODEL: PackedScene = preload("res://assets/models/harbor_fish_shed.glb")
const PENINSULA_DATA_SCRIPT: Script = preload("res://scripts/world/peninsula_data.gd")
const MAP_EDITOR_SCRIPT: Script = preload("res://scripts/world/map_editor.gd")
const OCEAN_SHADER: Shader = preload("res://resources/shaders/aegean_ocean.gdshader")
const TERRAIN_SHADER: Shader = preload("res://resources/shaders/peninsula_terrain.gdshader")
const LIGHTHOUSE_BEAM_SHADER: Shader = preload("res://resources/shaders/lighthouse_beam.gdshader")

const PROP_CATALOG: Array[Dictionary] = [
	{"kind": "tree_pine", "label": "Pine Tree", "category": "Tree", "default_scale": 1.25, "y_offset": -0.16, "has_collider": false, "batched": true},
	{"kind": "tree_autumn_gold", "label": "Autumn Gold", "category": "Tree", "default_scale": 1.20, "y_offset": -0.16, "has_collider": false, "batched": true},
	{"kind": "tree_autumn_rust", "label": "Autumn Rust", "category": "Tree", "default_scale": 1.20, "y_offset": -0.16, "has_collider": false, "batched": true},
	{"kind": "tree_olive", "label": "Olive Tree", "category": "Tree", "default_scale": 1.15, "y_offset": -0.16, "has_collider": false, "batched": true},
	{"kind": "tree_cypress", "label": "Cypress", "category": "Tree", "default_scale": 1.20, "y_offset": -0.16, "has_collider": false, "batched": true},
	{"kind": "bush_autumn", "label": "Autumn Bush", "category": "Nature", "default_scale": 1.10, "y_offset": -0.08, "has_collider": false, "batched": true},
	{"kind": "bush_med", "label": "Coastal Bush", "category": "Nature", "default_scale": 1.10, "y_offset": -0.08, "has_collider": false, "batched": true},
	{"kind": "boulder", "label": "Boulder", "category": "Nature", "default_scale": 1.05, "y_offset": -0.12, "has_collider": false, "batched": true},
	{"kind": "stone_wall", "label": "Stone Wall", "category": "Road", "default_scale": 1.00, "y_offset": -0.12, "has_collider": false, "batched": true},
	{"kind": "guardrail", "label": "Guardrail", "category": "Road", "default_scale": 1.00, "y_offset": -0.08, "has_collider": true, "batched": false},
	{"kind": "stone_cottage", "label": "Stone Cottage", "category": "Building", "default_scale": 1.00, "y_offset": -0.35, "has_collider": true, "batched": false},
	{"kind": "street_lamp", "label": "Street Lamp", "category": "Road", "default_scale": 1.00, "y_offset": 0.0, "has_collider": false, "batched": false},
	{"kind": "log_stack", "label": "Log Stack", "category": "Nature", "default_scale": 1.00, "y_offset": 0.0, "has_collider": false, "batched": true},
	{"kind": "coffee_kiosk", "label": "Coffee Kiosk", "category": "Building", "default_scale": 1.00, "y_offset": 0.0, "has_collider": true, "batched": false}
]

const TERRAIN_CHUNKS_X: int = 4
const TERRAIN_CHUNKS_Z: int = 4
const TERRAIN_CELL_SIZE: float = 10.0

var peninsula: PeninsulaData = null
var map_editor: Node3D = null
var _sky_clouds_root: Node3D = null
var _terrain_root: Node3D = null
var _roads_root: Node3D = null
var _nature_root: Node3D = null
var _custom_props_root: Node3D = null
var _terrain_chunks: Dictionary = {} # Vector2i -> StaticBody3D
var _prop_models: Dictionary = {}

var _mat_asphalt: StandardMaterial3D
var _mat_shoulder_coast: StandardMaterial3D
var _mat_shoulder_pine: StandardMaterial3D
var _mat_stripe: StandardMaterial3D
var _mat_stone_wall: StandardMaterial3D
var _mat_wood: StandardMaterial3D
var _mat_olive_leaf: StandardMaterial3D
var _mat_pine_leaf: StandardMaterial3D
var _mat_motel_wall: StandardMaterial3D
var _mat_neon_red: StandardMaterial3D
var _mat_window_glow: StandardMaterial3D
var _mat_canopy: StandardMaterial3D
var _mat_zone_glow: StandardMaterial3D
var _mat_bump: StandardMaterial3D
var _mat_metal: StandardMaterial3D
var _mat_terracotta: StandardMaterial3D
var _mat_cypress_leaf: StandardMaterial3D
var _mat_lighthouse_red: StandardMaterial3D
var _mat_harbor_stone: StandardMaterial3D
var _mat_beacon_glow: StandardMaterial3D
var _mat_dirt_road: StandardMaterial3D
var _mat_sign_green: StandardMaterial3D
var _mat_edge_white: StandardMaterial3D
var _mat_wire: StandardMaterial3D
var _mat_leaf_carpet: StandardMaterial3D
var _mat_bridge_concrete: StandardMaterial3D
var _mat_bridge_parapet: StandardMaterial3D
var _mat_road_skirt: StandardMaterial3D
var _mat_ocean: ShaderMaterial
var _mat_terrain: ShaderMaterial


func _ready() -> void:
	add_to_group("world_peninsula")
	_init_materials()
	_init_prop_models()
	peninsula = PENINSULA_DATA_SCRIPT.new() as PeninsulaData
	_load_initial_map_data()

	var atm: Node3D = ATMOSPHERE_SCRIPT.new() as Node3D
	atm.name = "AtmosphereController"
	add_child(atm)

	var vices: Node3D = ROAD_VICES_SCRIPT.new() as Node3D
	vices.name = "RoadVices"
	add_child(vices)

	_terrain_root = Node3D.new()
	_terrain_root.name = "PeninsulaTerrain"
	add_child(_terrain_root)

	_roads_root = Node3D.new()
	_roads_root.name = "RoadsRoot"
	add_child(_roads_root)

	_nature_root = Node3D.new()
	_nature_root.name = "PeninsulaNature"
	add_child(_nature_root)

	_custom_props_root = Node3D.new()
	_custom_props_root.name = "CustomPlacedProps"
	add_child(_custom_props_root)

	_build_peninsula_terrain()
	_build_all_roads()
	_build_stylized_ocean()
	_build_sky_clouds()
	_build_coastal_rocks_and_islands()
	_build_wayfinding_signs_and_markers()
	_populate_peninsula_nature_and_villages()
	rebuild_custom_props()
	_spawn_peninsula_traffic()

	# Build all 5 stops + 2 scenic overlooks simultaneously in one continuous world
	_build_korfez_station(Vector3(0.0, 0.0, 0.0))
	_build_eski_liman(Vector3(-390.0, 1.5, -420.0))
	_build_sahil_feneri(Vector3(-220.0, 15.0, -1080.0), Vector3(0.0, 0.0, -1.0))
	_build_pinecrest_motel(Vector3(420.0, 24.0, -480.0), Vector3(0.0, 0.0, -1.0))
	_build_kereste_deposu(Vector3(440.0, 42.0, -960.0), Vector3(0.0, 0.0, -1.0))

	if peninsula.roads.has("east_pass"):
		var east_curve: Curve3D = (peninsula.roads["east_pass"] as Dictionary)["curve"] as Curve3D
		if east_curve != null and east_curve.get_point_count() >= 2:
			_build_scenic_overlook(east_curve, _find_curve_dist_near(east_curve, Vector3(215.0, 11.5, -340.0)))
	if peninsula.roads.has("west_coast"):
		var west_curve: Curve3D = (peninsula.roads["west_coast"] as Dictionary)["curve"] as Curve3D
		if west_curve != null and west_curve.get_point_count() >= 2:
			_build_harbor_lookout(west_curve, _find_curve_dist_near(west_curve, Vector3(-455.0, 7.5, -755.0)))

	map_editor = MAP_EDITOR_SCRIPT.new() as Node3D
	map_editor.name = "MapEditorController"
	add_child(map_editor)
	map_editor.call("setup", self)

	# On normal boot, restore last saved car/player transform if present
	if not GameState._is_audit_mode():
		GameState.apply_loaded_world_snapshot()

	GameState.show_toast("Coastline '94 — Open Peninsula! [Tab] Map • [Esc] Menu • [F4] Map Editor • Grab cargo and drive.")


func _add_ambient_emitter_3d(parent: Node3D, node_name: String, local_pos: Vector3, sfx_key: String, vol_db: float, max_dist: float) -> AudioStreamPlayer3D:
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
	if p3d.stream != null and not p3d.playing:
		p3d.play()
	return p3d


func _init_prop_models() -> void:
	_prop_models = {
		"tree_pine": TREE_PINE_MODEL,
		"tree_autumn_gold": TREE_AUTUMN_GOLD_MODEL,
		"tree_autumn_rust": TREE_AUTUMN_RUST_MODEL,
		"tree_olive": TREE_OLIVE_MODEL,
		"tree_cypress": TREE_CYPRESS_MODEL,
		"bush_autumn": BUSH_AUTUMN_MODEL,
		"bush_med": BUSH_MEDITERRANEAN_MODEL,
		"boulder": ROADSIDE_BOULDER_MODEL,
		"stone_wall": STONE_WALL_LOW_MODEL,
		"guardrail": WOOD_GUARDRAIL_MODEL,
		"stone_cottage": STONE_COTTAGE_MODEL,
		"log_stack": LOG_STACK_MODEL,
		"coffee_kiosk": COFFEE_KIOSK_MODEL
	}


func get_prop_catalog_entry(kind: String) -> Dictionary:
	for entry: Dictionary in PROP_CATALOG:
		if str(entry["kind"]) == kind:
			return entry
	return PROP_CATALOG[0]


func _is_audit_run() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--audit="):
			return true
	return false


func _load_initial_map_data() -> void:
	var json_path: String = PeninsulaData.DEFAULT_MAP_PATH
	var json_exists: bool = FileAccess.file_exists(json_path)
	var json_mtime: int = FileAccess.get_modified_time(json_path) if json_exists else 0
	var author_root: Node = get_node_or_null("MapAuthoringRoot")
	var has_scene_roads: bool = false
	var synced_stamp: int = 0
	if author_root != null:
		if author_root.has_method("has_editable_roads"):
			has_scene_roads = bool(author_root.call("has_editable_roads"))
		if "last_synced_json_stamp" in author_root:
			synced_stamp = int(author_root.get("last_synced_json_stamp"))

	if json_exists and (not has_scene_roads or json_mtime > synced_stamp):
		peninsula.load_from_json(json_path)
	elif has_scene_roads and author_root != null and author_root.has_method("extract_into_peninsula"):
		author_root.call("extract_into_peninsula", peninsula)
	elif not json_exists and not _is_audit_run():
		peninsula.save_to_json(json_path)


func _process(delta: float) -> void:
	if _sky_clouds_root != null:
		_sky_clouds_root.position.x += delta * 2.4
		if _sky_clouds_root.position.x > 420.0:
			_sky_clouds_root.position.x -= 840.0


func _init_materials() -> void:
	_mat_asphalt = _make_mat(Color(0.22, 0.23, 0.25), 0.88)
	_mat_shoulder_coast = _make_mat(Color(0.66, 0.56, 0.39), 0.95)
	_mat_shoulder_pine = _make_mat(Color(0.24, 0.30, 0.21), 0.95)
	_mat_stripe = _make_mat(Color(0.92, 0.72, 0.24), 0.80)
	_mat_edge_white = _make_mat(Color(0.88, 0.87, 0.82), 0.82)
	_mat_wire = _make_mat(Color(0.10, 0.11, 0.13), 0.90)
	_mat_wire.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_leaf_carpet = StandardMaterial3D.new()
	_mat_leaf_carpet.vertex_color_use_as_albedo = true
	_mat_leaf_carpet.roughness = 0.95
	_mat_bridge_concrete = _make_mat(Color(0.68, 0.65, 0.59), 0.90)
	_mat_bridge_concrete.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_bridge_parapet = _make_mat(Color(0.76, 0.72, 0.65), 0.86)
	_mat_bridge_parapet.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_road_skirt = StandardMaterial3D.new()
	_mat_road_skirt.vertex_color_use_as_albedo = true
	_mat_road_skirt.roughness = 0.96
	_mat_road_skirt.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_stone_wall = _make_mat(Color(0.84, 0.80, 0.72), 0.92)
	_mat_wood = _make_mat(Color(0.38, 0.26, 0.18), 0.92)
	_mat_olive_leaf = _make_mat(Color(0.39, 0.48, 0.33), 0.90)
	_mat_pine_leaf = _make_mat(Color(0.14, 0.26, 0.19), 0.92)
	_mat_motel_wall = _make_mat(Color(0.76, 0.70, 0.60), 0.88)
	_mat_canopy = _make_mat(Color(0.22, 0.46, 0.48), 0.75)
	_mat_bump = _make_mat(Color(0.88, 0.68, 0.22), 0.80)
	_mat_metal = _make_mat(Color(0.56, 0.58, 0.60), 0.55)
	_mat_terracotta = _make_mat(Color(0.74, 0.34, 0.24), 0.86)
	_mat_cypress_leaf = _make_mat(Color(0.16, 0.34, 0.22), 0.90)
	_mat_lighthouse_red = _make_mat(Color(0.84, 0.20, 0.18), 0.72)
	_mat_harbor_stone = _make_mat(Color(0.72, 0.69, 0.62), 0.92)
	_mat_dirt_road = _make_mat(Color(0.56, 0.42, 0.27), 0.96)
	_mat_sign_green = _make_mat(Color(0.14, 0.36, 0.26), 0.68)

	_mat_ocean = ShaderMaterial.new()
	_mat_ocean.shader = OCEAN_SHADER
	_mat_ocean.render_priority = 0

	_mat_terrain = ShaderMaterial.new()
	_mat_terrain.shader = TERRAIN_SHADER

	_mat_beacon_glow = StandardMaterial3D.new()
	_mat_beacon_glow.albedo_color = Color(1.0, 0.94, 0.72)
	_mat_beacon_glow.emission_enabled = true
	_mat_beacon_glow.emission = Color(1.0, 0.66, 0.28)
	_mat_beacon_glow.emission_energy_multiplier = 3.6

	_mat_neon_red = StandardMaterial3D.new()
	_mat_neon_red.albedo_color = Color(1.0, 0.22, 0.18)
	_mat_neon_red.emission_enabled = true
	_mat_neon_red.emission = Color(1.0, 0.18, 0.14)
	_mat_neon_red.emission_energy_multiplier = 3.8

	_mat_window_glow = StandardMaterial3D.new()
	_mat_window_glow.albedo_color = Color(1.0, 0.86, 0.56)
	_mat_window_glow.emission_enabled = true
	_mat_window_glow.emission = Color(1.0, 0.60, 0.24)
	_mat_window_glow.emission_energy_multiplier = 2.4

	_mat_zone_glow = StandardMaterial3D.new()
	_mat_zone_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_zone_glow.albedo_color = Color(0.32, 0.88, 0.52, 0.20)
	_mat_zone_glow.emission_enabled = true
	_mat_zone_glow.emission = Color(0.28, 0.82, 0.48)
	_mat_zone_glow.emission_energy_multiplier = 0.65


func _make_mat(color: Color, roughness: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat


func _build_route_curve() -> Curve3D:
	var curve: Curve3D = Curve3D.new()
	curve.bake_interval = 4.0

	# Sweeping ~1.05 km Aegean coast -> misty Twin Peaks pine pass
	var pts: Array[Vector3] = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, 0.0, -70.0),
		Vector3(18.0, 1.5, -165.0),
		Vector3(58.0, 4.0, -275.0),
		Vector3(42.0, 8.5, -395.0),
		Vector3(-16.0, 13.5, -515.0),
		Vector3(-42.0, 18.0, -640.0),
		Vector3(12.0, 23.0, -765.0),
		Vector3(46.0, 28.0, -885.0),
		Vector3(24.0, 31.0, -985.0),
		Vector3(24.0, 31.0, -1045.0)
	]
	for i: int in range(pts.size()):
		var p: Vector3 = pts[i]
		var tangent: Vector3 = Vector3(0.0, 0.0, -18.0)
		if i == 0 or i == pts.size() - 1:
			tangent = Vector3(0.0, 0.0, -14.0)
		elif i > 0 and i < pts.size() - 1:
			tangent = (pts[i + 1] - pts[i - 1]) * 0.18
		curve.add_point(p, -tangent, tangent)

	return curve


func _build_stage2_curve() -> Curve3D:
	var curve: Curve3D = Curve3D.new()
	curve.bake_interval = 4.0
	# Tighter, steeper Twin Peaks pine pass climbing from 0m to 58m
	var pts: Array[Vector3] = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, 0.0, -68.0),
		Vector3(-34.0, 6.0, -165.0),
		Vector3(28.0, 14.0, -275.0),
		Vector3(64.0, 24.0, -395.0),
		Vector3(-12.0, 33.0, -520.0),
		Vector3(-56.0, 41.0, -650.0),
		Vector3(18.0, 49.0, -780.0),
		Vector3(44.0, 55.0, -900.0),
		Vector3(10.0, 58.0, -990.0),
		Vector3(10.0, 58.0, -1045.0)
	]
	for i: int in range(pts.size()):
		var p: Vector3 = pts[i]
		var tangent: Vector3 = Vector3(0.0, 0.0, -14.0)
		if i > 0 and i < pts.size() - 1:
			tangent = (pts[i + 1] - pts[i - 1]) * 0.20
		curve.add_point(p, -tangent, tangent)
	return curve


func _build_stage3_curve() -> Curve3D:
	var curve: Curve3D = Curve3D.new()
	curve.bake_interval = 4.0
	# Sweeping ~1.0 km coastal stone village road from Eski Liman harbor up to Sahil Feneri headland
	var pts: Array[Vector3] = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, 0.0, -68.0),
		Vector3(24.0, 2.0, -165.0),
		Vector3(46.0, 5.0, -280.0),
		Vector3(22.0, 7.5, -405.0),
		Vector3(-12.0, 10.5, -530.0),
		Vector3(-18.0, 13.0, -660.0),
		Vector3(20.0, 16.5, -785.0),
		Vector3(36.0, 20.5, -900.0),
		Vector3(14.0, 24.0, -980.0),
		Vector3(14.0, 24.0, -1025.0)
	]
	for i: int in range(pts.size()):
		var p: Vector3 = pts[i]
		var tangent: Vector3 = Vector3(0.0, 0.0, -14.0)
		if i > 0 and i < pts.size() - 1:
			tangent = (pts[i + 1] - pts[i - 1]) * 0.19
		curve.add_point(p, -tangent, tangent)
	return curve


func _build_road_and_shoulders(curve: Curve3D) -> void:
	var total_len: float = curve.get_baked_length()

	var road_st: SurfaceTool = SurfaceTool.new()
	road_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var coast_st: SurfaceTool = SurfaceTool.new()
	coast_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var pine_st: SurfaceTool = SurfaceTool.new()
	pine_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var stripe_st: SurfaceTool = SurfaceTool.new()
	stripe_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var prev_l: Vector3 = Vector3.ZERO
	var prev_r: Vector3 = Vector3.ZERO
	var prev_sl: Vector3 = Vector3.ZERO
	var prev_sr: Vector3 = Vector3.ZERO
	var prev_cl: Vector3 = Vector3.ZERO
	var prev_cr: Vector3 = Vector3.ZERO

	for i: int in range(SAMPLE_COUNT + 1):
		var t: float = float(i) / float(SAMPLE_COUNT)
		var dist: float = t * total_len
		var pos: Vector3 = curve.sample_baked(dist)
		var next_pos: Vector3 = curve.sample_baked(minf(total_len, dist + 1.5))
		var prev_pos: Vector3 = curve.sample_baked(maxf(0.0, dist - 1.5))
		var fwd: Vector3 = next_pos - prev_pos
		fwd.y = 0.0
		if fwd.length_squared() < 0.001:
			fwd = Vector3(0.0, 0.0, -1.0)
		fwd = fwd.normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()

		var lot_blend: float = smoothstep(20.0, 48.0, dist) * smoothstep(24.0, 54.0, total_len - dist)

		var cur_l: Vector3 = pos - right * HALF_ROAD
		var cur_r: Vector3 = pos + right * HALF_ROAD
		var cur_sl: Vector3 = pos - right * (HALF_ROAD + SHOULDER_WIDTH) + Vector3(0.0, -0.35 * lot_blend - 0.04, 0.0)
		var cur_sr: Vector3 = pos + right * (HALF_ROAD + SHOULDER_WIDTH) + Vector3(0.0, 0.25 * lot_blend - 0.04, 0.0)
		var cur_cl: Vector3 = pos - right * (HALF_ROAD + 22.0) + Vector3(0.0, -10.5 * lot_blend - 0.06, 0.0)
		var cur_cr: Vector3 = pos + right * (HALF_ROAD + 24.0) + Vector3(0.0, 8.5 * lot_blend - 0.06, 0.0)

		if i > 0:
			_add_quad(road_st, prev_l, prev_r, cur_r, cur_l)
			if lot_blend > 0.01:
				var is_pine: bool = (GameState.current_stage == 2) or (GameState.current_stage == 1 and t >= 0.52)
				var target_st: SurfaceTool = pine_st if is_pine else coast_st
				_add_quad(target_st, prev_sl, prev_l, cur_l, cur_sl)
				_add_quad(target_st, prev_r, prev_sr, cur_sr, cur_r)
				_add_quad(target_st, prev_cl, prev_sl, cur_sl, cur_cl)
				_add_quad(target_st, prev_sr, prev_cr, cur_cr, cur_sr)

			# Dashed yellow centerline
			if i % 2 == 0:
				var hw: float = 0.14
				var c0: Vector3 = (prev_l + prev_r) * 0.5 + Vector3(0.0, 0.03, 0.0)
				var c1: Vector3 = (cur_l + cur_r) * 0.5 + Vector3(0.0, 0.03, 0.0)
				_add_quad(stripe_st, c0 - right * hw, c0 + right * hw, c1 + right * hw, c1 - right * hw)

		prev_l = cur_l
		prev_r = cur_r
		prev_sl = cur_sl
		prev_sr = cur_sr
		prev_cl = cur_cl
		prev_cr = cur_cr

	road_st.generate_normals()
	coast_st.generate_normals()
	pine_st.generate_normals()
	stripe_st.generate_normals()

	var road_mesh: ArrayMesh = road_st.commit()
	var coast_mesh: ArrayMesh = coast_st.commit()
	var pine_mesh: ArrayMesh = pine_st.commit()
	var stripe_mesh: ArrayMesh = stripe_st.commit()

	_create_static_mesh_node("RoadSurface", road_mesh, _mat_asphalt, true, "surface_asphalt")
	_create_static_mesh_node("CoastShoulders", coast_mesh, _mat_shoulder_coast, true, "surface_dirt")
	_create_static_mesh_node("PineShoulders", pine_mesh, _mat_shoulder_pine, true, "surface_dirt")
	_create_static_mesh_node("CenterStripes", stripe_mesh, _mat_stripe, false, "")


func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	# Winding order (a, d, c, a, c, b) keeps triangle normals facing UP (+Y) in Godot 4
	st.add_vertex(a)
	st.add_vertex(d)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)


func _create_static_mesh_node(
	node_name: String,
	mesh: Mesh,
	mat: Material,
	with_collision: bool,
	surface_group: String = "",
	parent_override: Node3D = null,
	backface_col: bool = true
) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	if not surface_group.is_empty():
		body.add_to_group(surface_group)
	if parent_override != null:
		parent_override.add_child(body)
	else:
		add_child(body)

	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)

	if with_collision and mesh.get_surface_count() > 0:
		var shape: ConcavePolygonShape3D = mesh.create_trimesh_shape()
		if shape != null:
			shape.backface_collision = backface_col
			var col: CollisionShape3D = CollisionShape3D.new()
			col.shape = shape
			body.add_child(col)


func _build_speed_bumps(curve: Curve3D, parent_node: Node3D = null) -> void:
	var target_parent: Node3D = parent_node if parent_node != null else self
	var total_len: float = curve.get_baked_length()
	if total_len < 120.0:
		return
	var fracs: Array[float] = [0.34, 0.67]
	for frac: float in fracs:
		var dist: float = total_len * frac
		var pos: Vector3 = curve.sample_baked(dist)
		var next_pos: Vector3 = curve.sample_baked(minf(total_len, dist + 2.0))
		var fwd: Vector3 = (next_pos - pos)
		fwd.y = 0.0
		if fwd.length_squared() < 0.001:
			fwd = Vector3(0.0, 0.0, -1.0)
		fwd = fwd.normalized()
		var yaw: float = atan2(-fwd.x, -fwd.z)

		var bump: StaticBody3D = StaticBody3D.new()
		bump.collision_layer = 1
		bump.position = pos + Vector3(0.0, 0.03, 0.0)
		bump.rotation.y = yaw
		target_parent.add_child(bump)

		var mesh_inst: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.16
		cyl.bottom_radius = 0.16
		cyl.height = ROAD_WIDTH - 0.6
		cyl.radial_segments = 8
		mesh_inst.mesh = cyl
		mesh_inst.rotation.z = PI * 0.5
		mesh_inst.scale = Vector3(0.55, 1.0, 1.8)
		mesh_inst.material_override = _mat_bump
		bump.add_child(mesh_inst)

		var col: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(ROAD_WIDTH - 0.6, 0.14, 0.65)
		col.shape = box
		col.position.y = 0.03
		bump.add_child(col)


func _find_curve_dist_near(curve: Curve3D, target: Vector3) -> float:
	var best_d: float = 0.0
	var best_sq: float = INF
	var total: float = curve.get_baked_length()
	var d: float = 0.0
	while d <= total:
		var p: Vector3 = curve.sample_baked(d)
		var sq: float = p.distance_squared_to(target)
		if sq < best_sq:
			best_sq = sq
			best_d = d
		d += 6.0
	return best_d


func _clear_children_immediate(node: Node) -> void:
	if node == null:
		return
	for ch: Node in node.get_children():
		node.remove_child(ch)
		ch.queue_free()


func _build_peninsula_terrain() -> void:
	if _terrain_root == null:
		_terrain_root = Node3D.new()
		_terrain_root.name = "PeninsulaTerrain"
		add_child(_terrain_root)
	_terrain_chunks.clear()
	_clear_children_immediate(_terrain_root)
	for cx: int in range(TERRAIN_CHUNKS_X):
		for cz: int in range(TERRAIN_CHUNKS_Z):
			_build_single_terrain_chunk(cx, cz)


func _build_single_terrain_chunk(cx: int, cz: int) -> void:
	var key: Vector2i = Vector2i(cx, cz)
	if _terrain_chunks.has(key):
		var old_body: Node = _terrain_chunks[key] as Node
		if is_instance_valid(old_body):
			if old_body.get_parent() != null:
				old_body.get_parent().remove_child(old_body)
			old_body.queue_free()
		_terrain_chunks.erase(key)

	var min_x: float = PeninsulaData.WORLD_MIN.x
	var max_x: float = PeninsulaData.WORLD_MAX.x
	var min_z: float = PeninsulaData.WORLD_MIN.y
	var max_z: float = PeninsulaData.WORLD_MAX.y
	var chunk_w: float = (max_x - min_x) / float(TERRAIN_CHUNKS_X)
	var chunk_d: float = (max_z - min_z) / float(TERRAIN_CHUNKS_Z)
	var nx: int = maxi(4, int(round(chunk_w / TERRAIN_CELL_SIZE)))
	var nz: int = maxi(4, int(round(chunk_d / TERRAIN_CELL_SIZE)))

	var x0: float = min_x + float(cx) * chunk_w
	var z0: float = min_z + float(cz) * chunk_d
	var dx: float = chunk_w / float(nx)
	var dz: float = chunk_d / float(nz)

	var grid_h: Array[PackedFloat32Array] = []
	for ix: int in range(nx + 1):
		var col: PackedFloat32Array = PackedFloat32Array()
		col.resize(nz + 1)
		var wx: float = x0 + float(ix) * dx
		for iz: int in range(nz + 1):
			var wz: float = z0 + float(iz) * dz
			col[iz] = peninsula.sample_terrain_height(wx, wz)
		grid_h.append(col)

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix: int in range(nx):
		var wx0: float = x0 + float(ix) * dx
		var wx1: float = wx0 + dx
		for iz: int in range(nz):
			var wz0: float = z0 + float(iz) * dz
			var wz1: float = wz0 + dz
			var a: Vector3 = Vector3(wx0, grid_h[ix][iz], wz0)
			var b: Vector3 = Vector3(wx1, grid_h[ix + 1][iz], wz0)
			var c: Vector3 = Vector3(wx1, grid_h[ix + 1][iz + 1], wz1)
			var d: Vector3 = Vector3(wx0, grid_h[ix][iz + 1], wz1)
			var n1: Vector3 = (d - a).cross(c - a).normalized()
			var col1: Color = peninsula.sample_biome_color((a + d + c) / 3.0, absf(n1.y))
			var n2: Vector3 = (c - a).cross(b - a).normalized()
			var col2: Color = peninsula.sample_biome_color((a + c + b) / 3.0, absf(n2.y))
			st.set_color(col1)
			st.add_vertex(a)
			st.set_color(col1)
			st.add_vertex(b)
			st.set_color(col1)
			st.add_vertex(c)
			st.set_color(col2)
			st.add_vertex(a)
			st.set_color(col2)
			st.add_vertex(c)
			st.set_color(col2)
			st.add_vertex(d)

	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "TerrainChunk_%d_%d" % [cx, cz]
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("surface_dirt")
	_terrain_root.add_child(body)

	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat_terrain
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)

	var shape: ConcavePolygonShape3D = mesh.create_trimesh_shape()
	if shape != null:
		shape.backface_collision = true
		var col_shape: CollisionShape3D = CollisionShape3D.new()
		col_shape.shape = shape
		body.add_child(col_shape)

	_terrain_chunks[key] = body


func rebuild_all_terrain() -> void:
	_build_peninsula_terrain()


func rebuild_terrain_chunks_in_rect(rect_xz: Rect2, pad: float = 36.0) -> void:
	var min_x: float = PeninsulaData.WORLD_MIN.x
	var max_x: float = PeninsulaData.WORLD_MAX.x
	var min_z: float = PeninsulaData.WORLD_MIN.y
	var max_z: float = PeninsulaData.WORLD_MAX.y
	var chunk_w: float = (max_x - min_x) / float(TERRAIN_CHUNKS_X)
	var chunk_d: float = (max_z - min_z) / float(TERRAIN_CHUNKS_Z)
	var expanded: Rect2 = rect_xz.grow(pad)
	for cx: int in range(TERRAIN_CHUNKS_X):
		for cz: int in range(TERRAIN_CHUNKS_Z):
			var c_rect: Rect2 = Rect2(
				Vector2(min_x + float(cx) * chunk_w, min_z + float(cz) * chunk_d),
				Vector2(chunk_w, chunk_d)
			)
			if c_rect.intersects(expanded):
				_build_single_terrain_chunk(cx, cz)


func rebuild_roads_only() -> void:
	if _roads_root == null:
		_roads_root = Node3D.new()
		_roads_root.name = "RoadsRoot"
		add_child(_roads_root)
	_clear_children_immediate(_roads_root)
	_build_all_roads()


func rebuild_roads_and_terrain(rebuild_terrain: bool = true, rebuild_nature: bool = false, dirty_rect: Rect2 = Rect2()) -> void:
	rebuild_roads_only()
	if rebuild_terrain:
		if dirty_rect.size.x > 0.5 and dirty_rect.size.y > 0.5:
			rebuild_terrain_chunks_in_rect(dirty_rect)
		else:
			rebuild_all_terrain()
	if rebuild_nature:
		if _nature_root != null:
			_clear_children_immediate(_nature_root)
		_populate_peninsula_nature_and_villages()
	refresh_paper_map()


func rebuild_custom_props() -> void:
	if _custom_props_root == null:
		_custom_props_root = Node3D.new()
		_custom_props_root.name = "CustomPlacedProps"
		add_child(_custom_props_root)
	_clear_children_immediate(_custom_props_root)

	var batched_transforms: Dictionary = {}
	for pr: Dictionary in peninsula.custom_props:
		var kind: String = str(pr.get("kind", "tree_pine"))
		var pos: Vector3 = pr.get("pos", Vector3.ZERO) as Vector3
		var yaw: float = float(pr.get("yaw", 0.0))
		var scale_f: float = float(pr.get("scale", 1.0))
		var entry: Dictionary = get_prop_catalog_entry(kind)
		var final_pos: Vector3 = pos + Vector3(0.0, float(entry.get("y_offset", 0.0)), 0.0)
		var xf: Transform3D = _make_tree_xform(final_pos, yaw, scale_f)

		if kind == "street_lamp":
			_spawn_street_lamp(_custom_props_root, pos, 2.5)
			continue
		if not _prop_models.has(kind):
			continue

		if bool(entry.get("batched", false)):
			if not batched_transforms.has(kind):
				batched_transforms[kind] = [] as Array[Transform3D]
			(batched_transforms[kind] as Array[Transform3D]).append(xf)
		else:
			var packed: PackedScene = _prop_models[kind] as PackedScene
			var node_root: StaticBody3D = StaticBody3D.new()
			node_root.name = "Custom_%s" % kind
			node_root.collision_layer = 1
			node_root.transform = xf
			_custom_props_root.add_child(node_root)
			var inst: Node3D = packed.instantiate() as Node3D
			_disable_shadows_recursive(inst)
			node_root.add_child(inst)
			if bool(entry.get("has_collider", false)):
				var col: CollisionShape3D = CollisionShape3D.new()
				var bs: BoxShape3D = BoxShape3D.new()
				if kind == "stone_cottage":
					bs.size = Vector3(6.4, 4.2, 7.6)
					col.position = Vector3(0.0, 2.1, 0.0)
				elif kind == "coffee_kiosk":
					bs.size = Vector3(2.2, 2.2, 1.7)
					col.position = Vector3(0.0, 1.1, 0.0)
				else: # guardrail
					bs.size = Vector3(0.32, 1.0, 5.95)
					col.position = Vector3(0.0, 0.5, 0.0)
				col.shape = bs
				node_root.add_child(col)

	for kind_v: Variant in batched_transforms.keys():
		var kind_s: String = str(kind_v)
		var tfs: Array[Transform3D] = batched_transforms[kind_v] as Array[Transform3D]
		_add_multimesh_batch(_custom_props_root, "MM_Custom_%s" % kind_s, _prop_models[kind_s] as PackedScene, tfs)


func refresh_paper_map() -> void:
	var hud: Node = get_node_or_null("HUD")
	if hud == null:
		return
	var pmap: Control = hud.get_node_or_null("PaperMapOverlay") as Control
	if pmap != null:
		pmap.queue_redraw()


func _build_all_roads() -> void:
	if _roads_root == null:
		_roads_root = Node3D.new()
		_roads_root.name = "RoadsRoot"
		add_child(_roads_root)
	for key: Variant in peninsula.roads.keys():
		var rd: Dictionary = peninsula.roads[key] as Dictionary
		var road_id: String = str(key)
		var curve: Curve3D = rd["curve"] as Curve3D
		if curve == null or curve.get_point_count() < 2:
			continue
		var width: float = float(rd["width"])
		var is_dirt: bool = str(rd["surface"]) == "dirt"
		_build_single_road_ribbon(road_id, curve, width, is_dirt)
		if not is_dirt:
			_build_speed_bumps(curve, _roads_root)
	_build_junction_aprons()


func _build_junction_aprons() -> void:
	if peninsula.junctions.is_empty():
		return
	var asp_st: SurfaceTool = SurfaceTool.new()
	asp_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dirt_st: SurfaceTool = SurfaceTool.new()
	dirt_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_asp: bool = false
	var has_dirt: bool = false
	const SEGS: int = 16

	for j: Dictionary in peninsula.junctions:
		var jp: Vector3 = j["pos"] as Vector3
		var jr: float = float(j["radius"])
		var is_asp: bool = str(j["surface"]) == "asphalt"
		var lift: float = 0.068 if is_asp else 0.086
		var lot_y: float = peninsula.get_lot_surface_y_if_inside(jp.x, jp.z, 2.0)
		var cy: float = (lot_y + 0.020) if lot_y > -9000.0 else (jp.y + lift)
		var center: Vector3 = Vector3(jp.x, cy, jp.z)
		var target_st: SurfaceTool = asp_st if is_asp else dirt_st
		for s: int in range(SEGS):
			var a0: float = (float(s) / float(SEGS)) * TAU
			var a1: float = (float(s + 1) / float(SEGS)) * TAU
			var p0: Vector3 = Vector3(jp.x + cos(a0) * jr, cy, jp.z + sin(a0) * jr)
			var p1: Vector3 = Vector3(jp.x + cos(a1) * jr, cy, jp.z + sin(a1) * jr)
			# Winding order for +Y upward normal in Godot 4
			target_st.add_vertex(center)
			target_st.add_vertex(p1)
			target_st.add_vertex(p0)
		if is_asp:
			has_asp = true
		else:
			has_dirt = true

	if has_asp:
		asp_st.generate_normals()
		_create_static_mesh_node("JunctionAprons_Asphalt", asp_st.commit(), _mat_asphalt, true, "surface_asphalt", _roads_root, false)
	if has_dirt:
		dirt_st.generate_normals()
		_create_static_mesh_node("JunctionAprons_Dirt", dirt_st.commit(), _mat_dirt_road, true, "surface_dirt", _roads_root, false)


func _build_single_road_ribbon(road_id: String, curve: Curve3D, width: float, is_dirt: bool) -> void:
	var total_len: float = curve.get_baked_length()
	var samples: int = maxi(48, int(ceil(total_len / 3.8)))
	var hw: float = width * 0.5
	var y_lift: float = 0.06 if not is_dirt else 0.08

	var road_st: SurfaceTool = SurfaceTool.new()
	road_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stripe_st: SurfaceTool = SurfaceTool.new()
	stripe_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge_st: SurfaceTool = SurfaceTool.new()
	edge_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaf_st: SurfaceTool = SurfaceTool.new()
	leaf_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_leaf_carpet: bool = false
	var deck_st: SurfaceTool = SurfaceTool.new()
	deck_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parapet_st: SurfaceTool = SurfaceTool.new()
	parapet_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pier_st: SurfaceTool = SurfaceTool.new()
	pier_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skirt_st: SurfaceTool = SurfaceTool.new()
	skirt_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_bridge: bool = false
	var has_piers: bool = false
	var has_skirt: bool = false
	var prev_is_bridge: bool = false
	var dist_since_pier: float = 14.0

	var prev_l: Vector3 = Vector3.ZERO
	var prev_r: Vector3 = Vector3.ZERO
	var prev_pos: Vector3 = Vector3.ZERO
	var prev_right: Vector3 = Vector3.RIGHT
	var prev_lot_inside: bool = false
	var prev_autumn: float = 0.0
	var prev_ll_out: Vector3 = Vector3.ZERO
	var prev_lr_out: Vector3 = Vector3.ZERO

	for i: int in range(samples + 1):
		var dist: float = (float(i) / float(samples)) * total_len
		var pos: Vector3 = curve.sample_baked(dist)
		var next_p: Vector3 = curve.sample_baked(minf(total_len, dist + 2.0))
		var back_p: Vector3 = curve.sample_baked(maxf(0.0, dist - 2.0))
		var fwd: Vector3 = next_p - back_p
		fwd.y = 0.0
		if fwd.length_squared() < 0.001:
			fwd = Vector3(0.0, 0.0, -1.0)
		fwd = fwd.normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		var cur_l: Vector3 = pos - right * hw + Vector3(0.0, y_lift, 0.0)
		var cur_r: Vector3 = pos + right * hw + Vector3(0.0, y_lift, 0.0)
		var lot_y_l: float = peninsula.get_lot_surface_y_if_inside(cur_l.x, cur_l.z, 2.0)
		var lot_y_r: float = peninsula.get_lot_surface_y_if_inside(cur_r.x, cur_r.z, 2.0)
		var lot_y_c: float = peninsula.get_lot_surface_y_if_inside(pos.x, pos.z, 2.0)
		if lot_y_l > -9000.0:
			cur_l.y = lot_y_l + 0.015
		elif lot_y_c > -9000.0:
			cur_l.y = lot_y_c + 0.015
		if lot_y_r > -9000.0:
			cur_r.y = lot_y_r + 0.015
		elif lot_y_c > -9000.0:
			cur_r.y = lot_y_c + 0.015

		var cur_lot_inside: bool = lot_y_c > -9000.0
		if not cur_lot_inside:
			cur_l.y = peninsula.get_junction_blended_y(cur_l.x, cur_l.z, cur_l.y - y_lift) + y_lift
			cur_r.y = peninsula.get_junction_blended_y(cur_r.x, cur_r.z, cur_r.y - y_lift) + y_lift
		var ground_y_c: float = peninsula.sample_terrain_height(pos.x, pos.z)
		var cur_is_bridge: bool = (not cur_lot_inside) and ((pos.y - ground_y_c) > 2.2)
		var cur_autumn: float = peninsula.get_autumn_weight(pos)
		var cur_ll_out: Vector3 = pos - right * (hw + 1.85)
		cur_ll_out.y = peninsula.sample_terrain_height(cur_ll_out.x, cur_ll_out.z) + 0.025
		var cur_lr_out: Vector3 = pos + right * (hw + 1.85)
		cur_lr_out.y = peninsula.sample_terrain_height(cur_lr_out.x, cur_lr_out.z) + 0.025

		if i > 0:
			_add_quad(road_st, prev_l, prev_r, cur_r, cur_l)
			var seg_mid: Vector3 = (prev_pos + pos) * 0.5
			var in_junc: bool = peninsula.is_inside_junction(seg_mid.x, seg_mid.z, 1.0)
			if not is_dirt and not prev_lot_inside and not cur_lot_inside and not in_junc:
				# Continuous double-yellow centerlines (±0.16m offset, 0.10m wide each)
				var c0: Vector3 = (prev_l + prev_r) * 0.5 + Vector3(0.0, 0.032, 0.0)
				var c1: Vector3 = (cur_l + cur_r) * 0.5 + Vector3(0.0, 0.032, 0.0)
				for line_off: float in [-0.16, 0.16]:
					var lw: float = 0.05
					_add_quad(
						stripe_st,
						c0 + prev_right * (line_off - lw),
						c0 + prev_right * (line_off + lw),
						c1 + right * (line_off + lw),
						c1 + right * (line_off - lw)
					)
				# Continuous crisp white outer edge lines (at ±(hw - 0.34), 0.12m wide)
				var e0_l: Vector3 = prev_l + prev_right * 0.34 + Vector3(0.0, 0.030, 0.0)
				var e1_l: Vector3 = cur_l + right * 0.34 + Vector3(0.0, 0.030, 0.0)
				var e0_r: Vector3 = prev_r - prev_right * 0.34 + Vector3(0.0, 0.030, 0.0)
				var e1_r: Vector3 = cur_r - right * 0.34 + Vector3(0.0, 0.030, 0.0)
				var ew: float = 0.06
				_add_quad(edge_st, e0_l - prev_right * ew, e0_l + prev_right * ew, e1_l + right * ew, e1_l - right * ew)
				_add_quad(edge_st, e0_r - prev_right * ew, e0_r + prev_right * ew, e1_r + right * ew, e1_r - right * ew)

				# Autumn fallen leaf shoulder carpet on Twin Peaks woodland corridor (ground roads only)
				if (not cur_is_bridge and not prev_is_bridge) and (prev_autumn >= 0.28 or cur_autumn >= 0.28):
					var l_col0: Color = _sample_leaf_color(prev_pos)
					var l_col1: Color = _sample_leaf_color(pos)
					var li0: Vector3 = prev_l - prev_right * 0.02 + Vector3(0.0, 0.012, 0.0)
					var li1: Vector3 = cur_l - right * 0.02 + Vector3(0.0, 0.012, 0.0)
					var ri0: Vector3 = prev_r + prev_right * 0.02 + Vector3(0.0, 0.012, 0.0)
					var ri1: Vector3 = cur_r + right * 0.02 + Vector3(0.0, 0.012, 0.0)
					_add_colored_quad(leaf_st, prev_ll_out, li0, li1, cur_ll_out, l_col0, l_col1)
					_add_colored_quad(leaf_st, ri0, prev_lr_out, cur_lr_out, ri1, l_col0, l_col1)
					has_leaf_carpet = true

			# Automatic 3D Concrete Overpass Deck, Parapet Guard Walls & Twin Support Piers
			if prev_is_bridge or cur_is_bridge:
				has_bridge = true
				var deck_drop: Vector3 = Vector3(0.0, -0.78, 0.0)
				var pl_b: Vector3 = prev_l + deck_drop
				var pr_b: Vector3 = prev_r + deck_drop
				var cl_b: Vector3 = cur_l + deck_drop
				var cr_b: Vector3 = cur_r + deck_drop
				# Underside soffit ceiling (wound -Y) + left/right concrete deck sides
				_add_quad(deck_st, cl_b, cr_b, pr_b, pl_b)
				_add_quad(deck_st, pl_b, prev_l, cur_l, cl_b)
				_add_quad(deck_st, prev_r, pr_b, cr_b, cur_r)

				# Concrete parapet guard walls on both sides (0.92m tall, 0.36m thick)
				var ph: Vector3 = Vector3(0.0, 0.92, 0.0)
				var pw: float = 0.36
				for side_s: float in [-1.0, 1.0]:
					var p_in0: Vector3 = (prev_l if side_s < 0.0 else prev_r)
					var p_in1: Vector3 = (cur_l if side_s < 0.0 else cur_r)
					var p_out0: Vector3 = p_in0 + prev_right * (side_s * pw)
					var p_out1: Vector3 = p_in1 + right * (side_s * pw)
					_add_quad(parapet_st, p_in0 + ph, p_out0 + ph, p_out1 + ph, p_in1 + ph)
					_add_quad(parapet_st, p_in0, p_in0 + ph, p_in1 + ph, p_in1)
					_add_quad(parapet_st, p_out0 + ph, p_out0, p_out1, p_out1 + ph)

				dist_since_pier += prev_pos.distance_to(pos)
				if cur_is_bridge and (pos.y - ground_y_c) > 2.2 and dist_since_pier >= 18.0:
					dist_since_pier = 0.0
					for ps: float in [-1.0, 1.0]:
						var pier_p: Vector3 = pos + right * (ps * (hw - 0.95))
						if peninsula.is_on_lower_road(pier_p.x, pier_p.z, pos.y - 2.0, 2.5):
							# Shift outward to frame lower road like a concrete portal bent
							var shifted_p: Vector3 = pos + right * (ps * (hw + 2.15))
							if peninsula.is_on_lower_road(shifted_p.x, shifted_p.z, pos.y - 2.0, 2.4):
								continue
							pier_p = shifted_p
						var pg_y: float = peninsula.sample_terrain_height(pier_p.x, pier_p.z)
						_add_box_column(pier_st, pier_p, pg_y - 1.5, pos.y - 0.70, 0.54)
						has_piers = true
			else:
				dist_since_pier = 18.0
				# Seamless biome-blended embankment skirts tucked under asphalt edge (eliminates bright orange strip & dark crack!)
				if not prev_lot_inside and not cur_lot_inside:
					var l_top_p: Vector3 = prev_l + prev_right * 0.18 + Vector3(0.0, -0.05, 0.0)
					var l_top_c: Vector3 = cur_l + right * 0.18 + Vector3(0.0, -0.05, 0.0)
					var l_bot_p: Vector3 = prev_l - prev_right * 3.6 + Vector3(0.0, -2.6, 0.0)
					var l_bot_c: Vector3 = cur_l - right * 3.6 + Vector3(0.0, -2.6, 0.0)
					var r_top_p: Vector3 = prev_r - prev_right * 0.18 + Vector3(0.0, -0.05, 0.0)
					var r_top_c: Vector3 = cur_r - right * 0.18 + Vector3(0.0, -0.05, 0.0)
					var r_bot_p: Vector3 = prev_r + prev_right * 3.6 + Vector3(0.0, -2.6, 0.0)
					var r_bot_c: Vector3 = cur_r + right * 3.6 + Vector3(0.0, -2.6, 0.0)
					var lc_p: Color = peninsula.sample_biome_color(l_bot_p, 0.85)
					var lc_c: Color = peninsula.sample_biome_color(l_bot_c, 0.85)
					var rc_p: Color = peninsula.sample_biome_color(r_bot_p, 0.85)
					var rc_c: Color = peninsula.sample_biome_color(r_bot_c, 0.85)
					_add_colored_quad(skirt_st, l_bot_p, l_top_p, l_top_c, l_bot_c, lc_p, lc_c)
					_add_colored_quad(skirt_st, r_top_p, r_bot_p, r_bot_c, r_top_c, rc_p, rc_c)
					has_skirt = true

		prev_l = cur_l
		prev_r = cur_r
		prev_pos = pos
		prev_right = right
		prev_lot_inside = cur_lot_inside
		prev_is_bridge = cur_is_bridge
		prev_autumn = cur_autumn
		prev_ll_out = cur_ll_out
		prev_lr_out = cur_lr_out

	road_st.generate_normals()
	var road_mesh: ArrayMesh = road_st.commit()
	var node_name: String = ("RoadDirt_%s" % road_id) if is_dirt else ("Road_%s" % road_id)
	var mat: Material = _mat_dirt_road if is_dirt else _mat_asphalt
	var group_name: String = "surface_dirt" if is_dirt else "surface_asphalt"
	_create_static_mesh_node(node_name, road_mesh, mat, true, group_name, _roads_root, false)
	if has_skirt:
		skirt_st.generate_normals()
		_create_static_mesh_node("Skirt_%s" % road_id, skirt_st.commit(), _mat_road_skirt, false, "", _roads_root, false)
	if not is_dirt:
		stripe_st.generate_normals()
		_create_static_mesh_node("Stripes_%s" % road_id, stripe_st.commit(), _mat_stripe, false, "", _roads_root)
		edge_st.generate_normals()
		_create_static_mesh_node("EdgeLines_%s" % road_id, edge_st.commit(), _mat_edge_white, false, "", _roads_root)
		if has_leaf_carpet:
			leaf_st.generate_normals()
			_create_static_mesh_node("LeafCarpet_%s" % road_id, leaf_st.commit(), _mat_leaf_carpet, false, "", _roads_root)
	if has_bridge:
		deck_st.generate_normals()
		_create_static_mesh_node("BridgeDeck_%s" % road_id, deck_st.commit(), _mat_bridge_concrete, false, "", _roads_root)
		parapet_st.generate_normals()
		_create_static_mesh_node("BridgeParapets_%s" % road_id, parapet_st.commit(), _mat_bridge_parapet, true, "", _roads_root)
	if has_piers:
		pier_st.generate_normals()
		_create_static_mesh_node("BridgePiers_%s" % road_id, pier_st.commit(), _mat_bridge_concrete, true, "", _roads_root)


func _add_box_column(st: SurfaceTool, center: Vector3, y_bot: float, y_top: float, half_sz: float) -> void:
	var x0: float = center.x - half_sz
	var x1: float = center.x + half_sz
	var z0: float = center.z - half_sz
	var z1: float = center.z + half_sz
	var b0: Vector3 = Vector3(x0, y_bot, z0)
	var b1: Vector3 = Vector3(x1, y_bot, z0)
	var b2: Vector3 = Vector3(x1, y_bot, z1)
	var b3: Vector3 = Vector3(x0, y_bot, z1)
	var t0: Vector3 = Vector3(x0, y_top, z0)
	var t1: Vector3 = Vector3(x1, y_top, z0)
	var t2: Vector3 = Vector3(x1, y_top, z1)
	var t3: Vector3 = Vector3(x0, y_top, z1)
	_add_quad(st, b0, b1, t1, t0)
	_add_quad(st, b1, b2, t2, t1)
	_add_quad(st, b2, b3, t3, t2)
	_add_quad(st, b3, b0, t0, t3)


func _sample_leaf_color(world_pos: Vector3) -> Color:
	var n: float = sin(world_pos.x * 0.11 + 0.5) * cos(world_pos.z * 0.09 - 0.3)
	var c_russet: Color = Color(0.42, 0.18, 0.10)
	var c_orange: Color = Color(0.56, 0.28, 0.13)
	var c_gold: Color = Color(0.58, 0.42, 0.16)
	if n < 0.0:
		return c_russet.lerp(c_orange, clampf(n + 1.0, 0.0, 1.0))
	return c_orange.lerp(c_gold, clampf(n * 0.85, 0.0, 1.0))


func _add_colored_quad(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
	col_ab: Color,
	col_cd: Color
) -> void:
	st.set_color(col_ab)
	st.add_vertex(a)
	st.set_color(col_cd)
	st.add_vertex(d)
	st.set_color(col_cd)
	st.add_vertex(c)
	st.set_color(col_ab)
	st.add_vertex(a)
	st.set_color(col_cd)
	st.add_vertex(c)
	st.set_color(col_ab)
	st.add_vertex(b)


func _build_sky_clouds() -> void:
	_sky_clouds_root = Node3D.new()
	_sky_clouds_root.name = "SkyClouds"
	add_child(_sky_clouds_root)

	var cloud_mat: StandardMaterial3D = StandardMaterial3D.new()
	cloud_mat.albedo_color = Color(1.0, 0.96, 0.90)
	cloud_mat.roughness = 0.95
	cloud_mat.emission_enabled = true
	cloud_mat.emission = Color(1.0, 0.86, 0.72)
	cloud_mat.emission_energy_multiplier = 0.28

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 199409
	for i: int in range(22):
		var cluster: Node3D = Node3D.new()
		cluster.position = Vector3(
			rng.randf_range(-980.0, 980.0),
			rng.randf_range(185.0, 260.0),
			rng.randf_range(-1520.0, 260.0)
		)
		cluster.rotation.y = rng.randf_range(0.0, TAU)
		_sky_clouds_root.add_child(cluster)

		var blobs: int = 3 + (i % 2)
		for bi: int in range(blobs):
			var puff: MeshInstance3D = MeshInstance3D.new()
			var sm: SphereMesh = SphereMesh.new()
			sm.radial_segments = 8
			sm.rings = 3
			sm.radius = 1.0
			sm.height = 2.0
			puff.mesh = sm
			var sx: float = rng.randf_range(34.0, 68.0) * (1.0 if bi == 0 else 0.72)
			var sy: float = rng.randf_range(12.0, 22.0) * (1.0 if bi == 0 else 0.78)
			var sz: float = rng.randf_range(24.0, 44.0) * (1.0 if bi == 0 else 0.75)
			puff.scale = Vector3(sx, sy, sz)
			puff.position = Vector3(
				0.0 if bi == 0 else rng.randf_range(-46.0, 46.0),
				0.0 if bi == 0 else rng.randf_range(-4.0, 7.0),
				0.0 if bi == 0 else rng.randf_range(-20.0, 20.0)
			)
			puff.material_override = cloud_mat
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cluster.add_child(puff)


func _spawn_street_lamp(parent: Node3D, pos: Vector3, energy: float = 2.8) -> void:
	var lamp_root: Node3D = Node3D.new()
	lamp_root.position = pos
	parent.add_child(lamp_root)

	var post: MeshInstance3D = MeshInstance3D.new()
	var pm: CylinderMesh = CylinderMesh.new()
	pm.top_radius = 0.06
	pm.bottom_radius = 0.09
	pm.height = 4.6
	pm.radial_segments = 6
	post.mesh = pm
	post.position.y = 2.3
	post.material_override = _mat_metal
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp_root.add_child(post)

	var globe: MeshInstance3D = MeshInstance3D.new()
	var gm: SphereMesh = SphereMesh.new()
	gm.radial_segments = 8
	gm.rings = 4
	gm.radius = 0.22
	gm.height = 0.44
	globe.mesh = gm
	globe.position.y = 4.72
	var gmat: StandardMaterial3D = StandardMaterial3D.new()
	gmat.albedo_color = Color(1.0, 0.90, 0.62)
	gmat.emission_enabled = true
	gmat.emission = Color(1.0, 0.62, 0.24)
	gmat.emission_energy_multiplier = 3.2
	globe.material_override = gmat
	globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp_root.add_child(globe)

	var omni: OmniLight3D = OmniLight3D.new()
	omni.position.y = 4.45
	omni.light_color = Color(1.0, 0.62, 0.26)
	omni.light_energy = energy
	omni.omni_range = 18.0
	omni.set_meta("base_energy", energy)
	omni.add_to_group("dusk_lights")
	lamp_root.add_child(omni)


func _build_stylized_ocean() -> void:
	# Inner detailed faceted Aegean sea mesh covering entire peninsula & coves
	var ocean: MeshInstance3D = MeshInstance3D.new()
	ocean.name = "AegeanOcean"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(1750.0, 1850.0)
	plane.subdivide_width = 128
	plane.subdivide_depth = 132
	ocean.mesh = plane
	ocean.position = Vector3(0.0, PeninsulaData.OCEAN_Y, -540.0)
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean.material_override = _mat_ocean
	add_child(ocean)

	# Outer horizon sea skirt so water extends seamlessly to the far fog horizon
	var far_ocean: MeshInstance3D = MeshInstance3D.new()
	far_ocean.name = "AegeanOceanFar"
	var far_plane: PlaneMesh = PlaneMesh.new()
	far_plane.size = Vector2(4600.0, 4600.0)
	far_plane.subdivide_width = 32
	far_plane.subdivide_depth = 32
	far_ocean.mesh = far_plane
	far_ocean.position = Vector3(0.0, PeninsulaData.OCEAN_Y - 0.14, -560.0)
	far_ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far_ocean.material_override = _mat_ocean
	add_child(far_ocean)


func _build_coastal_rocks_and_islands() -> void:
	var sea_root: Node3D = Node3D.new()
	sea_root.name = "CoastalRocksAndIslands"
	add_child(sea_root)

	# 6 organic multi-peak low-poly Aegean island silhouettes enclosing the bay
	for idx: int in range(peninsula.islands.size()):
		var spec: Dictionary = peninsula.islands[idx]
		var ipos: Vector3 = spec["pos"] as Vector3
		var rx: float = float(spec["rx"])
		var rz: float = float(spec["rz"])
		var ih: float = float(spec["height"])
		var icol: Color = spec["col"] as Color
		var island_grp: Node3D = Node3D.new()
		island_grp.name = "DistantIsland_%d" % idx
		island_grp.position = ipos
		island_grp.rotation.y = float(idx) * 0.85
		sea_root.add_child(island_grp)

		var isl_mat: StandardMaterial3D = _make_mat(icol, 0.94)
		for p_idx: int in range(3):
			var peak: MeshInstance3D = MeshInstance3D.new()
			var sp: SphereMesh = SphereMesh.new()
			sp.radial_segments = 8
			sp.rings = 3
			sp.radius = 1.0
			sp.height = 2.0
			peak.mesh = sp
			var px_off: float = (float(p_idx) - 1.0) * rx * 0.42
			var pz_off: float = (0.18 if p_idx == 1 else -0.10) * rz
			var peak_h: float = ih * (1.0 if p_idx == 1 else 0.68)
			peak.position = Vector3(px_off, peak_h * 0.06, pz_off)
			peak.scale = Vector3(rx * (0.68 if p_idx == 1 else 0.52), peak_h * 0.58, rz * 0.65)
			peak.material_override = isl_mat
			peak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			island_grp.add_child(peak)

	# 26 organic clustered low-poly limestone sea boulders (with breathing white foam rings!)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 199407
	var rock_mat: StandardMaterial3D = _make_mat(Color(0.60, 0.56, 0.49), 0.94)
	var rock_spots: Array[Vector3] = [
		Vector3(-68.0, PeninsulaData.OCEAN_Y, 18.0),
		Vector3(-92.0, PeninsulaData.OCEAN_Y, -34.0),
		Vector3(-124.0, PeninsulaData.OCEAN_Y, -68.0),
		Vector3(-156.0, PeninsulaData.OCEAN_Y, -12.0),
		Vector3(-448.0, PeninsulaData.OCEAN_Y, -388.0),
		Vector3(-472.0, PeninsulaData.OCEAN_Y, -455.0),
		Vector3(-498.0, PeninsulaData.OCEAN_Y, -518.0),
		Vector3(-515.0, PeninsulaData.OCEAN_Y, -645.0),
		Vector3(-508.0, PeninsulaData.OCEAN_Y, -785.0),
		Vector3(-455.0, PeninsulaData.OCEAN_Y, -915.0),
		Vector3(-348.0, PeninsulaData.OCEAN_Y, -1105.0),
		Vector3(-285.0, PeninsulaData.OCEAN_Y, -1155.0),
		Vector3(-195.0, PeninsulaData.OCEAN_Y, -1165.0),
		Vector3(-115.0, PeninsulaData.OCEAN_Y, -1185.0),
		Vector3(65.0, PeninsulaData.OCEAN_Y, -1215.0),
		Vector3(245.0, PeninsulaData.OCEAN_Y, -1220.0),
		Vector3(535.0, PeninsulaData.OCEAN_Y, -1045.0),
		Vector3(575.0, PeninsulaData.OCEAN_Y, -780.0),
		Vector3(555.0, PeninsulaData.OCEAN_Y, -460.0),
		Vector3(385.0, PeninsulaData.OCEAN_Y, -195.0),
		Vector3(145.0, PeninsulaData.OCEAN_Y, -110.0),
		Vector3(-82.0, PeninsulaData.OCEAN_Y, 82.0),
		Vector3(-210.0, PeninsulaData.OCEAN_Y, -210.0),
		Vector3(-335.0, PeninsulaData.OCEAN_Y, -285.0),
		Vector3(-465.0, PeninsulaData.OCEAN_Y, -340.0),
		Vector3(-255.0, PeninsulaData.OCEAN_Y, -1198.0)
	]
	for ri: int in range(rock_spots.size()):
		var rock_grp: Node3D = Node3D.new()
		rock_grp.position = rock_spots[ri]
		rock_grp.rotation.y = rng.randf_range(0.0, TAU)
		sea_root.add_child(rock_grp)
		var sub_count: int = 2 + (ri % 2)
		for si: int in range(sub_count):
			var rock: MeshInstance3D = MeshInstance3D.new()
			var rsm: SphereMesh = SphereMesh.new()
			rsm.radial_segments = 6
			rsm.rings = 3
			rsm.radius = 1.0
			rsm.height = 2.0
			rock.mesh = rsm
			var sx: float = rng.randf_range(2.6, 6.2) * (1.0 if si == 0 else 0.62)
			var sy: float = rng.randf_range(1.6, 4.2) * (1.0 if si == 0 else 0.72)
			var sz: float = rng.randf_range(2.4, 5.8) * (1.0 if si == 0 else 0.68)
			rock.scale = Vector3(sx, sy, sz)
			rock.position = Vector3(
				0.0 if si == 0 else rng.randf_range(-4.5, 4.5),
				sy * 0.22 - 0.55,
				0.0 if si == 0 else rng.randf_range(-4.5, 4.5)
			)
			rock.rotation = Vector3(rng.randf_range(-0.28, 0.28), rng.randf_range(0.0, TAU), rng.randf_range(-0.28, 0.28))
			rock.material_override = rock_mat
			rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rock_grp.add_child(rock)

	# 4 distant bobbing fishing boats out in the Aegean bay
	var distant_boats: Array = [
		[Vector3(-185.0, PeninsulaData.OCEAN_Y + 0.05, -25.0), 0.72, Color(0.84, 0.28, 0.22), 0.8],
		[Vector3(-545.0, PeninsulaData.OCEAN_Y + 0.05, -510.0), -0.45, Color(0.24, 0.50, 0.70), 2.3],
		[Vector3(-340.0, PeninsulaData.OCEAN_Y + 0.05, -1185.0), 1.35, Color(0.86, 0.76, 0.58), 3.7],
		[Vector3(-105.0, PeninsulaData.OCEAN_Y + 0.05, -124.0), -1.15, Color(0.26, 0.56, 0.48), 5.1]
	]
	for bi: int in range(distant_boats.size()):
		var bs: Array = distant_boats[bi]
		var boat: Node3D = BOBBING_BOAT_SCRIPT.new() as Node3D
		boat.name = "BayBoat_%d" % bi
		boat.position = bs[0] as Vector3
		boat.rotation.y = float(bs[1])
		boat.set("phase_offset", float(bs[3]))
		sea_root.add_child(boat)
		var bmodel: Node3D = FISHING_BOAT_MODEL.instantiate() as Node3D
		_tint_boat_hull(bmodel, bs[2] as Color)
		_disable_shadows_recursive(bmodel)
		boat.add_child(bmodel)


func _tint_boat_hull(boat_model: Node3D, color: Color) -> void:
	var hull_mat: StandardMaterial3D = _make_mat(color, 0.68)
	for node: Node in boat_model.find_children("*", "MeshInstance3D", true, false):
		var bmi: MeshInstance3D = node as MeshInstance3D
		if bmi == null or bmi.mesh == null:
			continue
		for surf_idx: int in range(bmi.mesh.get_surface_count()):
			var bmat: Material = bmi.get_active_material(surf_idx)
			if bmat != null and bmat.resource_name.begins_with("Mat_BoatHull"):
				bmi.set_surface_override_material(surf_idx, hull_mat)


func _build_wayfinding_signs_and_markers() -> void:
	var sign_root: Node3D = Node3D.new()
	sign_root.name = "WayfindingSigns"
	add_child(sign_root)

	# Retro green highway junction signposts for zero-GPS navigation!
	_spawn_direction_sign(sign_root, Vector3(8.5, 2.0, -236.0), 0.0, "← Old Harbor / Lighthouse\n→ Pinecrest / Timber Yard")
	_spawn_direction_sign(sign_root, Vector3(248.0, 14.5, -372.0), -0.6, "↑ Pinecrest Diner\n← Dirt Shortcut (Stone Well)")
	_spawn_direction_sign(sign_root, Vector3(-444.0, 7.0, -714.0), 0.6, "↑ Coastal Lighthouse\n→ Dirt Road (Pinecrest)")
	_spawn_direction_sign(sign_root, Vector3(-376.0, 1.5, -402.0), 0.0, "↓ Cove Gas & Garage\n↑ Stone Well & Lighthouse")
	_spawn_direction_sign(sign_root, Vector3(410.0, 24.0, -460.0), 0.0, "↑ Timber Yard\n↓ Cove Gas & Garage")

	# Roadside white kilometer stones every ~260m along the asphalt loop
	for key: Variant in peninsula.roads.keys():
		var rd_km: Dictionary = peninsula.roads[key] as Dictionary
		if str(rd_km.get("surface", "asphalt")) == "dirt":
			continue
		var curve: Curve3D = rd_km["curve"] as Curve3D
		if curve == null or curve.get_point_count() < 2:
			continue
		var total: float = curve.get_baked_length()
		var d: float = 160.0
		var km_idx: int = 1
		while d < total - 120.0:
			var pos: Vector3 = curve.sample_baked(d)
			var next_p: Vector3 = curve.sample_baked(minf(total, d + 2.0))
			var fwd: Vector3 = (next_p - pos)
			fwd.y = 0.0
			fwd = fwd.normalized()
			var right: Vector3 = fwd.cross(Vector3.UP).normalized()
			var spos: Vector3 = pos + right * 5.6
			spos.y = peninsula.sample_terrain_height(spos.x, spos.z)
			if not peninsula.is_near_any_lot(spos.x, spos.z, 2.0):
				var stone: MeshInstance3D = MeshInstance3D.new()
				var sb: BoxMesh = BoxMesh.new()
				sb.size = Vector3(0.42, 0.92, 0.24)
				stone.mesh = sb
				stone.position = spos + Vector3(0.0, 0.42, 0.0)
				stone.rotation.y = atan2(-fwd.x, -fwd.z)
				stone.material_override = _mat_stone_wall
				stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				sign_root.add_child(stone)
			d += 260.0
			km_idx += 1


func _spawn_direction_sign(parent: Node3D, pos: Vector3, yaw: float, text: String) -> void:
	var root: Node3D = Node3D.new()
	var gy: float = peninsula.sample_terrain_height(pos.x, pos.z)
	root.position = Vector3(pos.x, gy, pos.z)
	root.rotation.y = yaw
	parent.add_child(root)

	for px: float in [-1.1, 1.1]:
		var post: MeshInstance3D = MeshInstance3D.new()
		var pm: CylinderMesh = CylinderMesh.new()
		pm.top_radius = 0.07
		pm.bottom_radius = 0.08
		pm.height = 3.2
		pm.radial_segments = 6
		post.mesh = pm
		post.position = Vector3(px, 1.6, 0.0)
		post.material_override = _mat_metal
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(post)

	var board: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(3.1, 1.1, 0.10)
	board.mesh = bm
	board.position = Vector3(0.0, 2.75, 0.0)
	board.material_override = _mat_sign_green
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(board)

	var lbl: Label3D = Label3D.new()
	lbl.text = text
	lbl.font_size = 34
	lbl.position = Vector3(0.0, 2.75, 0.07)
	lbl.modulate = Color(0.98, 0.96, 0.88)
	root.add_child(lbl)


func _collect_meshes_recursive(node: Node, acc_xform: Transform3D, out_list: Array[Dictionary]) -> void:
	var local_xform: Transform3D = acc_xform
	if node is Node3D:
		local_xform = acc_xform * (node as Node3D).transform
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			out_list.append({"mesh": mi.mesh, "xform": local_xform})
	for child: Node in node.get_children():
		_collect_meshes_recursive(child, local_xform, out_list)


func _add_multimesh_batch(
	parent: Node3D,
	batch_name: String,
	packed: PackedScene,
	transforms: Array[Transform3D]
) -> void:
	if transforms.is_empty():
		return
	var temp: Node = packed.instantiate()
	var mesh_entries: Array[Dictionary] = []
	_collect_meshes_recursive(temp, Transform3D.IDENTITY, mesh_entries)
	temp.free()

	for ei: int in range(mesh_entries.size()):
		var entry: Dictionary = mesh_entries[ei]
		var src_mesh: Mesh = entry["mesh"] as Mesh
		var sub_xform: Transform3D = entry["xform"] as Transform3D
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = src_mesh
		mm.instance_count = transforms.size()
		for i: int in range(transforms.size()):
			mm.set_instance_transform(i, transforms[i] * sub_xform)
		var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.name = batch_name if mesh_entries.size() == 1 else ("%s_%d" % [batch_name, ei])
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi)


func _make_tree_xform(pos: Vector3, yaw: float, scale_f: float) -> Transform3D:
	var b: Basis = Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_f)
	return Transform3D(b, pos)


func _make_slope_aligned_xform(pos: Vector3, fwd_xz: Vector3, pitch: float, scale_v: Vector3 = Vector3.ONE) -> Transform3D:
	# Local +Z aligns along fwd_xz so 6.0m Blender Y->Godot Z wall/guardrail follows road tangent & slope
	var yaw: float = atan2(fwd_xz.x, fwd_xz.z)
	var b: Basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	b = b.scaled(scale_v)
	return Transform3D(b, pos)


func _add_catenary_wire(st: SurfaceTool, p0: Vector3, p1: Vector3, sag: float, width: float) -> void:
	var segs: int = 8
	var span_dir: Vector3 = p1 - p0
	span_dir.y = 0.0
	var side: Vector3 = Vector3.RIGHT
	if span_dir.length_squared() > 0.001:
		side = span_dir.normalized().cross(Vector3.UP).normalized() * (width * 0.5)
	var prev_pt: Vector3 = p0
	for s: int in range(1, segs + 1):
		var t: float = float(s) / float(segs)
		var cur_pt: Vector3 = p0.lerp(p1, t)
		cur_pt.y -= 4.0 * sag * t * (1.0 - t)
		_add_quad(st, prev_pt - side, prev_pt + side, cur_pt + side, cur_pt - side)
		prev_pt = cur_pt


func _populate_peninsula_nature_and_villages() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9401994
	if _nature_root == null:
		_nature_root = Node3D.new()
		_nature_root.name = "PeninsulaNature"
		add_child(_nature_root)
	var props_root: Node3D = _nature_root

	var tf_pine: Array[Transform3D] = []
	var tf_gold: Array[Transform3D] = []
	var tf_rust: Array[Transform3D] = []
	var tf_olive: Array[Transform3D] = []
	var tf_cypress: Array[Transform3D] = []
	var tf_bush_autumn: Array[Transform3D] = []
	var tf_bush_med: Array[Transform3D] = []
	var tf_boulder: Array[Transform3D] = []
	var tf_stone_wall: Array[Transform3D] = []
	var tf_guardrail: Array[Transform3D] = []

	var rail_body: StaticBody3D = StaticBody3D.new()
	rail_body.name = "CoastalGuardrailColliders"
	rail_body.collision_layer = 1
	rail_body.collision_mask = 0
	props_root.add_child(rail_body)

	# A. Utility poles + sagging catenary power lines along main asphalt roads
	var wire_st: SurfaceTool = SurfaceTool.new()
	wire_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_wires: bool = false
	for key: Variant in peninsula.roads.keys():
		var rd_p: Dictionary = peninsula.roads[key] as Dictionary
		if str(rd_p.get("surface", "asphalt")) == "dirt":
			continue
		var curve: Curve3D = rd_p["curve"] as Curve3D
		if curve == null or curve.get_point_count() < 2:
			continue
		var total: float = curve.get_baked_length()
		var d: float = 55.0
		var has_prev_pole: bool = false
		var prev_left_w: Vector3 = Vector3.ZERO
		var prev_right_w: Vector3 = Vector3.ZERO
		var prev_pole_pos: Vector3 = Vector3.ZERO
		while d < total - 55.0:
			var p: Vector3 = curve.sample_baked(d)
			var np: Vector3 = curve.sample_baked(minf(total, d + 2.0))
			var fwd: Vector3 = np - p
			fwd.y = 0.0
			fwd = fwd.normalized()
			var right: Vector3 = fwd.cross(Vector3.UP).normalized()
			var pp: Vector3 = p + right * 7.3
			pp.y = peninsula.sample_terrain_height(pp.x, pp.z) - 0.15
			if (not peninsula.is_point_on_bridge(p)) and pp.y > PeninsulaData.OCEAN_Y + 0.5 and not peninsula.is_near_any_lot(pp.x, pp.z, 5.0) and not peninsula.is_near_any_road(pp.x, pp.z, 2.2):
				_spawn_utility_pole(props_root, pp, atan2(-fwd.x, -fwd.z))
				var cur_left_w: Vector3 = pp + Vector3(0.0, 6.28, 0.0) - right * 0.92
				var cur_right_w: Vector3 = pp + Vector3(0.0, 6.28, 0.0) + right * 0.92
				if has_prev_pole and pp.distance_to(prev_pole_pos) <= 82.0:
					_add_catenary_wire(wire_st, prev_left_w, cur_left_w, 0.85, 0.05)
					_add_catenary_wire(wire_st, prev_right_w, cur_right_w, 0.85, 0.05)
					has_wires = true
				prev_left_w = cur_left_w
				prev_right_w = cur_right_w
				prev_pole_pos = pp
				has_prev_pole = true
			else:
				has_prev_pole = false
			d += 64.0
	if has_wires:
		wire_st.generate_normals()
		var wire_mi: MeshInstance3D = MeshInstance3D.new()
		wire_mi.name = "PowerLines"
		wire_mi.mesh = wire_st.commit()
		wire_mi.material_override = _mat_wire
		wire_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		props_root.add_child(wire_mi)

	# B. Dense roadside autumn woodland tunnels, coastal guardrails, dry-stone walls & undergrowth
	for key: Variant in peninsula.roads.keys():
		var rd: Dictionary = peninsula.roads[key] as Dictionary
		var road_id: String = str(key)
		var curve: Curve3D = rd["curve"] as Curve3D
		if curve == null or curve.get_point_count() < 2:
			continue
		var is_dirt: bool = str(rd["surface"]) == "dirt"
		var hw: float = float(rd["width"]) * 0.5
		var total_len: float = curve.get_baked_length()
		if total_len < 36.0:
			continue
		var step_idx: int = 0
		var d: float = 16.0
		while d < total_len - 16.0:
			var pos: Vector3 = curve.sample_baked(d)
			var next_p: Vector3 = curve.sample_baked(minf(total_len, d + 2.5))
			var back_p: Vector3 = curve.sample_baked(maxf(0.0, d - 2.5))
			var fwd: Vector3 = next_p - back_p
			fwd.y = 0.0
			if fwd.length_squared() < 0.001:
				fwd = Vector3(0.0, 0.0, -1.0)
			fwd = fwd.normalized()
			var right: Vector3 = fwd.cross(Vector3.UP).normalized()
			var autumn_w: float = peninsula.get_autumn_weight(pos)
			if peninsula.is_point_on_bridge(pos):
				d += 10.5
				continue

			if autumn_w >= 0.30:
				# Both sides overhanging autumn tunnel + deep second row
				for side_s: float in [-1.0, 1.0]:
					var to_road: Vector3 = -right * side_s
					# Front canopy row (closer & taller for true overhanging autumn tunnel)
					var lat_f: float = hw + rng.randf_range(1.8, 4.8)
					var tp: Vector3 = pos + right * (side_s * lat_f)
					var ty: float = peninsula.sample_terrain_height(tp.x, tp.z)
					if ty > PeninsulaData.OCEAN_Y + 1.5 and not peninsula.is_near_any_lot(tp.x, tp.z, 6.5) and not peninsula.is_near_any_road(tp.x, tp.z, 1.5):
						var lean_yaw: float = atan2(-to_road.z, to_road.x) + rng.randf_range(-0.28, 0.28)
						var sc: float = rng.randf_range(1.22, 1.72)
						var roll: float = rng.randf()
						if roll < 0.38:
							tf_gold.append(_make_tree_xform(Vector3(tp.x, ty - 0.16, tp.z), lean_yaw, sc))
						elif roll < 0.72:
							tf_rust.append(_make_tree_xform(Vector3(tp.x, ty - 0.16, tp.z), lean_yaw, sc))
						else:
							tf_pine.append(_make_tree_xform(Vector3(tp.x, ty - 0.16, tp.z), rng.randf_range(0.0, TAU), rng.randf_range(1.05, 1.65)))

					# Second deep forest row (eliminates bare hillside gaps behind front trees)
					var lat_b: float = hw + rng.randf_range(9.0, 19.5)
					var bp: Vector3 = pos + right * (side_s * lat_b)
					var by: float = peninsula.sample_terrain_height(bp.x, bp.z)
					if by > PeninsulaData.OCEAN_Y + 1.5 and not peninsula.is_near_any_lot(bp.x, bp.z, 7.0) and not peninsula.is_near_any_road(bp.x, bp.z, 3.0):
						var b_yaw: float = rng.randf_range(0.0, TAU)
						var b_sc: float = rng.randf_range(1.12, 1.68)
						var b_roll: float = rng.randf()
						if b_roll < 0.34:
							tf_gold.append(_make_tree_xform(Vector3(bp.x, by - 0.18, bp.z), b_yaw, b_sc))
						elif b_roll < 0.66:
							tf_rust.append(_make_tree_xform(Vector3(bp.x, by - 0.18, bp.z), b_yaw, b_sc))
						else:
							tf_pine.append(_make_tree_xform(Vector3(bp.x, by - 0.18, bp.z), b_yaw, b_sc * 1.08))

					# Autumn undergrowth bush
					if rng.randf() < 0.72:
						var ul: float = hw + rng.randf_range(1.1, 4.4)
						var up: Vector3 = pos + right * (side_s * ul)
						var uy: float = peninsula.sample_terrain_height(up.x, up.z)
						if uy > PeninsulaData.OCEAN_Y + 1.2 and not peninsula.is_near_any_lot(up.x, up.z, 5.5) and not peninsula.is_near_any_road(up.x, up.z, 0.75):
							tf_bush_autumn.append(_make_tree_xform(Vector3(up.x, uy - 0.08, up.z), rng.randf_range(0.0, TAU), rng.randf_range(0.85, 1.38)))

					# Roadside mossy boulder
					if rng.randf() < 0.30:
						var rl: float = hw + rng.randf_range(1.4, 5.0)
						var rp: Vector3 = pos + right * (side_s * rl)
						var ry: float = peninsula.sample_terrain_height(rp.x, rp.z)
						if ry > PeninsulaData.OCEAN_Y + 1.2 and not peninsula.is_near_any_lot(rp.x, rp.z, 5.8) and not peninsula.is_near_any_road(rp.x, rp.z, 0.85):
							tf_boulder.append(_make_tree_xform(Vector3(rp.x, ry - 0.12, rp.z), rng.randf_range(0.0, TAU), rng.randf_range(0.82, 1.35)))
			else:
				# Aegean sunlit coast: keep ocean side open! Dense olive/cypress groves inland
				var lat_in: float = hw + rng.randf_range(2.6, 12.5)
				var ip: Vector3 = pos + right * lat_in
				var iy: float = peninsula.sample_terrain_height(ip.x, ip.z)
				if iy > PeninsulaData.OCEAN_Y + 1.8 and not peninsula.is_near_any_lot(ip.x, ip.z, 7.0) and not peninsula.is_near_any_road(ip.x, ip.z, 1.8):
					if rng.randf() < 0.38:
						tf_cypress.append(_make_tree_xform(Vector3(ip.x, iy - 0.16, ip.z), rng.randf_range(0.0, TAU), rng.randf_range(0.95, 1.48)))
					else:
						tf_olive.append(_make_tree_xform(Vector3(ip.x, iy - 0.16, ip.z), rng.randf_range(0.0, TAU), rng.randf_range(0.92, 1.42)))

				# Mediterranean scrub & boulders on both coastal banks (low profile never blocks ocean)
				for side_c: float in [-1.0, 1.0]:
					if side_c < 0.0 and rng.randf() > 0.45:
						continue
					var ml: float = hw + rng.randf_range(1.5, 5.4)
					var mp: Vector3 = pos + right * (side_c * ml)
					var my: float = peninsula.sample_terrain_height(mp.x, mp.z)
					if my > PeninsulaData.OCEAN_Y + 0.8 and not peninsula.is_near_any_lot(mp.x, mp.z, 5.8) and not peninsula.is_near_any_road(mp.x, mp.z, 0.85):
						if rng.randf() < 0.65:
							tf_bush_med.append(_make_tree_xform(Vector3(mp.x, my - 0.08, mp.z), rng.randf_range(0.0, TAU), rng.randf_range(0.82, 1.35)))
						else:
							tf_boulder.append(_make_tree_xform(Vector3(mp.x, my - 0.12, mp.z), rng.randf_range(0.0, TAU), rng.randf_range(0.75, 1.28)))

			step_idx += 1
			d += 10.5

		# Continuous / broken roadside stone walls (autumn corridor) & wooden guardrails (west coast cliff)
		if not is_dirt:
			var wd: float = 28.0
			var seg_i: int = 0
			while wd < total_len - 28.0:
				var wpos: Vector3 = curve.sample_baked(wd)
				if peninsula.is_point_on_bridge(wpos):
					wd += 6.2
					seg_i += 1
					continue
				var wnext: Vector3 = curve.sample_baked(minf(total_len, wd + 2.7))
				var wback: Vector3 = curve.sample_baked(maxf(0.0, wd - 2.7))
				var wfwd: Vector3 = wnext - wback
				wfwd.y = 0.0
				if wfwd.length_squared() < 0.001:
					wfwd = Vector3(0.0, 0.0, -1.0)
				wfwd = wfwd.normalized()
				var wright: Vector3 = wfwd.cross(Vector3.UP).normalized()
				var w_autumn: float = peninsula.get_autumn_weight(wpos)

				if w_autumn >= 0.30:
					# Natural broken dry-stone wall stretches (4-5 segments on, 2-3 off)
					var in_stretch: bool = (seg_i % 8) < 5
					if in_stretch:
						for wside: float in [-1.0, 1.0]:
							if wside > 0.0 and ((seg_i + 3) % 9) >= 5:
								continue
							var wc: Vector3 = wpos + wright * (wside * 5.8)
							var wf: Vector3 = wc + wfwd * 2.7
							var wb: Vector3 = wc - wfwd * 2.7
							if (
								not peninsula.is_near_any_lot(wc.x, wc.z, 5.2)
								and not peninsula.is_near_any_road(wc.x, wc.z, 0.55)
								and not peninsula.is_near_any_road(wf.x, wf.z, 0.55)
								and not peninsula.is_near_any_road(wb.x, wb.z, 0.55)
							):
								var wy: float = peninsula.sample_terrain_height(wc.x, wc.z)
								var wy_f: float = peninsula.sample_terrain_height(wf.x, wf.z)
								var wy_b: float = peninsula.sample_terrain_height(wb.x, wb.z)
								if wy > PeninsulaData.OCEAN_Y + 0.8:
									var pitch: float = clampf(-atan2(wy_f - wy_b, 5.4), -0.32, 0.32)
									tf_stone_wall.append(_make_slope_aligned_xform(Vector3(wc.x, wy - 0.12, wc.z), wfwd, pitch))
				elif road_id == "west_coast" and wd > 88.0:
					# Rustic wooden cliffside guardrail along ocean edge (set back to -6.25m for generous shoulder)
					var gc: Vector3 = wpos - wright * 6.25
					var gf: Vector3 = gc + wfwd * 2.7
					var gb: Vector3 = gc - wfwd * 2.7
					var outer_y: float = peninsula.sample_terrain_height(gc.x - wright.x * 5.0, gc.z - wright.z * 5.0)
					if (
						outer_y < wpos.y - 0.25
						and not peninsula.is_near_any_lot(gc.x, gc.z, 5.0)
						and not peninsula.is_near_any_road(gc.x, gc.z, 0.35)
						and not peninsula.is_near_any_road(gf.x, gf.z, 0.35)
						and not peninsula.is_near_any_road(gb.x, gb.z, 0.35)
					):
						var gy: float = peninsula.sample_terrain_height(gc.x, gc.z)
						var gy_f: float = peninsula.sample_terrain_height(gf.x, gf.z)
						var gy_b: float = peninsula.sample_terrain_height(gb.x, gb.z)
						if gy > PeninsulaData.OCEAN_Y + 0.2:
							var gpitch: float = clampf(-atan2(gy_f - gy_b, 5.4), -0.28, 0.28)
							var gxf: Transform3D = _make_slope_aligned_xform(Vector3(gc.x, gy - 0.08, gc.z), wfwd, gpitch)
							tf_guardrail.append(gxf)
							var gcol: CollisionShape3D = CollisionShape3D.new()
							var gbs: BoxShape3D = BoxShape3D.new()
							gbs.size = Vector3(0.32, 1.0, 5.95)
							gcol.shape = gbs
							gcol.transform = gxf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.50, 0.0))
							rail_body.add_child(gcol)

				wd += 6.2
				seg_i += 1

	# C. 5 Clustered Aegean stone hamlets (Konsept B — cozy neighborhoods instead of lonely houses)
	var hamlets: Array[Dictionary] = [
		{"center": Vector3(46.0, 0.0, -96.0), "yaw": -PI * 0.5, "count": 3},
		{"center": Vector3(-255.0, 0.0, -345.0), "yaw": 0.4, "count": 3},
		{"center": Vector3(-405.0, 0.0, -565.0), "yaw": -1.2, "count": 2},
		{"center": Vector3(-345.0, 0.0, -965.0), "yaw": -0.7, "count": 2},
		{"center": Vector3(165.0, 0.0, -268.0), "yaw": 2.4, "count": 3}
	]
	for h: Dictionary in hamlets:
		var hc: Vector3 = h["center"] as Vector3
		var base_yaw: float = float(h["yaw"])
		var hcount: int = int(h["count"])
		var h_right: Vector3 = Vector3(cos(base_yaw), 0.0, -sin(base_yaw))
		var h_fwd: Vector3 = Vector3(-sin(base_yaw), 0.0, -cos(base_yaw))
		for hi: int in range(hcount):
			var arc_off: float = (float(hi) - float(hcount - 1) * 0.5) * 12.2
			var depth_off: float = (3.6 if hi % 2 == 1 else -1.8) + rng.randf_range(-1.0, 1.0)
			var cp: Vector3 = hc + h_right * arc_off + h_fwd * depth_off
			var cy: float = peninsula.sample_terrain_height(cp.x, cp.z)
			if cy < PeninsulaData.OCEAN_Y + 2.0 or peninsula.is_near_any_road(cp.x, cp.z, 6.2) or peninsula.is_near_any_lot(cp.x, cp.z, 6.5):
				continue
			_spawn_stone_cottage(props_root, Vector3(cp.x, cy - 0.35, cp.z), base_yaw + rng.randf_range(-0.22, 0.22))

		# Courtyard dry-stone walls framing the hamlet arc
		for wi: int in range(3):
			var w_off: float = (float(wi) - 1.0) * 8.2
			var wp: Vector3 = hc + h_right * w_off - h_fwd * 8.4
			var wy: float = peninsula.sample_terrain_height(wp.x, wp.z)
			if wy > PeninsulaData.OCEAN_Y + 1.5 and not peninsula.is_near_any_road(wp.x, wp.z, 2.2) and not peninsula.is_near_any_lot(wp.x, wp.z, 4.0):
				tf_stone_wall.append(_make_slope_aligned_xform(Vector3(wp.x, wy - 0.14, wp.z), h_right, 0.0))

		# Clustered cypress, olive & Mediterranean scrub framing the cottages
		for ci: int in range(4):
			var ang: float = rng.randf_range(0.0, TAU)
			var rad: float = rng.randf_range(9.5, 20.0)
			var tp: Vector3 = hc + Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
			var ty: float = peninsula.sample_terrain_height(tp.x, tp.z)
			if ty > PeninsulaData.OCEAN_Y + 1.8 and not peninsula.is_near_any_road(tp.x, tp.z, 3.2) and not peninsula.is_near_any_lot(tp.x, tp.z, 5.0):
				tf_cypress.append(_make_tree_xform(Vector3(tp.x, ty - 0.16, tp.z), rng.randf_range(0.0, TAU), rng.randf_range(1.0, 1.48)))
		for oi: int in range(4):
			var oang: float = rng.randf_range(0.0, TAU)
			var orad: float = rng.randf_range(10.0, 22.0)
			var op: Vector3 = hc + Vector3(cos(oang) * orad, 0.0, sin(oang) * orad)
			var oy: float = peninsula.sample_terrain_height(op.x, op.z)
			if oy > PeninsulaData.OCEAN_Y + 1.8 and not peninsula.is_near_any_road(op.x, op.z, 3.2) and not peninsula.is_near_any_lot(op.x, op.z, 5.0):
				tf_olive.append(_make_tree_xform(Vector3(op.x, oy - 0.16, op.z), rng.randf_range(0.0, TAU), rng.randf_range(0.92, 1.42)))
		for bi: int in range(6):
			var bang: float = rng.randf_range(0.0, TAU)
			var brad: float = rng.randf_range(6.0, 18.0)
			var bp: Vector3 = hc + Vector3(cos(bang) * brad, 0.0, sin(bang) * brad)
			var by: float = peninsula.sample_terrain_height(bp.x, bp.z)
			if by > PeninsulaData.OCEAN_Y + 1.4 and not peninsula.is_near_any_road(bp.x, bp.z, 2.5) and not peninsula.is_near_any_lot(bp.x, bp.z, 4.0):
				tf_bush_med.append(_make_tree_xform(Vector3(bp.x, by - 0.08, bp.z), rng.randf_range(0.0, TAU), rng.randf_range(0.88, 1.38)))

	# D. Interior & ridge forest fill (~480 trees) + dense backdrop ring behind Pinecrest & Kereste (Konsept C)
	var placed: int = 0
	var attempts: int = 0
	while placed < 480 and attempts < 2200:
		attempts += 1
		var tx: float = rng.randf_range(-520.0, 560.0)
		var tz: float = rng.randf_range(-1180.0, 80.0)
		var ty: float = peninsula.sample_terrain_height(tx, tz)
		if ty < PeninsulaData.OCEAN_Y + 2.2:
			continue
		if peninsula.is_near_any_road(tx, tz, 5.8) or peninsula.is_near_any_lot(tx, tz, 8.0):
			continue
		var aw: float = peninsula.get_autumn_weight(Vector3(tx, ty, tz))
		var tpos: Vector3 = Vector3(tx, ty - 0.18, tz)
		if aw >= 0.40:
			var r: float = rng.randf()
			if r < 0.44:
				tf_pine.append(_make_tree_xform(tpos, rng.randf_range(0.0, TAU), rng.randf_range(1.05, 1.85)))
			elif r < 0.72:
				tf_gold.append(_make_tree_xform(tpos, rng.randf_range(0.0, TAU), rng.randf_range(1.0, 1.55)))
			else:
				tf_rust.append(_make_tree_xform(tpos, rng.randf_range(0.0, TAU), rng.randf_range(1.0, 1.55)))
		elif rng.randf() < 0.34:
			tf_cypress.append(_make_tree_xform(tpos, rng.randf_range(0.0, TAU), rng.randf_range(0.95, 1.48)))
		else:
			tf_olive.append(_make_tree_xform(tpos, rng.randf_range(0.0, TAU), rng.randf_range(0.92, 1.40)))
		placed += 1

	# Dense misty pine + autumn maple crescent behind Pinecrest Motel & Kereste Deposu
	var backdrop_centers: Array[Vector3] = [Vector3(420.0, 24.0, -480.0), Vector3(440.0, 42.0, -960.0)]
	for bc: Vector3 in backdrop_centers:
		for bi: int in range(42):
			var bang: float = rng.randf_range(-PI * 0.25, PI * 1.15)
			var brad: float = rng.randf_range(28.0, 118.0)
			var bx: float = bc.x + cos(bang) * brad
			var bz: float = bc.z - sin(bang) * brad
			var by: float = peninsula.sample_terrain_height(bx, bz)
			if by < PeninsulaData.OCEAN_Y + 2.5 or peninsula.is_near_any_road(bx, bz, 4.5) or peninsula.is_near_any_lot(bx, bz, 9.0):
				continue
			var broll: float = rng.randf()
			var bpos: Vector3 = Vector3(bx, by - 0.18, bz)
			if broll < 0.62:
				tf_pine.append(_make_tree_xform(bpos, rng.randf_range(0.0, TAU), rng.randf_range(1.25, 2.05)))
			elif broll < 0.82:
				tf_gold.append(_make_tree_xform(bpos, rng.randf_range(0.0, TAU), rng.randf_range(1.10, 1.65)))
			else:
				tf_rust.append(_make_tree_xform(bpos, rng.randf_range(0.0, TAU), rng.randf_range(1.10, 1.65)))

	# Commit all 10 MultiMeshInstance3D batches (1 draw call per material primitive, 120–144 FPS!)
	_add_multimesh_batch(props_root, "MM_TreePine", TREE_PINE_MODEL, tf_pine)
	_add_multimesh_batch(props_root, "MM_TreeAutumnGold", TREE_AUTUMN_GOLD_MODEL, tf_gold)
	_add_multimesh_batch(props_root, "MM_TreeAutumnRust", TREE_AUTUMN_RUST_MODEL, tf_rust)
	_add_multimesh_batch(props_root, "MM_TreeOlive", TREE_OLIVE_MODEL, tf_olive)
	_add_multimesh_batch(props_root, "MM_TreeCypress", TREE_CYPRESS_MODEL, tf_cypress)
	_add_multimesh_batch(props_root, "MM_BushAutumn", BUSH_AUTUMN_MODEL, tf_bush_autumn)
	_add_multimesh_batch(props_root, "MM_BushMediterranean", BUSH_MEDITERRANEAN_MODEL, tf_bush_med)
	_add_multimesh_batch(props_root, "MM_RoadsideBoulder", ROADSIDE_BOULDER_MODEL, tf_boulder)
	_add_multimesh_batch(props_root, "MM_StoneWallLow", STONE_WALL_LOW_MODEL, tf_stone_wall)
	_add_multimesh_batch(props_root, "MM_WoodGuardrail", WOOD_GUARDRAIL_MODEL, tf_guardrail)


func _scatter_lot_autumn_leaves(parent: Node3D, lot_center: Vector3, lot_size: Vector2, seed_val: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw: float = lot_size.x * 0.5
	var hd: float = lot_size.y * 0.5
	for i: int in range(28):
		var edge: int = i % 4
		var px: float = lot_center.x
		var pz: float = lot_center.z
		if edge == 0:
			px += rng.randf_range(-hw + 1.5, hw - 1.5)
			pz += -hd + rng.randf_range(0.6, 2.8)
		elif edge == 1:
			px += rng.randf_range(-hw + 1.5, hw - 1.5)
			pz += hd - rng.randf_range(0.6, 2.8)
		elif edge == 2:
			px += -hw + rng.randf_range(0.6, 2.8)
			pz += rng.randf_range(-hd + 1.5, hd - 1.5)
		else:
			px += hw - rng.randf_range(0.6, 2.8)
			pz += rng.randf_range(-hd + 1.5, hd - 1.5)
		var sx: float = rng.randf_range(0.75, 1.85)
		var sz: float = rng.randf_range(0.65, 1.65)
		var col: Color = _sample_leaf_color(Vector3(px, lot_center.y, pz))
		var py: float = lot_center.y + 0.036
		var a: Vector3 = Vector3(px - sx, py, pz - sz)
		var b: Vector3 = Vector3(px + sx, py, pz - sz)
		var c: Vector3 = Vector3(px + sx, py, pz + sz)
		var d: Vector3 = Vector3(px - sx, py, pz + sz)
		_add_colored_quad(st, a, b, c, d, col, col.darkened(0.08))
	st.generate_normals()
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "LotAutumnLeaves"
	mi.mesh = st.commit()
	mi.material_override = _mat_leaf_carpet
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _spawn_peninsula_traffic() -> void:
	var traffic_root: Node3D = Node3D.new()
	traffic_root.name = "TrafficCars"
	add_child(traffic_root)

	var specs: Array[Dictionary] = [
		{"road": "west_coast", "dist_frac": -1.0, "dist": 95.0, "dir": 1.0, "lane": 2.25, "speed": 12.0, "color": Color(0.82, 0.44, 0.28), "style": "sedan"},
		{"road": "west_coast", "dist_frac": 0.62, "dist": 0.0, "dir": -1.0, "lane": 2.25, "speed": 11.2, "color": Color(0.32, 0.42, 0.58), "style": "van"},
		{"road": "east_pass", "dist_frac": 0.30, "dist": 0.0, "dir": 1.0, "lane": 2.25, "speed": 10.8, "color": Color(0.76, 0.72, 0.56), "style": "pickup"},
		{"road": "east_pass", "dist_frac": 0.74, "dist": 0.0, "dir": -1.0, "lane": 2.25, "speed": 12.6, "color": Color(0.46, 0.56, 0.42), "style": "sedan"},
		{"road": "north_ridge", "dist_frac": 0.35, "dist": 0.0, "dir": 1.0, "lane": 2.25, "speed": 11.5, "color": Color(0.74, 0.34, 0.26), "style": "pickup"},
		{"road": "north_ridge", "dist_frac": 0.72, "dist": 0.0, "dir": -1.0, "lane": 2.25, "speed": 11.8, "color": Color(0.80, 0.68, 0.36), "style": "van"},
		{"road": "cove_flyover_bypass", "dist_frac": 0.45, "dist": 0.0, "dir": -1.0, "lane": 2.15, "speed": 12.2, "color": Color(0.78, 0.30, 0.26), "style": "sedan"},
		{"road": "pine_valley_viaduct", "dist_frac": 0.28, "dist": 0.0, "dir": 1.0, "lane": 2.15, "speed": 11.6, "color": Color(0.34, 0.54, 0.48), "style": "pickup"}
	]
	for i: int in range(specs.size()):
		var spec: Dictionary = specs[i]
		var rid: String = str(spec["road"])
		if not peninsula.roads.has(rid):
			continue
		var c: Curve3D = (peninsula.roads[rid] as Dictionary)["curve"] as Curve3D
		if c == null or c.get_point_count() < 2:
			continue
		var c_len: float = c.get_baked_length()
		if c_len < 40.0:
			continue
		var start_d: float = float(spec["dist"]) if float(spec["dist_frac"]) < 0.0 else (c_len * float(spec["dist_frac"]))
		start_d = clampf(start_d, 5.0, c_len - 5.0)
		var car_ai: TrafficCar = TRAFFIC_CAR_SCRIPT.new() as TrafficCar
		car_ai.name = "TrafficCar_%d" % i
		traffic_root.add_child(car_ai)
		car_ai.setup(
			c,
			start_d,
			float(spec["dir"]),
			float(spec["lane"]),
			float(spec["speed"]),
			spec["color"] as Color,
			str(spec["style"])
		)


func _sample_terrain_y(base_y: float, lat_signed: float, lot_blend: float) -> float:
	if lat_signed >= HALF_ROAD:
		var d: float = lat_signed - HALF_ROAD
		if d <= SHOULDER_WIDTH:
			var frac: float = d / SHOULDER_WIDTH
			return base_y + lerpf(0.0, 0.25 * lot_blend - 0.04, frac)
		var outer_frac: float = clampf((d - SHOULDER_WIDTH) / (24.0 - SHOULDER_WIDTH), 0.0, 1.0)
		return base_y + lerpf(0.25 * lot_blend - 0.04, 8.5 * lot_blend - 0.06, outer_frac)
	elif lat_signed <= -HALF_ROAD:
		var dl: float = -lat_signed - HALF_ROAD
		if dl <= SHOULDER_WIDTH:
			var fracl: float = dl / SHOULDER_WIDTH
			return base_y + lerpf(0.0, -0.35 * lot_blend - 0.04, fracl)
		var outer_fracl: float = clampf((dl - SHOULDER_WIDTH) / (22.0 - SHOULDER_WIDTH), 0.0, 1.0)
		return base_y + lerpf(-0.35 * lot_blend - 0.04, -10.5 * lot_blend - 0.06, outer_fracl)
	return base_y


func _build_roadside_props(curve: Curve3D) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9401994
	var total_len: float = curve.get_baked_length()

	var props_root: Node3D = Node3D.new()
	props_root.name = "RoadsideProps"
	add_child(props_root)

	for i: int in range(3, 62):
		var t: float = float(i) / 64.0
		var dist: float = t * total_len
		var pos: Vector3 = curve.sample_baked(dist)
		var next_pos: Vector3 = curve.sample_baked(minf(total_len, dist + 2.0))
		var fwd: Vector3 = next_pos - pos
		fwd.y = 0.0
		fwd = fwd.normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		var yaw: float = atan2(-fwd.x, -fwd.z)
		var lot_blend: float = smoothstep(20.0, 48.0, dist) * smoothstep(24.0, 54.0, total_len - dist)

		# Coastal whitewashed low stone wall on the ocean side (Stage 1 first half, Stage 3 coastal route)
		if ((GameState.current_stage == 1 and t < 0.48) or (GameState.current_stage == 3 and t < 0.85)) and i % 2 == 0:
			var wall_lat: float = -(HALF_ROAD + 0.75)
			var wall_y: float = _sample_terrain_y(pos.y, wall_lat, lot_blend)
			var wall: StaticBody3D = StaticBody3D.new()
			wall.collision_layer = 1
			wall.position = Vector3(pos.x, wall_y + 0.34, pos.z) + right * wall_lat
			wall.rotation.y = yaw
			props_root.add_child(wall)

			var wm: MeshInstance3D = MeshInstance3D.new()
			var wb: BoxMesh = BoxMesh.new()
			wb.size = Vector3(0.45, 0.75, 11.5)
			wm.mesh = wb
			wm.material_override = _mat_stone_wall
			wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wall.add_child(wm)

			var wc: CollisionShape3D = CollisionShape3D.new()
			var wcs: BoxShape3D = BoxShape3D.new()
			wcs.size = wb.size
			wc.shape = wcs
			wall.add_child(wc)

		# Trees & village cottages grounded precisely on the analytical hillside slope
		if GameState.current_stage == 3:
			if i % 3 == 0:
				var cyp_lat: float = HALF_ROAD + rng.randf_range(5.2, 11.0)
				var cyp_y: float = _sample_terrain_y(pos.y, cyp_lat, lot_blend) - 0.15
				_spawn_cypress_tree(props_root, Vector3(pos.x, cyp_y, pos.z) + right * cyp_lat, rng.randf_range(0.95, 1.38))
			elif i % 3 == 1:
				var oli_lat: float = HALF_ROAD + rng.randf_range(5.4, 11.5)
				var oli_y: float = _sample_terrain_y(pos.y, oli_lat, lot_blend) - 0.15
				_spawn_olive_tree(props_root, Vector3(pos.x, oli_y, pos.z) + right * oli_lat, rng.randf_range(0.88, 1.30))
			if i in [10, 18, 26, 36, 46]:
				var cot_lat: float = HALF_ROAD + rng.randf_range(8.5, 12.8)
				var cot_y: float = _sample_terrain_y(pos.y, cot_lat, lot_blend) - 0.35
				_spawn_stone_cottage(props_root, Vector3(pos.x, cot_y, pos.z) + right * cot_lat, yaw - PI * 0.5)
		elif GameState.current_stage == 1 and t < 0.50:
			var olive_lat: float = HALF_ROAD + rng.randf_range(5.2, 11.5)
			var olive_y: float = _sample_terrain_y(pos.y, olive_lat, lot_blend) - 0.15
			var olive_pos: Vector3 = Vector3(pos.x, olive_y, pos.z) + right * olive_lat
			_spawn_olive_tree(props_root, olive_pos, rng.randf_range(0.9, 1.35))
		else:
			var pine_r_lat: float = HALF_ROAD + rng.randf_range(5.0, 12.0)
			var pine_r_y: float = _sample_terrain_y(pos.y, pine_r_lat, lot_blend) - 0.15
			var pine_r: Vector3 = Vector3(pos.x, pine_r_y, pos.z) + right * pine_r_lat
			_spawn_pine_tree(props_root, pine_r, rng.randf_range(0.95, 1.6))
			if i % 2 == 0:
				var pine_l_lat: float = -(HALF_ROAD + rng.randf_range(5.5, 11.0))
				var pine_l_y: float = _sample_terrain_y(pos.y, pine_l_lat, lot_blend) - 0.15
				var pine_l: Vector3 = Vector3(pos.x, pine_l_y, pos.z) + right * pine_l_lat
				_spawn_pine_tree(props_root, pine_l, rng.randf_range(0.85, 1.45))

		# Retro wooden utility poles along the right edge
		if i % 4 == 0:
			var pole_lat: float = HALF_ROAD + 2.8
			var pole_y: float = _sample_terrain_y(pos.y, pole_lat, lot_blend) - 0.10
			var pole_pos: Vector3 = Vector3(pos.x, pole_y, pos.z) + right * pole_lat
			_spawn_utility_pole(props_root, pole_pos, yaw)


func _spawn_traffic(curve: Curve3D) -> void:
	var traffic_root: Node3D = Node3D.new()
	traffic_root.name = "TrafficCars"
	add_child(traffic_root)

	var total_len: float = curve.get_baked_length()
	var specs: Array[Dictionary] = [
		{"dist": 90.0, "dir": 1.0, "lane": 2.25, "speed": 12.0, "color": Color(0.82, 0.44, 0.28), "style": "sedan"},
		{"dist": total_len * 0.42, "dir": 1.0, "lane": 2.25, "speed": 10.5, "color": Color(0.76, 0.72, 0.56), "style": "pickup"},
		{"dist": total_len * 0.28, "dir": -1.0, "lane": 2.25, "speed": 11.5, "color": Color(0.32, 0.42, 0.58), "style": "van"},
		{"dist": total_len * 0.70, "dir": -1.0, "lane": 2.25, "speed": 13.0, "color": Color(0.46, 0.56, 0.42), "style": "sedan"}
	]
	for i: int in range(specs.size()):
		var spec: Dictionary = specs[i]
		var car_ai: TrafficCar = TRAFFIC_CAR_SCRIPT.new() as TrafficCar
		car_ai.name = "TrafficCar_%d" % i
		traffic_root.add_child(car_ai)
		car_ai.setup(
			curve,
			float(spec["dist"]),
			float(spec["dir"]),
			float(spec["lane"]),
			float(spec["speed"]),
			spec["color"] as Color,
			str(spec["style"])
		)


func _disable_shadows_recursive(root: Node) -> void:
	if root is GeometryInstance3D:
		(root as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in root.get_children():
		_disable_shadows_recursive(child)


func _spawn_olive_tree(parent: Node3D, pos: Vector3, s: float) -> void:
	var tree: Node3D = TREE_OLIVE_MODEL.instantiate() as Node3D
	tree.position = pos
	tree.rotation.y = fmod(absf(pos.x * 0.73 + pos.z * 0.37), TAU)
	tree.scale = Vector3.ONE * s
	_disable_shadows_recursive(tree)
	parent.add_child(tree)


func _spawn_pine_tree(parent: Node3D, pos: Vector3, s: float) -> void:
	var tree: Node3D = TREE_PINE_MODEL.instantiate() as Node3D
	tree.position = pos
	tree.rotation.y = fmod(absf(pos.x * 0.51 + pos.z * 0.89), TAU)
	tree.scale = Vector3.ONE * s
	_disable_shadows_recursive(tree)
	parent.add_child(tree)


func _spawn_utility_pole(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var pole: Node3D = Node3D.new()
	pole.position = pos
	pole.rotation.y = yaw
	parent.add_child(pole)

	var post: MeshInstance3D = MeshInstance3D.new()
	var pm: CylinderMesh = CylinderMesh.new()
	pm.top_radius = 0.1
	pm.bottom_radius = 0.13
	pm.height = 6.8
	pm.radial_segments = 6
	post.mesh = pm
	post.position.y = 3.4
	post.material_override = _mat_wood
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pole.add_child(post)

	var arm: MeshInstance3D = MeshInstance3D.new()
	var am: BoxMesh = BoxMesh.new()
	am.size = Vector3(2.2, 0.12, 0.12)
	arm.mesh = am
	arm.position.y = 6.3
	arm.material_override = _mat_wood
	arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pole.add_child(arm)


func _build_flat_lot(parent: Node3D, center: Vector3, size: Vector2, yaw: float, mat: Material) -> void:
	var lot: StaticBody3D = StaticBody3D.new()
	lot.collision_layer = 1
	lot.add_to_group("surface_asphalt")
	lot.position = center + Vector3(0.0, -0.25, 0.0)
	lot.rotation.y = yaw
	parent.add_child(lot)

	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = Vector3(size.x, 0.5, size.y)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = box_mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.add_child(mi)

	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = box_mesh.size
	col.shape = bs
	lot.add_child(col)


func _build_korfez_station(start_pos: Vector3) -> void:
	var station: Node3D = Node3D.new()
	station.name = "KorfezStation"
	add_child(station)

	_build_flat_lot(station, start_pos + Vector3(5.5, 0.0, -2.0), Vector2(38.0, 30.0), 0.0, _mat_asphalt)

	# Gas station canopy on the right side
	var canopy_root: Node3D = Node3D.new()
	canopy_root.position = start_pos + Vector3(9.5, 0.0, -4.0)
	station.add_child(canopy_root)

	var canopy_model: Node3D = GAS_CANOPY_MODEL.instantiate() as Node3D
	canopy_model.name = "GasCanopyModel"
	canopy_root.add_child(canopy_model)

	var station_sign: Label3D = Label3D.new()
	station_sign.text = "COVE GAS & GARAGE"
	station_sign.font_size = 72
	station_sign.position = Vector3(-3.86, 4.25, 0.0)
	station_sign.rotation.y = -PI * 0.5
	station_sign.modulate = Color(1.0, 0.9, 0.65)
	canopy_root.add_child(station_sign)

	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(0.0, 3.7, 0.0)
	lamp.light_color = Color(1.0, 0.66, 0.30)
	lamp.light_energy = 2.1
	lamp.omni_range = 18.0
	lamp.set_meta("base_energy", 2.9)
	lamp.add_to_group("dusk_lights")
	canopy_root.add_child(lamp)

	_add_ambient_emitter_3d(canopy_root, "CoveGasHum", Vector3(0.0, 3.6, 0.0), "hum_fluorescent", -19.0, 16.0)

	_spawn_street_lamp(station, start_pos + Vector3(-9.5, 0.0, -11.0), 2.8)
	_spawn_street_lamp(station, start_pos + Vector3(13.5, 0.0, -13.0), 2.6)

	# Fuel Pump
	_build_fuel_pump(station, start_pos + Vector3(8.5, 0.0, -4.0), -PI * 0.5)

	# Job Board + Pallet (coast -> pinecrest)
	_build_job_board(
		station,
		start_pos + Vector3(-5.8, 0.0, -3.5),
		PI * 0.5,
		"korfez_board",
		"pinecrest_motel",
		"Pinecrest Motel"
	)

	# Return Delivery Zone
	_build_delivery_zone(station, start_pos + Vector3(-5.5, 0.0, 4.2), "korfez_station", "Cove Gas & Garage")

	# Parts & Repair Workbench
	_build_parts_shop(station, start_pos + Vector3(13.8, 0.0, 4.5), -PI * 0.5)

	# Paint Corner
	_build_paint_corner(station, start_pos + Vector3(13.8, 0.0, -10.5), -PI * 0.5)

	# Starter Road-Trip Gear Table (clear of delivery zone & cargo pallet)
	_build_road_gear_table(station, start_pos + Vector3(0.4, 0.0, 8.6))

	# Pack 6D: Aegean stone mini shop & open garage repair bay
	var shop_bldg: StaticBody3D = StaticBody3D.new()
	shop_bldg.name = "KorfezShopGarage"
	shop_bldg.collision_layer = 1
	shop_bldg.position = start_pos + Vector3(18.8, 0.0, -3.5)
	station.add_child(shop_bldg)
	var shop_model: Node3D = KORFEZ_SHOP_GARAGE_MODEL.instantiate() as Node3D
	shop_model.name = "KorfezShopGarageModel"
	_disable_shadows_recursive(shop_model)
	shop_bldg.add_child(shop_model)
	var sb_col: CollisionShape3D = CollisionShape3D.new()
	var sb_cs: BoxShape3D = BoxShape3D.new()
	sb_cs.size = Vector3(4.8, 3.6, 9.6)
	sb_col.shape = sb_cs
	sb_col.position = Vector3(0.1, 1.8, 0.0)
	shop_bldg.add_child(sb_col)
	var shop_lamp: OmniLight3D = OmniLight3D.new()
	shop_lamp.position = Vector3(-2.6, 2.35, 2.2)
	shop_lamp.light_color = Color(1.0, 0.64, 0.28)
	shop_lamp.light_energy = 1.65
	shop_lamp.omni_range = 10.0
	shop_lamp.shadow_enabled = false
	shop_lamp.set_meta("base_energy", 1.65)
	shop_lamp.add_to_group("dusk_lights")
	shop_bldg.add_child(shop_lamp)

	# Pack 6A: Faceless mechanic Artie + Roadside Supply Counter
	_spawn_local_npc(
		station,
		"mechanic",
		"Artie",
		"Mechanic",
		"res://assets/models/npc_mechanic.glb",
		start_pos + Vector3(14.9, 0.0, -1.6),
		PI * 0.5,
		PackedStringArray([
			"Old Swede still runs straight? Don't let the harbor air eat the sills.",
			"Long timber goes on the roof rack. Don't shove it through the tailgate.",
			"Check your fuel cap before heading up Pinecrest Ridge.",
			"If she sputters, pop the hood and hit it with the red toolbox."
		])
	)
	_spawn_shop_counter(
		station,
		"RoadsideShop_Korfez",
		start_pos + Vector3(13.8, 0.0, -5.8),
		-PI * 0.5,
		[
			{"kind": "cigarettes", "label": "Cigarette Pack", "price": 8},
			{"kind": "drink", "label": "Cold Bottles", "price": 6},
			{"kind": "coffee_refill", "label": "Thermos Refill", "price": 4},
			{"kind": "duct_tape", "label": "Duct Tape Patch", "price": 12}
		]
	)

	# Pack 7B: Self-serve coastal Car Wash Bay & Garage Styling Counter
	var wash_bay: CarWashBay = CarWashBay.new()
	wash_bay.name = "WashBay"
	wash_bay.position = start_pos + Vector3(-10.2, 0.0, 9.2)
	wash_bay.rotation.y = PI * 0.5
	station.add_child(wash_bay)

	_build_garage_style_corner(station, start_pos + Vector3(8.5, 0.0, 9.8))

	# Pack 7C: Walkable Cove Mini-Mart & Night Payphone Booth
	var mini_mart: Node3D = COVE_MINI_MART_SCRIPT.new() as Node3D
	mini_mart.name = "CoveMiniMart"
	mini_mart.position = start_pos + Vector3(19.4, 0.0, 8.2)
	station.add_child(mini_mart)
	_add_ambient_emitter_3d(mini_mart, "MiniMartCoolerHum", Vector3(0.0, 1.3, -1.2), "hum_cooler", -15.5, 12.0)

	var payphone_k: StaticBody3D = PAYPHONE_BOOTH_SCRIPT.new() as StaticBody3D
	payphone_k.name = "Payphone_Korfez"
	payphone_k.set("booth_id", "korfez_payphone")
	payphone_k.set("contract_dest_id", "sahil_feneri")
	payphone_k.set("contract_dest_label", "Lighthouse Point")
	payphone_k.set("contract_item_name", "Spare Beacon Bulb")
	payphone_k.set("contract_item_type", "fragile")
	payphone_k.set("contract_payout", 195)
	payphone_k.set("contract_weight", 16.0)
	payphone_k.position = start_pos + Vector3(15.4, 0.0, -13.8)
	payphone_k.rotation.y = -PI * 0.5
	station.add_child(payphone_k)


func _build_garage_style_corner(parent: Node3D, pos: Vector3) -> void:
	var root: Node3D = Node3D.new()
	root.name = "GarageStyleCorner"
	root.position = pos
	root.rotation.y = PI
	parent.add_child(root)

	var bench: StaticBody3D = StaticBody3D.new()
	bench.collision_layer = 1
	root.add_child(bench)
	var top: MeshInstance3D = MeshInstance3D.new()
	var tm: BoxMesh = BoxMesh.new()
	tm.size = Vector3(3.6, 0.08, 0.85)
	top.mesh = tm
	top.position.y = 0.78
	top.material_override = _mat_wood
	bench.add_child(top)
	for lx: float in [-1.62, 1.62]:
		var leg: MeshInstance3D = MeshInstance3D.new()
		var lm: BoxMesh = BoxMesh.new()
		lm.size = Vector3(0.10, 0.76, 0.68)
		leg.mesh = lm
		leg.position = Vector3(lx, 0.38, 0.0)
		leg.material_override = _mat_wood
		bench.add_child(leg)
	var bcol: CollisionShape3D = CollisionShape3D.new()
	var bcs: BoxShape3D = BoxShape3D.new()
	bcs.size = Vector3(3.6, 0.82, 0.85)
	bcol.shape = bcs
	bcol.position.y = 0.41
	bench.add_child(bcol)

	var header: Label3D = Label3D.new()
	header.text = "GARAGE STYLING\n[E] Buy / Equip Rims, Dice & Stickers"
	header.font_size = 24
	header.position = Vector3(0.0, 1.72, 0.0)
	header.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	header.modulate = Color(1.0, 0.90, 0.62)
	root.add_child(header)

	var alloy_scn: PackedScene = load("res://assets/models/wagon_wheel_alloy5.glb") as PackedScene
	var rally_scn: PackedScene = load("res://assets/models/wagon_wheel_rally_black.glb") as PackedScene

	var items: Array = [
		{"name": "Style_alloy5", "kind": "wheel_alloy5", "label": "Alloy 5-Spoke Rims", "price": 35, "x": -1.25},
		{"name": "Style_rally_black", "kind": "wheel_rally_black", "label": "Black Rally Wheels", "price": 40, "x": -0.42},
		{"name": "Style_fuzzy_dice", "kind": "fuzzy_dice", "label": "Cream Fuzzy Dice", "price": 15, "x": 0.45},
		{"name": "Style_sticker_pack", "kind": "sticker_pack", "label": "Tailgate Sticker Pack", "price": 12, "x": 1.25}
	]
	for spec: Dictionary in items:
		var node: GarageStyleItem = GarageStyleItem.new()
		node.name = str(spec["name"])
		node.style_kind = str(spec["kind"])
		node.display_name = str(spec["label"])
		node.price = int(spec["price"])
		node.position = Vector3(float(spec["x"]), 0.96, 0.0)
		root.add_child(node)

		var col: CollisionShape3D = CollisionShape3D.new()
		var cs: BoxShape3D = BoxShape3D.new()
		cs.size = Vector3(0.46, 0.44, 0.46)
		col.shape = cs
		node.add_child(col)

		if node.style_kind == "wheel_alloy5" and alloy_scn != null:
			var m1: Node3D = alloy_scn.instantiate() as Node3D
			m1.scale = Vector3.ONE * 0.62
			m1.rotation.y = PI * 0.5
			_disable_shadows_recursive(m1)
			node.add_child(m1)
		elif node.style_kind == "wheel_rally_black" and rally_scn != null:
			var m2: Node3D = rally_scn.instantiate() as Node3D
			m2.scale = Vector3.ONE * 0.62
			m2.rotation.y = PI * 0.5
			_disable_shadows_recursive(m2)
			node.add_child(m2)
		elif node.style_kind == "fuzzy_dice":
			var dm: StandardMaterial3D = StandardMaterial3D.new()
			dm.albedo_color = Color(0.94, 0.88, 0.76)
			dm.roughness = 0.92
			for off_x: float in [-0.08, 0.08]:
				var d: MeshInstance3D = MeshInstance3D.new()
				var db: BoxMesh = BoxMesh.new()
				db.size = Vector3(0.11, 0.11, 0.11)
				d.mesh = db
				d.position = Vector3(off_x, 0.0, off_x * 0.3)
				d.rotation = Vector3(0.2, off_x * 3.0, 0.15)
				d.material_override = dm
				d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(d)
		elif node.style_kind == "sticker_pack":
			var cols: Array[Color] = [Color(0.92, 0.56, 0.22), Color(0.22, 0.62, 0.58), Color(0.84, 0.28, 0.24)]
			for si: int in range(3):
				var smi: MeshInstance3D = MeshInstance3D.new()
				var sb: BoxMesh = BoxMesh.new()
				sb.size = Vector3(0.28, 0.03, 0.16)
				smi.mesh = sb
				smi.position = Vector3(0.0, -0.06 + float(si) * 0.035, 0.0)
				smi.rotation.y = -0.25 + float(si) * 0.25
				var smat: StandardMaterial3D = StandardMaterial3D.new()
				smat.albedo_color = cols[si]
				smat.roughness = 0.55
				smi.material_override = smat
				smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(smi)


func _build_road_gear_table(parent: Node3D, pos: Vector3) -> void:
	var tbl_root: Node3D = Node3D.new()
	tbl_root.name = "RoadGearTable"
	tbl_root.position = pos
	parent.add_child(tbl_root)

	var tbl: StaticBody3D = StaticBody3D.new()
	tbl.collision_layer = 1
	tbl_root.add_child(tbl)
	var top: MeshInstance3D = MeshInstance3D.new()
	var tm: BoxMesh = BoxMesh.new()
	tm.size = Vector3(2.8, 0.08, 0.85)
	top.mesh = tm
	top.position.y = 0.78
	top.material_override = _mat_wood
	tbl.add_child(top)
	for lx: float in [-1.25, 1.25]:
		var leg: MeshInstance3D = MeshInstance3D.new()
		var lm: BoxMesh = BoxMesh.new()
		lm.size = Vector3(0.10, 0.76, 0.68)
		leg.mesh = lm
		leg.position = Vector3(lx, 0.38, 0.0)
		leg.material_override = _mat_wood
		tbl.add_child(leg)
	var tcol: CollisionShape3D = CollisionShape3D.new()
	var tcs: BoxShape3D = BoxShape3D.new()
	tcs.size = Vector3(2.8, 0.82, 0.85)
	tcol.shape = tcs
	tcol.position.y = 0.41
	tbl.add_child(tcol)

	var header: Label3D = Label3D.new()
	header.text = "ROAD-TRIP GEAR\n[E] Pocket / Stow in Trunk"
	header.font_size = 24
	header.position = Vector3(0.0, 1.48, 0.0)
	header.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	header.modulate = Color(1.0, 0.90, 0.62)
	tbl_root.add_child(header)

	var gear_specs: Array = [
		["RoadGear_Jerrycan", "jerrycan", Vector3(-1.05, 0.83, 0.0)],
		["RoadGear_Toolbox", "toolbox", Vector3(-0.42, 0.83, 0.0)],
		["RoadGear_Thermos", "thermos", Vector3(0.16, 0.83, 0.0)],
		["RoadGear_Flashlight", "flashlight", Vector3(0.58, 0.90, 0.0)],
		["RoadGear_Cigarettes", "cigarettes", Vector3(0.92, 0.83, 0.0)],
		["RoadGear_Bottle", "drink", Vector3(1.18, 0.83, 0.0)]
	]
	for gs: Array in gear_specs:
		var kind: String = str(gs[1])
		if kind == "flashlight" and GameState.has_flashlight:
			continue
		if kind == "thermos" and GameState.has_thermos:
			continue
		var item: RoadGearItem = ROAD_GEAR_ITEM_SCRIPT.new() as RoadGearItem
		item.name = str(gs[0])
		item.gear_kind = kind
		item.position = pos + (gs[2] as Vector3)
		parent.add_child(item)


func _build_pinecrest_motel(end_pos: Vector3, end_fwd: Vector3) -> void:
	var yaw: float = atan2(-end_fwd.x, -end_fwd.z)
	var motel: Node3D = Node3D.new()
	motel.name = "PinecrestMotel"
	motel.position = end_pos
	motel.rotation.y = yaw
	add_child(motel)

	_build_flat_lot(motel, Vector3(0.0, 0.0, -8.0), Vector2(38.0, 34.0), 0.0, _mat_asphalt)
	_scatter_lot_autumn_leaves(motel, Vector3(0.0, 0.0, -8.0), Vector2(38.0, 34.0), 199411)

	# Retro L-shaped motel building
	var main_wing: StaticBody3D = StaticBody3D.new()
	main_wing.collision_layer = 1
	main_wing.position = Vector3(11.0, 2.1, -11.0)
	motel.add_child(main_wing)

	var motel_model: Node3D = MOTEL_BUILDING_MODEL.instantiate() as Node3D
	motel_model.name = "MotelBuildingModel"
	motel_model.position = Vector3(0.0, -2.1, 0.0)
	_disable_shadows_recursive(motel_model)
	main_wing.add_child(motel_model)

	var mwc: CollisionShape3D = CollisionShape3D.new()
	var mwcs: BoxShape3D = BoxShape3D.new()
	mwcs.size = Vector3(6.5, 4.2, 16.0)
	mwc.shape = mwcs
	main_wing.add_child(mwc)

	# Iconic Twin Peaks-style red neon motel sign
	var neon_sign_model: Node3D = MOTEL_NEON_SIGN_MODEL.instantiate() as Node3D
	neon_sign_model.name = "MotelNeonSignModel"
	neon_sign_model.position = Vector3(-11.5, 0.0, -3.5)
	motel.add_child(neon_sign_model)

	var sign_lbl: Label3D = Label3D.new()
	sign_lbl.text = "PINECREST MOTEL"
	sign_lbl.font_size = 64
	sign_lbl.position = Vector3(-11.5, 6.25, -3.2)
	sign_lbl.modulate = Color(1.0, 0.94, 0.84)
	motel.add_child(sign_lbl)

	var neon_light: OmniLight3D = OmniLight3D.new()
	neon_light.position = Vector3(-11.0, 5.5, -2.5)
	neon_light.light_color = Color(1.0, 0.30, 0.24)
	neon_light.light_energy = 3.8
	neon_light.omni_range = 22.0
	neon_light.set_meta("base_energy", 3.8)
	neon_light.add_to_group("dusk_lights")
	motel.add_child(neon_light)

	_spawn_street_lamp(motel, Vector3(-10.5, 0.0, -17.5), 2.9)
	_spawn_street_lamp(motel, Vector3(6.8, 0.0, -20.5), 2.6)

	# Fuel Pump at Motel
	_build_fuel_pump(motel, Vector3(6.2, 0.0, -3.5), -PI * 0.5)

	# Delivery Zone for Coast -> Pinecrest jobs (clear of diner doorway view)
	_build_delivery_zone(motel, Vector3(-3.8, 0.0, -8.5), "pinecrest_motel", "Pinecrest Diner")

	# Job Board (Pinecrest -> Timber Yard)
	_build_job_board(
		motel,
		Vector3(5.6, 0.0, -14.0),
		-PI * 0.5,
		"pinecrest_board",
		"kereste_deposu",
		"Timber Yard"
	)

	# Parts & Repair Workbench
	_build_parts_shop(motel, Vector3(5.6, 0.0, -8.5), -PI * 0.5)

	# Pack 6A + 6D: Walk-in Pinecrest Diner Annex with Dale & interactive red stools
	_build_pinecrest_diner_annex(motel, Vector3(-12.2, 0.0, -12.5))

	# Motel Rest Door (Sleep until 07:30 morning & cycle weather)
	var motel_door: StaticBody3D = StaticBody3D.new()
	motel_door.set_script(MOTEL_DOOR_SCRIPT)
	motel_door.position = Vector3(7.65, 1.15, -16.8)
	motel.add_child(motel_door)

	var dmesh: MeshInstance3D = MeshInstance3D.new()
	var dbm: BoxMesh = BoxMesh.new()
	dbm.size = Vector3(0.16, 2.25, 1.15)
	dmesh.mesh = dbm
	dmesh.material_override = _mat_wood
	motel_door.add_child(dmesh)

	var dcol: CollisionShape3D = CollisionShape3D.new()
	var dcs: BoxShape3D = BoxShape3D.new()
	dcs.size = Vector3(0.45, 2.35, 1.3)
	dcol.shape = dcs
	motel_door.add_child(dcol)

	var dlbl: Label3D = Label3D.new()
	dlbl.text = "OFFICE / ROOM 4 →\n$15 / NIGHT"
	dlbl.font_size = 28
	dlbl.position = Vector3(-0.18, 0.35, 0.0)
	dlbl.rotation.y = -PI * 0.5
	dlbl.modulate = Color(1.0, 0.90, 0.65)
	motel_door.add_child(dlbl)

	# Pack 7C: Walkable Pinecrest Motel Room 4 & Midnight Payphone Booth
	var room4: Node3D = MOTEL_ROOM4_SCRIPT.new() as Node3D
	room4.name = "MotelRoom4"
	room4.position = Vector3(11.0, 0.0, -21.8)
	motel.add_child(room4)

	var payphone_p: StaticBody3D = PAYPHONE_BOOTH_SCRIPT.new() as StaticBody3D
	payphone_p.name = "Payphone_Pinecrest"
	payphone_p.set("booth_id", "pinecrest_payphone")
	payphone_p.set("contract_dest_id", "eski_liman")
	payphone_p.set("contract_dest_label", "Old Harbor")
	payphone_p.set("contract_item_name", "Sealed Harbor Night Parcel")
	payphone_p.set("contract_item_type", "fragile")
	payphone_p.set("contract_payout", 185)
	payphone_p.set("contract_weight", 14.0)
	payphone_p.position = Vector3(-6.2, 0.0, -4.6)
	payphone_p.rotation.y = 0.35
	motel.add_child(payphone_p)


func _build_scenic_overlook(curve: Curve3D, dist: float) -> void:
	var pos: Vector3 = curve.sample_baked(dist)
	var next_pos: Vector3 = curve.sample_baked(minf(curve.get_baked_length(), dist + 3.0))
	var fwd: Vector3 = next_pos - pos
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var yaw: float = atan2(-fwd.x, -fwd.z)

	var overlook: Node3D = Node3D.new()
	overlook.name = "ScenicOverlook"
	overlook.position = pos - right * (HALF_ROAD + 5.8)
	overlook.rotation.y = yaw
	add_child(overlook)

	_build_flat_lot(overlook, Vector3.ZERO, Vector2(11.5, 15.0), 0.0, _mat_asphalt)

	# Low wooden ocean-side overlook rail
	var rail: MeshInstance3D = MeshInstance3D.new()
	var rm: BoxMesh = BoxMesh.new()
	rm.size = Vector3(0.28, 0.95, 14.2)
	rail.mesh = rm
	rail.position = Vector3(-5.5, 0.48, 0.0)
	rail.material_override = _mat_wood
	overlook.add_child(rail)

	# Cozy roadside coffee kiosk
	var stand: StaticBody3D = StaticBody3D.new()
	stand.set_script(COFFEE_STAND_SCRIPT)
	stand.position = Vector3(-1.8, 0.0, -2.5)
	overlook.add_child(stand)

	var kiosk_model: Node3D = COFFEE_KIOSK_MODEL.instantiate() as Node3D
	kiosk_model.name = "CoffeeKioskModel"
	kiosk_model.rotation.y = PI * 0.5
	stand.add_child(kiosk_model)

	var scol: CollisionShape3D = CollisionShape3D.new()
	var scs: BoxShape3D = BoxShape3D.new()
	scs.size = Vector3(2.2, 2.2, 1.7)
	scol.shape = scs
	scol.position.y = 1.1
	stand.add_child(scol)

	var slbl: Label3D = Label3D.new()
	slbl.text = "OVERLOOK COFFEE\n[E] Coffee ($5)"
	slbl.font_size = 36
	slbl.position = Vector3(0.0, 2.95, 0.0)
	slbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	slbl.modulate = Color(1.0, 0.92, 0.72)
	stand.add_child(slbl)

	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(0.0, 2.8, 1.0)
	lamp.light_color = Color(1.0, 0.64, 0.28)
	lamp.light_energy = 1.6
	lamp.omni_range = 12.0
	overlook.add_child(lamp)

	# Interactive scenic wooden bench + Collectible Cassette Track 3: Highway '94
	var bench: StaticBody3D = StaticBody3D.new()
	bench.name = "ScenicBenchOverlook"
	bench.set_script(SCENIC_BENCH_SCRIPT)
	bench.set("seat_offset", Vector3(0.0, 0.96, 0.0))
	bench.set("view_yaw_offset", PI * 0.5)
	bench.position = Vector3(-1.8, 0.24, 2.8)
	overlook.add_child(bench)

	var bench_mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(1.8, 0.48, 0.65)
	bench_mi.mesh = bm
	bench_mi.material_override = _mat_wood
	bench.add_child(bench_mi)

	var bench_col: CollisionShape3D = CollisionShape3D.new()
	var bcs: BoxShape3D = BoxShape3D.new()
	bcs.size = Vector3(1.8, 0.52, 0.68)
	bench_col.shape = bcs
	bench.add_child(bench_col)

	var tape: StaticBody3D = StaticBody3D.new()
	tape.name = "CassetteHighway94"
	tape.set_script(CASSETTE_PICKUP_SCRIPT)
	tape.set("track_id", 3)
	tape.set("track_name", "Highway '94")
	tape.position = Vector3(-1.8, 0.60, 2.8)
	overlook.add_child(tape)

	var tmesh: MeshInstance3D = MeshInstance3D.new()
	var tbm: BoxMesh = BoxMesh.new()
	tbm.size = Vector3(0.32, 0.08, 0.20)
	tmesh.mesh = tbm
	tmesh.material_override = _mat_neon_red
	tape.add_child(tmesh)

	var tcol: CollisionShape3D = CollisionShape3D.new()
	var tcs: BoxShape3D = BoxShape3D.new()
	tcs.size = Vector3(0.56, 0.36, 0.46)
	tcol.shape = tcs
	tape.add_child(tcol)

	var tlbl: Label3D = Label3D.new()
	tlbl.text = "CASSETTE: Highway '94\n[E] Take"
	tlbl.font_size = 28
	tlbl.position = Vector3(0.0, 0.48, 0.0)
	tlbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tlbl.modulate = Color(1.0, 0.78, 0.56)
	tape.add_child(tlbl)


func _build_pinecrest_outpost(start_pos: Vector3) -> void:
	var outpost: Node3D = Node3D.new()
	outpost.name = "PinecrestOutpost"
	add_child(outpost)

	_build_flat_lot(outpost, start_pos + Vector3(3.0, 0.0, -2.0), Vector2(34.0, 30.0), 0.0, _mat_asphalt)
	_build_fuel_pump(outpost, start_pos + Vector3(8.5, 0.0, -4.0), -PI * 0.5)
	_build_job_board(
		outpost,
		start_pos + Vector3(-5.8, 0.0, -3.5),
		PI * 0.5,
		"outpost_board",
		"kereste_deposu",
		"Kereste Deposu"
	)
	_build_delivery_zone(outpost, start_pos + Vector3(-5.5, 0.0, 4.2), "pinecrest_outpost", "Pinecrest Çıkışı")
	_build_parts_shop(outpost, start_pos + Vector3(13.8, 0.0, 4.5), -PI * 0.5)
	_build_stage_gate(outpost, start_pos + Vector3(2.0, 0.0, 10.8), PI, 1, "Etap 1: Körfez Sahil Yolu")


func _build_kereste_deposu(end_pos: Vector3, end_fwd: Vector3) -> void:
	var yaw: float = atan2(-end_fwd.x, -end_fwd.z)
	var mill: Node3D = Node3D.new()
	mill.name = "KeresteDeposu"
	mill.position = end_pos
	mill.rotation.y = yaw
	add_child(mill)

	_build_flat_lot(mill, Vector3(0.0, 0.0, -9.0), Vector2(40.0, 36.0), 0.0, _mat_asphalt)
	_scatter_lot_autumn_leaves(mill, Vector3(0.0, 0.0, -9.0), Vector2(40.0, 36.0), 199422)

	# Timber mill wooden shed
	var shed: StaticBody3D = StaticBody3D.new()
	shed.collision_layer = 1
	shed.position = Vector3(11.5, 2.4, -11.5)
	mill.add_child(shed)

	var mill_model: Node3D = TIMBER_MILL_MODEL.instantiate() as Node3D
	mill_model.name = "TimberMillModel"
	mill_model.position = Vector3(0.0, -2.4, 0.0)
	_disable_shadows_recursive(mill_model)
	shed.add_child(mill_model)

	var sc: CollisionShape3D = CollisionShape3D.new()
	var scs: BoxShape3D = BoxShape3D.new()
	scs.size = Vector3(7.5, 4.8, 16.5)
	sc.shape = scs
	shed.add_child(sc)

	var sign_lbl: Label3D = Label3D.new()
	sign_lbl.text = "TIMBER YARD"
	sign_lbl.font_size = 64
	sign_lbl.position = Vector3(-3.90, 1.5, 0.0)
	sign_lbl.rotation.y = -PI * 0.5
	sign_lbl.modulate = Color(1.0, 0.88, 0.56)
	shed.add_child(sign_lbl)

	var work_lamp: OmniLight3D = OmniLight3D.new()
	work_lamp.position = Vector3(-5.0, 3.8, 0.0)
	work_lamp.light_color = Color(1.0, 0.62, 0.26)
	work_lamp.light_energy = 2.3
	work_lamp.omni_range = 20.0
	work_lamp.set_meta("base_energy", 3.2)
	work_lamp.add_to_group("dusk_lights")
	shed.add_child(work_lamp)

	_spawn_street_lamp(mill, Vector3(-11.5, 0.0, -16.5), 2.8)
	_spawn_street_lamp(mill, Vector3(5.0, 0.0, -2.0), 2.6)

	# Stacked pine logs prop
	var log_stack_model: Node3D = LOG_STACK_MODEL.instantiate() as Node3D
	log_stack_model.name = "LogStackModel"
	log_stack_model.position = Vector3(-11.0, 0.0, -13.0)
	mill.add_child(log_stack_model)

	_build_fuel_pump(mill, Vector3(6.2, 0.0, -3.5), -PI * 0.5)
	_build_delivery_zone(mill, Vector3(-5.8, 0.0, -9.5), "kereste_deposu", "Timber Yard")
	_build_job_board(
		mill,
		Vector3(5.6, 0.0, -14.5),
		-PI * 0.5,
		"kereste_board",
		"sahil_feneri",
		"Coastal Lighthouse"
	)
	_build_parts_shop(mill, Vector3(5.6, 0.0, -8.5), -PI * 0.5)
	_spawn_local_npc(
		mill,
		"foreman",
		"Mack",
		"Foreman",
		"res://assets/models/npc_foreman.glb",
		Vector3(4.8, 0.0, -11.4),
		PI * 0.5,
		PackedStringArray([
			"Pine beams go straight to the lighthouse keeper. Strap 'em up top.",
			"Dirt pass cuts twenty minutes, but your shocks won't thank you.",
			"Mist sits thick on the ridge past eight. Turn on those amber fogs.",
			"You're the first wagon through here since Tuesday."
		])
	)


func _build_stage_gate(parent: Node3D, pos: Vector3, yaw: float, target_stage: int, label_txt: String) -> void:
	var gate: StaticBody3D = StaticBody3D.new()
	gate.name = "StageGate_%d" % target_stage
	gate.set_script(STAGE_GATE_SCRIPT)
	gate.set("target_stage", target_stage)
	gate.set("gate_label", label_txt)
	gate.position = pos
	gate.rotation.y = yaw
	parent.add_child(gate)

	for px: float in [-3.4, 3.4]:
		var post: MeshInstance3D = MeshInstance3D.new()
		var pm: BoxMesh = BoxMesh.new()
		pm.size = Vector3(0.36, 4.6, 0.36)
		post.mesh = pm
		post.position = Vector3(px, 2.3, 0.0)
		post.material_override = _mat_metal
		gate.add_child(post)

	var bar: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(7.4, 0.85, 0.34)
	bar.mesh = bm
	bar.position = Vector3(0.0, 4.4, 0.0)
	bar.material_override = _mat_canopy
	gate.add_child(bar)

	var col: CollisionShape3D = CollisionShape3D.new()
	var cs: BoxShape3D = BoxShape3D.new()
	cs.size = Vector3(7.0, 3.6, 1.4)
	col.shape = cs
	col.position.y = 1.8
	gate.add_child(col)

	var glbl: Label3D = Label3D.new()
	glbl.text = "[E] %s →" % label_txt
	glbl.font_size = 48
	glbl.position = Vector3(0.0, 4.42, 0.24)
	glbl.modulate = Color(1.0, 0.94, 0.72)
	gate.add_child(glbl)


func _build_fuel_pump(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var pump: StaticBody3D = StaticBody3D.new()
	pump.name = "FuelPump"
	pump.set_script(FUEL_PUMP_SCRIPT)
	pump.position = pos
	pump.rotation.y = yaw
	parent.add_child(pump)

	var pump_model: Node3D = FUEL_PUMP_MODEL.instantiate() as Node3D
	pump_model.name = "FuelPumpModel"
	pump.add_child(pump_model)

	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(0.95, 1.90, 0.78)
	col.shape = bs
	col.position.y = 0.95
	pump.add_child(col)

	var lbl: Label3D = Label3D.new()
	lbl.text = "FUEL"
	lbl.font_size = 42
	lbl.position = Vector3(0.0, 2.15, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color(1.0, 0.88, 0.52)
	pump.add_child(lbl)


func _build_job_board(
	parent: Node3D,
	pos: Vector3,
	yaw: float,
	board_id: String,
	dest_id: String,
	dest_label: String
) -> void:
	var board: StaticBody3D = StaticBody3D.new()
	board.set_script(JOB_BOARD_SCRIPT)
	board.set("board_id", board_id)
	board.set("destination_id", dest_id)
	board.set("destination_label", dest_label)
	board.position = pos
	board.rotation.y = yaw
	parent.add_child(board)

	var board_model: Node3D = JOB_BOARD_MODEL.instantiate() as Node3D
	board_model.name = "JobBoardModel"
	board.add_child(board_model)

	var col: CollisionShape3D = CollisionShape3D.new()
	var cs: BoxShape3D = BoxShape3D.new()
	cs.size = Vector3(2.35, 1.8, 0.45)
	col.shape = cs
	col.position.y = 1.3
	board.add_child(col)

	var lbl: Label3D = Label3D.new()
	lbl.text = "JOB BOARD\n[E] Take Cargo"
	lbl.font_size = 44
	lbl.position = Vector3(0.0, 1.62, 0.16)
	lbl.modulate = Color(1.0, 0.94, 0.78)
	board.add_child(lbl)

	# Adjacent wooden loading pallet
	var pallet: StaticBody3D = StaticBody3D.new()
	pallet.collision_layer = 1
	pallet.position = Vector3(0.0, 0.08, 1.9)
	board.add_child(pallet)

	var pallet_model: Node3D = PALLET_MODEL.instantiate() as Node3D
	pallet_model.name = "PalletModel"
	pallet.add_child(pallet_model)

	var pcol: CollisionShape3D = CollisionShape3D.new()
	var pcs: BoxShape3D = BoxShape3D.new()
	pcs.size = Vector3(2.6, 0.16, 1.4)
	pcol.shape = pcs
	pallet.add_child(pcol)


func _build_delivery_zone(parent: Node3D, pos: Vector3, zone_id: String, zone_label: String) -> void:
	var zone: Area3D = Area3D.new()
	zone.set_script(DELIVERY_ZONE_SCRIPT)
	zone.set("zone_id", zone_id)
	zone.set("zone_label", zone_label)
	zone.position = pos
	parent.add_child(zone)

	var col: CollisionShape3D = CollisionShape3D.new()
	var cs: BoxShape3D = BoxShape3D.new()
	cs.size = Vector3(4.6, 2.2, 4.6)
	col.shape = cs
	col.position.y = 1.1
	zone.add_child(col)

	var pad: MeshInstance3D = MeshInstance3D.new()
	var pb: BoxMesh = BoxMesh.new()
	pb.size = Vector3(4.6, 0.06, 4.6)
	pad.mesh = pb
	pad.position.y = 0.04
	pad.material_override = _mat_zone_glow
	zone.add_child(pad)

	var lbl: Label3D = Label3D.new()
	lbl.text = "DELIVERY ZONE\n(%s)" % zone_label
	lbl.font_size = 46
	lbl.position = Vector3(0.0, 2.5, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color(0.72, 1.0, 0.80)
	zone.add_child(lbl)


func _build_parts_shop(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var shop: Node3D = Node3D.new()
	shop.name = "PartsShop"
	shop.position = pos
	shop.rotation.y = yaw
	parent.add_child(shop)

	var bench: StaticBody3D = StaticBody3D.new()
	bench.collision_layer = 1
	shop.add_child(bench)

	var bench_model: Node3D = WORKBENCH_MODEL.instantiate() as Node3D
	bench_model.name = "WorkbenchModel"
	bench.add_child(bench_model)

	var bcol: CollisionShape3D = CollisionShape3D.new()
	var bcs: BoxShape3D = BoxShape3D.new()
	bcs.size = Vector3(7.8, 0.94, 1.05)
	bcol.shape = bcs
	bcol.position.y = 0.47
	bench.add_child(bcol)

	var header: Label3D = Label3D.new()
	header.text = "PARTS & REPAIR"
	header.font_size = 44
	header.position = Vector3(0.0, 1.82, 0.0)
	header.modulate = Color(1.0, 0.86, 0.52)
	header.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shop.add_child(header)

	var parts: Array[Dictionary] = [
		{"id": "headlights", "name": "Fog Lights", "price": 65, "color": Color(0.95, 0.80, 0.28)},
		{"id": "tires", "name": "All-Terrain Tires", "price": 85, "color": Color(0.24, 0.26, 0.28)},
		{"id": "suspension", "name": "Heavy-Duty Springs", "price": 90, "color": Color(0.24, 0.58, 0.82)},
		{"id": "engine", "name": "Twin-Carb Engine", "price": 110, "color": Color(0.84, 0.26, 0.22)},
		{"id": "roof_rack", "name": "Roof Rack", "price": 95, "color": Color(0.42, 0.46, 0.52)},
		{"id": "repair", "name": "Overhaul Kit", "price": 40, "color": Color(0.32, 0.72, 0.42)}
	]
	for i: int in range(parts.size()):
		var spec: Dictionary = parts[i]
		var x_pos: float = (float(i) - 2.5) * 1.24
		var item_node: PartsShopItem = PARTS_SHOP_ITEM_SCRIPT.new() as PartsShopItem
		item_node.name = "ShopPart_%s" % str(spec["id"])
		item_node.upgrade_id = str(spec["id"])
		item_node.part_name = str(spec["name"])
		item_node.price = int(spec["price"])
		item_node.part_color = spec["color"] as Color
		item_node.position = Vector3(x_pos, 1.07, 0.0)
		shop.add_child(item_node)

		var pmesh: MeshInstance3D = MeshInstance3D.new()
		var pm: BoxMesh = BoxMesh.new()
		pm.size = Vector3(0.42, 0.26, 0.34)
		pmesh.mesh = pm
		var pmat: StandardMaterial3D = _make_mat(spec["color"] as Color, 0.45)
		pmat.metallic = 0.25
		pmesh.material_override = pmat
		item_node.add_child(pmesh)

		var pcol: CollisionShape3D = CollisionShape3D.new()
		var pcs: BoxShape3D = BoxShape3D.new()
		pcs.size = Vector3(0.54, 0.42, 0.52)
		pcol.shape = pcs
		item_node.add_child(pcol)

		var plbl: Label3D = Label3D.new()
		plbl.text = "%s\n$%d" % [str(spec["name"]), int(spec["price"])]
		plbl.font_size = 18
		plbl.position = Vector3(0.0, 0.36 + (0.14 if i % 2 == 1 else 0.0), 0.0)
		plbl.modulate = Color(0.98, 0.94, 0.82)
		plbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		item_node.add_child(plbl)


func _spawn_cypress_tree(parent: Node3D, pos: Vector3, s: float) -> void:
	var tree: Node3D = TREE_CYPRESS_MODEL.instantiate() as Node3D
	tree.position = pos
	tree.rotation.y = fmod(absf(pos.x * 0.61 + pos.z * 0.29), TAU)
	tree.scale = Vector3.ONE * s
	_disable_shadows_recursive(tree)
	parent.add_child(tree)


func _spawn_stone_cottage(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var cottage: Node3D = STONE_COTTAGE_MODEL.instantiate() as Node3D
	cottage.position = pos
	cottage.rotation.y = yaw
	_disable_shadows_recursive(cottage)
	parent.add_child(cottage)


func _build_paint_corner(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var corner: Node3D = Node3D.new()
	corner.name = "PaintCorner"
	corner.position = pos
	corner.rotation.y = yaw
	parent.add_child(corner)

	var rack: StaticBody3D = StaticBody3D.new()
	rack.collision_layer = 1
	corner.add_child(rack)

	var top: MeshInstance3D = MeshInstance3D.new()
	var tm: BoxMesh = BoxMesh.new()
	tm.size = Vector3(4.6, 0.12, 0.85)
	top.mesh = tm
	top.position.y = 0.84
	top.material_override = _mat_wood
	rack.add_child(top)

	for lx: float in [-2.0, 2.0]:
		var leg: MeshInstance3D = MeshInstance3D.new()
		var lm: BoxMesh = BoxMesh.new()
		lm.size = Vector3(0.14, 0.80, 0.68)
		leg.mesh = lm
		leg.position = Vector3(lx, 0.40, 0.0)
		leg.material_override = _mat_wood
		rack.add_child(leg)

	var col: CollisionShape3D = CollisionShape3D.new()
	var cs: BoxShape3D = BoxShape3D.new()
	cs.size = Vector3(4.6, 0.90, 0.85)
	col.shape = cs
	col.position.y = 0.45
	rack.add_child(col)

	var header: Label3D = Label3D.new()
	header.text = "PAINT CORNER"
	header.font_size = 38
	header.position = Vector3(0.0, 1.72, 0.0)
	header.modulate = Color(1.0, 0.90, 0.64)
	header.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	corner.add_child(header)

	var paints: Array[Dictionary] = [
		{"id": "teal", "name": "Aegean Teal", "price": 0},
		{"id": "sunset_red", "name": "Sunset Red", "price": 25},
		{"id": "mustard", "name": "Mustard Gold", "price": 25},
		{"id": "pine_green", "name": "Pine Green", "price": 25}
	]
	for i: int in range(paints.size()):
		var spec: Dictionary = paints[i]
		var pid: String = str(spec["id"])
		var can: PaintCan = PAINT_CAN_SCRIPT.new() as PaintCan
		can.name = "PaintCan_%s" % pid
		can.paint_id = pid
		can.paint_name = str(spec["name"])
		can.price = int(spec["price"])
		can.position = Vector3((float(i) - 1.5) * 1.05, 1.06, 0.0)
		corner.add_child(can)

		var cmesh: MeshInstance3D = MeshInstance3D.new()
		var cm: CylinderMesh = CylinderMesh.new()
		cm.top_radius = 0.14
		cm.bottom_radius = 0.14
		cm.height = 0.34
		cm.radial_segments = 10
		cmesh.mesh = cm
		var cmat: StandardMaterial3D = _make_mat(GameState.get_paint_color(pid), 0.38)
		cmat.metallic = 0.25
		cmesh.material_override = cmat
		can.add_child(cmesh)

		var ccol: CollisionShape3D = CollisionShape3D.new()
		var ccs: BoxShape3D = BoxShape3D.new()
		ccs.size = Vector3(0.46, 0.48, 0.46)
		ccol.shape = ccs
		can.add_child(ccol)

		var clbl: Label3D = Label3D.new()
		var p_txt: String = "Ücretsiz" if int(spec["price"]) == 0 else "$%d" % int(spec["price"])
		clbl.text = "%s\n%s" % [str(spec["name"]), p_txt]
		clbl.font_size = 16
		clbl.position = Vector3(0.0, 0.34 + (0.14 if i % 2 == 1 else 0.0), 0.0)
		clbl.modulate = Color(0.98, 0.94, 0.84)
		clbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		can.add_child(clbl)


func _build_eski_liman(start_pos: Vector3) -> void:
	var liman: Node3D = Node3D.new()
	liman.name = "EskiLiman"
	add_child(liman)

	_build_flat_lot(liman, start_pos + Vector3(3.0, 0.0, -2.0), Vector2(34.0, 32.0), 0.0, _mat_harbor_stone)

	# Stone quay wall skirt down into the harbor seabed
	var quay_wall: MeshInstance3D = MeshInstance3D.new()
	var qw: BoxMesh = BoxMesh.new()
	qw.size = Vector3(1.1, 9.0, 32.0)
	quay_wall.mesh = qw
	quay_wall.position = start_pos + Vector3(-14.2, -4.5, -2.0)
	quay_wall.material_override = _mat_harbor_stone
	quay_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	liman.add_child(quay_wall)

	# Wooden ferry pier extending solidly from stone quay out over the harbor water
	var pier: StaticBody3D = StaticBody3D.new()
	pier.name = "FerryPier"
	pier.collision_layer = 1
	pier.position = start_pos + Vector3(-22.0, -0.35, -3.5)
	liman.add_child(pier)
	_add_ambient_emitter_3d(pier, "HarborDockWater", Vector3(-2.0, -0.4, 0.0), "dock_water", -15.0, 22.0)

	var pdeck: MeshInstance3D = MeshInstance3D.new()
	var pdm: BoxMesh = BoxMesh.new()
	pdm.size = Vector3(22.0, 0.28, 4.8)
	pdeck.mesh = pdm
	pdeck.material_override = _mat_wood
	pdeck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pier.add_child(pdeck)

	var pcol: CollisionShape3D = CollisionShape3D.new()
	var pcs: BoxShape3D = BoxShape3D.new()
	pcs.size = pdm.size
	pcol.shape = pcs
	pier.add_child(pcol)

	for px: float in [-7.5, -2.5, 2.5, 7.5]:
		for pz: float in [-2.0, 2.0]:
			var piling: MeshInstance3D = MeshInstance3D.new()
			var plm: CylinderMesh = CylinderMesh.new()
			plm.top_radius = 0.18
			plm.bottom_radius = 0.20
			plm.height = 10.5
			plm.radial_segments = 6
			piling.mesh = plm
			piling.position = Vector3(px, -4.9, pz)
			piling.material_override = _mat_wood
			piling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pier.add_child(piling)

	# 3 bobbing low-poly fishing boats floating along the pier at OCEAN_Y
	var boat_rel_y: float = PeninsulaData.OCEAN_Y + 0.05 - start_pos.y
	var boat_specs: Array = [
		[Vector3(-20.5, boat_rel_y, -9.8), 0.18, Color(0.84, 0.26, 0.22), 0.0],
		[Vector3(-27.2, boat_rel_y, 2.6), -0.25, Color(0.22, 0.48, 0.68), 2.1],
		[Vector3(-34.0, boat_rel_y, -6.5), 0.42, Color(0.86, 0.78, 0.62), 4.2]
	]
	for bi: int in range(boat_specs.size()):
		var bspec: Array = boat_specs[bi]
		var boat: Node3D = BOBBING_BOAT_SCRIPT.new() as Node3D
		boat.name = "FishingBoat_%d" % bi
		boat.position = start_pos + (bspec[0] as Vector3)
		boat.rotation.y = float(bspec[1])
		boat.set("phase_offset", float(bspec[3]))
		liman.add_child(boat)

		var boat_model: Node3D = FISHING_BOAT_MODEL.instantiate() as Node3D
		boat_model.name = "BoatModel"
		_tint_boat_hull(boat_model, bspec[2] as Color)
		_disable_shadows_recursive(boat_model)
		boat.add_child(boat_model)

	# Harbor customs / tavern stone building
	var tavern: StaticBody3D = StaticBody3D.new()
	tavern.collision_layer = 1
	tavern.position = start_pos + Vector3(15.2, 2.2, -3.5)
	liman.add_child(tavern)

	var tavern_model: Node3D = HARBOR_TAVERN_MODEL.instantiate() as Node3D
	tavern_model.name = "HarborTavernModel"
	tavern_model.position = Vector3(0.0, -2.2, 0.0)
	_disable_shadows_recursive(tavern_model)
	tavern.add_child(tavern_model)

	var tcol: CollisionShape3D = CollisionShape3D.new()
	var tcs: BoxShape3D = BoxShape3D.new()
	tcs.size = Vector3(6.8, 4.4, 13.0)
	tcol.shape = tcs
	tavern.add_child(tcol)

	var tsign: Label3D = Label3D.new()
	tsign.text = "OLD HARBOR"
	tsign.font_size = 64
	tsign.position = Vector3(-3.58, 1.35, 0.0)
	tsign.rotation.y = -PI * 0.5
	tsign.modulate = Color(1.0, 0.90, 0.64)
	tavern.add_child(tsign)

	var h_lamp: OmniLight3D = OmniLight3D.new()
	h_lamp.position = Vector3(-4.4, 3.2, 0.0)
	h_lamp.light_color = Color(1.0, 0.62, 0.26)
	h_lamp.light_energy = 2.3
	h_lamp.omni_range = 20.0
	h_lamp.set_meta("base_energy", 3.2)
	h_lamp.add_to_group("dusk_lights")
	tavern.add_child(h_lamp)

	_spawn_street_lamp(liman, start_pos + Vector3(-13.8, 0.0, -1.0), 2.8)
	_spawn_street_lamp(liman, start_pos + Vector3(-13.8, 0.0, -12.0), 2.6)

	_build_fuel_pump(liman, start_pos + Vector3(8.5, 0.0, -4.0), -PI * 0.5)
	_build_job_board(
		liman,
		start_pos + Vector3(-5.8, 0.0, -3.5),
		PI * 0.5,
		"eski_liman_board",
		"korfez_station",
		"Cove Gas & Garage"
	)
	_build_delivery_zone(liman, start_pos + Vector3(-5.5, 0.0, 4.2), "eski_liman", "Old Harbor")
	_build_parts_shop(liman, start_pos + Vector3(11.2, 0.0, 4.5), -PI * 0.5)
	_build_paint_corner(liman, start_pos + Vector3(11.2, 0.0, -11.2), -PI * 0.5)

	# Pack 6D: Harbor fish shed + Pack 6A: Old Sal (door facing +X toward lot!)
	var fish_shed: StaticBody3D = StaticBody3D.new()
	fish_shed.name = "HarborFishShed"
	fish_shed.collision_layer = 1
	fish_shed.position = start_pos + Vector3(-11.4, 0.0, -11.5)
	fish_shed.rotation.y = PI
	liman.add_child(fish_shed)
	var shed_m: Node3D = HARBOR_FISH_SHED_MODEL.instantiate() as Node3D
	_disable_shadows_recursive(shed_m)
	fish_shed.add_child(shed_m)
	var fsc: CollisionShape3D = CollisionShape3D.new()
	var fscs: BoxShape3D = BoxShape3D.new()
	fscs.size = Vector3(4.2, 2.8, 3.6)
	fsc.shape = fscs
	fsc.position.y = 1.4
	fish_shed.add_child(fsc)

	_spawn_local_npc(
		liman,
		"fisherman",
		"Old Sal",
		"Fisherman",
		"res://assets/models/npc_fisherman.glb",
		start_pos + Vector3(-11.6, 0.0, -4.6),
		-PI * 0.5,
		PackedStringArray([
			"Fresh catch stays cold three minutes on the crate. Drive smooth, not slow.",
			"Sea fog smells like salt down here and pine needles up past the curve.",
			"Lighthouse keeper used to wave back every dusk. Still does, I guess.",
			"Bring that teal wagon back before the tide turns."
		])
	)

	# Pack 7C: Harbor Night Payphone Booth
	var payphone_h: StaticBody3D = PAYPHONE_BOOTH_SCRIPT.new() as StaticBody3D
	payphone_h.name = "Payphone_Harbor"
	payphone_h.set("booth_id", "harbor_payphone")
	payphone_h.set("contract_dest_id", "kereste_deposu")
	payphone_h.set("contract_dest_label", "Timber Yard")
	payphone_h.set("contract_item_name", "Urgent Sawmill Relay Box")
	payphone_h.set("contract_item_type", "heavy")
	payphone_h.set("contract_payout", 210)
	payphone_h.set("contract_weight", 48.0)
	payphone_h.set("contract_color", Color(0.76, 0.36, 0.24))
	payphone_h.position = start_pos + Vector3(-11.2, 0.0, -1.5)
	payphone_h.rotation.y = PI * 0.5
	liman.add_child(payphone_h)


func _build_harbor_lookout(curve: Curve3D, dist: float) -> void:
	var pos: Vector3 = curve.sample_baked(dist)
	var next_pos: Vector3 = curve.sample_baked(minf(curve.get_baked_length(), dist + 3.0))
	var fwd: Vector3 = next_pos - pos
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var yaw: float = atan2(-fwd.x, -fwd.z)

	var lookout: Node3D = Node3D.new()
	lookout.name = "HarborLookout"
	lookout.position = pos - right * (HALF_ROAD + 5.8)
	lookout.rotation.y = yaw
	add_child(lookout)

	_build_flat_lot(lookout, Vector3.ZERO, Vector2(11.5, 15.0), 0.0, _mat_harbor_stone)

	# Old stone village well (Taş Kuyu)
	var well: StaticBody3D = StaticBody3D.new()
	well.collision_layer = 1
	well.position = Vector3(-2.6, 0.55, 0.0)
	lookout.add_child(well)

	var well_model: Node3D = STONE_WELL_MODEL.instantiate() as Node3D
	well_model.name = "StoneWellModel"
	well_model.position = Vector3(0.0, -0.55, 0.0)
	well.add_child(well_model)

	var wcol: CollisionShape3D = CollisionShape3D.new()
	var wcs: CylinderShape3D = CylinderShape3D.new()
	wcs.radius = 0.98
	wcs.height = 1.1
	wcol.shape = wcs
	well.add_child(wcol)

	var wlbl: Label3D = Label3D.new()
	wlbl.text = "STONE WELL\nOVERLOOK"
	wlbl.font_size = 32
	wlbl.position = Vector3(0.0, 2.70, 0.0)
	wlbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	wlbl.modulate = Color(1.0, 0.92, 0.72)
	well.add_child(wlbl)

	# Coffee stand
	var stand: StaticBody3D = StaticBody3D.new()
	stand.set_script(COFFEE_STAND_SCRIPT)
	stand.position = Vector3(-1.4, 0.0, -3.4)
	lookout.add_child(stand)

	var kiosk_model: Node3D = COFFEE_KIOSK_MODEL.instantiate() as Node3D
	kiosk_model.name = "CoffeeKioskModel"
	kiosk_model.rotation.y = PI * 0.5
	stand.add_child(kiosk_model)

	var scol: CollisionShape3D = CollisionShape3D.new()
	var scs: BoxShape3D = BoxShape3D.new()
	scs.size = Vector3(2.2, 2.2, 1.7)
	scol.shape = scs
	scol.position.y = 1.1
	stand.add_child(scol)

	var slbl: Label3D = Label3D.new()
	slbl.text = "COASTAL COFFEE\n[E] Coffee ($5)"
	slbl.font_size = 34
	slbl.position = Vector3(0.0, 2.95, 0.0)
	slbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	slbl.modulate = Color(1.0, 0.92, 0.72)
	stand.add_child(slbl)

	# Interactive scenic wooden bench + Collectible Cassette Track 4: Harbor Twilight
	var bench: StaticBody3D = StaticBody3D.new()
	bench.name = "ScenicBenchHarbor"
	bench.set_script(SCENIC_BENCH_SCRIPT)
	bench.set("seat_offset", Vector3(0.0, 0.96, 0.0))
	bench.set("view_yaw_offset", PI * 0.5)
	bench.position = Vector3(-1.8, 0.24, 3.2)
	lookout.add_child(bench)

	var bench_mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(1.8, 0.48, 0.65)
	bench_mi.mesh = bm
	bench_mi.material_override = _mat_wood
	bench.add_child(bench_mi)

	var bench_col: CollisionShape3D = CollisionShape3D.new()
	var bcs: BoxShape3D = BoxShape3D.new()
	bcs.size = Vector3(1.8, 0.52, 0.68)
	bench_col.shape = bcs
	bench.add_child(bench_col)

	var tape: StaticBody3D = StaticBody3D.new()
	tape.name = "CassetteHarborTwilight"
	tape.set_script(CASSETTE_PICKUP_SCRIPT)
	tape.set("track_id", 4)
	tape.set("track_name", "Harbor Twilight")
	tape.position = Vector3(-1.8, 0.60, 3.2)
	lookout.add_child(tape)

	var tmesh: MeshInstance3D = MeshInstance3D.new()
	var tbm: BoxMesh = BoxMesh.new()
	tbm.size = Vector3(0.32, 0.08, 0.20)
	tmesh.mesh = tbm
	tmesh.material_override = _mat_beacon_glow
	tape.add_child(tmesh)

	var tcol: CollisionShape3D = CollisionShape3D.new()
	var tcs: BoxShape3D = BoxShape3D.new()
	tcs.size = Vector3(0.56, 0.36, 0.46)
	tcol.shape = tcs
	tape.add_child(tcol)

	var tlbl: Label3D = Label3D.new()
	tlbl.text = "CASSETTE: Harbor Twilight\n[E] Take"
	tlbl.font_size = 28
	tlbl.position = Vector3(0.0, 0.48, 0.0)
	tlbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tlbl.modulate = Color(1.0, 0.86, 0.60)
	tape.add_child(tlbl)


func _build_sahil_feneri(end_pos: Vector3, end_fwd: Vector3) -> void:
	var yaw: float = atan2(-end_fwd.x, -end_fwd.z)
	var headland: Node3D = Node3D.new()
	headland.name = "SahilFeneri"
	headland.position = end_pos
	headland.rotation.y = yaw
	add_child(headland)

	_build_flat_lot(headland, Vector3(0.0, 0.0, -9.0), Vector2(40.0, 38.0), 0.0, _mat_harbor_stone)

	# Striped coastal lighthouse tower with rotating beacon
	var tower: StaticBody3D = StaticBody3D.new()
	tower.name = "LighthouseTower"
	tower.collision_layer = 1
	tower.position = Vector3(-11.5, 0.0, -13.5)
	headland.add_child(tower)

	var tcol: CollisionShape3D = CollisionShape3D.new()
	var tcs: CylinderShape3D = CylinderShape3D.new()
	tcs.radius = 2.6
	tcs.height = 18.0
	tcol.shape = tcs
	tcol.position.y = 9.0
	tower.add_child(tcol)

	var tower_model: Node3D = LIGHTHOUSE_TOWER_MODEL.instantiate() as Node3D
	tower_model.name = "LighthouseTowerModel"
	_disable_shadows_recursive(tower_model)
	tower.add_child(tower_model)

	var beacon: Node3D = LIGHTHOUSE_BEACON_SCRIPT.new() as Node3D
	beacon.name = "BeaconRotor"
	beacon.position.y = 17.3
	tower.add_child(beacon)

	var lantern: MeshInstance3D = MeshInstance3D.new()
	var lm: CylinderMesh = CylinderMesh.new()
	lm.top_radius = 1.15
	lm.bottom_radius = 1.15
	lm.height = 1.9
	lm.radial_segments = 10
	lantern.mesh = lm
	lantern.material_override = _mat_beacon_glow
	beacon.add_child(lantern)

	for dir_sign: float in [-1.0, 1.0]:
		var spot: SpotLight3D = SpotLight3D.new()
		spot.position = Vector3(0.0, 0.0, dir_sign * 1.25)
		spot.rotation.y = 0.0 if dir_sign < 0.0 else PI
		spot.light_color = Color(1.0, 0.68, 0.30)
		spot.light_energy = 9.0
		spot.spot_range = 140.0
		spot.spot_angle = 26.0
		beacon.add_child(spot)

		# Visible sweeping additive golden light-cone beam
		var beam: MeshInstance3D = MeshInstance3D.new()
		var beam_cyl: CylinderMesh = CylinderMesh.new()
		beam_cyl.top_radius = 0.85
		beam_cyl.bottom_radius = 12.5
		beam_cyl.height = 96.0
		beam_cyl.radial_segments = 14
		beam_cyl.cap_top = false
		beam_cyl.cap_bottom = false
		beam.mesh = beam_cyl
		beam.rotation.x = (PI * 0.5) if dir_sign < 0.0 else (-PI * 0.5)
		beam.position = Vector3(0.0, 0.0, dir_sign * 49.0)
		var beam_mat: ShaderMaterial = ShaderMaterial.new()
		beam_mat.shader = LIGHTHOUSE_BEAM_SHADER
		beam_mat.render_priority = 2
		beam_mat.set_shader_parameter("beam_color", Color(1.0, 0.86, 0.46, 0.28))
		beam.material_override = beam_mat
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.add_to_group("lighthouse_beams")
		beacon.add_child(beam)

	_spawn_street_lamp(headland, Vector3(4.5, 0.0, -4.5), 2.8)

	var fsign: Label3D = Label3D.new()
	fsign.text = "COASTAL LIGHTHOUSE"
	fsign.font_size = 64
	fsign.position = Vector3(0.0, 5.2, 2.8)
	fsign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	fsign.modulate = Color(1.0, 0.92, 0.68)
	tower.add_child(fsign)

	# Keeper's stone cottage
	var cottage: StaticBody3D = StaticBody3D.new()
	cottage.collision_layer = 1
	cottage.position = Vector3(11.5, 2.0, -12.0)
	headland.add_child(cottage)

	var cottage_model: Node3D = HARBOR_TAVERN_MODEL.instantiate() as Node3D
	cottage_model.name = "KeeperCottageModel"
	cottage_model.position = Vector3(0.0, -2.0, 0.0)
	cottage_model.scale = Vector3(1.02, 0.92, 0.85)
	_disable_shadows_recursive(cottage_model)
	cottage.add_child(cottage_model)

	var ccol: CollisionShape3D = CollisionShape3D.new()
	var ccs: BoxShape3D = BoxShape3D.new()
	ccs.size = Vector3(7.0, 4.0, 11.0)
	ccol.shape = ccs
	cottage.add_child(ccol)

	# Collectible swaying dashboard charm beside the keeper's cottage
	var charm_crate: MeshInstance3D = MeshInstance3D.new()
	var chbm: BoxMesh = BoxMesh.new()
	chbm.size = Vector3(0.85, 0.62, 0.85)
	charm_crate.mesh = chbm
	charm_crate.position = Vector3(6.8, 0.31, -4.6)
	charm_crate.material_override = _mat_wood
	headland.add_child(charm_crate)

	var charm: StaticBody3D = StaticBody3D.new()
	charm.name = "DashboardCharmPickup"
	charm.set_script(CHARM_PICKUP_SCRIPT)
	charm.position = Vector3(6.8, 0.86, -4.6)
	headland.add_child(charm)

	var ch_mesh: MeshInstance3D = MeshInstance3D.new()
	var ch_cyl: CylinderMesh = CylinderMesh.new()
	ch_cyl.top_radius = 0.04
	ch_cyl.bottom_radius = 0.20
	ch_cyl.height = 0.42
	ch_cyl.radial_segments = 6
	ch_mesh.mesh = ch_cyl
	ch_mesh.material_override = _mat_cypress_leaf
	charm.add_child(ch_mesh)

	var ch_col: CollisionShape3D = CollisionShape3D.new()
	var ch_cs: BoxShape3D = BoxShape3D.new()
	ch_cs.size = Vector3(0.58, 0.62, 0.58)
	ch_col.shape = ch_cs
	charm.add_child(ch_col)

	var ch_lbl: Label3D = Label3D.new()
	ch_lbl.text = "DASHBOARD CHARM\n[E] Take"
	ch_lbl.font_size = 28
	ch_lbl.position = Vector3(0.0, 0.58, 0.0)
	ch_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ch_lbl.modulate = Color(0.82, 1.0, 0.78)
	charm.add_child(ch_lbl)

	_build_fuel_pump(headland, Vector3(6.2, 0.0, -2.5), -PI * 0.5)
	_build_delivery_zone(headland, Vector3(-5.8, 0.0, -7.5), "sahil_feneri", "Coastal Lighthouse")
	_build_job_board(
		headland,
		Vector3(5.6, 0.0, -14.5),
		-PI * 0.5,
		"fener_board",
		"eski_liman",
		"Old Harbor"
	)
	_build_parts_shop(headland, Vector3(5.6, 0.0, -8.5), -PI * 0.5)


func _spawn_local_npc(
	parent: Node3D,
	npc_id: String,
	npc_name: String,
	npc_role: String,
	model_path: String,
	pos: Vector3,
	yaw: float,
	lines: PackedStringArray
) -> void:
	var npc: LocalNpc = LOCAL_NPC_SCRIPT.new() as LocalNpc
	npc.name = "Npc_%s" % npc_id
	npc.npc_id = npc_id
	npc.npc_name = npc_name
	npc.npc_role = npc_role
	npc.model_path = model_path
	npc.dialogue_lines = lines
	npc.position = pos
	npc.rotation.y = yaw
	parent.add_child(npc)


func _spawn_shop_counter(parent: Node3D, node_name: String, pos: Vector3, yaw: float, items: Array) -> void:
	var root: Node3D = Node3D.new()
	root.name = node_name
	root.position = pos
	root.rotation.y = yaw
	parent.add_child(root)

	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	root.add_child(body)

	var top: MeshInstance3D = MeshInstance3D.new()
	var tm: BoxMesh = BoxMesh.new()
	tm.size = Vector3(2.8, 0.10, 0.72)
	top.mesh = tm
	top.position.y = 0.86
	top.material_override = _mat_wood
	body.add_child(top)
	for lx: float in [-1.2, 1.2]:
		var leg: MeshInstance3D = MeshInstance3D.new()
		var lm: BoxMesh = BoxMesh.new()
		lm.size = Vector3(0.12, 0.82, 0.60)
		leg.mesh = lm
		leg.position = Vector3(lx, 0.41, 0.0)
		leg.material_override = _mat_wood
		body.add_child(leg)
	var col: CollisionShape3D = CollisionShape3D.new()
	var cs: BoxShape3D = BoxShape3D.new()
	cs.size = Vector3(2.8, 0.90, 0.72)
	col.shape = cs
	col.position.y = 0.45
	body.add_child(col)

	var hdr: Label3D = Label3D.new()
	hdr.text = "SUPPLY COUNTER\n[E] Buy"
	hdr.font_size = 24
	hdr.position = Vector3(0.0, 1.56, 0.0)
	hdr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hdr.modulate = Color(1.0, 0.78, 0.42)
	root.add_child(hdr)

	var count: int = items.size()
	for i: int in range(count):
		var spec: Dictionary = items[i]
		var shop_item: RoadsideShopItem = ROADSIDE_SHOP_ITEM_SCRIPT.new() as RoadsideShopItem
		shop_item.name = "ShopItem_%s" % str(spec["kind"])
		shop_item.item_kind = str(spec["kind"])
		shop_item.item_label = str(spec["label"])
		shop_item.price = int(spec["price"])
		var xoff: float = (float(i) - float(count - 1) * 0.5) * 0.62
		shop_item.position = Vector3(xoff, 0.92, 0.0)
		root.add_child(shop_item)


func _build_pinecrest_diner_annex(parent: Node3D, pos: Vector3) -> void:
	var diner: Node3D = Node3D.new()
	diner.name = "PinecrestDinerAnnex"
	diner.position = pos
	parent.add_child(diner)

	var model: Node3D = PINECREST_DINER_MODEL.instantiate() as Node3D
	model.name = "DinerModel"
	_disable_shadows_recursive(model)
	diner.add_child(model)
	_add_ambient_emitter_3d(diner, "DinerAmbience", Vector3(-0.6, 1.6, -0.4), "diner_ambience", -16.5, 16.0)

	# Perimeter wall colliders leaving wide open doorway on +X side (Godot z ∈ [+0.9 .. +2.7])
	var wall_specs: Array = [
		[Vector3(-2.72, 1.6, 0.0), Vector3(0.30, 3.2, 7.6)],  # back
		[Vector3(0.0, 1.6, -3.68), Vector3(5.6, 3.2, 0.30)],  # north
		[Vector3(0.0, 1.6, 3.68), Vector3(5.6, 3.2, 0.30)],   # south
		[Vector3(2.72, 1.6, 3.22), Vector3(0.30, 3.2, 0.92)], # south jamb
		[Vector3(2.72, 1.0, -1.38), Vector3(0.30, 2.0, 4.44)],# window knee wall
		[Vector3(-0.85, 0.56, -0.45), Vector3(0.84, 1.12, 4.88)], # counter
	]
	var walls: StaticBody3D = StaticBody3D.new()
	walls.collision_layer = 1
	diner.add_child(walls)
	for ws: Array in wall_specs:
		var wc: CollisionShape3D = CollisionShape3D.new()
		var wcs: BoxShape3D = BoxShape3D.new()
		wcs.size = ws[1] as Vector3
		wc.shape = wcs
		wc.position = ws[0] as Vector3
		walls.add_child(wc)

	var warm_light: OmniLight3D = OmniLight3D.new()
	warm_light.name = "DinerWarmLight"
	warm_light.position = Vector3(0.25, 2.25, -0.4)
	warm_light.light_color = Color(1.0, 0.62, 0.24)
	warm_light.light_energy = 1.25
	warm_light.omni_range = 9.0
	warm_light.shadow_enabled = false
	warm_light.set_meta("base_energy", 1.25)
	warm_light.add_to_group("dusk_lights")
	diner.add_child(warm_light)

	# Dale behind the diner counter (faceless flannel host with coffee carafe)
	_spawn_local_npc(
		diner,
		"diner_host",
		"Dale",
		"Diner Host",
		"res://assets/models/npc_diner_host.glb",
		Vector3(-1.62, 0.08, 0.05),
		-PI * 0.5,
		PackedStringArray([
			"Pot's fresh. Rain keeps the owls quiet out in the pines.",
			"Long teal wagon? Saw the same model pass through back in eighty-nine.",
			"Take a red stool by the glass. Clears your head better than sleep.",
			"Timber foreman's been waiting on pine beams since noon."
		])
	)

	# Diner counter shop supplies (Thermos Refill + Cold Bottle)
	var refill: RoadsideShopItem = ROADSIDE_SHOP_ITEM_SCRIPT.new() as RoadsideShopItem
	refill.name = "DinerShop_Coffee"
	refill.item_kind = "coffee_refill"
	refill.item_label = "Hot Thermos Refill"
	refill.price = 4
	refill.position = Vector3(-0.78, 1.13, 0.90)
	diner.add_child(refill)

	var soda: RoadsideShopItem = ROADSIDE_SHOP_ITEM_SCRIPT.new() as RoadsideShopItem
	soda.name = "DinerShop_Drink"
	soda.item_kind = "drink"
	soda.item_label = "Cold Bottles"
	soda.price = 6
	soda.position = Vector3(-0.78, 1.13, -0.55)
	diner.add_child(soda)

	# Two interactive red vinyl diner stools facing out toward the parking lot window (+X)
	for si: int in range(2):
		var z_s: float = 1.25 if si == 0 else -0.95
		var stool: DinerStool = DINER_STOOL_SCRIPT.new() as DinerStool
		stool.name = "DinerStool_%d" % si
		stool.position = Vector3(0.05, 0.08, z_s)
		stool.view_yaw_offset = -PI * 0.5 + 0.35
		diner.add_child(stool)

		var pie: StaticBody3D = DINER_PIE_PLATE_SCRIPT.new() as StaticBody3D
		pie.name = "DinerPiePlate_%d" % si
		pie.position = Vector3(-0.62, 1.13, z_s)
		diner.add_child(pie)

	var dsign: Label3D = Label3D.new()
	dsign.text = "DINER — OPEN"
	dsign.font_size = 42
	dsign.position = Vector3(3.65, 2.75, 1.80)
	dsign.rotation.y = PI * 0.5
	dsign.modulate = Color(1.0, 0.72, 0.34)
	diner.add_child(dsign)
