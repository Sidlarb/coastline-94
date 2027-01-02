class_name CarController
extends RigidBody3D

enum DriveType { RWD, FWD, AWD }

@export var car_spec_id: String = "wagon"
var car_spec: CarSpec = null
var _custom_paint_applied: bool = false
var _spec_wheel_scene: PackedScene = null
@export var drive_type: DriveType = DriveType.RWD
@export var base_mass: float = 1150.0
@export var rest_length: float = 0.50
@export var wheel_radius: float = 0.30
@export var spring_stiffness: float = 14800.0
@export var bump_damping: float = 1950.0
@export var rebound_damping: float = 3050.0
@export var anti_roll_stiffness: float = 3800.0
@export var max_suspension_force: float = 18500.0
@export var max_steer_angle: float = 0.54
@export var peak_engine_torque: float = 210.0
@export var idle_rpm: float = 850.0
@export var redline_rpm: float = 6000.0
@export var final_drive_ratio: float = 3.90
@export var gear_ratios: Array[float] = [3.55, 2.38, 1.72, 1.32]
@export var reverse_gear_ratio: float = 3.15
@export var drivetrain_efficiency: float = 0.84
@export var brake_force: float = 7600.0
@export var max_forward_speed: float = 30.5
@export var max_reverse_speed: float = 9.0
@export var front_mu_lat: float = 1.16
@export var rear_mu_lat: float = 1.18
@export var front_mu_long: float = 1.14
@export var rear_mu_long: float = 1.14
@export var handbrake_rear_mu_lat: float = 0.32
@export var pacejka_b: float = 7.0
@export var pacejka_c: float = 1.48
@export var max_fuel: float = 45.0
@export var fuel: float = 32.0

const AMBIENT_TEMP_C: float = 22.0
const TEMP_WARNING_C: float = 105.0
const TEMP_STALL_C: float = 120.0
const TEMP_RESTART_C: float = 105.0

var engine_condition: float = 100.0
var engine_heat: float = 38.0
var engine_temp: float = 38.0
var engine_overheat_stalled: bool = false
var _overheat_warn_cd: float = 0.0
var _sizzle_cd: float = 0.0
var _steam_burst_timer: float = 0.0
var _was_in_water_for_cool: bool = false
var _rad_fan_player: AudioStreamPlayer3D = null
var _steam_hiss_player: AudioStreamPlayer3D = null
var _sizzle_player: AudioStreamPlayer3D = null
var engine_rpm: float = 850.0
var last_max_slip_angle: float = 0.0
var last_max_slip_ratio: float = 0.0
var last_friction_circle_clamped: bool = false
var current_gear: int = 1
var current_gear_label: String = "N"
var upgrade_levels: Dictionary = {
	"engine": 1,
	"radiator": 1,
	"gearbox": 1,
	"exhaust": 1,
	"suspension": 1,
	"tires": 1,
	"headlights": 1,
	"roof_rack": 1
}
var cooling_efficiency: float = 1.0
var wear_rate_multiplier: float = 1.0
var fuel_economy_multiplier: float = 1.0
var exhaust_level: int = 1
var _held_upgrade_hint: String = ""
var dirt_mu_bonus: float = 0.0
const WIPER_PARK_RAD: float = 0.03
const WIPER_SWEEP_RAD: float = 2.0944 # ~120° full windshield arc

var wipers_on: bool = false
var _wiper_phase: float = 0.0
var _wiper_sfx_dir: int = 1
var is_occupied: bool = false
var is_trunk_open: bool = false
var is_hood_open: bool = false
var is_door_l_open: bool = false
var is_door_r_open: bool = false
var remote_driver_peer_id: int = 0
var remote_passenger_peer_id: int = 0
var _remote_drive_input: Dictionary = {}
var _push_release_timer: float = 0.0
var _push_hint_cooldown: float = 0.0
var _push_sfx_cooldown: float = 0.0
var _is_being_pushed: bool = false
var _push_steer_input: float = 0.0
var _push_brake_input: bool = false
var headlights_on: bool = false
var headlight_mode: int = 0 # 0 = Off, 1 = Low Beam, 2 = High Beam
var dome_light_on: bool = false
var hazards_on: bool = false
var handbrake_on: bool = true
var use_third_person: bool = false
var _hazard_timer: float = 0.0
var _hazard_lit: bool = false
var _sputter_cooldown: float = 12.0
var _sputter_timer: float = 0.0

var _driver: Node3D = null
var _steer_angle: float = 0.0
var _wheel_omega: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _wheel_spin_angles: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _last_grounded_count: int = 4
var _prev_linear_velocity: Vector3 = Vector3.ZERO
var _shock_cooldown: float = 0.0
var _enter_exit_cooldown: float = 0.0
var _empty_fuel_toast_cooldown: float = 0.0
var _flip_toast_cooldown: float = 0.0
var _condition_warned: bool = false
var _telemetry_timer: float = 0.0
var _shift_timer: float = 0.0
var _shift_cooldown: float = 0.0
var _charm_pivot: Node3D = null
var _compass_needle: Node3D = null
var trip_odometer_km: float = 0.0
var _trunk_settle_timers: Dictionary = {}
var _cockpit_yaw: float = 0.0
var _cockpit_pitch: float = -0.05
var _chase_yaw_offset: float = 0.0

var _wheel_rays: Array[RayCast3D] = []
var _wheel_pivots: Array[Node3D] = []
var _wheel_meshes: Array[Node3D] = []
var _is_front_wheel: Array[bool] = [true, true, false, false]
var _is_drive_wheel: Array[bool] = [false, false, true, true]

@onready var _hood_pivot: Node3D = $HoodPivot
@onready var _trunk_lid_pivot: Node3D = $TrunkLidPivot
@onready var _door_pivot_l: Node3D = $DoorPivotL
@onready var _door_pivot_r: Node3D = $DoorPivotR
@onready var _interact_seat_l: Area3D = $InteractDoorLeft
@onready var _interact_seat_r: Area3D = $InteractDoorRight
@onready var _seat_l_shape: CollisionShape3D = $InteractDoorLeft/CollisionShape3D
@onready var _seat_r_shape: CollisionShape3D = $InteractDoorRight/CollisionShape3D
@onready var _interact_push_door_l: Area3D = $InteractPushDoorL
@onready var _push_door_l_shape: CollisionShape3D = $InteractPushDoorL/CollisionShape3D
@onready var _interact_push_rear: Area3D = $InteractPushRear
@onready var _push_rear_shape: CollisionShape3D = $InteractPushRear/CollisionShape3D
@onready var _interact_trunk: Area3D = $TrunkLidPivot/InteractTrunk
@onready var _interact_hood: Area3D = $HoodPivot/InteractHood
@onready var _interact_engine_slot: Area3D = $InteractEngineSlot
@onready var _engine_slot_shape: CollisionShape3D = $InteractEngineSlot/CollisionShape3D
@onready var _upgraded_manifold: MeshInstance3D = $ChassisVisuals/EngineBlockMesh/UpgradedManifold
@onready var _roof_rack_visuals: Node3D = $ChassisVisuals/RoofRackVisuals
@onready var _roof_cargo_zone: Area3D = $RoofCargoZone
@onready var _roof_cargo_shape: CollisionShape3D = $RoofCargoZone/CollisionShape3D
@onready var _wiper_l: Node3D = $ChassisVisuals/WiperPivotL
@onready var _wiper_r: Node3D = $ChassisVisuals/WiperPivotR
@onready var _steering_wheel: Node3D = $SteeringWheelPivot
@onready var _trunk_zone: Area3D = $TrunkZone
@onready var _cargo_anchor: Node3D = $CargoAnchor
@onready var _cockpit_camera: Camera3D = $CockpitCamera
@onready var _chase_pivot: Node3D = $ChaseCameraPivot
@onready var _chase_camera: Camera3D = $ChaseCameraPivot/ChaseCamera
@onready var _exit_left: Marker3D = $ExitPointLeft
@onready var _exit_right: Marker3D = $ExitPointRight
@onready var _headlight_left: SpotLight3D = $HeadlightLeft
@onready var _headlight_right: SpotLight3D = $HeadlightRight

const WAGON_WEAR_SHADER: Shader = preload("res://resources/shaders/wagon_paint_wear.gdshader")
const DASHBOARD_CLUSTER_SCRIPT: Script = preload("res://scripts/vehicle/dashboard_cluster.gd")
const MODEL_RALLY_BAR: PackedScene = preload("res://assets/models/wagon_rally_bar.glb")
const MODEL_WHEEL_STEELIE: PackedScene = preload("res://assets/models/wagon_wheel.glb")
const MODEL_WHEEL_ALLOY5: PackedScene = preload("res://assets/models/wagon_wheel_alloy5.glb")
const MODEL_WHEEL_RALLY_BLACK: PackedScene = preload("res://assets/models/wagon_wheel_rally_black.glb")
const MODEL_PART_TURBO: PackedScene = preload("res://assets/models/part_turbo_manifold.glb")
const MODEL_PART_RADIATOR: PackedScene = preload("res://assets/models/part_alu_radiator.glb")
const MODEL_PART_GEARBOX: PackedScene = preload("res://assets/models/part_gearbox_5spd.glb")
const MODEL_PART_EXHAUST: PackedScene = preload("res://assets/models/part_sport_exhaust.glb")

var dirt_level: float = 0.0
var is_glovebox_open: bool = false
var _dirt_sync_timer: float = 0.0
var _rally_bar_node: Node3D = null
var _turbo_manifold_node: Node3D = null
var _alu_radiator_node: Node3D = null
var _gearbox_5spd_node: Node3D = null
var _sport_exhaust_node: Node3D = null
var _engine_bay_model: Node3D = null
var _engine_core_node: Node3D = null
var _engine_core_base_pos: Vector3 = Vector3.ZERO
var _turbo_base_pos: Vector3 = Vector3.ZERO
var _anim_fan_node: Node3D = null
var _anim_pulley_nodes: Array[Node3D] = []
var _stock_radiator_node: Node3D = null
var _stock_air_filter_node: Node3D = null
var _upgraded_silicone_hoses_node: Node3D = null
var _upgraded_turbo_piping_node: Node3D = null
var _hood_prop_rod_node: Node3D = null
var _engine_vib_phase: float = 0.0

const WINDOW_HOLD_THRESHOLD: float = 0.25
const WINDOW_MOVE_SPEED: float = 0.58
const HANDBRAKE_ANIM_DURATION: float = 0.68
const LOCAL_HEAD_LAYER_MASK: int = 1 << 10
var driver_window_open: float = 0.0
var window_arm_resting: bool = false
var handbrake_anim_timer: float = 0.0
var handbrake_anim_seat: int = 0
var handbrake_key_held: bool = false
var _driver_window_glass: Node3D = null
var _driver_window_base_pos: Vector3 = Vector3.ZERO
var _window_switch_area: InteractablePart = null
var _window_switch_shape: CollisionShape3D = null
var _window_sill_area: InteractablePart = null
var _window_sill_shape: CollisionShape3D = null
var _window_switch_rocker: Node3D = null
var _window_motor_player: AudioStreamPlayer3D = null
var _window_auto_dir: int = 0
var _window_btn_held: int = 0
var _window_hold_time: float = 0.0
var _window_press_canceled_auto: bool = false
var _window_was_moving: bool = false

var passenger_window_open: float = 0.0
var passenger_window_arm_resting: bool = false
var _passenger_window_glass: Node3D = null
var _pass_window_base_pos: Vector3 = Vector3.ZERO
var _pass_window_switch_area: InteractablePart = null
var _pass_window_switch_shape: CollisionShape3D = null
var _pass_window_sill_area: InteractablePart = null
var _pass_window_sill_shape: CollisionShape3D = null
var _pass_window_switch_rocker: Node3D = null
var _pass_window_motor_player: AudioStreamPlayer3D = null
var _pass_window_auto_dir: int = 0
var _pass_window_btn_held: int = 0
var _pass_window_hold_time: float = 0.0
var _pass_window_press_canceled_auto: bool = false
var _pass_window_was_moving: bool = false

const GAS_PEDAL_REST_ROT_X: float = -0.34
const GAS_PEDAL_PRESS_ROT_X: float = 0.04
const BRAKE_PEDAL_REST_ROT_X: float = -0.32
const BRAKE_PEDAL_PRESS_ROT_X: float = 0.02

var pedal_gas_amount: float = 0.0
var pedal_brake_amount: float = 0.0
var _gas_pedal_pivot: Node3D = null
var _brake_pedal_pivot: Node3D = null
var _brake_bounce_light: OmniLight3D = null
var _brake_spot_l: SpotLight3D = null
var _brake_spot_r: SpotLight3D = null
var _is_braking_lights: bool = false
var _interact_door_l: Area3D = null
var _door_l_shape: CollisionShape3D = null
var _interior_latch_area: InteractablePart = null
var _interior_latch_shape: CollisionShape3D = null
var _interior_latch_lever: Node3D = null
var _interior_latch_r_area: InteractablePart = null
var _interior_latch_r_shape: CollisionShape3D = null
var _interior_latch_r_lever: Node3D = null
var _col_door_l: CollisionShape3D = null
var _col_door_r: CollisionShape3D = null
var is_passenger_occupied: bool = false
var _passenger_player: Node3D = null
const CABIN_CONTROL_ACTIONS: Array[String] = [
	"toggle_handbrake",
	"toggle_glovebox",
	"cycle_radio",
	"driver_window_switch",
	"passenger_window_switch",
	"toggle_door_l_latch",
	"toggle_door_r_latch"
]
const MIRROR_SIDE_SIZE_NORMAL: Vector2i = Vector2i(128, 80)
const MIRROR_REAR_SIZE_NORMAL: Vector2i = Vector2i(192, 80)
const MIRROR_SIDE_SIZE_LOW: Vector2i = Vector2i(96, 64)
const MIRROR_REAR_SIZE_LOW: Vector2i = Vector2i(144, 64)
const MIRROR_SIDE_FAR: float = 55.0
const MIRROR_REAR_FAR: float = 65.0
const MIRROR_SIDE_FAR_LOW: float = 48.0
const MIRROR_REAR_FAR_LOW: float = 58.0
const MIRROR_LOD_THRESHOLD: float = 8.0
const MIRROR_STRIDE_NORMAL: int = 1
const MIRROR_STRIDE_LOW: int = 2
const MIRROR_MIN_INTERVAL_NORMAL: float = 0.0 # ~45-50 Hz rearview, ~24 Hz each side mirror
const MIRROR_MIN_INTERVAL_LOW: float = 0.016
const MIRROR_WEIGHTED_SCHEDULE: Array[int] = [0, 1, 0, 2]
const GRAPHICS_SETTINGS_REF: Script = preload("res://scripts/core/graphics_settings.gd")

var _air_freshener_pivot: Node3D = null
var _af_ang_x: float = 0.0
var _af_ang_z: float = 0.0
var _af_vel_x: float = 0.0
var _af_vel_z: float = 0.0
var _prev_car_vel: Vector3 = Vector3.ZERO
var _has_prev_car_vel: bool = false

static var _shared_mirror_env: Environment = null
static var _last_shared_mirror_tint: Color = Color(-1.0, -1.0, -1.0)
static var _last_shared_mirror_amb_e: float = -1.0

var _mirror_viewports: Array[SubViewport] = []
var _mirror_cameras: Array[Camera3D] = []
var _mirror_anchors: Array[Marker3D] = []
var _mirror_quads: Array[MeshInstance3D] = []
var _mirror_live_mats: Array[StandardMaterial3D] = []
var _mirror_off_mat: StandardMaterial3D = null
var _mirror_mode: String = "normal"
var _mirror_rr_idx: int = 0
var _mirror_frame_counter: int = 0
var _mirror_slot_accum: float = 0.0
var _mirror_env_sync_accum: float = 0.0
var _mirror_prime_remaining: int = 0
var _mirror_scheduled_idx: int = -1
var _cached_world_env: WorldEnvironment = null
var _interact_exhaust_slot: InteractablePart = null
var _exhaust_slot_shape: CollisionShape3D = null
var _engine_slot_beacon: MeshInstance3D = null
var _exhaust_slot_beacon: MeshInstance3D = null
var _engine_beacon_mesh: BoxMesh = null
var _exhaust_beacon_mesh: BoxMesh = null
var _upgrade_slot_aabbs: Dictionary = {}
var _slot_beacon_mat: StandardMaterial3D = null
var _dice_pivot: Node3D = null
var _sticker_group: Node3D = null
var _glovebox_pivot: Node3D = null
var _glovebox_anchor: Node3D = null
var _glovebox_interact: InteractablePart = null

var _body_paint_mats: Array[ShaderMaterial] = []
var _headlight_mat: StandardMaterial3D = null
var _taillight_mat: StandardMaterial3D = null
var _amber_mat: StandardMaterial3D = null
var _dome_light: OmniLight3D = null
var _dome_lens_mat: StandardMaterial3D = null
var _dashboard_cluster: Node3D = null
var _steam_particles: GPUParticles3D = null
var _interact_fuel_cap: InteractablePart = null
var parking_brake_engaged: bool = false
var _handbrake_pivot: Node3D = null
var _interact_handbrake: InteractablePart = null
var _handbrake_shape: CollisionShape3D = null
var _base_headlight_energy: float = 0.0
var _cockpit_target: InteractablePart = null
var _cockpit_highlighted: Array[MeshInstance3D] = []
var _cockpit_highlight_mat: StandardMaterial3D = null
var _pbrake_warn_cd: float = 0.0
var _offroad_hint_cd: float = 0.0
var radio_on: bool = false
var radio_station_id: int = 0
var _radio_lcd_mat: StandardMaterial3D = null
var _radio_lcd_label: Label3D = null
var _interact_radio: InteractablePart = null
var _radio_shape: CollisionShape3D = null
var _car_radio_3d: AudioStreamPlayer3D = null
var _car_engine_3d: AudioStreamPlayer3D = null
var _prev_wheel_comp: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _prev_wheel_grounded: Array[bool] = [true, true, true, true]
var _susp_thump_cd: float = 0.0
var is_in_mud: bool = false
var is_in_water_ford: bool = false
var mud_wheel_count: int = 0
var water_wheel_count: int = 0
var _mud_stuck_timer: float = 0.0
var _mud_stuck_toast_cd: float = 0.0
var _mud_leave_timer: float = 5.0
var _mud_bog_counted: bool = false
var _water_sputter_cd: float = 0.0
var _mud_splash_particles: GPUParticles3D = null
var _water_splash_particles: GPUParticles3D = null
var _was_in_mud_or_water: bool = false
var is_in_sand: bool = false
var is_on_washboard: bool = false
var sand_wheel_count: int = 0
var washboard_wheel_count: int = 0
var _washboard_phase: float = 0.0
var _washboard_sfx_cd: float = 0.0
var _washboard_toast_cd: float = 0.0


func _ready() -> void:
	process_priority = -1
	add_to_group("player_vehicle")
	collision_layer = 4 # Layer 3: Vehicle
	collision_mask = 5  # Layer 1: World + Layer 3: Vehicle
	mass = base_mass
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.16, -0.04)
	linear_damp = 0.005
	angular_damp = 0.62
	can_sleep = false

	_wheel_rays = [$WheelFL, $WheelFR, $WheelRL, $WheelRR]
	_wheel_pivots = [$WheelMeshFL, $WheelMeshFR, $WheelMeshRL, $WheelMeshRR]
	for pivot: Node3D in _wheel_pivots:
		_wheel_meshes.append(pivot.get_node("SpinMesh") as Node3D)

	_apply_car_spec()

	fuel = clampf(GameState.car_fuel, 0.0, max_fuel)
	engine_condition = clampf(GameState.car_condition, 10.0, 100.0)
	trip_odometer_km = maxf(0.0, GameState.trip_odometer_km)
	_build_performance_upgrade_nodes()
	_setup_engine_bay_visuals()
	_sync_persistent_upgrades()
	_build_rally_light_bar()
	_bind_glb_materials()
	_build_dashboard_charm()
	_build_fuzzy_dice()
	_build_sticker_pack()
	_build_glovebox()
	_build_dashboard_compass()
	_build_dashboard_cluster()
	_build_foot_pedals()
	_build_handbrake_lever()
	_build_dashboard_radio()
	_build_driver_window_controls()
	_build_passenger_window_controls()
	_interact_door_l = get_node_or_null("DoorPivotL/InteractDoorL") as Area3D
	_door_l_shape = get_node_or_null("DoorPivotL/InteractDoorL/CollisionShape3D") as CollisionShape3D
	_col_door_l = get_node_or_null("ColDoorLeft") as CollisionShape3D
	_col_door_r = get_node_or_null("ColDoorRight") as CollisionShape3D
	_build_interior_door_latch()
	_build_interior_door_latch_r()
	_build_seat_colliders()
	_setup_vehicle_3d_audio()
	_build_dome_light()
	_build_engine_steam_particles()
	_build_thermal_audio()
	_build_hazard_splash_particles()
	_build_fuel_cap_interactable()
	_polish_rearview_mirror()
	_build_working_mirrors()
	_build_brake_bounce_light()
	if _cockpit_camera != null:
		_cockpit_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_cockpit_camera.cull_mask &= ~LOCAL_HEAD_LAYER_MASK
	_cockpit_highlight_mat = StandardMaterial3D.new()
	_cockpit_highlight_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cockpit_highlight_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cockpit_highlight_mat.albedo_color = Color(1.0, 0.86, 0.44, 0.16)
	_cockpit_highlight_mat.render_priority = 2
	if car_spec_id == "wagon":
		_apply_car_paint(GameState.car_paint_id)
	_apply_dashboard_charm(GameState.has_dashboard_charm)
	_apply_fuzzy_dice(GameState.has_fuzzy_dice)
	_apply_sticker_pack(GameState.has_sticker_pack)
	apply_wheel_style(GameState.car_wheel_style)
	_apply_rally_bar_visibility()
	set_dirt_level(GameState.car_dirt_level)
	if not GameState.car_paint_changed.is_connected(_apply_car_paint):
		GameState.car_paint_changed.connect(_apply_car_paint)
	if not GameState.dashboard_charm_changed.is_connected(_apply_dashboard_charm):
		GameState.dashboard_charm_changed.connect(_apply_dashboard_charm)
	if not GameState.car_wheel_style_changed.is_connected(apply_wheel_style):
		GameState.car_wheel_style_changed.connect(apply_wheel_style)
	if not GameState.fuzzy_dice_changed.is_connected(_apply_fuzzy_dice):
		GameState.fuzzy_dice_changed.connect(_apply_fuzzy_dice)
	if not GameState.sticker_pack_changed.is_connected(_apply_sticker_pack):
		GameState.sticker_pack_changed.connect(_apply_sticker_pack)
	if not GameState.car_dirt_changed.is_connected(set_dirt_level):
		GameState.car_dirt_changed.connect(set_dirt_level)
	if not AudioManager.radio_changed.is_connected(_update_radio_lcd):
		AudioManager.radio_changed.connect(_update_radio_lcd)
	radio_on = false
	radio_station_id = 0
	if not GameState.is_driving:
		AudioManager.reset_radio_off()
	_update_radio_lcd("Off")
	_apply_headlights()
	_recalculate_cargo_load()
	_chase_pivot.top_level = true
	_chase_pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_chase_pivot.global_position = global_position + Vector3(0.0, 1.35, 0.0)
	if not RenderingServer.frame_pre_draw.is_connected(_sync_mirror_cameras_interpolated):
		RenderingServer.frame_pre_draw.connect(_sync_mirror_cameras_interpolated)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_sync_mirror_cameras_interpolated):
		RenderingServer.frame_pre_draw.disconnect(_sync_mirror_cameras_interpolated)
	if AudioManager.radio_changed.is_connected(_update_radio_lcd):
		AudioManager.radio_changed.disconnect(_update_radio_lcd)


func _unhandled_input(event: InputEvent) -> void:
	if (not is_occupied and not is_passenger_occupied) or GameState.is_map_editor_active:
		return
	if GameState.is_admin_panel_open and (event is InputEventMouseMotion or event is InputEventMouseButton):
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_cockpit_yaw = clampf(_cockpit_yaw - mm.relative.x * 0.003, -1.3, 1.3)
		_cockpit_pitch = clampf(_cockpit_pitch - mm.relative.y * 0.0025, -1.18, 0.6)
		return

	if is_passenger_occupied:
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_F6:
			_cycle_mirror_shortcut()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton:
			var pmb: InputEventMouseButton = event as InputEventMouseButton
			if pmb.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _cockpit_target != null:
				if (pmb.button_index == MOUSE_BUTTON_LEFT or pmb.button_index == MOUSE_BUTTON_RIGHT) and _cockpit_target.part_action == "passenger_window_switch":
					var pdir: int = 1 if pmb.button_index == MOUSE_BUTTON_LEFT else -1
					_on_pass_window_switch_pressed(pdir)
					get_viewport().set_input_as_handled()
					return
				if pmb.button_index == MOUSE_BUTTON_RIGHT and _cockpit_target.part_action == "cycle_radio":
					cycle_car_radio_station()
					get_viewport().set_input_as_handled()
					return
				if pmb.button_index == MOUSE_BUTTON_LEFT and _cockpit_target.part_action == "cycle_radio":
					next_car_radio_track()
					get_viewport().set_input_as_handled()
					return
				if pmb.button_index == MOUSE_BUTTON_LEFT and _cockpit_target.part_action in ["toggle_handbrake", "toggle_glovebox"]:
					interact_part(_cockpit_target.part_action, _passenger_player)
					get_viewport().set_input_as_handled()
					return
			elif not pmb.pressed:
				if pmb.button_index == MOUSE_BUTTON_LEFT and _pass_window_btn_held == 1:
					_on_pass_window_switch_released(1)
					get_viewport().set_input_as_handled()
					return
				if pmb.button_index == MOUSE_BUTTON_RIGHT and _pass_window_btn_held == -1:
					_on_pass_window_switch_released(-1)
					get_viewport().set_input_as_handled()
					return
		elif event.is_action_pressed("interact"):
			if _cockpit_target != null and _cockpit_target.part_action == "toggle_door_r_latch":
				if _enter_exit_cooldown <= 0.0:
					is_door_r_open = not is_door_r_open
					_enter_exit_cooldown = 0.22
					AudioManager.play_sfx("door", -7.5, 1.04 if is_door_r_open else 0.88)
				get_viewport().set_input_as_handled()
			elif _cockpit_target != null and _cockpit_target.part_action == "toggle_passenger_window_arm":
				interact_part("toggle_passenger_window_arm", _passenger_player)
				get_viewport().set_input_as_handled()
			elif _enter_exit_cooldown <= 0.0:
				try_exit_passenger()
				get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if not use_third_person and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
				if _cockpit_target != null and _cockpit_target.part_action == "driver_window_switch":
					var dir: int = 1 if mb.button_index == MOUSE_BUTTON_LEFT else -1
					_on_window_switch_pressed(dir)
					get_viewport().set_input_as_handled()
					return
			elif not mb.pressed:
				if mb.button_index == MOUSE_BUTTON_LEFT and _window_btn_held == 1:
					_on_window_switch_released(1)
					get_viewport().set_input_as_handled()
					return
				if mb.button_index == MOUSE_BUTTON_RIGHT and _window_btn_held == -1:
					_on_window_switch_released(-1)
					get_viewport().set_input_as_handled()
					return
			if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and _cockpit_target != null and _cockpit_target.part_action == "cycle_radio":
				cycle_car_radio_station()
				get_viewport().set_input_as_handled()
				return
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _cockpit_target != null and _cockpit_target.part_action == "cycle_radio":
				next_car_radio_track()
				get_viewport().set_input_as_handled()
				return
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _cockpit_target != null:
				if _cockpit_target.part_action != "toggle_door_l_latch" and _cockpit_target.part_action != "toggle_window_arm":
					interact_part(_cockpit_target.part_action, null)
					get_viewport().set_input_as_handled()
					return

	if event.is_action_pressed("headlights"):
		headlight_mode = (headlight_mode + 1) % 3
		headlights_on = headlight_mode > 0
		_apply_headlights()
		var hl_lbl: String = "Headlights: Off" if headlight_mode == 0 else ("Headlights: Low Beam" if headlight_mode == 1 else "Headlights: High Beam")
		GameState.show_toast(hl_lbl)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_H:
		headlight_mode = 1 if headlight_mode == 2 else 2
		headlights_on = true
		_apply_headlights()
		GameState.show_toast("Headlights: High Beam" if headlight_mode == 2 else "Headlights: Low Beam")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_dome_light"):
		toggle_dome_light()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_drivetrain"):
		cycle_drive_type()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_radio"):
		cycle_car_radio_station()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_PERIOD:
		next_car_radio_track()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_wipers"):
		wipers_on = not wipers_on
		AudioManager.play_sfx("radio_click", -8.0, 0.85)
		GameState.show_toast("Wipers On" if wipers_on else "Wipers Off")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_hazards"):
		toggle_hazards()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_N:
		trigger_car_nap()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_F6:
		_cycle_mirror_shortcut()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_BACKSPACE:
		recover_to_nearest_road(null)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("rotate_item") and (global_basis.y.y < 0.55 or _last_grounded_count == 0) and linear_velocity.length() < 3.0:
		_recover_flipped_car()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact"):
		if _cockpit_target != null and _cockpit_target.part_action == "toggle_door_l_latch":
			if _enter_exit_cooldown <= 0.0:
				is_door_l_open = not is_door_l_open
				_enter_exit_cooldown = 0.22
				AudioManager.play_sfx("door", -7.5, 1.04 if is_door_l_open else 0.88)
			get_viewport().set_input_as_handled()
		elif _cockpit_target != null and _cockpit_target.part_action == "toggle_window_arm":
			interact_part("toggle_window_arm", _driver)
			get_viewport().set_input_as_handled()
		elif _enter_exit_cooldown <= 0.0:
			try_exit_car()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _enter_exit_cooldown > 0.0:
		_enter_exit_cooldown = maxf(0.0, _enter_exit_cooldown - delta)

	# Smooth animated hinges (wagon lifts -2.35 rad, sedan opens -0.95 rad, compact_4x4 half-tailgate drops +1.50 rad)
	var trunk_propped: bool = (not is_trunk_open) and _has_long_trunk_cargo()
	var open_trunk_ang: float = -2.35
	var prop_trunk_ang: float = -0.62
	if car_spec != null and car_spec.spec_id == "touring_sedan":
		open_trunk_ang = -car_spec.trunk_open_angle_x
	elif car_spec != null and car_spec.spec_id == "compact_4x4":
		open_trunk_ang = car_spec.trunk_open_angle_x
		prop_trunk_ang = 0.45
	var target_trunk_x: float = open_trunk_ang if is_trunk_open else (prop_trunk_ang if trunk_propped else 0.0)
	var target_hood_x: float = 1.08 if is_hood_open else 0.0
	_trunk_lid_pivot.rotation.x = lerpf(_trunk_lid_pivot.rotation.x, target_trunk_x, clampf(delta * 7.5, 0.0, 1.0))
	_hood_pivot.rotation.x = lerpf(_hood_pivot.rotation.x, target_hood_x, clampf(delta * 7.5, 0.0, 1.0))

	if _door_pivot_l != null:
		_door_pivot_l.rotation.y = lerpf(_door_pivot_l.rotation.y, -1.15 if is_door_l_open else 0.0, clampf(delta * 8.0, 0.0, 1.0))
	if _col_door_l != null:
		_col_door_l.disabled = is_door_l_open
	if _col_door_r != null:
		_col_door_r.disabled = is_door_r_open
	if _interact_door_l != null and _door_l_shape != null:
		_interact_door_l.collision_layer = 0 if is_occupied else 16
		_door_l_shape.disabled = is_occupied
	if _interior_latch_area != null and _interior_latch_shape != null:
		_interior_latch_area.collision_layer = 16 if is_occupied else 0
		_interior_latch_shape.disabled = not is_occupied
	if _interior_latch_lever != null:
		_interior_latch_lever.rotation.y = lerpf(_interior_latch_lever.rotation.y, 0.42 if is_door_l_open else 0.0, clampf(delta * 14.0, 0.0, 1.0))
	if _interior_latch_r_area != null and _interior_latch_r_shape != null:
		_interior_latch_r_area.collision_layer = 16 if is_passenger_occupied else 0
		_interior_latch_r_shape.disabled = not is_passenger_occupied
	if _interior_latch_r_lever != null:
		_interior_latch_r_lever.rotation.y = lerpf(_interior_latch_r_lever.rotation.y, -0.42 if is_door_r_open else 0.0, clampf(delta * 14.0, 0.0, 1.0))
	if _door_pivot_r != null:
		_door_pivot_r.rotation.y = lerpf(_door_pivot_r.rotation.y, 1.15 if is_door_r_open else 0.0, clampf(delta * 8.0, 0.0, 1.0))
	if _glovebox_pivot != null:
		_glovebox_pivot.rotation.x = lerpf(_glovebox_pivot.rotation.x, 1.05 if is_glovebox_open else 0.0, clampf(delta * 8.5, 0.0, 1.0))
	if _glovebox_interact != null:
		var gb_ready: bool = is_occupied or is_passenger_occupied or is_door_l_open or is_door_r_open
		_glovebox_interact.collision_layer = 16 if gb_ready else 0
	if _glovebox_anchor != null:
		for gch: Node in _glovebox_anchor.get_children():
			if gch is RigidBody3D:
				(gch as RigidBody3D).collision_layer = 16 if is_glovebox_open else 0
	var want_hb_key: bool = false
	if is_occupied and not GameState.is_map_editor_active:
		want_hb_key = Input.is_action_pressed("jump_handbrake")
	elif remote_driver_peer_id > 0:
		want_hb_key = bool(_remote_drive_input.get("handbrake", false))
	if want_hb_key != handbrake_key_held:
		handbrake_key_held = want_hb_key
		if is_occupied and not parking_brake_engaged:
			AudioManager.play_sfx("handbrake_pull" if handbrake_key_held else "handbrake_release", -8.0, 1.05)
	if handbrake_key_held and window_arm_resting:
		window_arm_resting = false
	if _handbrake_pivot != null:
		var lever_raised: bool = parking_brake_engaged or handbrake_key_held
		_handbrake_pivot.rotation.x = lerpf(_handbrake_pivot.rotation.x, 0.62 if lever_raised else 0.0, clampf(delta * 14.0, 0.0, 1.0))
	if handbrake_anim_timer > 0.0:
		handbrake_anim_timer = maxf(0.0, handbrake_anim_timer - delta)
		if handbrake_anim_timer <= 0.0:
			handbrake_anim_seat = 0
	if _interact_handbrake != null and _handbrake_shape != null:
		var hb_ready: bool = is_occupied or is_passenger_occupied or is_door_l_open or is_door_r_open
		_interact_handbrake.collision_layer = 16 if hb_ready else 0
		_handbrake_shape.disabled = not hb_ready
	if _radio_lcd_mat != null:
		_radio_lcd_mat.emission_energy_multiplier = 2.4 if (radio_on and radio_station_id > 0) else 0.08
	if _interact_radio != null and _radio_shape != null:
		var radio_ready: bool = is_occupied or is_passenger_occupied or is_door_l_open or is_door_r_open
		_interact_radio.collision_layer = 16 if radio_ready else 0
		_radio_shape.disabled = not radio_ready
	if (is_occupied or is_passenger_occupied) and not use_third_person and not GameState.is_map_editor_active:
		_update_cockpit_interaction()
	elif _cockpit_target != null or not _cockpit_highlighted.is_empty():
		_clear_cockpit_highlight()

	# Dynamic cabin sound isolation (closed doors = warm muffled cabin, open door/trunk/window = live exterior)
	_update_driver_window(delta)
	_update_passenger_window(delta)
	var open_l_r: float = absf(_door_pivot_l.rotation.y) / 1.15 if _door_pivot_l != null else 0.0
	var open_r_r: float = absf(_door_pivot_r.rotation.y) / 1.15 if _door_pivot_r != null else 0.0
	var open_t_r: float = clampf(absf(_trunk_lid_pivot.rotation.x) / 1.2, 0.0, 1.0) * 0.65 if _trunk_lid_pivot != null else 0.0
	var win_open_max: float = maxf(driver_window_open, passenger_window_open)
	var door_openness: float = clampf(maxf(maxf(open_l_r, open_r_r), maxf(open_t_r, win_open_max * 0.72)), 0.0, 1.0)
	var cabin_openness: float = door_openness if (is_occupied or is_passenger_occupied) else 1.0
	if is_occupied or is_passenger_occupied or GameState.get_active_vehicle() == self:
		AudioManager.update_cabin_acoustics(cabin_openness)
		AudioManager.update_radio_acoustics(is_occupied or is_passenger_occupied, door_openness)

	# Enable driver seat entry when driver door is open; passenger seat entry when passenger door is open
	var l_ready: bool = is_door_l_open and _door_pivot_l != null and absf(_door_pivot_l.rotation.y) > 0.35 and (not is_occupied) and remote_driver_peer_id == 0
	var r_ready: bool = is_door_r_open and _door_pivot_r != null and absf(_door_pivot_r.rotation.y) > 0.35 and (not is_passenger_occupied) and remote_passenger_peer_id == 0
	if _interact_seat_l != null and _seat_l_shape != null:
		_interact_seat_l.collision_layer = 16 if l_ready else 0
		_seat_l_shape.disabled = not l_ready
	if _interact_seat_r != null and _seat_r_shape != null:
		_interact_seat_r.collision_layer = 16 if r_ready else 0
		_seat_r_shape.disabled = not r_ready
	if _interact_push_door_l != null and _push_door_l_shape != null:
		var push_l_ready: bool = l_ready and (not is_occupied) and (not _is_being_pushed)
		_interact_push_door_l.collision_layer = 16 if push_l_ready else 0
		_push_door_l_shape.disabled = not push_l_ready

	# InteractTrunk and InteractHood are children of their hinges, so they move physically with the lids
	if _interact_engine_slot != null and _engine_slot_shape != null:
		_interact_engine_slot.collision_layer = 16 if is_hood_open else 0
		_engine_slot_shape.disabled = not is_hood_open

	_sync_upgrade_slot_states()
	_update_engine_bay_animation(delta)
	_update_mirrors(delta)

	# Steering wheel & cockpit head look (+Z rotates top of wheel left when steer_angle > 0)
	_steering_wheel.rotation.z = lerpf(_steering_wheel.rotation.z, _steer_angle * 2.4, clampf(delta * 22.0, 0.0, 1.0))
	if (is_occupied or is_passenger_occupied) and not use_third_person:
		_cockpit_camera.rotation = Vector3(_cockpit_pitch, _cockpit_yaw, 0.0)
	if _charm_pivot != null and _charm_pivot.visible:
		var spd_norm: float = clampf(linear_velocity.length() / 11.0, 0.0, 1.0)
		var idle_breeze: float = sin(float(Time.get_ticks_msec()) * 0.0028) * 0.04
		var target_sway: float = clampf(-_steer_angle * spd_norm * 0.55 + idle_breeze, -0.45, 0.45)
		_charm_pivot.rotation.z = lerpf(_charm_pivot.rotation.z, target_sway, clampf(delta * 5.2, 0.0, 1.0))
	if _dice_pivot != null and _dice_pivot.visible:
		var d_spd_norm: float = clampf(linear_velocity.length() / 11.0, 0.0, 1.0)
		var d_breeze: float = sin(float(Time.get_ticks_msec()) * 0.0033 + 1.1) * 0.05
		var d_sway_z: float = clampf(-_steer_angle * d_spd_norm * 0.68 + d_breeze, -0.52, 0.52)
		_dice_pivot.rotation.z = lerpf(_dice_pivot.rotation.z, d_sway_z, clampf(delta * 4.8, 0.0, 1.0))
	_update_air_freshener(delta)

	# Physical 3D analog dashboard compass needle always points True North (-Z)
	if _compass_needle != null:
		_compass_needle.rotation.y = -global_rotation.y

	# Real-time analog dashboard instrument cluster needles, LCD & pilot lamps
	if _dashboard_cluster != null:
		_dashboard_cluster.call(
			"update_gauges",
			linear_velocity.length() * 3.6,
			engine_rpm,
			fuel / maxf(max_fuel, 1.0),
			engine_heat,
			engine_condition,
			current_gear_label,
			trip_odometer_km,
			headlights_on,
			hazards_on and _hazard_lit,
			is_occupied,
			delta,
			headlight_mode == 2,
			parking_brake_engaged
		)

	# Windshield wipers animation (~120° full arc)
	if _wiper_l != null and _wiper_r != null:
		if wipers_on:
			_wiper_phase += delta * 4.4
			var s: float = sin(_wiper_phase)
			var cur_dir: int = 1 if cos(_wiper_phase) >= 0.0 else -1
			if cur_dir != _wiper_sfx_dir:
				_wiper_sfx_dir = cur_dir
				if is_occupied:
					AudioManager.play_sfx("wiper", -14.0, 0.96 if cur_dir > 0 else 1.04)
			var angle_z: float = WIPER_PARK_RAD + (s * 0.5 + 0.5) * WIPER_SWEEP_RAD
			_wiper_l.rotation.z = lerpf(_wiper_l.rotation.z, angle_z, clampf(delta * 20.0, 0.0, 1.0))
			_wiper_r.rotation.z = lerpf(_wiper_r.rotation.z, angle_z, clampf(delta * 20.0, 0.0, 1.0))
		else:
			_wiper_l.rotation.z = lerpf(_wiper_l.rotation.z, WIPER_PARK_RAD, clampf(delta * 8.0, 0.0, 1.0))
			_wiper_r.rotation.z = lerpf(_wiper_r.rotation.z, WIPER_PARK_RAD, clampf(delta * 8.0, 0.0, 1.0))

	if headlights_on:
		_update_headlight_intensity()

	# Smooth hill-aware 3rd-person chase camera locked strictly to interpolated car position (zero jitter)
	var interp_xform: Transform3D = get_global_transform_interpolated()
	_chase_pivot.global_position = interp_xform.origin + Vector3(0.0, 1.35, 0.0)
	var car_euler: Vector3 = interp_xform.basis.get_euler()
	var desired_yaw: float = car_euler.y + _chase_yaw_offset
	if is_occupied and use_third_person and linear_velocity.length() > 1.5:
		_chase_yaw_offset = lerpf(_chase_yaw_offset, 0.0, clampf(delta * 1.4, 0.0, 1.0))
	_chase_pivot.rotation.y = lerp_angle(_chase_pivot.rotation.y, desired_yaw, clampf(delta * 6.5, 0.0, 1.0))
	var desired_pitch: float = clampf(car_euler.x * 0.55, -0.22, 0.18)
	_chase_pivot.rotation.x = lerpf(_chase_pivot.rotation.x, desired_pitch, clampf(delta * 4.5, 0.0, 1.0))

	# Distinct rear taillights (dim warm red with headlights) vs brake lights (bright red + rear bounce)
	var fwd_spd_bl: float = linear_velocity.dot(-global_basis.z)
	var pedal_brake: bool = is_occupied and not GameState.is_map_editor_active and (
		(Input.is_action_pressed("move_backward") and fwd_spd_bl > 0.35)
		or (Input.is_action_pressed("move_forward") and fwd_spd_bl < -0.35)
		or Input.is_action_pressed("jump_handbrake")
	)
	var braking: bool = pedal_brake or _is_braking_lights
	if _taillight_mat != null:
		if braking:
			_taillight_mat.emission = Color(1.0, 0.10, 0.06)
			_taillight_mat.emission_energy_multiplier = 6.2
		elif headlights_on:
			_taillight_mat.emission = Color(1.0, 0.18, 0.12)
			_taillight_mat.emission_energy_multiplier = 0.85
		else:
			_taillight_mat.emission = Color(1.0, 0.18, 0.12)
			_taillight_mat.emission_energy_multiplier = 0.12
	if _brake_bounce_light != null:
		_brake_bounce_light.light_energy = 0.0
	var rear_energy: float = 2.4 if braking else (0.32 if headlights_on else 0.0)
	if _brake_spot_l != null:
		_brake_spot_l.light_energy = rear_energy
	if _brake_spot_r != null:
		_brake_spot_r.light_energy = rear_energy

	# Flashing hazard blinkers (keep blinking even outside car while repairing under hood!)
	if _amber_mat != null:
		if hazards_on:
			_hazard_timer += delta
			if _hazard_timer >= 0.48:
				_hazard_timer = 0.0
				_hazard_lit = not _hazard_lit
				if is_occupied:
					AudioManager.play_sfx("blinker", -15.0, 1.08 if _hazard_lit else 0.90)
			_amber_mat.emission_energy_multiplier = 3.8 if _hazard_lit else 0.12
		else:
			_hazard_lit = false
			_hazard_timer = 0.0
			_amber_mat.emission_energy_multiplier = 0.12

	# Thermal steam wisps, radiator fan hum & stream sizzle feedback
	_update_thermal_vfx_and_audio(delta)

	# Throttled telemetry push to HUD (only active / occupied vehicle pushes)
	if is_occupied or (not GameState.is_driving and GameState.get_active_vehicle() == self):
		_telemetry_timer += delta
		if _telemetry_timer >= 0.05:
			_telemetry_timer = 0.0
			push_telemetry_now()


func get_hud_telemetry() -> Dictionary:
	var load_info: Vector2 = _get_trunk_stats()
	return {
		"speed_kmh": absf(linear_velocity.dot(-global_basis.z)) * 3.6,
		"fuel": fuel,
		"max_fuel": max_fuel,
		"engine_condition": engine_condition,
		"engine_temp": engine_heat,
		"trunk_cargo_count": int(load_info.x),
		"trunk_weight_kg": load_info.y,
		"headlights_on": headlights_on,
		"headlight_mode": headlight_mode,
		"handbrake_on": handbrake_on,
		"gear_label": current_gear_label,
		"drive_mode": get_drive_type_label(),
		"engine_rpm": engine_rpm,
		"heading_deg": get_compass_heading_deg(),
		"cardinal": get_compass_cardinal(),
		"trip_km": trip_odometer_km
	}


func push_telemetry_now() -> void:
	var t: Dictionary = get_hud_telemetry()
	GameState.vehicle_telemetry_updated.emit(
		float(t["speed_kmh"]),
		float(t["fuel"]),
		float(t["max_fuel"]),
		float(t["engine_condition"]),
		float(t["engine_temp"]),
		int(t["trunk_cargo_count"]),
		float(t["trunk_weight_kg"]),
		bool(t["headlights_on"]),
		bool(t["handbrake_on"]),
		str(t["gear_label"]),
		str(t["drive_mode"]),
		float(t["engine_rpm"])
	)
	GameState.navigation_updated.emit(float(t["heading_deg"]), str(t["cardinal"]), float(t["trip_km"]))


func _physics_process(delta: float) -> void:
	if _shock_cooldown > 0.0:
		_shock_cooldown = maxf(0.0, _shock_cooldown - delta)
	if _empty_fuel_toast_cooldown > 0.0:
		_empty_fuel_toast_cooldown = maxf(0.0, _empty_fuel_toast_cooldown - delta)
	if _flip_toast_cooldown > 0.0:
		_flip_toast_cooldown = maxf(0.0, _flip_toast_cooldown - delta)
	if _push_release_timer > 0.0:
		_push_release_timer = maxf(0.0, _push_release_timer - delta)
	if _push_hint_cooldown > 0.0:
		_push_hint_cooldown = maxf(0.0, _push_hint_cooldown - delta)
	if _push_sfx_cooldown > 0.0:
		_push_sfx_cooldown = maxf(0.0, _push_sfx_cooldown - delta)
	if _pbrake_warn_cd > 0.0:
		_pbrake_warn_cd = maxf(0.0, _pbrake_warn_cd - delta)
	if _offroad_hint_cd > 0.0:
		_offroad_hint_cd = maxf(0.0, _offroad_hint_cd - delta)

	if is_occupied and global_position.y < -0.5 and _offroad_hint_cd <= 0.0:
		GameState.show_toast("Car went off the road! Press [Backspace] to recover to the nearest road.")
		_offroad_hint_cd = 5.0

	# Flip recovery hint (keeps crashes funny, never soft-locking)
	if is_occupied and global_basis.y.y < 0.35 and linear_velocity.length() < 2.5 and _flip_toast_cooldown <= 0.0:
		GameState.show_toast("Car flipped! Press [R] to upright")
		_flip_toast_cooldown = 4.0

	# Process trunk cargo settling / locking
	_update_trunk_cargo(delta)

	# Read driving inputs
	var throttle_input: float = 0.0
	var brake_input: float = 0.0
	var steer_input: float = 0.0
	var raw_fwd_in: float = 0.0
	var raw_back_in: float = 0.0

	if is_occupied and not GameState.is_map_editor_active:
		var fwd_in: float = Input.get_action_strength("move_forward")
		var back_in: float = Input.get_action_strength("move_backward")
		raw_fwd_in = fwd_in
		raw_back_in = back_in
		steer_input = Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
		handbrake_on = parking_brake_engaged or handbrake_key_held or Input.is_action_pressed("jump_handbrake")
		if parking_brake_engaged and absf(Input.get_action_strength("move_forward") - Input.get_action_strength("move_backward")) > 0.25 and _pbrake_warn_cd <= 0.0:
			GameState.show_toast("Handbrake is ON! Look at the center console lever and [Left Click] to release.")
			_pbrake_warn_cd = 3.2

		var forward_speed_est: float = linear_velocity.dot(-global_basis.z)
		if fwd_in > 0.05:
			if forward_speed_est < -0.6:
				brake_input = fwd_in
			else:
				throttle_input = fwd_in
		elif back_in > 0.05:
			if forward_speed_est > 0.8:
				brake_input = back_in
			else:
				throttle_input = -back_in
	elif remote_driver_peer_id > 0:
		var rem_raw: float = clampf(float(_remote_drive_input.get("throttle", 0.0)), -1.0, 1.0)
		steer_input = clampf(float(_remote_drive_input.get("steer", 0.0)), -1.0, 1.0)
		handbrake_on = bool(_remote_drive_input.get("handbrake", false))
		var fwd_est_r: float = linear_velocity.dot(-global_basis.z)
		if rem_raw > 0.05:
			if fwd_est_r < -0.6:
				brake_input = rem_raw
			else:
				throttle_input = rem_raw
		elif rem_raw < -0.05:
			if fwd_est_r > 0.8:
				brake_input = -rem_raw
			else:
				throttle_input = rem_raw
	else:
		if _is_being_pushed:
			steer_input = _push_steer_input
			handbrake_on = parking_brake_engaged or _push_brake_input
		else:
			handbrake_on = parking_brake_engaged

	var car_speed: float = linear_velocity.length()
	var speed_steer_factor: float = clampf(1.0 - (car_speed / 38.0), 0.38, 1.0)
	var buzz_wobble: float = 0.0
	if is_occupied and GameState.buzz_level > 0.22 and car_speed > 2.5:
		buzz_wobble = sin(float(Time.get_ticks_msec()) * 0.0022) * 0.14 * GameState.buzz_level
	var drowsy_drift: float = 0.0
	if is_occupied and GameState.fatigue_level > 0.62 and car_speed > 3.0:
		var df: float = clampf((GameState.fatigue_level - 0.62) / 0.38, 0.0, 1.0)
		drowsy_drift = sin(float(Time.get_ticks_msec()) * 0.00085) * 0.18 * df
	var target_steer: float = clampf(steer_input * max_steer_angle * speed_steer_factor + buzz_wobble + drowsy_drift, -max_steer_angle, max_steer_angle)
	var steer_rate: float = 6.8 if absf(steer_input) > 0.05 else 10.0
	_steer_angle = lerpf(_steer_angle, target_steer, clampf(delta * steer_rate, 0.0, 1.0))

	# Fuel consumption
	var effective_throttle: float = throttle_input
	if absf(throttle_input) > 0.05 and fuel <= 0.0:
		effective_throttle = 0.0
		if is_occupied and _empty_fuel_toast_cooldown <= 0.0:
			GameState.show_toast("Out of gas! Fill up at a station or use your jerrycan.")
			_empty_fuel_toast_cooldown = 4.0
	if engine_overheat_stalled:
		effective_throttle = 0.0

	# Animated 3D gas & brake pedals driven by live input (positive X pushes pad forward -Z & down -Y)
	var want_gas: float = clampf(raw_fwd_in, 0.0, 1.0) if is_occupied else (clampf(effective_throttle, 0.0, 1.0) if remote_driver_peer_id > 0 else 0.0)
	var want_brk: float = clampf(maxf(brake_input, raw_back_in), 0.0, 1.0) if is_occupied else (clampf(brake_input, 0.0, 1.0) if remote_driver_peer_id > 0 else 0.0)
	pedal_gas_amount = lerpf(pedal_gas_amount, want_gas, clampf(delta * 16.0, 0.0, 1.0))
	pedal_brake_amount = lerpf(pedal_brake_amount, want_brk, clampf(delta * 18.0, 0.0, 1.0))
	if _gas_pedal_pivot != null:
		_gas_pedal_pivot.rotation.x = lerpf(GAS_PEDAL_REST_ROT_X, GAS_PEDAL_PRESS_ROT_X, pedal_gas_amount)
	if _brake_pedal_pivot != null:
		_brake_pedal_pivot.rotation.x = lerpf(BRAKE_PEDAL_REST_ROT_X, BRAKE_PEDAL_PRESS_ROT_X, pedal_brake_amount)

	# Noticeable road-trip fuel consumption (idle + RPM/throttle load + speed drag)
	if is_occupied and (not engine_overheat_stalled) and fuel > 0.0:
		var rpm_load: float = clampf((engine_rpm - idle_rpm) / 4500.0, 0.0, 1.2)
		var burn_rate: float = (0.0085 + absf(effective_throttle) * (0.052 + rpm_load * 0.038) + (car_speed * 0.00145)) * fuel_economy_multiplier
		fuel = maxf(0.0, fuel - burn_rate * delta)

	# Realistic distance-based wear & cozy thermal simulation
	if is_occupied and car_speed > 0.5:
		var step_dist: float = car_speed * delta
		trip_odometer_km += step_dist / 1000.0
		GameState.trip_odometer_km = trip_odometer_km
		engine_condition = maxf(0.0, engine_condition - step_dist * 0.00045 * wear_rate_multiplier)
		if engine_condition < 35.0 and not _condition_warned:
			_condition_warned = true
			GameState.show_toast("Engine needs maintenance (low condition).")

	var thermal_fwd: Vector3 = -global_basis.z
	_update_engine_thermal(delta, car_speed, effective_throttle, thermal_fwd)
	if engine_overheat_stalled:
		effective_throttle = 0.0

	# Explicit aerodynamic drag (natural cruising & hill balance)
	if car_speed > 0.2:
		var drag_force: Vector3 = -linear_velocity * car_speed * 0.24
		apply_central_force(drag_force)

	# Pass 1: Raycast suspension, compressions & normal loads
	var up_dir: Vector3 = global_basis.y
	var forward_dir: Vector3 = -global_basis.z
	var forward_speed: float = linear_velocity.dot(forward_dir)
	var grounded_count: int = 0
	var any_on_dirt: bool = false
	var cur_mud_wheels: int = 0
	var cur_water_wheels: int = 0
	var cur_sand_wheels: int = 0
	var cur_wash_wheels: int = 0
	var tires_lv: int = int(upgrade_levels.get("tires", 1))
	var susp_lv: int = int(upgrade_levels.get("suspension", 1))
	var max_slip: float = 0.0
	last_max_slip_angle = 0.0
	last_max_slip_ratio = 0.0
	last_friction_circle_clamped = false

	# 4-speed automatic transmission (RPM-based shifting with hysteresis & upshift torque breath)
	if _shift_timer > 0.0:
		_shift_timer = maxf(0.0, _shift_timer - delta)
	if _shift_cooldown > 0.0:
		_shift_cooldown = maxf(0.0, _shift_cooldown - delta)
	_update_automatic_gearbox(forward_speed, effective_throttle)

	# Drivetrain torque distribution (RWD / FWD / AWD)
	var front_split: float = 0.0
	var rear_split: float = 1.0
	match drive_type:
		DriveType.FWD:
			front_split = 1.0
			rear_split = 0.0
		DriveType.AWD:
			front_split = 0.45
			rear_split = 0.55
		_:
			front_split = 0.0
			rear_split = 1.0
	var wheel_grounded: Array[bool] = [false, false, false, false]
	var wheel_comp: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var wheel_load: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var wheel_hit_normal: Array[Vector3] = [up_dir, up_dir, up_dir, up_dir]
	var wheel_ray_origin: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var wheel_susp_len: Array[float] = [rest_length, rest_length, rest_length, rest_length]

	for i: int in range(_wheel_rays.size()):
		var ray: RayCast3D = _wheel_rays[i]
		var ray_origin: Vector3 = ray.global_position
		wheel_ray_origin[i] = ray_origin

		if ray.is_colliding():
			grounded_count += 1
			wheel_grounded[i] = true
			var hit_pos: Vector3 = ray.get_collision_point()
			var hit_normal: Vector3 = ray.get_collision_normal().normalized()
			wheel_hit_normal[i] = hit_normal

			var raw_dist: float = ray_origin.distance_to(hit_pos)
			var susp_len: float = clampf(raw_dist - wheel_radius, 0.0, rest_length)
			wheel_susp_len[i] = susp_len
			var compression: float = rest_length - susp_len
			wheel_comp[i] = compression

			# Apply suspension at stable mount point along blended road/chassis normal
			var susp_pos: Vector3 = ray_origin - global_position
			var point_vel: Vector3 = linear_velocity + angular_velocity.cross(susp_pos)
			var susp_dir: Vector3 = (hit_normal * 0.65 + up_dir * 0.35).normalized()
			var vel_up: float = point_vel.dot(susp_dir)

			var spring_f: float = spring_stiffness * compression
			var active_damping: float = bump_damping if vel_up < 0.0 else rebound_damping
			var damper_f: float = active_damping * vel_up
			var total_susp_f: float = clampf(spring_f - damper_f, 0.0, max_suspension_force)
			wheel_load[i] = maxf(0.0, total_susp_f)
			apply_force(susp_dir * total_susp_f, susp_pos)

	# Anti-roll bars (front FL<->FR, rear RL<->RR) keep the wagon planted in curves
	_apply_anti_roll(0, 1, wheel_grounded, wheel_comp, wheel_ray_origin, up_dir)
	_apply_anti_roll(2, 3, wheel_grounded, wheel_comp, wheel_ray_origin, up_dir)

	# Suspension bump/landing thump SFX
	if _susp_thump_cd > 0.0:
		_susp_thump_cd = maxf(0.0, _susp_thump_cd - delta)
	var max_susp_impact: float = 0.0
	for si: int in range(4):
		var comp_delta: float = wheel_comp[si] - _prev_wheel_comp[si]
		if (not _prev_wheel_grounded[si]) and wheel_grounded[si] and absf(linear_velocity.y) > 1.2:
			max_susp_impact = maxf(max_susp_impact, clampf(absf(linear_velocity.y) * 0.25, 0.25, 1.0))
		elif wheel_grounded[si] and comp_delta > 0.115 and car_speed > 4.0:
			max_susp_impact = maxf(max_susp_impact, clampf(comp_delta * 3.8, 0.2, 0.9))
		_prev_wheel_comp[si] = wheel_comp[si]
		_prev_wheel_grounded[si] = wheel_grounded[si]
	if is_occupied and max_susp_impact > 0.0 and _susp_thump_cd <= 0.0:
		AudioManager.play_sfx("suspension_thump", clampf(-16.0 + max_susp_impact * 10.0, -18.0, -6.0), randf_range(0.86, 1.12))
		_susp_thump_cd = 0.18

	# Occasional comedic engine sputter when heavily worn (< 55%) — never bricks the car
	if _sputter_timer > 0.0:
		_sputter_timer = maxf(0.0, _sputter_timer - delta)
	if is_occupied and engine_condition < 55.0 and forward_speed > 3.0:
		_sputter_cooldown -= delta
		if _sputter_cooldown <= 0.0:
			_sputter_cooldown = randf_range(10.0, 17.0)
			_sputter_timer = 0.45
			AudioManager.play_sfx("sputter", -6.5, randf_range(0.92, 1.08))
			GameState.show_toast("Engine sputtered! Pop the hood and patch it with your toolbox.")

	# Active gear ratio & torque-curve drive force (two-way engine<->wheel loop)
	var active_gear_ratio: float = reverse_gear_ratio if current_gear_label == "R" else gear_ratios[clampi(current_gear - 1, 0, gear_ratios.size() - 1)]
	var eng_torque: float = _sample_engine_torque(engine_rpm)
	if _shift_timer > 0.0:
		eng_torque *= 0.55
	if _sputter_timer > 0.0:
		eng_torque *= 0.48
	if effective_throttle > 0.0 and forward_speed >= max_forward_speed:
		eng_torque = 0.0
	elif effective_throttle < 0.0 and forward_speed <= -max_reverse_speed:
		eng_torque = 0.0
	var total_wheel_drive_force: float = (eng_torque * active_gear_ratio * final_drive_ratio * drivetrain_efficiency) / wheel_radius
	var max_wheel_omega: float = (redline_rpm / maxf(active_gear_ratio * final_drive_ratio, 1.0)) * (TAU / 60.0)

	# Pass 2: Slip-angle Pacejka-lite tire model + combined friction circle + per-wheel omega
	var driven_omega_sum: float = 0.0
	var driven_weight_sum: float = 0.0
	for i: int in range(_wheel_rays.size()):
		var ray: RayCast3D = _wheel_rays[i]
		var pivot: Node3D = _wheel_pivots[i]
		var spin_mesh: Node3D = _wheel_meshes[i]
		var is_front: bool = _is_front_wheel[i]
		var wheel_local_x: float = ray.position.x
		var wheel_local_z: float = ray.position.z
		var axle_share: float = (front_split if is_front else rear_split) * 0.5

		if wheel_grounded[i]:
			var normal_load: float = maxf(wheel_load[i], mass * 1.4)

			# Surface grip: asphalt vs dirt vs mud bog vs water ford
			var surface_mu: float = 1.0
			var surface_roll_drag: float = 1.35
			var wheel_on_dirt: bool = false
			var wheel_in_mud: bool = false
			var hit_col: Object = ray.get_collider()
			if hit_col is Node:
				var hit_node: Node = hit_col as Node
				if hit_node.is_in_group("surface_mud"):
					cur_mud_wheels += 1
					wheel_on_dirt = true
					wheel_in_mud = true
					any_on_dirt = true
					var spec_mg: float = car_spec.mud_grip_mult if car_spec != null else 1.0
					var spec_md: float = car_spec.mud_drag_mult if car_spec != null else 1.0
					surface_mu = (0.34 + (0.16 if tires_lv >= 2 else 0.0) + dirt_mu_bonus * 0.5 + (0.18 if drive_type == DriveType.AWD else 0.0)) * spec_mg
					surface_roll_drag = 34.0 * spec_md * (0.68 if drive_type == DriveType.AWD else 1.0) * (0.82 if susp_lv >= 2 else 1.0)
				elif hit_node.is_in_group("surface_water_ford"):
					cur_water_wheels += 1
					surface_mu = 0.62 + (0.08 if tires_lv >= 2 else 0.0) + (0.08 if drive_type == DriveType.AWD else 0.0)
					surface_roll_drag = 14.0
				elif hit_node.is_in_group("surface_sand"):
					cur_sand_wheels += 1
					wheel_on_dirt = true
					any_on_dirt = true
					surface_mu = 0.44 + (0.12 if tires_lv >= 2 else 0.0) + (0.14 if drive_type == DriveType.AWD else 0.0)
					surface_roll_drag = 22.0 * (0.72 if drive_type == DriveType.AWD else 1.0)
				elif hit_node.is_in_group("surface_washboard"):
					cur_wash_wheels += 1
					surface_mu = 0.72 + (0.08 if susp_lv >= 2 else 0.0)
					surface_roll_drag = 5.5
				elif hit_node.is_in_group("surface_dirt"):
					surface_mu = 0.68 + dirt_mu_bonus
					surface_roll_drag = 9.5
					wheel_on_dirt = true
					any_on_dirt = true
			if GameState.weather_mode == "rain" or GameState.weather_mode == "storm":
				if wheel_on_dirt:
					surface_mu = maxf(0.46, surface_mu - (0.16 if GameState.weather_mode == "storm" else 0.12))
				else:
					surface_mu *= (0.80 if GameState.weather_mode == "storm" else 0.86)

			# Guaranteed BELOW-CoM tire lever arms so squat, brake dive & outward roll can NEVER invert
			var long_force_pos: Vector3 = (global_transform * Vector3(wheel_local_x, center_of_mass.y - 0.34, wheel_local_z)) - global_position
			var lat_force_pos: Vector3 = (global_transform * Vector3(wheel_local_x, center_of_mass.y - 0.24, wheel_local_z)) - global_position
			var point_vel: Vector3 = linear_velocity + angular_velocity.cross(lat_force_pos)

			var wheel_basis: Basis = global_basis
			if is_front:
				wheel_basis = wheel_basis.rotated(up_dir, _steer_angle)
			var wheel_fwd: Vector3 = -wheel_basis.z
			var wheel_right: Vector3 = wheel_basis.x

			var lat_vel: float = point_vel.dot(wheel_right)
			var long_vel: float = point_vel.dot(wheel_fwd)

			var mu_lat: float = front_mu_lat if is_front else rear_mu_lat
			var mu_long: float = front_mu_long if is_front else rear_mu_long
			if drive_type == DriveType.AWD and (wheel_on_dirt or GameState.weather_mode == "rain"):
				surface_mu += 0.08
			var max_long_f: float = normal_load * mu_long * surface_mu

			# Longitudinal drive / 62-38 brake bias / engine braking / rolling drag
			var raw_long_f: float = 0.0
			if handbrake_on:
				if not is_front or not is_occupied:
					var hold_mult: float = 11.0 if not is_occupied else 6.8
					raw_long_f = clampf(-long_vel * (mass * 0.25) * hold_mult, -8500.0, 8500.0)
				else:
					raw_long_f = clampf(-long_vel * surface_roll_drag, -1100.0, 1100.0)
			elif brake_input > 0.05:
				var brake_share: float = 0.31 if is_front else 0.19
				var brake_mag: float = brake_force * brake_input * brake_share
				if absf(long_vel) < 1.2:
					raw_long_f = clampf(-long_vel * (mass * 0.25) * 9.0, -brake_mag, brake_mag)
				else:
					raw_long_f = -signf(long_vel) * brake_mag
			elif absf(effective_throttle) > 0.05:
				var dir_mult: float = 1.0 if effective_throttle > 0.0 else 0.72
				if axle_share > 0.0:
					raw_long_f = total_wheel_drive_force * effective_throttle * axle_share * dir_mult
				else:
					raw_long_f = clampf(-long_vel * surface_roll_drag, -1100.0, 1100.0)
			else:
				var eng_brake: float = (-signf(long_vel) * (55.0 * (active_gear_ratio / 2.2)) * axle_share) if (is_occupied and fuel > 0.0 and absf(long_vel) > 1.5 and axle_share > 0.0) else 0.0
				raw_long_f = clampf(-long_vel * surface_roll_drag, -1100.0, 1100.0) + eng_brake

			# Threshold-gated drivetrain character: calm on gentle taps, expressive when pushed hard!
			var drive_ratio: float = clampf(absf(raw_long_f) / maxf(max_long_f, 1.0), 0.0, 1.6)
			var push_factor: float = smoothstep(0.22, 0.44, absf(_steer_angle)) * smoothstep(7.0, 16.0, car_speed)
			if drive_type == DriveType.RWD:
				if is_front:
					mu_lat *= 1.0 + push_factor * 0.06
				else:
					if effective_throttle > 0.25:
						mu_lat *= clampf(1.0 - push_factor * drive_ratio * 0.34, 0.64, 1.0)
			elif drive_type == DriveType.FWD:
				if is_front:
					if effective_throttle > 0.25:
						mu_lat *= clampf(1.0 - push_factor * drive_ratio * 0.40, 0.58, 1.0)
				else:
					if not handbrake_on:
						mu_lat *= 1.0 + push_factor * 0.10
			else:
				# AWD: planted neutral rally traction
				mu_lat *= 1.05
				if effective_throttle > 0.25:
					mu_lat *= clampf(1.0 - push_factor * drive_ratio * 0.10, 0.86, 1.0)

			if handbrake_on and not is_front:
				mu_lat = handbrake_rear_mu_lat
			var max_lat_f: float = normal_load * mu_lat * surface_mu

			# Real slip-angle + Pacejka-lite lateral curve (peaks naturally then eases into a slide)
			var slip_angle: float = atan2(lat_vel, maxf(absf(long_vel), 2.0))
			var low_spd_lat_f: float = clampf(-lat_vel * (mass * 0.25) * 6.5, -max_lat_f, max_lat_f)
			var pacejka_lat_f: float = -sin(pacejka_c * atan(pacejka_b * slip_angle)) * max_lat_f
			var speed_blend: float = clampf((car_speed - 1.8) / 1.4, 0.0, 1.0)
			var raw_lat_f: float = lerpf(low_spd_lat_f, pacejka_lat_f, speed_blend)

			# Friction circle (combined slip budget — understeer/oversteer emerge organically)
			var final_long_f: float = raw_long_f
			var final_lat_f: float = raw_lat_f
			if is_occupied:
				var norm_long: float = raw_long_f / maxf(max_long_f, 1.0)
				var norm_lat: float = raw_lat_f / maxf(max_lat_f, 1.0)
				var combined_norm: float = sqrt(norm_long * norm_long + norm_lat * norm_lat)
				if combined_norm > 1.0:
					last_friction_circle_clamped = true
					var inv_scale: float = 1.0 / combined_norm
					final_long_f *= inv_scale
					final_lat_f *= inv_scale

			apply_force(wheel_right * final_lat_f, lat_force_pos)
			apply_force(wheel_fwd * final_long_f, long_force_pos)

			# Per-wheel angular velocity (wheelspin on excess torque, partial lock on heavy braking)
			var ground_omega: float = long_vel / wheel_radius
			if handbrake_on and (not is_front or not is_occupied):
				_wheel_omega[i] = lerpf(_wheel_omega[i], 0.0, clampf(delta * 16.0, 0.0, 1.0))
			elif axle_share > 0.0 and absf(effective_throttle) > 0.05:
				var excess_f: float = raw_long_f - final_long_f
				var spin_boost: float = (excess_f / maxf(max_long_f, 1.0)) * 22.0 + (final_long_f / maxf(max_long_f, 1.0)) * 2.2
				var target_omega: float = clampf(ground_omega + spin_boost, -max_wheel_omega, max_wheel_omega)
				_wheel_omega[i] = lerpf(_wheel_omega[i], target_omega, clampf(delta * 12.0, 0.0, 1.0))
			elif brake_input > 0.05:
				var lock_factor: float = clampf((absf(raw_long_f) / maxf(max_long_f, 1.0) - 0.85) * 0.75, 0.0, 0.55)
				_wheel_omega[i] = lerpf(_wheel_omega[i], ground_omega * (1.0 - lock_factor), clampf(delta * 14.0, 0.0, 1.0))
			else:
				_wheel_omega[i] = lerpf(_wheel_omega[i], ground_omega, clampf(delta * 14.0, 0.0, 1.0))

			var slip_ratio: float = absf(_wheel_omega[i] * wheel_radius - long_vel) / maxf(absf(long_vel), 3.0)
			if car_speed > 3.0:
				last_max_slip_angle = maxf(last_max_slip_angle, absf(slip_angle))
				last_max_slip_ratio = maxf(last_max_slip_ratio, slip_ratio)
				var lat_skid: float = clampf((absf(slip_angle) - 0.14) / 0.35, 0.0, 1.0)
				var long_skid: float = clampf((slip_ratio - 0.18) / 0.65, 0.0, 1.0)
				max_slip = maxf(max_slip, maxf(lat_skid, long_skid))

			var vis_susp_len: float = maxf(wheel_susp_len[i], 0.16)
			if wheel_in_mud:
				var sink_m: float = 0.045 if susp_lv >= 2 else 0.08
				vis_susp_len = maxf(0.08, vis_susp_len - sink_m)
			pivot.position = Vector3(wheel_local_x, ray.position.y - vis_susp_len, wheel_local_z)
		else:
			if axle_share > 0.0 and absf(effective_throttle) > 0.05:
				var air_omega: float = signf(effective_throttle) * max_wheel_omega * 0.85
				_wheel_omega[i] = lerpf(_wheel_omega[i], air_omega, clampf(delta * 5.0, 0.0, 1.0))
			else:
				_wheel_omega[i] = lerpf(_wheel_omega[i], 0.0, clampf(delta * 1.5, 0.0, 1.0))
			pivot.position = Vector3(wheel_local_x, ray.position.y - rest_length, wheel_local_z)

		if axle_share > 0.0:
			driven_omega_sum += _wheel_omega[i] * axle_share
			driven_weight_sum += axle_share

		_wheel_spin_angles[i] += _wheel_omega[i] * delta
		pivot.rotation.y = _steer_angle if is_front else 0.0
		spin_mesh.rotation.x = -_wheel_spin_angles[i]

	# Two-way engine RPM coupling ("chase the target" from driven wheels)
	var avg_driven_omega: float = (driven_omega_sum / driven_weight_sum) if driven_weight_sum > 0.0 else (forward_speed / wheel_radius)
	var target_rpm: float = idle_rpm
	if engine_overheat_stalled or fuel <= 0.01:
		target_rpm = 0.0
	elif not is_occupied:
		target_rpm = idle_rpm * 0.82
	elif current_gear_label == "N":
		target_rpm = idle_rpm + absf(effective_throttle) * 2600.0
	else:
		var coupled_rpm: float = absf(avg_driven_omega) * (60.0 / TAU) * active_gear_ratio * final_drive_ratio
		var launch_rpm: float = idle_rpm + absf(effective_throttle) * 1450.0
		target_rpm = clampf(maxf(launch_rpm, coupled_rpm), idle_rpm, redline_rpm)
		if _shift_timer > 0.0:
			target_rpm = lerpf(target_rpm, maxf(idle_rpm + 400.0, target_rpm * 0.82), 0.5)
	var rpm_rate: float = 10.5 if target_rpm > engine_rpm else 6.8
	engine_rpm = lerpf(engine_rpm, target_rpm, clampf(delta * rpm_rate, 0.0, 1.0))

	# Grade gravity feel: downhill runaway acceleration (even out of gas!) & natural uphill load
	if grounded_count >= 2 and not handbrake_on:
		var slope_sin: float = forward_dir.y
		if slope_sin < -0.012:
			apply_central_force(forward_dir * (mass * 9.81 * (-slope_sin) * 1.45))
		elif slope_sin > 0.012:
			apply_central_force(-forward_dir * (mass * 9.81 * slope_sin * 0.75))

	# Pack 14B: Mud bog hull drag, stuck recovery, & water ford hydrodynamics
	mud_wheel_count = cur_mud_wheels
	water_wheel_count = cur_water_wheels
	sand_wheel_count = cur_sand_wheels
	washboard_wheel_count = cur_wash_wheels
	is_in_mud = (cur_mud_wheels >= 2)
	is_in_water_ford = (cur_water_wheels >= 2)
	is_in_sand = (cur_sand_wheels >= 2)
	is_on_washboard = (cur_wash_wheels >= 2)

	if _mud_stuck_toast_cd > 0.0:
		_mud_stuck_toast_cd = maxf(0.0, _mud_stuck_toast_cd - delta)
	if _water_sputter_cd > 0.0:
		_water_sputter_cd = maxf(0.0, _water_sputter_cd - delta)
	if _washboard_sfx_cd > 0.0:
		_washboard_sfx_cd = maxf(0.0, _washboard_sfx_cd - delta)
	if _washboard_toast_cd > 0.0:
		_washboard_toast_cd = maxf(0.0, _washboard_toast_cd - delta)

	if sand_wheel_count >= 2 and car_speed > 0.3:
		var sand_visc: float = 115.0 * (0.65 if drive_type == DriveType.AWD else 1.0) * (0.82 if tires_lv >= 2 else 1.0)
		var horiz_sv: Vector3 = Vector3(linear_velocity.x, 0.0, linear_velocity.z)
		apply_central_force(-horiz_sv * sand_visc)

	if is_on_washboard and car_speed > 13.5:
		_washboard_phase += delta * car_speed * 2.4
		var spec_wb: float = car_spec.washboard_mult if car_spec != null else 1.0
		var wf: float = clampf((car_speed - 13.5) / 10.0, 0.0, 1.0) * (0.55 if susp_lv >= 2 else 1.0) * spec_wb
		apply_central_force(up_dir * sin(_washboard_phase) * 3400.0 * wf)
		apply_torque(up_dir * cos(_washboard_phase * 0.65) * 420.0 * wf)
		if is_occupied and _washboard_sfx_cd <= 0.0:
			AudioManager.play_sfx("suspension_thump", clampf(-16.0 + wf * 9.0, -18.0, -7.0), randf_range(0.95, 1.24))
			_washboard_sfx_cd = 0.26
		if is_occupied and _washboard_toast_cd <= 0.0:
			GameState.show_toast("Rough washboard road! Ease off the gas to protect suspension & cargo.")
			_washboard_toast_cd = 12.0
		if is_occupied and wf > 0.55:
			for child_wb: Node in _cargo_anchor.get_children():
				var item_wb: CargoItem = child_wb as CargoItem
				if item_wb != null and item_wb.cargo_type == "fragile":
					item_wb.apply_jolt(delta * 8.0 * wf)

	if mud_wheel_count >= 2 and car_speed > 0.25:
		var spec_mud_d: float = car_spec.mud_drag_mult if car_spec != null else 1.0
		var mud_visc: float = 210.0 * spec_mud_d * (0.58 if drive_type == DriveType.AWD else 1.0) * (0.76 if susp_lv >= 2 else 1.0) * (0.82 if tires_lv >= 2 else 1.0)
		var horiz_mv: Vector3 = Vector3(linear_velocity.x, 0.0, linear_velocity.z)
		apply_central_force(-horiz_mv * mud_visc)

	if is_in_mud:
		_mud_leave_timer = 0.0
		if is_occupied and absf(effective_throttle) > 0.55 and car_speed < 1.35:
			_mud_stuck_timer += delta
			if _mud_stuck_timer >= 3.2 and _mud_stuck_toast_cd <= 0.0:
				_mud_stuck_toast_cd = 14.0
				_mud_timer_reset_stuck()
				AudioManager.play_sfx("sputter", -7.5, 0.85)
				GameState.show_toast("Bogged down in mud! Switch to AWD [V], rock steering [A/D], or get out and push!")
				if not _mud_bog_counted:
					_mud_bog_counted = true
					GameState.expedition_stuck_count += 1
		else:
			_mud_stuck_timer = maxf(0.0, _mud_stuck_timer - delta * 1.5)
	else:
		_mud_stuck_timer = 0.0
		_mud_leave_timer += delta
		if _mud_leave_timer > 4.0:
			_mud_bog_counted = false

	if is_in_water_ford:
		if car_speed > 0.6:
			var horiz_wv: Vector3 = Vector3(linear_velocity.x, 0.0, linear_velocity.z)
			apply_central_force(-horiz_wv * car_speed * 2.25)
		if not _was_in_water_for_cool and engine_heat > 98.0 and _sizzle_cd <= 0.0:
			_sizzle_cd = 6.0
			_steam_burst_timer = 1.6
			if _sizzle_player != null:
				_sizzle_player.play()
			if is_occupied:
				GameState.show_toast("*TSSSS!* Cool stream water is rapidly cooling the engine!")
		if is_occupied and car_speed > (7.8 + (car_spec.stream_clearance_bonus * 12.0 if car_spec != null else 0.0)) and _water_sputter_cd <= 0.0:
			_sputter_timer = maxf(_sputter_timer, 1.15)
			_water_sputter_cd = 5.0
			engine_heat = minf(108.0, engine_heat + 3.5)
			engine_temp = engine_heat
			engine_condition = maxf(10.0, engine_condition - 1.5)
			AudioManager.play_sfx("sputter", -5.5, randf_range(0.84, 0.96))
			GameState.show_toast("Slow down in water crossings — engine sputtering!")
		elif car_speed <= 7.8:
			engine_heat = maxf(42.0, engine_heat - delta * 10.0)
			engine_temp = engine_heat
			if car_speed > 0.4 and car_speed <= 6.2:
				dirt_level = maxf(0.0, dirt_level - delta * 0.065)
	_was_in_water_for_cool = is_in_water_ford

	var now_in_hazard: bool = is_in_mud or is_in_water_ford
	if _was_in_mud_or_water and not now_in_hazard:
		GameState.car_dirt_level = dirt_level
		_apply_dirt_shader()
	_was_in_mud_or_water = now_in_hazard

	if _mud_splash_particles != null:
		_mud_splash_particles.emitting = (mud_wheel_count > 0 and (car_speed > 1.0 or last_max_slip_ratio > 0.22))
	if _water_splash_particles != null:
		_water_splash_particles.emitting = (water_wheel_count > 0 and car_speed > 1.2)

	# Dynamic coastal mud & rain grime accumulation (cleaned off at Cove Car Wash!)
	if grounded_count >= 2 and car_speed > 1.0:
		var step_m: float = car_speed * delta
		var dirt_rate: float = 0.00025
		if mud_wheel_count > 0:
			dirt_rate = 0.032
		elif sand_wheel_count > 0:
			dirt_rate = 0.014
		elif any_on_dirt:
			dirt_rate = 0.0045
		elif GameState.weather_mode == "storm":
			dirt_rate = 0.0022
		elif GameState.weather_mode == "rain":
			dirt_rate = 0.0014
		if not (is_in_water_ford and car_speed <= 6.2):
			dirt_level = clampf(dirt_level + step_m * dirt_rate, 0.0, 1.0)
		_dirt_sync_timer += delta
		if _dirt_sync_timer >= 0.45:
			_dirt_sync_timer = 0.0
			GameState.car_dirt_level = dirt_level
			_apply_dirt_shader()

	# Light sim-cade anti-spin yaw assist (keeps slides smooth and controllable)
	if grounded_count >= 2 and car_speed > 4.0 and not handbrake_on:
		var yaw_rate: float = angular_velocity.dot(up_dir)
		if absf(yaw_rate) > 1.65:
			apply_torque(-up_dir * yaw_rate * 185.0)

	# Extra rock-solid parking brake when empty (handbrake locks on any slope; released rolls on real hills!)
	_last_grounded_count = grounded_count
	if not is_occupied and grounded_count >= 2 and (parking_brake_engaged or (not _is_being_pushed and _push_release_timer <= 0.0 and linear_velocity.length() < 0.25 and absf(global_basis.z.y) < 0.04)):
		linear_velocity = linear_velocity.lerp(Vector3(0.0, linear_velocity.y, 0.0), clampf(delta * 8.0, 0.0, 1.0))
		angular_velocity = angular_velocity.lerp(Vector3.ZERO, clampf(delta * 6.0, 0.0, 1.0))

	# Automatic anti-submerge rescue so violent crashes can never trap the chassis below asphalt
	var floor_space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var floor_q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0.0, 2.6, 0.0),
		global_position + Vector3(0.0, -0.35, 0.0),
		1
	)
	floor_q.exclude = [get_rid()]
	var floor_hit: Dictionary = floor_space.intersect_ray(floor_q)
	if not floor_hit.is_empty():
		var hit_y: float = (floor_hit["position"] as Vector3).y
		if hit_y > global_position.y + 0.10 and hit_y < global_position.y + 2.35:
			global_position.y = hit_y + 0.44
			linear_velocity.y = maxf(0.0, linear_velocity.y)
			angular_velocity *= 0.45
			reset_physics_interpolation()

	# Heavy impact wear & fragile cargo shock detection
	var delta_v: float = (linear_velocity - _prev_linear_velocity).length()
	if delta_v > 10.5:
		engine_condition = maxf(0.0, engine_condition - (delta_v - 9.0) * 1.6)
		AudioManager.play_sfx("bump", -5.0, 0.92)
	if delta_v > 6.5 and _shock_cooldown <= 0.0:
		AudioManager.play_sfx("bump", -11.0, 1.05)
		var damaged_any: bool = false
		var damage_amount: float = (delta_v - 5.2) * 7.5
		for child: Node in _cargo_anchor.get_children():
			var item: CargoItem = child as CargoItem
			if item != null and item.cargo_type == "fragile":
				item.apply_jolt(damage_amount)
				damaged_any = true
		if damaged_any:
			GameState.show_toast("Watch it! Fragile cargo rattled!")
			_shock_cooldown = 0.85

	_prev_linear_velocity = linear_velocity
	if is_occupied or GameState.get_active_vehicle() == self:
		AudioManager.update_vehicle_audio(
			is_occupied,
			absf(forward_speed) * 3.6,
			effective_throttle,
			current_gear,
			max_slip,
			any_on_dirt,
			engine_rpm,
			redline_rpm,
			engine_condition,
			GameState.weather_mode == "rain" or GameState.weather_mode == "storm" or water_wheel_count > 0,
			fuel > 0.0,
			exhaust_level
		)


func get_drive_type_label() -> String:
	match drive_type:
		DriveType.FWD:
			return "FWD"
		DriveType.AWD:
			return "AWD"
		_:
			return "RWD"


func cycle_drive_type() -> void:
	match drive_type:
		DriveType.RWD:
			drive_type = DriveType.FWD
			GameState.show_toast("Drivetrain: FWD (Front-wheel drive — pulls wide on gas)")
		DriveType.FWD:
			drive_type = DriveType.AWD
			GameState.show_toast("Drivetrain: AWD (4x4 — balanced rally grip)")
		DriveType.AWD:
			drive_type = DriveType.RWD
			GameState.show_toast("Drivetrain: RWD (Rear-wheel drive — tail swings on gas)")


func _sample_engine_torque(rpm: float) -> float:
	var curve: Array = []
	if int(upgrade_levels.get("engine", 1)) >= 2:
		curve = [
			Vector2(850.0, 0.68),
			Vector2(1800.0, 0.85),
			Vector2(3000.0, 0.97),
			Vector2(4300.0, 1.00),
			Vector2(5400.0, 0.96),
			Vector2(6100.0, 0.84),
			Vector2(6400.0, 0.56),
			Vector2(6700.0, 0.15)
		]
	else:
		curve = [
			Vector2(850.0, 0.66),
			Vector2(1600.0, 0.82),
			Vector2(2600.0, 0.94),
			Vector2(3800.0, 1.00),
			Vector2(4800.0, 0.93),
			Vector2(5600.0, 0.78),
			Vector2(6000.0, 0.52),
			Vector2(6300.0, 0.15)
		]

	var first: Vector2 = curve[0] as Vector2
	if rpm <= first.x:
		var factor_low: float = first.y
		var wear_low: float = lerpf(0.78, 1.0, clampf(engine_condition / 20.0, 0.0, 1.0)) if engine_condition < 20.0 else 1.0
		var heat_low: float = lerpf(1.0, 0.72, clampf((engine_heat - TEMP_WARNING_C) / 15.0, 0.0, 1.0))
		return peak_engine_torque * factor_low * wear_low * heat_low

	var factor: float = (curve[curve.size() - 1] as Vector2).y
	for i: int in range(curve.size() - 1):
		var a: Vector2 = curve[i] as Vector2
		var b: Vector2 = curve[i + 1] as Vector2
		if rpm <= b.x:
			var t: float = clampf((rpm - a.x) / maxf(b.x - a.x, 1.0), 0.0, 1.0)
			factor = lerpf(a.y, b.y, t)
			break

	var wear_mult: float = lerpf(0.78, 1.0, clampf(engine_condition / 20.0, 0.0, 1.0)) if engine_condition < 20.0 else 1.0
	var heat_mult: float = lerpf(1.0, 0.72, clampf((engine_heat - TEMP_WARNING_C) / 15.0, 0.0, 1.0))
	return peak_engine_torque * factor * wear_mult * heat_mult


func _update_automatic_gearbox(forward_speed: float, effective_throttle: float) -> void:
	if not is_occupied or (handbrake_on and absf(forward_speed) < 0.4):
		current_gear = 1
		current_gear_label = "N"
		return
	if forward_speed < -0.5 or (effective_throttle < -0.05 and forward_speed < 0.5):
		current_gear = 1
		current_gear_label = "R"
		return

	var gear_ratio: float = gear_ratios[clampi(current_gear - 1, 0, gear_ratios.size() - 1)]
	var road_rpm: float = (maxf(0.0, forward_speed) / wheel_radius) * (60.0 / TAU) * gear_ratio * final_drive_ratio
	var throttle_norm: float = clampf(effective_throttle, 0.0, 1.0)

	if _shift_cooldown <= 0.0:
		if current_gear < gear_ratios.size():
			var upshift_rpm: float = lerpf(3650.0, 4750.0, throttle_norm)
			var eval_rpm: float = minf(engine_rpm, road_rpm + 450.0)
			if eval_rpm > upshift_rpm and forward_speed > 5.0:
				current_gear += 1
				_shift_timer = 0.09
				_shift_cooldown = 0.38
				AudioManager.play_sfx("gear_shift", -10.0, 1.0)
		elif current_gear > 1:
			var downshift_rpm: float = lerpf(2100.0, 2850.0, throttle_norm)
			if road_rpm < downshift_rpm:
				current_gear -= 1
				_shift_timer = 0.08
				_shift_cooldown = 0.38

		if _shift_cooldown <= 0.0 and current_gear > 1:
			var downshift_rpm_mid: float = lerpf(2100.0, 2850.0, throttle_norm)
			if road_rpm < downshift_rpm_mid:
				current_gear -= 1
				_shift_timer = 0.08
				_shift_cooldown = 0.38

	current_gear_label = str(current_gear)


func _apply_anti_roll(
	left_idx: int,
	right_idx: int,
	grounded: Array[bool],
	comp: Array[float],
	origins: Array[Vector3],
	up_dir: Vector3
) -> void:
	if not grounded[left_idx] and not grounded[right_idx]:
		return
	var comp_l: float = comp[left_idx] if grounded[left_idx] else 0.0
	var comp_r: float = comp[right_idx] if grounded[right_idx] else 0.0
	var arb: float = clampf((comp_l - comp_r) * anti_roll_stiffness, -3200.0, 3200.0)
	if grounded[left_idx]:
		apply_force(up_dir * arb, origins[left_idx] - global_position)
	if grounded[right_idx]:
		apply_force(-up_dir * arb, origins[right_idx] - global_position)


func _recover_flipped_car() -> void:
	var keep_yaw: float = global_basis.get_euler().y
	global_position = global_position + Vector3(0.0, 0.9, 0.0)
	rotation = Vector3(0.0, keep_yaw, 0.0)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	radio_on = false
	radio_station_id = 0
	AudioManager.reset_radio_off()
	reset_physics_interpolation()
	_chase_pivot.reset_physics_interpolation()
	AudioManager.play_sfx("radio_click", -7.0, 1.1)
	GameState.show_toast("Car uprighted!")


func admin_refill_fuel() -> void:
	fuel = max_fuel
	GameState.car_fuel = fuel
	push_telemetry_now()
	AudioManager.play_sfx("glug", -5.0, 1.02)
	GameState.show_toast("Fuel refilled to 100%% (%.0f L)" % max_fuel)


func admin_repair_engine() -> void:
	engine_condition = 100.0
	_condition_warned = false
	_sputter_timer = 0.0
	engine_heat = minf(engine_heat, 88.0)
	engine_temp = engine_heat
	engine_overheat_stalled = false
	GameState.car_condition = 100.0
	push_telemetry_now()
	AudioManager.play_sfx("wrench", -5.0, 1.05)
	GameState.show_toast("Engine repaired to 100%")


func admin_flip_unstuck() -> void:
	var keep_yaw: float = global_basis.get_euler().y
	global_position = global_position + Vector3(0.0, 1.0, 0.0)
	rotation = Vector3(0.0, keep_yaw, 0.0)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()
	if _chase_pivot != null:
		_chase_pivot.reset_physics_interpolation()
	AudioManager.play_sfx("radio_click", -7.0, 1.1)
	GameState.show_toast("Car flipped & unstuck!")


func _update_trunk_cargo(delta: float) -> void:
	var current_ids: Dictionary = {}
	var force_lock: bool = (not is_trunk_open) or is_occupied or linear_velocity.length() > 0.45

	if _trunk_zone != null:
		_process_cargo_zone(_trunk_zone, force_lock, current_ids, delta, false)
	if _roof_cargo_zone != null and int(upgrade_levels.get("roof_rack", 1)) >= 2:
		_process_cargo_zone(_roof_cargo_zone, is_occupied or linear_velocity.length() > 0.45, current_ids, delta, true)

	# Clean stale timers
	var stale_keys: Array = []
	for key: Variant in _trunk_settle_timers.keys():
		if not current_ids.has(key):
			stale_keys.append(key)
	for key: Variant in stale_keys:
		_trunk_settle_timers.erase(key)


func _process_cargo_zone(zone: Area3D, force_lock: bool, current_ids: Dictionary, delta: float, is_roof: bool) -> void:
	var bodies: Array[Node3D] = zone.get_overlapping_bodies()
	for body: Node3D in bodies:
		if body is RoadGearItem:
			var gear: RoadGearItem = body as RoadGearItem
			if gear.is_held or gear.is_secured_in_trunk:
				continue
			var gid: int = gear.get_instance_id()
			current_ids[gid] = true
			var gtimer: float = float(_trunk_settle_timers.get(gid, 0.0)) + delta
			_trunk_settle_timers[gid] = gtimer
			if force_lock or gtimer >= 0.45:
				gear.secure_to_trunk(_cargo_anchor)
				_trunk_settle_timers.erase(gid)
				GameState.show_toast("Gear stowed in trunk.")
			continue
		var item: CargoItem = body as CargoItem
		if item == null or item.is_held or item.is_delivered or item.is_secured_in_trunk:
			continue
		var iid: int = item.get_instance_id()
		current_ids[iid] = true
		var timer: float = float(_trunk_settle_timers.get(iid, 0.0)) + delta
		_trunk_settle_timers[iid] = timer
		if force_lock or timer >= 0.45:
			item.secure_to_car(_cargo_anchor)
			_trunk_settle_timers.erase(iid)
			_recalculate_cargo_load()
			var cnm_sec: Node = get_tree().root.get_node_or_null("ConvoyNetManager")
			if cnm_sec != null and cnm_sec.has_method("on_local_cargo_secured_in_car"):
				cnm_sec.call("on_local_cargo_secured_in_car", self, item)
			var place_txt: String = "Roof rack" if is_roof else "Trunk"
			GameState.show_toast("Loaded in %s: %s" % [place_txt, item.cargo_name])


func _recalculate_cargo_load() -> void:
	var stats: Vector2 = _get_trunk_stats()
	var total_weight: float = stats.y
	mass = base_mass + total_weight
	var rear_shift: float = clampf(total_weight / 380.0, 0.0, 0.36)
	var roof_count: int = 0
	if _cargo_anchor != null:
		for child: Node in _cargo_anchor.get_children():
			var item: CargoItem = child as CargoItem
			if item != null and item.is_secured_in_trunk and not item.is_delivered and item.position.y > 1.1:
				roof_count += 1
	center_of_mass = Vector3(0.0, 0.16 + float(roof_count) * 0.04, -0.04 + rear_shift)


func _get_trunk_stats() -> Vector2:
	var count: float = 0.0
	var total_weight: float = 0.0
	if _cargo_anchor != null:
		for child: Node in _cargo_anchor.get_children():
			var item: CargoItem = child as CargoItem
			if item != null and item.is_secured_in_trunk and not item.is_delivered:
				count += 1.0
				total_weight += item.weight_kg
	return Vector2(count, total_weight)


func notify_cargo_removed() -> void:
	_recalculate_cargo_load()


func _has_long_trunk_cargo() -> bool:
	if _cargo_anchor == null:
		return false
	for child: Node in _cargo_anchor.get_children():
		var item: CargoItem = child as CargoItem
		if item == null or not item.is_secured_in_trunk or item.is_delivered:
			continue
		if item.position.y >= 1.05:
			continue
		if item.cargo_type == "timber" or item.cargo_type == "surfboard" or item.position.z > 1.98:
			return true
	return false


func can_player_reach_cabin_control(action: String, player_node: Node3D, target_part: Node3D = null) -> bool:
	if not (action in CABIN_CONTROL_ACTIONS):
		return true
	if is_occupied or is_passenger_occupied:
		return true
	if player_node == null:
		return false
	var lp: Vector3 = to_local(player_node.global_position)
	if lp.z < -1.05 or lp.z > 0.65 or absf(lp.x) > 1.95 or absf(lp.y) > 1.2:
		return false
	if lp.x < 0.0:
		if not is_door_l_open and driver_window_open < 0.45:
			return false
	else:
		if not is_door_r_open:
			return false
	if target_part != null:
		var eye_pos: Vector3 = player_node.global_position + Vector3(0.0, 1.45, 0.0)
		if eye_pos.distance_to(target_part.global_position) > 1.85:
			return false
	return true


func get_part_prompt(action: String) -> String:
	match action:
		"enter_car":
			return "[E] Sit in Driver Seat"
		"enter_passenger":
			return "[E] Sit (Passenger)"
		"toggle_door_l", "toggle_door_l_latch":
			return "[E] Close Driver Door" if is_door_l_open else "[E] Open Driver Door"
		"toggle_door_r", "toggle_door_r_latch":
			return "[E] Close Passenger Door" if is_door_r_open else "[E] Open Passenger Door"
		"push_car_door_l":
			return "[E] Push & Steer Car"
		"push_car_rear", "push_car_front", "push_car":
			return "[E] Push Car"
		"toggle_trunk":
			return "[E] Close Trunk" if is_trunk_open else "[E] Open Trunk"
		"toggle_hood":
			return "[E] Close Hood" if is_hood_open else "[E] Open Hood"
		"toggle_glovebox":
			return "[E] Close Glovebox" if is_glovebox_open else "[E] Open Glovebox"
		"toggle_handbrake":
			if is_occupied or is_passenger_occupied:
				return "[Left Click] Release Handbrake (ON)" if parking_brake_engaged else "[Left Click] Pull Handbrake (OFF)"
			return "[E / LMB] Release Handbrake (ON)" if parking_brake_engaged else "[E / LMB] Pull Handbrake (OFF)"
		"cycle_radio":
			if not radio_on or radio_station_id <= 0 or AudioManager.radio_track == 0:
				return "[RMB] Turn On Radio"
			return "[LMB] Next Track | [RMB] Switch FM Station"
		"driver_window_switch":
			return "Driver Window [LMB: Down | RMB: Up]"
		"passenger_window_switch":
			return "Passenger Window [LMB: Down | RMB: Up]"
		"toggle_window_arm":
			return "[E] Pull Arm In" if window_arm_resting else "[E] Rest Arm on Window"
		"toggle_passenger_window_arm":
			return "[E] Pull Arm In" if passenger_window_arm_resting else "[E] Rest Arm on Window"
		"install_upgrade":
			return "Engine Bay (Bring a part from the workbench)"
		"install_exhaust":
			return "Exhaust Slot (Bring Sport Exhaust from workbench)"
		"refuel_cap":
			return "Fuel Cap (Use fuel nozzle or jerrycan • %.1f/%.0f L)" % [fuel, max_fuel]
		_:
			return "[E] Interact"


func interact_part(action: String, player: Node3D) -> void:
	if action in CABIN_CONTROL_ACTIONS and not can_player_reach_cabin_control(action, player):
		return
	GameState.set_active_vehicle(self)
	_bind_vehicle_audio_to_manager()
	if not radio_on or radio_station_id <= 0:
		if AudioManager.radio_track != 0:
			AudioManager.set_radio_track(0, false)
	else:
		if AudioManager.radio_track != radio_station_id:
			AudioManager.set_radio_track(radio_station_id, false)
	match action:
		"enter_car":
			enter_car(player)
		"enter_passenger":
			enter_passenger(player)
		"toggle_door_l", "toggle_door_l_latch":
			is_door_l_open = not is_door_l_open
			AudioManager.play_sfx("door", -7.5, 1.04 if is_door_l_open else 0.88)
		"toggle_door_r", "toggle_door_r_latch":
			is_door_r_open = not is_door_r_open
			AudioManager.play_sfx("door", -7.5, 1.04 if is_door_r_open else 0.88)
		"push_car_door_l":
			if not is_occupied and player != null and player.has_method("enter_car_push"):
				player.call("enter_car_push", self, "door_l")
		"push_car_rear", "push_car":
			if not is_occupied and player != null and player.has_method("enter_car_push"):
				player.call("enter_car_push", self, "rear")
		"push_car_front":
			if not is_occupied and player != null and player.has_method("enter_car_push"):
				player.call("enter_car_push", self, "front")
		"toggle_trunk":
			is_trunk_open = not is_trunk_open
			AudioManager.play_sfx("door", -8.0, 0.96 if is_trunk_open else 0.86)
			if not is_trunk_open:
				_update_trunk_cargo(1.0)
				if _has_long_trunk_cargo():
					GameState.show_toast("Tailgate propped open for long cargo (fits best on Roof Rack!)")
				else:
					GameState.show_toast("Trunk closed")
			else:
				GameState.show_toast("Trunk opened")
		"toggle_hood":
			is_hood_open = not is_hood_open
			AudioManager.play_sfx("door", -8.0, 1.04 if is_hood_open else 0.88)
			GameState.show_toast("Hood opened — press [E] with a part or toolbox" if is_hood_open else "Hood closed")
		"toggle_glovebox":
			is_glovebox_open = not is_glovebox_open
			AudioManager.play_sfx("radio_click", -7.0, 0.90 if is_glovebox_open else 1.15)
			if is_glovebox_open and GameState.unlock_cassette(5):
				GameState.show_toast("Found Tape 5: Late Night Static in the glovebox!")
			else:
				GameState.show_toast("Glovebox opened" if is_glovebox_open else "Glovebox closed")
		"toggle_handbrake":
			toggle_parking_brake()
		"toggle_window_arm":
			var hb_busy: bool = handbrake_key_held or (handbrake_anim_timer > 0.0 and handbrake_anim_seat == 1)
			if is_occupied and (not is_door_l_open) and driver_window_open >= 0.70 and (not hb_busy):
				window_arm_resting = not window_arm_resting
				AudioManager.play_sfx("radio_click", -10.0, 1.05 if window_arm_resting else 0.88)
		"toggle_passenger_window_arm":
			if is_passenger_occupied and (not is_door_r_open) and passenger_window_open >= 0.70:
				passenger_window_arm_resting = not passenger_window_arm_resting
				AudioManager.play_sfx("radio_click", -10.0, 1.05 if passenger_window_arm_resting else 0.88)
		"cycle_radio":
			cycle_car_radio_station()
		"install_upgrade":
			if is_hood_open:
				GameState.show_toast("Grab an upgrade part from the workbench to install.")
		"install_exhaust":
			GameState.show_toast("Grab the Sport Exhaust from the workbench to install under the rear bumper.")
		"refuel_cap":
			GameState.show_toast("Grab the fuel nozzle from a pump or hold a jerrycan.")


func set_push_stance_active(active: bool) -> void:
	_is_being_pushed = active
	if active:
		sleeping = false
		handbrake_on = parking_brake_engaged
		_push_steer_input = 0.0
		_push_brake_input = false
		_push_release_timer = 0.5
		if parking_brake_engaged:
			GameState.show_toast("Handbrake is pulled! Release the center-console lever ([E] / [LMB]) before pushing.")
	else:
		_push_steer_input = 0.0
		_push_brake_input = false
		_push_release_timer = 0.0
		handbrake_on = parking_brake_engaged


func apply_push_stance_input(move_input: float, steer_input: float, brace_brake: bool, push_mode: String) -> void:
	if is_occupied:
		return
	_is_being_pushed = true
	_push_release_timer = 0.25
	_push_steer_input = steer_input if push_mode == "door_l" else 0.0
	_push_brake_input = brace_brake
	sleeping = false
	if parking_brake_engaged:
		handbrake_on = true
		if absf(move_input) > 0.1 and _push_hint_cooldown <= 0.0:
			AudioManager.play_sfx("box_drop", -16.0, 0.62)
			GameState.show_toast("Can't push — release the handbrake lever inside first!")
			_push_hint_cooldown = 2.6
		return
	if brace_brake:
		handbrake_on = true
		return
	handbrake_on = false
	var fwd_xz: Vector3 = Vector3(-global_basis.z.x, 0.0, -global_basis.z.z)
	if fwd_xz.length_squared() < 0.0001:
		return
	fwd_xz = fwd_xz.normalized()
	var dir_sign: float = -1.0 if push_mode == "front" else 1.0
	var push_axis: Vector3 = fwd_xz * dir_sign
	if move_input > 0.05:
		var target_spd: float = 2.9 * absf(move_input)
		var cur_spd: float = linear_velocity.dot(push_axis)
		var gain: float = clampf((target_spd - cur_spd) * 2.2, 0.0, 1.0)
		if gain > 0.005:
			apply_central_force(push_axis * (mass * 4.8 * gain))
	elif move_input < -0.05:
		var pull_dir: Vector3 = -push_axis
		var target_pull: float = 2.1 * absf(move_input)
		var cur_pull: float = linear_velocity.dot(pull_dir)
		var gain_pull: float = clampf((target_pull - cur_pull) * 2.2, 0.0, 1.0)
		if gain_pull > 0.005:
			apply_central_force(pull_dir * (mass * 3.8 * gain_pull))
	elif absf(global_basis.z.y) < 0.025:
		apply_central_force(-Vector3(linear_velocity.x, 0.0, linear_velocity.z) * mass * 2.4)


func get_steering_wheel_node() -> Node3D:
	return _steering_wheel


func hold_interact_part(_action: String, _delta: float) -> void:
	pass


func toggle_hazards() -> void:
	hazards_on = not hazards_on
	_hazard_timer = 0.0
	_hazard_lit = hazards_on
	AudioManager.play_sfx("blinker", -10.0, 1.05 if hazards_on else 0.85)
	GameState.show_toast("Hazard lights On" if hazards_on else "Hazard lights Off")


func refuel_from_jerrycan() -> float:
	if GameState.jerrycan_fuel <= 0.05:
		GameState.show_toast("Jerrycan is empty! Refill it at a fuel pump.")
		return 0.0
	var room: float = maxf(0.0, max_fuel - fuel)
	if room <= 0.05:
		GameState.show_toast("Car tank is already full.")
		return 0.0
	var poured: float = minf(room, GameState.jerrycan_fuel)
	fuel += poured
	GameState.jerrycan_fuel = maxf(0.0, GameState.jerrycan_fuel - poured)
	GameState.car_fuel = fuel
	AudioManager.play_sfx("glug", -4.5, 0.96)
	GameState.show_toast("Poured %.1f L from jerrycan (Can: %.1f L)" % [poured, GameState.jerrycan_fuel])
	GameState.save_game()
	return poured


func repair_with_toolbox() -> bool:
	if engine_condition >= 94.5:
		GameState.show_toast("Engine is already running smooth.")
		return false
	engine_condition = minf(95.0, engine_condition + 35.0)
	_condition_warned = false
	_sputter_timer = 0.0
	if _steam_particles != null:
		_steam_particles.emitting = engine_condition < 42.0
	GameState.car_condition = engine_condition
	AudioManager.play_sfx("wrench", -4.0, 1.02)
	GameState.show_toast("Roadside repair complete! Engine: %d%%" % roundi(engine_condition))
	GameState.save_game()
	return true


func apply_upgrade(upgrade_id: String) -> bool:
	if upgrade_id == "repair":
		engine_condition = 100.0
		_condition_warned = false
		_sputter_timer = 0.0
		if _steam_particles != null:
			_steam_particles.emitting = false
		AudioManager.play_sfx("wrench", -4.5, 1.05)
		GameState.show_toast("Engine fully overhauled (100%)!")
		return true

	if int(upgrade_levels.get(upgrade_id, 1)) >= 2:
		GameState.show_toast("This upgrade is already installed.")
		return false

	upgrade_levels[upgrade_id] = 2
	GameState.set_upgrade_level(upgrade_id, 2)
	AudioManager.play_sfx("wrench", -4.0, 1.0)

	match upgrade_id:
		"engine":
			_recalculate_performance_stats()
			GameState.show_toast("Installed: Twin-Carb Turbo Kit! (%d Nm / %d RPM)" % [roundi(peak_engine_torque), roundi(redline_rpm)])
		"radiator":
			_recalculate_performance_stats()
			GameState.show_toast("Installed: Aluminum Radiator! (Cooler running & slower engine wear)")
		"gearbox":
			_recalculate_performance_stats()
			GameState.show_toast("Installed: 5-Speed Long Gearbox! (Lower cruise RPM & +14% fuel economy)")
		"exhaust":
			_recalculate_performance_stats()
			GameState.show_toast("Installed: Sport Exhaust! (+14 Nm & deeper twin-tip rumble)")
		"suspension":
			spring_stiffness = 17600.0
			bump_damping = 2350.0
			rebound_damping = 3550.0
			anti_roll_stiffness = 4900.0
			GameState.show_toast("Installed: Heavy-Duty Springs! (Better stability & load)")
		"tires":
			front_mu_lat = 1.26
			rear_mu_lat = 1.16
			front_mu_long = 1.24
			rear_mu_long = 1.20
			dirt_mu_bonus = 0.26
			GameState.show_toast("Installed: All-Terrain Tires! (Improved road & dirt grip)")
		"headlights":
			_headlight_left.spot_range = 72.0
			_headlight_right.spot_range = 72.0
			_headlight_left.spot_angle = 48.0
			_headlight_right.spot_angle = 48.0
			_headlight_left.light_energy = 5.8
			_headlight_right.light_energy = 5.8
			_apply_rally_bar_visibility()
			GameState.show_toast("Installed: Rally Fog Light Bar! (Wider, longer amber beam)")
		"roof_rack":
			if _roof_rack_visuals != null and car_spec_id != "compact_4x4":
				_roof_rack_visuals.visible = true
			if _roof_cargo_shape != null:
				_roof_cargo_shape.disabled = (car_spec_id == "compact_4x4")
			if car_spec_id == "compact_4x4":
				GameState.show_toast("Open-top Safari 4x4 — load cargo straight into the rear bed!")
			else:
				GameState.show_toast("Installed: Roof Rack! Now you can haul timber & surfboards.")
	return true


func _recalculate_performance_stats() -> void:
	var has_engine: bool = int(upgrade_levels.get("engine", 1)) >= 2
	var has_rad: bool = int(upgrade_levels.get("radiator", 1)) >= 2
	var has_gbx: bool = int(upgrade_levels.get("gearbox", 1)) >= 2
	var has_exh: bool = int(upgrade_levels.get("exhaust", 1)) >= 2

	var base_t: float = car_spec.peak_engine_torque if car_spec != null else 210.0
	var base_s: float = car_spec.max_forward_speed if car_spec != null else 30.5
	var base_cool: float = car_spec.cooling_efficiency_base if car_spec != null else 1.0
	var base_eco: float = car_spec.fuel_economy_mult if car_spec != null else 1.0
	peak_engine_torque = base_t + (65.0 if has_engine else 0.0) + (14.0 if has_exh else 0.0)
	redline_rpm = 6500.0 if has_engine else 6000.0
	if has_gbx:
		gear_ratios = [3.55, 2.38, 1.68, 1.24, 0.94]
	else:
		gear_ratios = [3.55, 2.38, 1.72, 1.32]
	max_forward_speed = base_s + (5.0 if has_engine else 0.0) + (3.0 if has_gbx else 0.0)
	cooling_efficiency = base_cool * (1.65 if has_rad else 1.0)
	wear_rate_multiplier = 0.72 if has_rad else 1.0
	fuel_economy_multiplier = base_eco * (0.86 if has_gbx else 1.0)
	exhaust_level = 2 if has_exh else 1

	if _upgraded_manifold != null:
		_upgraded_manifold.visible = false
	if _turbo_manifold_node != null:
		_turbo_manifold_node.visible = has_engine
	if _alu_radiator_node != null:
		_alu_radiator_node.visible = has_rad
	if _gearbox_5spd_node != null:
		_gearbox_5spd_node.visible = has_gbx
	if _sport_exhaust_node != null:
		_sport_exhaust_node.visible = has_exh
	if _stock_radiator_node != null:
		_stock_radiator_node.visible = not has_rad
	if _upgraded_silicone_hoses_node != null:
		_upgraded_silicone_hoses_node.visible = has_rad
	if _stock_air_filter_node != null:
		_stock_air_filter_node.visible = not has_engine
	if _upgraded_turbo_piping_node != null:
		_upgraded_turbo_piping_node.visible = has_engine


func _sync_upgrade_slot_states() -> void:
	var show_exhaust_slot: bool = (_held_upgrade_hint == "exhaust") and int(upgrade_levels.get("exhaust", 1)) < 2
	if _interact_exhaust_slot != null and _exhaust_slot_shape != null:
		_interact_exhaust_slot.collision_layer = 16 if show_exhaust_slot else 0
		_exhaust_slot_shape.disabled = not show_exhaust_slot
	if _interact_push_rear != null and _push_rear_shape != null:
		var push_rear_ready: bool = not show_exhaust_slot
		_interact_push_rear.collision_layer = 16 if push_rear_ready else 0
		_push_rear_shape.disabled = not push_rear_ready

	var can_install_under_hood: bool = (not _held_upgrade_hint.is_empty()) and (_held_upgrade_hint != "exhaust") and (_held_upgrade_hint == "repair" or int(upgrade_levels.get(_held_upgrade_hint, 1)) < 2)
	var show_engine_beacon: bool = is_hood_open and can_install_under_hood
	if _engine_slot_beacon != null:
		_engine_slot_beacon.visible = show_engine_beacon
		if show_engine_beacon:
			var slot_key: String = _held_upgrade_hint if _upgrade_slot_aabbs.has(_held_upgrade_hint) else "default"
			var slot_aabb: AABB = _upgrade_slot_aabbs.get(slot_key, AABB()) as AABB
			if slot_aabb.size.length_squared() > 0.0001:
				var slot_center: Vector3 = slot_aabb.get_center()
				_engine_slot_beacon.position = slot_center
				_engine_slot_beacon.rotation = Vector3.ZERO
				if _engine_beacon_mesh != null:
					_engine_beacon_mesh.size = slot_aabb.size + Vector3(0.02, 0.02, 0.02)
				if _interact_engine_slot != null and _engine_slot_shape != null:
					_interact_engine_slot.position = slot_center
					var eng_box: BoxShape3D = _engine_slot_shape.shape as BoxShape3D
					if eng_box != null:
						eng_box.size = slot_aabb.size + Vector3(0.16, 0.16, 0.16)
			elif car_spec != null:
				_engine_slot_beacon.position = car_spec.engine_slot_pos
	if _exhaust_slot_beacon != null:
		_exhaust_slot_beacon.visible = show_exhaust_slot
		if show_exhaust_slot and _upgrade_slot_aabbs.has("exhaust"):
			var ex_aabb: AABB = _upgrade_slot_aabbs["exhaust"] as AABB
			if ex_aabb.size.length_squared() > 0.0001:
				var ex_center: Vector3 = ex_aabb.get_center()
				_exhaust_slot_beacon.position = ex_center
				_exhaust_slot_beacon.rotation = Vector3.ZERO
				if _exhaust_beacon_mesh != null:
					_exhaust_beacon_mesh.size = ex_aabb.size + Vector3(0.02, 0.02, 0.02)
				if _interact_exhaust_slot != null and _exhaust_slot_shape != null:
					_interact_exhaust_slot.position = ex_center
					var exh_box: BoxShape3D = _exhaust_slot_shape.shape as BoxShape3D
					if exh_box != null:
						exh_box.size = ex_aabb.size + Vector3(0.20, 0.20, 0.20)
	if _slot_beacon_mat != null and (show_engine_beacon or show_exhaust_slot):
		var pulse: float = 0.20 + 0.10 * sin(float(Time.get_ticks_msec()) * 0.008)
		_slot_beacon_mat.albedo_color = Color(1.0, 0.78, 0.20, pulse)


func set_held_upgrade_hint(upgrade_id: String) -> void:
	_held_upgrade_hint = upgrade_id
	_sync_upgrade_slot_states()


func _sync_persistent_upgrades() -> void:
	for uid: String in ["engine", "radiator", "gearbox", "exhaust", "suspension", "tires", "headlights", "roof_rack"]:
		if GameState.get_upgrade_level(uid) >= 2:
			upgrade_levels[uid] = 2
			match uid:
				"suspension":
					spring_stiffness = 17600.0
					bump_damping = 2350.0
					rebound_damping = 3550.0
					anti_roll_stiffness = 4900.0
				"tires":
					front_mu_lat = 1.26
					rear_mu_lat = 1.16
					front_mu_long = 1.24
					rear_mu_long = 1.20
					dirt_mu_bonus = 0.26
				"headlights":
					_headlight_left.spot_range = 92.0
					_headlight_right.spot_range = 92.0
					_headlight_left.spot_angle = 54.0
					_headlight_right.spot_angle = 54.0
					_headlight_left.light_energy = 11.5
					_headlight_right.light_energy = 11.5
					_headlight_left.spot_attenuation = 1.20
					_headlight_right.spot_attenuation = 1.20
					_headlight_left.light_color = Color(1.0, 0.90, 0.72)
					_headlight_right.light_color = Color(1.0, 0.90, 0.72)
					_apply_rally_bar_visibility()
				"roof_rack":
					if _roof_rack_visuals != null and car_spec_id != "compact_4x4":
						_roof_rack_visuals.visible = true
					if _roof_cargo_shape != null and car_spec_id != "compact_4x4":
						_roof_cargo_shape.disabled = false
	_recalculate_performance_stats()


func enter_car(player: Node3D) -> void:
	if is_occupied or _enter_exit_cooldown > 0.0:
		return
	if remote_driver_peer_id > 0:
		GameState.show_toast("A convoy teammate is currently driving this car.")
		return
	_enter_exit_cooldown = 0.30
	_driver = player
	is_occupied = true
	if _cockpit_camera != null:
		_cockpit_camera.position = car_spec.cockpit_cam_pos if car_spec != null else Vector3(-0.36, 0.84, -0.02)
	GameState.set_active_vehicle(self)
	_bind_vehicle_audio_to_manager()
	if not radio_on or radio_station_id <= 0:
		if AudioManager.radio_track != 0:
			AudioManager.set_radio_track(0, false)
	else:
		if AudioManager.radio_track != radio_station_id:
			AudioManager.set_radio_track(radio_station_id, false)
	handbrake_on = false
	is_door_l_open = false
	is_door_r_open = false
	AudioManager.play_sfx("door", -7.5, 0.88)
	_cockpit_yaw = 0.0
	_cockpit_pitch = -0.05
	_chase_yaw_offset = 0.0
	_update_trunk_cargo(1.0)
	_recalculate_cargo_load()

	if _driver.has_method("set_in_vehicle"):
		_driver.call("set_in_vehicle", true)

	GameState.set_driving_state(true)
	push_telemetry_now()
	GameState.set_interaction_prompt("")
	use_third_person = false
	GameState.set_camera_mode(false)
	_chase_pivot.global_position = get_global_transform_interpolated().origin + Vector3(0.0, 1.35, 0.0)
	_chase_pivot.reset_physics_interpolation()
	_activate_current_camera()
	_prime_mirrors_on_entry()
	AudioManager.play_sfx("ignition", -5.5, 1.0)
	GameState.show_toast("Engine running. [V] Drive • [M] Radio • [T] Wipers • [F] Lights • [L] Dome • [E] Exit")


func try_exit_car() -> void:
	if not is_occupied or _enter_exit_cooldown > 0.0:
		return
	if linear_velocity.length() > 4.5:
		GameState.show_toast("Slow down to exit!")
		return
	if not is_door_l_open:
		AudioManager.play_sfx("radio_click", -8.0, 0.78)
		GameState.show_toast("Open driver door to exit")
		return

	_enter_exit_cooldown = 0.30
	if _window_btn_held != 0:
		_on_window_switch_released(_window_btn_held)
	window_arm_resting = false
	handbrake_key_held = false
	handbrake_anim_timer = 0.0
	handbrake_anim_seat = 0
	is_occupied = false
	handbrake_on = true
	GameState.car_fuel = fuel
	GameState.car_condition = engine_condition
	GameState.save_game()
	AudioManager.play_sfx("door", -7.0, 0.94)
	GameState.set_driving_state(false)

	var exit_pos: Vector3 = _exit_left.global_position
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0.0, 0.8, 0.0),
		_exit_left.global_position + Vector3(0.0, 0.6, 0.0),
		1
	)
	if not space.intersect_ray(query).is_empty():
		exit_pos = _exit_right.global_position

	if _driver != null:
		_driver.global_position = exit_pos + Vector3(0.0, 0.05, 0.0)
		_driver.rotation.y = global_basis.get_euler().y
		_driver.reset_physics_interpolation()
		if _driver.has_method("set_in_vehicle"):
			_driver.call("set_in_vehicle", false)
		_driver = null


func enter_passenger(player: Node3D) -> void:
	if is_passenger_occupied or _enter_exit_cooldown > 0.0:
		return
	if remote_passenger_peer_id > 0:
		GameState.show_toast("A convoy teammate is already in the passenger seat.")
		return
	_enter_exit_cooldown = 0.30
	_passenger_player = player
	is_passenger_occupied = true
	GameState.set_active_vehicle(self)
	_bind_vehicle_audio_to_manager()
	is_door_r_open = false
	AudioManager.play_sfx("door", -7.5, 0.88)
	var eye_l: Vector3 = car_spec.cockpit_cam_pos if car_spec != null else Vector3(-0.36, 0.84, -0.02)
	if _cockpit_camera != null:
		_cockpit_camera.position = Vector3(-eye_l.x, eye_l.y, eye_l.z)
	_cockpit_yaw = 0.0
	_cockpit_pitch = -0.05
	if _passenger_player != null and _passenger_player.has_method("set_in_vehicle"):
		_passenger_player.call("set_in_vehicle", true)
	GameState.set_driving_state(false)
	GameState.set_interaction_prompt("")
	use_third_person = false
	_activate_current_camera()
	_prime_mirrors_on_entry()
	GameState.show_toast("Passenger seat. Open right door [E] to exit • Reach radio, handbrake & glovebox")


func try_exit_passenger() -> void:
	if not is_passenger_occupied or _enter_exit_cooldown > 0.0:
		return
	if linear_velocity.length() > 4.5:
		GameState.show_toast("Slow down to exit!")
		return
	if not is_door_r_open:
		AudioManager.play_sfx("radio_click", -8.0, 0.78)
		GameState.show_toast("Open passenger door to exit")
		return
	_enter_exit_cooldown = 0.30
	if _pass_window_btn_held != 0:
		_on_pass_window_switch_released(_pass_window_btn_held)
	passenger_window_arm_resting = false
	if handbrake_anim_seat == 2:
		handbrake_anim_timer = 0.0
		handbrake_anim_seat = 0
	is_passenger_occupied = false
	AudioManager.play_sfx("door", -7.0, 0.94)
	if _cockpit_camera != null:
		_cockpit_camera.position = car_spec.cockpit_cam_pos if car_spec != null else Vector3(-0.36, 0.84, -0.02)
	var exit_pos: Vector3 = _exit_right.global_position
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0.0, 0.8, 0.0),
		_exit_right.global_position + Vector3(0.0, 0.6, 0.0),
		1
	)
	if not space.intersect_ray(query).is_empty():
		exit_pos = _exit_left.global_position
	if _passenger_player != null:
		_passenger_player.global_position = exit_pos + Vector3(0.0, 0.05, 0.0)
		_passenger_player.rotation.y = global_basis.get_euler().y
		_passenger_player.reset_physics_interpolation()
		if _passenger_player.has_method("set_in_vehicle"):
			_passenger_player.call("set_in_vehicle", false)
		_passenger_player = null
	GameState.set_interaction_prompt("")


func add_fuel(liters: float) -> float:
	var room: float = maxf(0.0, max_fuel - fuel)
	var added: float = minf(room, liters)
	fuel += added
	return added


func _activate_current_camera() -> void:
	use_third_person = false
	_cockpit_camera.current = true
	_chase_camera.current = false


func _bind_glb_materials() -> void:
	_body_paint_mats.clear()
	var base_col: Color = car_spec.default_paint_color if (car_spec != null and car_spec_id != "wagon") else GameState.get_paint_color(GameState.car_paint_id)
	var body_mat: ShaderMaterial = _make_paint_wear_mat(base_col, 0.0)
	var hood_mat: ShaderMaterial = _make_paint_wear_mat(base_col, 0.56)
	var gate_mat: ShaderMaterial = _make_paint_wear_mat(base_col, 1.04)
	var door_mat: ShaderMaterial = _make_paint_wear_mat(base_col, 0.30)
	_body_paint_mats = [body_mat, hood_mat, gate_mat, door_mat]

	_headlight_mat = StandardMaterial3D.new()
	_headlight_mat.resource_name = "Mat_Headlight_Runtime"
	_headlight_mat.albedo_color = Color(1.0, 0.78, 0.50)
	_headlight_mat.roughness = 0.22
	_headlight_mat.emission_enabled = true
	_headlight_mat.emission = Color(1.0, 0.68, 0.30)
	_headlight_mat.emission_energy_multiplier = 0.18

	_taillight_mat = StandardMaterial3D.new()
	_taillight_mat.resource_name = "Mat_Taillight_Runtime"
	_taillight_mat.albedo_color = Color(0.76, 0.14, 0.13)
	_taillight_mat.roughness = 0.26
	_taillight_mat.emission_enabled = true
	_taillight_mat.emission = Color(1.0, 0.18, 0.12)
	_taillight_mat.emission_energy_multiplier = 0.35

	_amber_mat = StandardMaterial3D.new()
	_amber_mat.resource_name = "Mat_Amber_Runtime"
	_amber_mat.albedo_color = Color(0.92, 0.50, 0.10)
	_amber_mat.roughness = 0.28
	_amber_mat.emission_enabled = true
	_amber_mat.emission = Color(1.0, 0.52, 0.08)
	_amber_mat.emission_energy_multiplier = 0.12

	var glass_mat: StandardMaterial3D = StandardMaterial3D.new()
	glass_mat.resource_name = "Mat_Glass_Runtime"
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	glass_mat.albedo_color = Color(0.28, 0.44, 0.52, 0.14)
	glass_mat.roughness = 0.42
	glass_mat.metallic_specular = 0.10

	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var target_body_mat: ShaderMaterial = body_mat
		if _hood_pivot != null and _hood_pivot.is_ancestor_of(mi):
			target_body_mat = hood_mat
		elif _trunk_lid_pivot != null and _trunk_lid_pivot.is_ancestor_of(mi):
			target_body_mat = gate_mat
		elif (_door_pivot_l != null and _door_pivot_l.is_ancestor_of(mi)) or (_door_pivot_r != null and _door_pivot_r.is_ancestor_of(mi)):
			target_body_mat = door_mat
		for surf_idx: int in range(mi.mesh.get_surface_count()):
			var src_mat: Material = mi.get_active_material(surf_idx)
			if src_mat == null:
				continue
			var mname: String = src_mat.resource_name
			if mname.begins_with("Mat_Body"):
				mi.set_surface_override_material(surf_idx, target_body_mat)
			elif mname.begins_with("Mat_Headlight"):
				mi.set_surface_override_material(surf_idx, _headlight_mat)
			elif mname.begins_with("Mat_Taillight"):
				mi.set_surface_override_material(surf_idx, _taillight_mat)
			elif mname.begins_with("Mat_Amber"):
				mi.set_surface_override_material(surf_idx, _amber_mat)
			elif mname.begins_with("Mat_Glass"):
				mi.set_surface_override_material(surf_idx, glass_mat)


func _make_paint_wear_mat(base_col: Color, y_offset: float) -> ShaderMaterial:
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = WAGON_WEAR_SHADER
	sm.set_shader_parameter("paint_color", base_col)
	sm.set_shader_parameter("local_y_offset", y_offset)
	sm.set_shader_parameter("wear_amount", 0.80)
	sm.set_shader_parameter("dirt_level", dirt_level)
	return sm


func _apply_dirt_shader() -> void:
	for sm: ShaderMaterial in _body_paint_mats:
		sm.set_shader_parameter("dirt_level", dirt_level)


func set_dirt_level(level: float) -> void:
	dirt_level = clampf(level, 0.0, 1.0)
	GameState.car_dirt_level = dirt_level
	_apply_dirt_shader()


func trigger_car_nap() -> bool:
	if linear_velocity.length() * 3.6 > 3.5:
		GameState.show_toast("Pull over and stop the car before taking a nap!")
		return false
	if GameState.fatigue_level < 0.25:
		GameState.show_toast("Not tired enough to nap in the seat.")
		return false
	var cm_nap: Node = get_tree().root.get_node_or_null("ConvoyNetManager")
	if cm_nap != null and cm_nap.has_method("try_request_coop_sleep") and bool(cm_nap.call("try_request_coop_sleep", "car_nap", 0)):
		return true
	var atm: AtmosphereController = get_tree().get_first_node_in_group("atmosphere_controller") as AtmosphereController
	if atm != null and atm.has_method("advance_hours"):
		atm.advance_hours(2.5)
	else:
		GameState.time_of_day = fposmod(GameState.time_of_day + 2.5, 24.0)
	GameState.fatigue_level = maxf(0.35, GameState.fatigue_level - 0.45)
	GameState.fatigue_changed.emit(GameState.fatigue_level)
	GameState.reduce_buzz(0.35)
	GameState.request_nap_fade(0.95)
	AudioManager.play_sfx("box_drop", -12.0, 0.72)
	GameState.show_toast("Quick seat nap (+2.5h). Neck's stiff — get a real bed at Pinecrest Motel for full rest!")
	return true


func wash_car_step(amount: float) -> float:
	dirt_level = clampf(dirt_level - amount, 0.0, 1.0)
	GameState.car_dirt_level = dirt_level
	_apply_dirt_shader()
	return dirt_level


func _build_rally_light_bar() -> void:
	var visuals: Node3D = get_node_or_null("ChassisVisuals") as Node3D
	if visuals == null:
		return
	_rally_bar_node = MODEL_RALLY_BAR.instantiate() as Node3D
	_rally_bar_node.name = "RallyLightBar"
	_rally_bar_node.visible = (car_spec_id == "wagon") and int(upgrade_levels.get("headlights", 1)) >= 2
	visuals.add_child(_rally_bar_node)


func _apply_rally_bar_visibility() -> void:
	if _rally_bar_node != null:
		_rally_bar_node.visible = (car_spec_id == "wagon") and int(upgrade_levels.get("headlights", 1)) >= 2


func apply_wheel_style(style_id: String) -> void:
	var scene_res: PackedScene = _spec_wheel_scene if _spec_wheel_scene != null else MODEL_WHEEL_STEELIE
	match style_id:
		"alloy5":
			scene_res = MODEL_WHEEL_ALLOY5
		"rally_black":
			scene_res = MODEL_WHEEL_RALLY_BLACK
		_:
			scene_res = _spec_wheel_scene if _spec_wheel_scene != null else MODEL_WHEEL_STEELIE
	for i: int in range(_wheel_meshes.size()):
		var spin: Node3D = _wheel_meshes[i]
		if spin == null:
			continue
		for ch: Node in spin.get_children():
			spin.remove_child(ch)
			ch.queue_free()
		var inst: Node3D = scene_res.instantiate() as Node3D
		inst.name = "WagonWheelModel"
		if i == 1 or i == 3:
			inst.rotation.y = PI
		spin.add_child(inst)


func _build_fuzzy_dice() -> void:
	_dice_pivot = Node3D.new()
	_dice_pivot.name = "FuzzyDicePivot"
	_dice_pivot.position = car_spec.dice_pos if (car_spec != null and car_spec_id != "wagon") else Vector3(-0.07, 0.98, -0.48)
	_dice_pivot.visible = false
	add_child(_dice_pivot)

	var string_mat: StandardMaterial3D = StandardMaterial3D.new()
	string_mat.albedo_color = Color(0.90, 0.86, 0.78)
	string_mat.roughness = 0.9

	var dice_mat: StandardMaterial3D = StandardMaterial3D.new()
	dice_mat.albedo_color = Color(0.94, 0.88, 0.76)
	dice_mat.roughness = 0.95

	var pip_mat: StandardMaterial3D = StandardMaterial3D.new()
	pip_mat.albedo_color = Color(0.14, 0.14, 0.16)
	pip_mat.roughness = 0.8

	var cord: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.003
	cm.bottom_radius = 0.003
	cm.height = 0.10
	cm.radial_segments = 6
	cord.mesh = cm
	cord.position = Vector3(0.0, -0.05, 0.0)
	cord.material_override = string_mat
	_dice_pivot.add_child(cord)

	var specs: Array = [
		[Vector3(-0.024, -0.108, 0.008), Vector3(0.22, 0.35, -0.18)],
		[Vector3(0.024, -0.128, -0.012), Vector3(-0.18, -0.42, 0.28)]
	]
	for sp: Array in specs:
		var die: Node3D = Node3D.new()
		die.position = sp[0] as Vector3
		die.rotation = sp[1] as Vector3
		_dice_pivot.add_child(die)
		var cube: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(0.044, 0.044, 0.044)
		cube.mesh = bm
		cube.material_override = dice_mat
		die.add_child(cube)
		var pip: MeshInstance3D = MeshInstance3D.new()
		var pm: BoxMesh = BoxMesh.new()
		pm.size = Vector3(0.008, 0.008, 0.048)
		pip.mesh = pm
		pip.material_override = pip_mat
		die.add_child(pip)
		var pip2: MeshInstance3D = MeshInstance3D.new()
		var pm2: BoxMesh = BoxMesh.new()
		pm2.size = Vector3(0.048, 0.008, 0.008)
		pip2.mesh = pm2
		pip2.material_override = pip_mat
		die.add_child(pip2)


func _apply_fuzzy_dice(equipped: bool) -> void:
	if _dice_pivot != null:
		_dice_pivot.visible = equipped


func _build_sticker_pack() -> void:
	if _trunk_lid_pivot == null:
		return
	_sticker_group = Node3D.new()
	_sticker_group.name = "TailgateStickers"
	_sticker_group.visible = false
	_trunk_lid_pivot.add_child(_sticker_group)

	var sticker_specs: Array = [
		[Vector3(0.46, -0.66, 0.156), Vector3(0.20, 0.075, 0.008), 0.08, Color(0.92, 0.56, 0.22)],
		[Vector3(-0.34, -0.56, 0.156), Vector3(0.14, 0.068, 0.008), -0.10, Color(0.22, 0.62, 0.58)],
		[Vector3(0.26, -0.74, 0.156), Vector3(0.12, 0.055, 0.008), -0.05, Color(0.84, 0.28, 0.24)]
	]
	for sp: Array in sticker_specs:
		var smi: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = sp[1] as Vector3
		smi.mesh = bm
		smi.position = sp[0] as Vector3
		smi.rotation.z = float(sp[2])
		var smat: StandardMaterial3D = StandardMaterial3D.new()
		smat.albedo_color = sp[3] as Color
		smat.roughness = 0.55
		smi.material_override = smat
		_sticker_group.add_child(smi)


func _apply_sticker_pack(equipped: bool) -> void:
	if _sticker_group != null:
		_sticker_group.visible = equipped


func _build_glovebox() -> void:
	var visuals: Node3D = get_node_or_null("ChassisVisuals") as Node3D
	if visuals == null:
		return
	var gb_local_pos: Vector3 = car_spec.glovebox_pos if car_spec != null else Vector3(0.38, 0.448, -0.53)
	var cubby_root: Node3D = Node3D.new()
	cubby_root.name = "GloveboxRoot"
	cubby_root.position = gb_local_pos
	visuals.add_child(cubby_root)

	var dark_mat: StandardMaterial3D = StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.14, 0.13, 0.13)
	dark_mat.roughness = 0.86

	var lining_mat: StandardMaterial3D = StandardMaterial3D.new()
	lining_mat.albedo_color = Color(0.07, 0.07, 0.08)
	lining_mat.roughness = 0.96

	var latch_mat: StandardMaterial3D = StandardMaterial3D.new()
	latch_mat.albedo_color = Color(0.76, 0.74, 0.70)
	latch_mat.metallic = 0.65
	latch_mat.roughness = 0.35

	# Hollow 5-wall recessed compartment (open toward +Z passenger side)
	var wall_defs: Array = [
		["Floor", Vector3(0.37, 0.014, 0.21), Vector3(0.0, -0.058, -0.105)],
		["Ceil",  Vector3(0.37, 0.014, 0.21), Vector3(0.0, 0.070, -0.105)],
		["Back",  Vector3(0.37, 0.142, 0.014), Vector3(0.0, 0.006, -0.205)],
		["Left",  Vector3(0.014, 0.142, 0.21), Vector3(-0.180, 0.006, -0.105)],
		["Right", Vector3(0.014, 0.142, 0.21), Vector3(0.180, 0.006, -0.105)]
	]
	var base_off: Vector3 = visuals.position + gb_local_pos
	for wd: Array in wall_defs:
		var w_size: Vector3 = wd[1] as Vector3
		var w_pos: Vector3 = wd[2] as Vector3
		var w_mi: MeshInstance3D = MeshInstance3D.new()
		w_mi.name = "GloveboxWall_" + String(wd[0])
		var w_bm: BoxMesh = BoxMesh.new()
		w_bm.size = w_size
		w_mi.mesh = w_bm
		w_mi.position = w_pos
		w_mi.material_override = lining_mat
		w_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cubby_root.add_child(w_mi)

		var w_col: CollisionShape3D = CollisionShape3D.new()
		w_col.name = "GloveboxCol_" + String(wd[0])
		var w_bs: BoxShape3D = BoxShape3D.new()
		w_bs.size = w_size
		w_col.shape = w_bs
		w_col.position = base_off + w_pos
		add_child(w_col)

	_glovebox_anchor = Node3D.new()
	_glovebox_anchor.name = "GloveboxStorageAnchor"
	_glovebox_anchor.position = Vector3(0.0, -0.050, -0.105)
	cubby_root.add_child(_glovebox_anchor)

	# Hinged glovebox lid pivoting open downward
	_glovebox_pivot = Node3D.new()
	_glovebox_pivot.name = "GloveboxPivot"
	_glovebox_pivot.position = Vector3(0.0, -0.055, 0.0)
	cubby_root.add_child(_glovebox_pivot)

	var lid: MeshInstance3D = MeshInstance3D.new()
	var lm: BoxMesh = BoxMesh.new()
	lm.size = Vector3(0.38, 0.13, 0.024)
	lid.mesh = lm
	lid.position = Vector3(0.0, 0.065, 0.012)
	lid.material_override = dark_mat
	_glovebox_pivot.add_child(lid)

	var latch: MeshInstance3D = MeshInstance3D.new()
	var chm: BoxMesh = BoxMesh.new()
	chm.size = Vector3(0.058, 0.020, 0.018)
	latch.mesh = chm
	latch.position = Vector3(0.0, 0.105, 0.026)
	latch.material_override = latch_mat
	_glovebox_pivot.add_child(latch)

	_glovebox_interact = InteractablePart.new()
	_glovebox_interact.name = "InteractGlovebox"
	_glovebox_interact.part_action = "toggle_glovebox"
	_glovebox_interact.position = Vector3(0.0, 0.065, 0.018)
	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(0.40, 0.145, 0.075)
	col.shape = bs
	_glovebox_interact.add_child(col)
	_glovebox_pivot.add_child(_glovebox_interact)


func can_fit_in_glovebox(item: Node) -> bool:
	if _glovebox_anchor == null or item == null:
		return false
	var count: int = 0
	for ch: Node in _glovebox_anchor.get_children():
		if ch is RigidBody3D:
			count += 1
	if count >= 2:
		return false
	if item is RoadGearItem:
		return (item as RoadGearItem).gear_kind != "jerrycan"
	if item is CargoItem:
		var bs: Vector3 = (item as CargoItem).box_size
		return maxf(maxf(bs.x, bs.y), bs.z) <= 0.45
	return false


func store_item_in_glovebox(item: RigidBody3D) -> bool:
	if not is_glovebox_open or not can_fit_in_glovebox(item):
		return false
	var slot_idx: int = 0
	for ch: Node in _glovebox_anchor.get_children():
		if ch is RigidBody3D:
			slot_idx += 1
	var orig_scale: Vector3 = item.scale
	if not item.has_meta("pre_glovebox_scale"):
		item.set_meta("pre_glovebox_scale", orig_scale)
	var max_dim: float = 0.24
	if item is CargoItem:
		var cb: Vector3 = (item as CargoItem).box_size
		max_dim = maxf(maxf(cb.x, cb.y), cb.z)
	elif item is RoadGearItem:
		var gk: String = (item as RoadGearItem).gear_kind
		if gk == "toolbox":
			max_dim = 0.44
		elif gk == "thermos":
			max_dim = 0.29
		elif gk == "drink":
			max_dim = 0.26
		else:
			max_dim = 0.16
	var fit_s: float = clampf(0.11 / maxf(max_dim, 0.05), 0.22, 1.0)
	if item is CargoItem:
		(item as CargoItem).is_held = false
		(item as CargoItem).is_secured_in_trunk = true
	elif item is RoadGearItem:
		(item as RoadGearItem).is_held = false
		(item as RoadGearItem).is_secured_in_trunk = true
	item.freeze = true
	item.collision_layer = 16 if is_glovebox_open else 0
	item.collision_mask = 0
	item.reparent(_glovebox_anchor, false)
	item.scale = orig_scale * fit_s
	var y_off: float = 0.008
	if item is CargoItem:
		y_off = 0.008 + ((item as CargoItem).box_size.y * 0.5) * fit_s
	elif item is RoadGearItem:
		var gk_y: String = (item as RoadGearItem).gear_kind
		if gk_y == "flashlight":
			y_off = 0.008 + 0.07 * fit_s
		else:
			y_off = 0.008
	item.position = Vector3(-0.085 if slot_idx == 0 else 0.085, y_off, 0.0)
	item.rotation = Vector3.ZERO
	AudioManager.play_sfx("radio_click", -6.5, 1.15)
	GameState.show_toast("Stored in glovebox (%d/2)" % (slot_idx + 1))
	return true


func get_body_paint_color() -> Color:
	if not _body_paint_mats.is_empty():
		var val: Variant = _body_paint_mats[0].get_shader_parameter("paint_color")
		if val is Color:
			return val as Color
	return GameState.get_paint_color(GameState.car_paint_id)


func _build_dashboard_charm() -> void:
	_charm_pivot = Node3D.new()
	_charm_pivot.name = "DashboardCharmPivot"
	_charm_pivot.position = car_spec.charm_pos if (car_spec != null and car_spec_id != "wagon") else Vector3(0.0, 0.98, -0.48)
	add_child(_charm_pivot)

	var cord: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.004
	cm.bottom_radius = 0.004
	cm.height = 0.11
	cm.radial_segments = 6
	cord.mesh = cm
	cord.position = Vector3(0.0, -0.055, 0.0)
	var cord_mat: StandardMaterial3D = StandardMaterial3D.new()
	cord_mat.albedo_color = Color(0.88, 0.84, 0.72)
	cord_mat.roughness = 0.9
	cord.material_override = cord_mat
	_charm_pivot.add_child(cord)

	var gold_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_mat.albedo_color = Color(0.92, 0.76, 0.32)
	gold_mat.metallic = 0.55
	gold_mat.roughness = 0.35

	var cap: MeshInstance3D = MeshInstance3D.new()
	var cap_m: CylinderMesh = CylinderMesh.new()
	cap_m.top_radius = 0.012
	cap_m.bottom_radius = 0.014
	cap_m.height = 0.016
	cap_m.radial_segments = 8
	cap.mesh = cap_m
	cap.position = Vector3(0.0, -0.105, 0.0)
	cap.material_override = gold_mat
	_charm_pivot.add_child(cap)
	var pine_mat: StandardMaterial3D = StandardMaterial3D.new()
	pine_mat.albedo_color = Color(0.18, 0.52, 0.28)
	pine_mat.roughness = 0.82

	var tier_specs: Array = [
		[0.022, 0.042, -0.128],
		[0.032, 0.050, -0.156],
		[0.042, 0.056, -0.186]
	]
	for spec: Array in tier_specs:
		var cone: MeshInstance3D = MeshInstance3D.new()
		var cone_m: CylinderMesh = CylinderMesh.new()
		cone_m.top_radius = 0.004
		cone_m.bottom_radius = float(spec[0])
		cone_m.height = float(spec[1])
		cone_m.radial_segments = 6
		cone.mesh = cone_m
		cone.position = Vector3(0.0, float(spec[2]), 0.0)
		cone.material_override = pine_mat
		_charm_pivot.add_child(cone)


func _apply_car_paint(paint_id: String) -> void:
	if car_spec_id != "wagon" and GameState.get_active_vehicle() != self and not _custom_paint_applied:
		return
	_custom_paint_applied = true
	var target_col: Color = GameState.get_paint_color(paint_id)
	for sm: ShaderMaterial in _body_paint_mats:
		sm.set_shader_parameter("paint_color", target_col)


func _apply_dashboard_charm(equipped: bool) -> void:
	if _charm_pivot != null:
		_charm_pivot.visible = equipped


func get_effective_darkness() -> float:
	var h: float = fposmod(GameState.time_of_day, 24.0)
	var elev: float = sin(((h - 6.0) / 12.0) * PI)
	var darkness: float = clampf(1.0 - smoothstep(-0.08, 0.34, elev), 0.0, 1.0)
	var w_boost: float = 0.0
	match GameState.weather_mode:
		"storm":
			w_boost = 0.38
		"rain":
			w_boost = 0.22
		"overcast":
			w_boost = 0.14
		"mist":
			w_boost = 0.10
	return clampf(darkness + w_boost, 0.0, 1.0)


func get_headlight_beam_scale() -> float:
	return lerpf(0.015, 1.0, pow(get_effective_darkness(), 0.85))


func refresh_headlight_intensity_now() -> void:
	if headlights_on:
		_update_headlight_intensity()


func sync_wipers_for_weather_change(new_weather: String) -> void:
	wipers_on = (new_weather == "rain" or new_weather == "storm")


func _update_headlight_intensity() -> void:
	var dark: float = get_effective_darkness()
	var beam_scale: float = lerpf(0.015, 1.0, pow(dark, 0.85))
	var scaled_e: float = _base_headlight_energy * beam_scale
	for hl: SpotLight3D in [_headlight_left, _headlight_right]:
		if hl != null:
			hl.light_energy = scaled_e
	if _headlight_mat != null:
		if headlight_mode == 2:
			_headlight_mat.emission_energy_multiplier = lerpf(2.0, 6.5, dark)
		elif headlight_mode == 1:
			_headlight_mat.emission_energy_multiplier = lerpf(1.2, 3.2, dark)
		else:
			_headlight_mat.emission_energy_multiplier = 0.18


func _apply_headlights() -> void:
	var has_hl_upg: bool = int(upgrade_levels.get("headlights", 1)) >= 2
	headlights_on = headlight_mode > 0
	_headlight_left.visible = headlights_on
	_headlight_right.visible = headlights_on
	var spot_rng: float = 0.0
	var spot_ang: float = 44.0
	var spot_e: float = 0.0
	var spot_atten: float = 1.35
	var pitch_deg: float = -7.5
	var spot_col: Color = Color(1.0, 0.84, 0.58)
	if headlight_mode == 1: # Low Beam (clearly angled downward onto road, medium reach)
		if has_hl_upg:
			spot_rng = 48.0
			spot_ang = 48.0
			spot_e = 9.6
			spot_atten = 1.32
			pitch_deg = -8.5
			spot_col = Color(1.0, 0.88, 0.68)
		else:
			spot_rng = 38.0
			spot_ang = 44.0
			spot_e = 7.6
			spot_atten = 1.42
			pitch_deg = -9.0
			spot_col = Color(1.0, 0.85, 0.60)
	elif headlight_mode == 2: # High Beam (level straight-ahead aim, long reach, balanced natural brightness)
		if has_hl_upg:
			spot_rng = 132.0
			spot_ang = 60.0
			spot_e = 11.4
			spot_atten = 1.06
			pitch_deg = -0.4
			spot_col = Color(1.0, 0.92, 0.76)
		else:
			spot_rng = 108.0
			spot_ang = 54.0
			spot_e = 9.2
			spot_atten = 1.12
			pitch_deg = -0.5
			spot_col = Color(1.0, 0.88, 0.68)
	_base_headlight_energy = spot_e
	for hl: SpotLight3D in [_headlight_left, _headlight_right]:
		if hl == null:
			continue
		hl.spot_range = spot_rng
		hl.spot_angle = spot_ang
		hl.spot_attenuation = spot_atten
		hl.light_color = spot_col
		hl.rotation_degrees.x = pitch_deg
	_update_headlight_intensity()


func get_compass_heading_deg() -> float:
	var fwd: Vector3 = -global_basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.0001:
		return 0.0
	fwd = fwd.normalized()
	return fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0)


func get_compass_cardinal() -> String:
	var deg: float = get_compass_heading_deg()
	var dirs: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var idx: int = int(floor((deg + 22.5) / 45.0)) % 8
	return dirs[idx]


func _build_dashboard_compass() -> void:
	var visuals: Node3D = get_node_or_null("ChassisVisuals") as Node3D
	if visuals == null:
		return
	var housing: Node3D = Node3D.new()
	housing.name = "DashboardCompass"
	housing.position = car_spec.compass_pos if (car_spec != null and car_spec_id != "wagon") else Vector3(0.18, 0.62, -0.62)
	housing.rotation.x = car_spec.compass_rot_x if (car_spec != null and car_spec_id != "wagon") else 0.34
	visuals.add_child(housing)

	var casing_mat: StandardMaterial3D = StandardMaterial3D.new()
	casing_mat.albedo_color = Color(0.14, 0.14, 0.15)
	casing_mat.roughness = 0.55

	var dial_mat: StandardMaterial3D = StandardMaterial3D.new()
	dial_mat.albedo_color = Color(0.92, 0.88, 0.76)
	dial_mat.roughness = 0.72

	var red_mat: StandardMaterial3D = StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.86, 0.20, 0.18)
	red_mat.roughness = 0.42

	var case_mesh: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.056
	cm.bottom_radius = 0.062
	cm.height = 0.036
	cm.radial_segments = 14
	case_mesh.mesh = cm
	case_mesh.material_override = casing_mat
	housing.add_child(case_mesh)

	var dial_mesh: MeshInstance3D = MeshInstance3D.new()
	var dm: CylinderMesh = CylinderMesh.new()
	dm.top_radius = 0.048
	dm.bottom_radius = 0.048
	dm.height = 0.008
	dm.radial_segments = 14
	dial_mesh.mesh = dm
	dial_mesh.position.y = 0.017
	dial_mesh.material_override = dial_mat
	housing.add_child(dial_mesh)

	_compass_needle = Node3D.new()
	_compass_needle.name = "CompassNeedle"
	_compass_needle.position.y = 0.025
	housing.add_child(_compass_needle)

	var north_tip: MeshInstance3D = MeshInstance3D.new()
	var nm: BoxMesh = BoxMesh.new()
	nm.size = Vector3(0.010, 0.005, 0.040)
	north_tip.mesh = nm
	north_tip.position = Vector3(0.0, 0.0, -0.018)
	north_tip.material_override = red_mat
	_compass_needle.add_child(north_tip)

	var south_tip: MeshInstance3D = MeshInstance3D.new()
	var sm: BoxMesh = BoxMesh.new()
	sm.size = Vector3(0.009, 0.005, 0.034)
	south_tip.mesh = sm
	south_tip.position = Vector3(0.0, 0.0, 0.016)
	south_tip.material_override = casing_mat
	_compass_needle.add_child(south_tip)


func toggle_dome_light() -> void:
	dome_light_on = not dome_light_on
	_apply_dome_light()
	AudioManager.play_sfx("radio_click", -7.0, 1.25 if dome_light_on else 0.92)
	GameState.show_toast("Dome light On" if dome_light_on else "Dome light Off")


func _apply_dome_light() -> void:
	if _dome_light != null:
		_dome_light.visible = dome_light_on
	if _dome_lens_mat != null:
		_dome_lens_mat.emission_energy_multiplier = 1.45 if dome_light_on else 0.0
		_dome_lens_mat.albedo_color = Color(1.0, 0.72, 0.42) if dome_light_on else Color(0.76, 0.72, 0.66)


func _build_dashboard_cluster() -> void:
	var visuals: Node3D = get_node_or_null("ChassisVisuals") as Node3D
	if visuals == null:
		return
	_dashboard_cluster = DASHBOARD_CLUSTER_SCRIPT.new() as Node3D
	_dashboard_cluster.name = "DashboardCluster"
	_dashboard_cluster.position = car_spec.dashboard_cluster_pos if car_spec != null else Vector3(-0.36, 0.605, -0.492)
	_dashboard_cluster.rotation = Vector3(-0.20, 0.0, 0.0)
	visuals.add_child(_dashboard_cluster)


func _build_foot_pedals() -> void:
	var visuals: Node3D = get_node_or_null("ChassisVisuals") as Node3D
	if visuals == null:
		return
	var base_pos: Vector3 = car_spec.pedal_base_pos if car_spec != null else Vector3(-0.34, 0.24, -0.56)
	var root_pedals: Node3D = Node3D.new()
	root_pedals.name = "DriverPedals"
	root_pedals.position = base_pos
	visuals.add_child(root_pedals)

	var arm_mat: StandardMaterial3D = StandardMaterial3D.new()
	arm_mat.albedo_color = Color(0.22, 0.24, 0.26)
	arm_mat.metallic = 0.60
	arm_mat.roughness = 0.45

	var pad_mat: StandardMaterial3D = StandardMaterial3D.new()
	pad_mat.albedo_color = Color(0.10, 0.10, 0.11)
	pad_mat.roughness = 0.90

	var trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.76, 0.78, 0.80)
	trim_mat.metallic = 0.75
	trim_mat.roughness = 0.30

	# Brake pedal (left, wider rectangular pad)
	_brake_pedal_pivot = Node3D.new()
	_brake_pedal_pivot.name = "BrakePedalPivot"
	_brake_pedal_pivot.position = Vector3(-0.065, 0.16, 0.0)
	_brake_pedal_pivot.rotation.x = BRAKE_PEDAL_REST_ROT_X
	root_pedals.add_child(_brake_pedal_pivot)
	var b_arm: MeshInstance3D = MeshInstance3D.new()
	var b_arm_m: BoxMesh = BoxMesh.new()
	b_arm_m.size = Vector3(0.018, 0.235, 0.014)
	b_arm.mesh = b_arm_m
	b_arm.position = Vector3(0.0, -0.1175, 0.0)
	b_arm.material_override = arm_mat
	b_arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_brake_pedal_pivot.add_child(b_arm)
	var b_pad: MeshInstance3D = MeshInstance3D.new()
	var b_pad_m: BoxMesh = BoxMesh.new()
	b_pad_m.size = Vector3(0.082, 0.058, 0.014)
	b_pad.mesh = b_pad_m
	b_pad.position = Vector3(0.0, -0.225, 0.012)
	b_pad.rotation.x = -0.08
	b_pad.material_override = pad_mat
	b_pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_brake_pedal_pivot.add_child(b_pad)
	var b_trim: MeshInstance3D = MeshInstance3D.new()
	var b_trim_m: BoxMesh = BoxMesh.new()
	b_trim_m.size = Vector3(0.072, 0.008, 0.004)
	b_trim.mesh = b_trim_m
	b_trim.position = Vector3(0.0, 0.010, 0.008)
	b_trim.material_override = trim_mat
	b_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b_pad.add_child(b_trim)

	# Accelerator / gas pedal (right, taller narrow pad)
	_gas_pedal_pivot = Node3D.new()
	_gas_pedal_pivot.name = "GasPedalPivot"
	_gas_pedal_pivot.position = Vector3(0.065, 0.15, 0.0)
	_gas_pedal_pivot.rotation.x = GAS_PEDAL_REST_ROT_X
	root_pedals.add_child(_gas_pedal_pivot)
	var g_arm: MeshInstance3D = MeshInstance3D.new()
	var g_arm_m: BoxMesh = BoxMesh.new()
	g_arm_m.size = Vector3(0.016, 0.215, 0.012)
	g_arm.mesh = g_arm_m
	g_arm.position = Vector3(0.0, -0.1075, 0.0)
	g_arm.material_override = arm_mat
	g_arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gas_pedal_pivot.add_child(g_arm)
	var g_pad: MeshInstance3D = MeshInstance3D.new()
	var g_pad_m: BoxMesh = BoxMesh.new()
	g_pad_m.size = Vector3(0.050, 0.098, 0.014)
	g_pad.mesh = g_pad_m
	g_pad.position = Vector3(0.0, -0.215, 0.012)
	g_pad.rotation.x = -0.06
	g_pad.material_override = pad_mat
	g_pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gas_pedal_pivot.add_child(g_pad)
	var g_trim: MeshInstance3D = MeshInstance3D.new()
	var g_trim_m: BoxMesh = BoxMesh.new()
	g_trim_m.size = Vector3(0.038, 0.008, 0.004)
	g_trim.mesh = g_trim_m
	g_trim.position = Vector3(0.0, 0.024, 0.008)
	g_trim.material_override = trim_mat
	g_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g_pad.add_child(g_trim)


func _build_handbrake_lever() -> void:
	var visuals: Node3D = get_node_or_null("ChassisVisuals") as Node3D
	if visuals == null:
		return

	var vinyl_mat: StandardMaterial3D = StandardMaterial3D.new()
	vinyl_mat.albedo_color = Color(0.14, 0.14, 0.16)
	vinyl_mat.roughness = 0.86

	var steel_mat: StandardMaterial3D = StandardMaterial3D.new()
	steel_mat.albedo_color = Color(0.68, 0.70, 0.74)
	steel_mat.metallic = 0.55
	steel_mat.roughness = 0.36

	var btn_mat: StandardMaterial3D = StandardMaterial3D.new()
	btn_mat.albedo_color = Color(0.84, 0.18, 0.14)
	btn_mat.roughness = 0.45

	# Low-poly center console floor tunnel between the front seats
	var console: MeshInstance3D = MeshInstance3D.new()
	console.name = "CenterConsoleTunnel"
	var cm: BoxMesh = BoxMesh.new()
	cm.size = Vector3(0.22, 0.16, 0.72)
	console.mesh = cm
	console.position = Vector3(0.0, 0.22, -0.10)
	console.material_override = vinyl_mat
	console.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visuals.add_child(console)

	# Hinged handbrake lever pivot (0.0 = flat down/released, +0.62 rad = pulled ~35 deg up/locked)
	_handbrake_pivot = Node3D.new()
	_handbrake_pivot.name = "HandbrakeLeverPivot"
	_handbrake_pivot.position = car_spec.handbrake_pos if (car_spec != null and car_spec_id != "wagon") else Vector3(0.0, 0.30, 0.06)
	visuals.add_child(_handbrake_pivot)

	var boot: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.09, 0.05, 0.14)
	boot.mesh = bm
	boot.position = Vector3(0.0, 0.015, -0.02)
	boot.material_override = vinyl_mat
	boot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_handbrake_pivot.add_child(boot)

	var shaft: MeshInstance3D = MeshInstance3D.new()
	var shm: BoxMesh = BoxMesh.new()
	shm.size = Vector3(0.024, 0.024, 0.24)
	shaft.mesh = shm
	shaft.position = Vector3(0.0, 0.04, -0.12)
	shaft.material_override = steel_mat
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_handbrake_pivot.add_child(shaft)

	var grip: MeshInstance3D = MeshInstance3D.new()
	var gm: BoxMesh = BoxMesh.new()
	gm.size = Vector3(0.046, 0.046, 0.15)
	grip.mesh = gm
	grip.position = Vector3(0.0, 0.04, -0.25)
	grip.material_override = vinyl_mat
	grip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_handbrake_pivot.add_child(grip)

	var btn: MeshInstance3D = MeshInstance3D.new()
	var btm: BoxMesh = BoxMesh.new()
	btm.size = Vector3(0.024, 0.024, 0.032)
	btn.mesh = btm
	btn.position = Vector3(0.0, 0.04, -0.335)
	btn.material_override = btn_mat
	btn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_handbrake_pivot.add_child(btn)

	_interact_handbrake = InteractablePart.new()
	_interact_handbrake.name = "InteractHandbrake"
	_interact_handbrake.part_action = "toggle_handbrake"
	_interact_handbrake.position = Vector3(0.0, 0.042, -0.19)
	_handbrake_shape = CollisionShape3D.new()
	var hbs: BoxShape3D = BoxShape3D.new()
	hbs.size = Vector3(0.09, 0.085, 0.32)
	_handbrake_shape.shape = hbs
	_interact_handbrake.add_child(_handbrake_shape)
	_handbrake_pivot.add_child(_interact_handbrake)


func reset_upgrades_to_stock() -> void:
	for k: String in ["engine", "radiator", "gearbox", "exhaust", "suspension", "tires", "headlights", "roof_rack"]:
		upgrade_levels[k] = 1
	if car_spec != null:
		spring_stiffness = car_spec.spring_stiffness
		bump_damping = car_spec.bump_damping
		rebound_damping = car_spec.rebound_damping
		anti_roll_stiffness = car_spec.anti_roll_stiffness
		front_mu_lat = car_spec.front_mu_lat
		rear_mu_lat = car_spec.rear_mu_lat
		front_mu_long = car_spec.front_mu_long
		rear_mu_long = car_spec.rear_mu_long
	else:
		spring_stiffness = 14800.0
		bump_damping = 1900.0
		rebound_damping = 2900.0
		anti_roll_stiffness = 3800.0
		front_mu_lat = 1.08
		rear_mu_lat = 0.98
		front_mu_long = 1.08
		rear_mu_long = 1.04
	dirt_mu_bonus = 0.12
	if _roof_rack_visuals != null:
		_roof_rack_visuals.visible = false
	if _roof_cargo_shape != null:
		_roof_cargo_shape.disabled = true
	radio_on = false
	radio_station_id = 0
	window_arm_resting = false
	passenger_window_arm_resting = false
	handbrake_key_held = false
	handbrake_anim_timer = 0.0
	handbrake_anim_seat = 0
	_recalculate_performance_stats()
	_apply_rally_bar_visibility()
	_apply_headlights()


func _build_dashboard_radio() -> void:
	var visuals: Node3D = get_node_or_null("ChassisVisuals") as Node3D
	if visuals == null:
		return
	var deck: Node3D = Node3D.new()
	deck.name = "DashboardRadioDeck"
	deck.position = car_spec.radio_pos if (car_spec != null and car_spec_id != "wagon") else Vector3(0.0, 0.545, -0.515)
	deck.rotation = Vector3(car_spec.radio_rot_x if (car_spec != null and car_spec_id != "wagon") else -0.18, 0.0, 0.0)
	visuals.add_child(deck)

	var bezel_mat: StandardMaterial3D = StandardMaterial3D.new()
	bezel_mat.albedo_color = Color(0.11, 0.12, 0.13)
	bezel_mat.roughness = 0.78

	var slot_mat: StandardMaterial3D = StandardMaterial3D.new()
	slot_mat.albedo_color = Color(0.04, 0.04, 0.05)
	slot_mat.roughness = 0.9

	var knob_mat: StandardMaterial3D = StandardMaterial3D.new()
	knob_mat.albedo_color = Color(0.62, 0.64, 0.66)
	knob_mat.metallic = 0.45
	knob_mat.roughness = 0.35

	var bezel: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.20, 0.072, 0.05)
	bezel.mesh = bm
	bezel.material_override = bezel_mat
	bezel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deck.add_child(bezel)

	var slot: MeshInstance3D = MeshInstance3D.new()
	var sm: BoxMesh = BoxMesh.new()
	sm.size = Vector3(0.11, 0.014, 0.012)
	slot.mesh = sm
	slot.position = Vector3(0.0, -0.014, 0.024)
	slot.material_override = slot_mat
	slot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deck.add_child(slot)

	_radio_lcd_mat = StandardMaterial3D.new()
	_radio_lcd_mat.albedo_color = Color(0.88, 0.76, 0.36)
	_radio_lcd_mat.emission_enabled = true
	_radio_lcd_mat.emission = Color(0.95, 0.78, 0.32)
	_radio_lcd_mat.emission_energy_multiplier = 0.08
	_radio_lcd_mat.roughness = 0.3

	var lcd: MeshInstance3D = MeshInstance3D.new()
	var lm: BoxMesh = BoxMesh.new()
	lm.size = Vector3(0.105, 0.019, 0.008)
	lcd.mesh = lm
	lcd.position = Vector3(0.0, 0.016, 0.025)
	lcd.material_override = _radio_lcd_mat
	lcd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deck.add_child(lcd)

	_radio_lcd_label = Label3D.new()
	_radio_lcd_label.name = "RadioLCDText"
	_radio_lcd_label.position = Vector3(0.0, 0.016, 0.0305)
	_radio_lcd_label.pixel_size = 0.00042
	_radio_lcd_label.font_size = 15
	_radio_lcd_label.line_spacing = -2.0
	_radio_lcd_label.outline_size = 0
	_radio_lcd_label.shaded = false
	_radio_lcd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_radio_lcd_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_radio_lcd_label.modulate = Color(0.12, 0.09, 0.03, 0.35)
	_radio_lcd_label.text = "RADIO OFF"
	deck.add_child(_radio_lcd_label)

	for kx: float in [-0.076, 0.076]:
		var knob: MeshInstance3D = MeshInstance3D.new()
		var km: CylinderMesh = CylinderMesh.new()
		km.top_radius = 0.012
		km.bottom_radius = 0.013
		km.height = 0.018
		km.radial_segments = 10
		knob.mesh = km
		knob.position = Vector3(kx, 0.0, 0.028)
		knob.rotation.x = PI * 0.5
		knob.material_override = knob_mat
		knob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		deck.add_child(knob)

	_interact_radio = InteractablePart.new()
	_interact_radio.name = "InteractRadio"
	_interact_radio.part_action = "cycle_radio"
	_interact_radio.position = Vector3(0.0, 0.0, 0.02)
	_radio_shape = CollisionShape3D.new()
	var rs: BoxShape3D = BoxShape3D.new()
	rs.size = Vector3(0.24, 0.12, 0.14)
	_radio_shape.shape = rs
	_interact_radio.add_child(_radio_shape)
	deck.add_child(_interact_radio)


func _setup_vehicle_3d_audio() -> void:
	_car_radio_3d = AudioStreamPlayer3D.new()
	_car_radio_3d.name = "CarRadio3D"
	_car_radio_3d.position = Vector3(0.0, 0.56, -0.45)
	_car_radio_3d.bus = "Radio"
	_car_radio_3d.unit_size = 1.8
	_car_radio_3d.max_distance = 24.0
	_car_radio_3d.max_db = AudioManager.EXTERIOR_OPEN_RADIO_DB
	_car_radio_3d.volume_db = AudioManager.EXTERIOR_OPEN_RADIO_DB
	_car_radio_3d.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_car_radio_3d.attenuation_filter_cutoff_hz = 16000.0
	add_child(_car_radio_3d)
	_car_engine_3d = AudioStreamPlayer3D.new()
	_car_engine_3d.name = "CarEngine3D"
	_car_engine_3d.position = Vector3(0.0, 0.50, -1.55)
	_car_engine_3d.bus = "Vehicle"
	_car_engine_3d.unit_size = 2.4
	_car_engine_3d.max_distance = 18.0
	add_child(_car_engine_3d)
	if car_spec_id == "wagon" or GameState.get_active_vehicle() == self:
		_bind_vehicle_audio_to_manager()


func cycle_car_radio_station() -> String:
	GameState.set_active_vehicle(self)
	_bind_vehicle_audio_to_manager()
	var track_label: String = AudioManager.cycle_radio()
	radio_station_id = AudioManager.radio_track
	radio_on = radio_station_id > 0
	GameState.show_toast(track_label)
	return track_label


func next_car_radio_track() -> String:
	if not radio_on or radio_station_id <= 0 or AudioManager.radio_track <= 0:
		return ""
	var next_lbl: String = AudioManager.next_radio_track()
	if not next_lbl.is_empty():
		GameState.show_toast("♪ %s" % next_lbl)
	return next_lbl


func _update_radio_lcd(_label_text: String = "") -> void:
	if _radio_lcd_label == null:
		return
	if not radio_on or radio_station_id <= 0 or AudioManager.radio_track <= 0:
		_radio_lcd_label.text = "RADIO OFF"
		_radio_lcd_label.modulate = Color(0.12, 0.09, 0.03, 0.35)
		return
	var st_name: String = AudioManager.get_current_station_name().to_upper()
	var tr_title: String = AudioManager.get_current_track_title()
	if tr_title.length() > 18:
		tr_title = tr_title.substr(0, 17) + "…"
	_radio_lcd_label.text = "%s\n%s" % [st_name, tr_title]
	_radio_lcd_label.modulate = Color(0.08, 0.06, 0.02, 0.96)


func _bind_vehicle_audio_to_manager() -> void:
	if _car_radio_3d != null:
		AudioManager.register_car_radio_player(_car_radio_3d)
	if _car_engine_3d != null:
		AudioManager.register_car_engine_player(_car_engine_3d)


func apply_saved_transform(pos: Vector3, rot_euler: Vector3, pbrake: bool, hl_on: bool, d_type: int) -> void:
	global_transform = Transform3D(Basis.from_euler(rot_euler), pos)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	sleeping = false
	parking_brake_engaged = pbrake
	handbrake_on = pbrake or (not is_occupied)
	headlights_on = hl_on
	drive_type = clampi(d_type, 0, 2) as DriveType
	fuel = clampf(GameState.car_fuel, 0.0, max_fuel)
	engine_condition = clampf(GameState.car_condition, 10.0, 100.0)
	trip_odometer_km = maxf(0.0, GameState.trip_odometer_km)
	_build_performance_upgrade_nodes()
	_setup_engine_bay_visuals()
	_sync_persistent_upgrades()
	_apply_headlights()
	reset_physics_interpolation()
	if _chase_pivot != null:
		_chase_pivot.global_position = global_position + Vector3(0.0, 1.35, 0.0)
		_chase_pivot.reset_physics_interpolation()


func set_parking_brake(engaged: bool, play_audio: bool = true) -> void:
	if parking_brake_engaged == engaged:
		return
	parking_brake_engaged = engaged
	sleeping = false
	handbrake_on = parking_brake_engaged or handbrake_key_held or (is_occupied and Input.is_action_pressed("jump_handbrake"))
	if is_occupied:
		if window_arm_resting:
			window_arm_resting = false
		handbrake_anim_timer = HANDBRAKE_ANIM_DURATION
		handbrake_anim_seat = 1
	elif is_passenger_occupied:
		handbrake_anim_timer = HANDBRAKE_ANIM_DURATION
		handbrake_anim_seat = 2
	if play_audio:
		AudioManager.play_sfx("handbrake_pull" if engaged else "handbrake_release", -6.0, 1.0)
	GameState.show_toast("Handbrake pulled — car locked." if engaged else "Handbrake released.")


func toggle_parking_brake() -> void:
	set_parking_brake(not parking_brake_engaged, true)


func _update_cockpit_interaction() -> void:
	if GameState.is_admin_panel_open:
		if _cockpit_target != null or not _cockpit_highlighted.is_empty():
			_clear_cockpit_highlight()
			GameState.set_interaction_prompt("")
		return
	if _cockpit_camera == null:
		return
	var origin: Vector3 = _cockpit_camera.global_position
	var end_pt: Vector3 = origin - _cockpit_camera.global_basis.z * 1.75
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, end_pt, 16)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		var col: Object = hit.get("collider")
		if col is InteractablePart:
			var part: InteractablePart = col as InteractablePart
			var allowed_actions: Array[String] = []
			if is_passenger_occupied:
				allowed_actions = ["toggle_handbrake", "toggle_glovebox", "cycle_radio", "passenger_window_switch", "toggle_door_r_latch", "toggle_passenger_window_arm"]
			else:
				allowed_actions = ["toggle_handbrake", "toggle_glovebox", "cycle_radio", "driver_window_switch", "toggle_door_l_latch", "toggle_window_arm"]
			if part.part_action in allowed_actions:
				if _cockpit_target != part:
					_clear_cockpit_highlight()
					_cockpit_target = part
					for m: MeshInstance3D in part.get_highlight_meshes():
						m.material_overlay = _cockpit_highlight_mat
						_cockpit_highlighted.append(m)
				GameState.set_interaction_prompt(get_part_prompt(part.part_action))
				return
	if _cockpit_target != null or not _cockpit_highlighted.is_empty():
		_clear_cockpit_highlight()
	GameState.set_interaction_prompt("[E] Exit Car" if ((is_occupied and is_door_l_open) or (is_passenger_occupied and is_door_r_open)) else "")


func _clear_cockpit_highlight() -> void:
	for m: MeshInstance3D in _cockpit_highlighted:
		if is_instance_valid(m):
			m.material_overlay = null
	_cockpit_highlighted.clear()
	_cockpit_target = null


func recover_to_nearest_road(player_node: Node3D = null) -> bool:
	var world: Node = get_tree().current_scene
	if world == null:
		return false
	var pen: Variant = world.get("peninsula")
	if pen == null:
		return false
	var roads_var: Variant = pen.get("roads")
	if not (roads_var is Dictionary):
		return false
	var roads: Dictionary = roads_var as Dictionary

	var best_dist_sq: float = INF
	var best_pos: Vector3 = Vector3.ZERO
	var best_curve: Curve3D = null
	var best_off: float = 0.0
	var found_asphalt: bool = false

	for pass_idx: int in range(2):
		for rid: Variant in roads.keys():
			var rdict: Dictionary = roads[rid] as Dictionary
			if pass_idx == 0 and str(rdict.get("surface", "asphalt")) != "asphalt":
				continue
			var c: Curve3D = rdict.get("curve") as Curve3D
			if c == null or c.get_point_count() < 2 or c.get_baked_length() < 10.0:
				continue
			var off: float = c.get_closest_offset(global_position)
			var pt: Vector3 = c.sample_baked(off)
			var d_sq: float = pt.distance_squared_to(global_position)
			if d_sq < best_dist_sq:
				best_dist_sq = d_sq
				best_pos = pt
				best_curve = c
				best_off = off
				if pass_idx == 0:
					found_asphalt = true
		if found_asphalt:
			break

	if best_curve == null:
		GameState.show_toast("No nearby road found to recover to.")
		return false

	var c_len: float = best_curve.get_baked_length()
	var p0: Vector3 = best_curve.sample_baked(maxf(0.0, best_off - 3.0))
	var p1: Vector3 = best_curve.sample_baked(minf(c_len, best_off + 3.0))
	var fwd: Vector3 = Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
	if fwd.length_squared() < 0.001:
		fwd = Vector3(0.0, 0.0, -1.0)
	fwd = fwd.normalized()
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()

	# Pick an obstacle-free recovery slot so player is never teleported behind/inside a broken car or traffic!
	var slots: Array[Vector2] = [
		Vector2(0.0, 2.0),
		Vector2(0.0, -1.8),
		Vector2(11.0, 2.0),
		Vector2(-11.0, 2.0),
		Vector2(14.0, -1.8),
		Vector2(-14.0, -1.8)
	]
	var hazard_pts: Array[Vector3] = []
	for gname: String in ["road_hazards", "traffic_cars"]:
		for hn: Node in get_tree().get_nodes_in_group(gname):
			var h3: Node3D = hn as Node3D
			if h3 == null:
				continue
			if gname == "traffic_cars":
				hazard_pts.append(h3.global_position)
			else:
				for ch_n: Node in h3.get_children():
					var ch3: Node3D = ch_n as Node3D
					if ch3 != null:
						hazard_pts.append(ch3.global_position)

	var target_pos: Vector3 = best_pos + right * 2.0 + Vector3(0.0, 0.58, 0.0)
	for sl: Vector2 in slots:
		var cand_off: float = clampf(best_off + sl.x, 1.0, maxf(1.0, c_len - 1.0))
		var cp: Vector3 = best_curve.sample_baked(cand_off)
		var cp0: Vector3 = best_curve.sample_baked(maxf(0.0, cand_off - 2.0))
		var cp1: Vector3 = best_curve.sample_baked(minf(c_len, cand_off + 2.0))
		var cfwd: Vector3 = Vector3(cp1.x - cp0.x, 0.0, cp1.z - cp0.z)
		if cfwd.length_squared() < 0.001:
			cfwd = fwd
		cfwd = cfwd.normalized()
		var cright: Vector3 = cfwd.cross(Vector3.UP).normalized()
		var cand_pos: Vector3 = cp + cright * sl.y + Vector3(0.0, 0.58, 0.0)
		var blocked: bool = false
		for hp: Vector3 in hazard_pts:
			if Vector2(cand_pos.x - hp.x, cand_pos.z - hp.z).length() < 7.5:
				blocked = true
				break
		if not blocked:
			target_pos = cand_pos
			fwd = cfwd
			break

	global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), target_pos)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	sleeping = false
	parking_brake_engaged = true
	handbrake_on = true
	handbrake_key_held = false
	radio_on = false
	radio_station_id = 0
	AudioManager.reset_radio_off()
	reset_physics_interpolation()
	if _chase_pivot != null:
		_chase_pivot.reset_physics_interpolation()

	if player_node != null and is_instance_valid(player_node):
		player_node.global_position = global_transform * Vector3(-2.1, 0.15, 0.0)
		if player_node is CharacterBody3D:
			(player_node as CharacterBody3D).velocity = Vector3.ZERO
		player_node.reset_physics_interpolation()

	AudioManager.play_sfx("wrench", -8.0, 0.95)
	GameState.show_toast("Car recovered to nearest road! Handbrake ON — click console lever to release.")
	return true


func _polish_rearview_mirror() -> void:
	var visuals: Node3D = get_node_or_null("ChassisVisuals") as Node3D
	if visuals == null:
		return
	var mir_root: Node3D = Node3D.new()
	mir_root.name = "RearviewMirrorMount"
	mir_root.position = car_spec.rearview_mirror_pos if car_spec != null else Vector3(0.0, 1.005, -0.47)
	visuals.add_child(mir_root)
	var dark_mat: StandardMaterial3D = StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.11, 0.12, 0.13)
	dark_mat.roughness = 0.78

	# Ceiling mounting pad
	var pad: MeshInstance3D = MeshInstance3D.new()
	var pbm: BoxMesh = BoxMesh.new()
	pbm.size = Vector3(0.044, 0.016, 0.044)
	pad.mesh = pbm
	pad.position = Vector3(0.0, 0.020, -0.012)
	pad.material_override = dark_mat
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mir_root.add_child(pad)

	# Slim angled stalk connecting pad cleanly to mirror housing
	var stalk: MeshInstance3D = MeshInstance3D.new()
	var sbm: BoxMesh = BoxMesh.new()
	sbm.size = Vector3(0.016, 0.048, 0.016)
	stalk.mesh = sbm
	stalk.position = Vector3(0.0, -0.008, -0.004)
	stalk.rotation.x = 0.28
	stalk.material_override = dark_mat
	stalk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mir_root.add_child(stalk)

	# Cohesive mirror shell housing (recessed bezel rim wraps live mirror glass cleanly)
	var body: MeshInstance3D = MeshInstance3D.new()
	var bbm: BoxMesh = BoxMesh.new()
	bbm.size = Vector3(0.184, 0.056, 0.024)
	body.mesh = bbm
	body.position = Vector3(0.0, -0.038, 0.002)
	body.material_override = dark_mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mir_root.add_child(body)

	var rail_defs: Array = [
		[Vector3(0.184, 0.006, 0.008), Vector3(0.0, -0.013, 0.014)],
		[Vector3(0.184, 0.006, 0.008), Vector3(0.0, -0.063, 0.014)],
		[Vector3(0.009, 0.056, 0.008), Vector3(-0.0875, -0.038, 0.014)],
		[Vector3(0.009, 0.056, 0.008), Vector3(0.0875, -0.038, 0.014)],
	]
	for rd: Array in rail_defs:
		var rail: MeshInstance3D = MeshInstance3D.new()
		var rbm: BoxMesh = BoxMesh.new()
		rbm.size = rd[0] as Vector3
		rail.mesh = rbm
		rail.position = rd[1] as Vector3
		rail.material_override = dark_mat
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mir_root.add_child(rail)

	_build_air_freshener(mir_root)


func _build_air_freshener(mir_root: Node3D) -> void:
	_air_freshener_pivot = Node3D.new()
	_air_freshener_pivot.name = "AirFreshenerPivot"
	_air_freshener_pivot.position = Vector3(0.0, -0.066, 0.002)
	mir_root.add_child(_air_freshener_pivot)

	var cord: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.0018
	cm.bottom_radius = 0.0018
	cm.height = 0.062
	cm.radial_segments = 6
	cord.mesh = cm
	cord.position = Vector3(0.0, -0.031, 0.0)
	var cord_mat: StandardMaterial3D = StandardMaterial3D.new()
	cord_mat.albedo_color = Color(0.14, 0.14, 0.15)
	cord_mat.roughness = 0.9
	cord.material_override = cord_mat
	cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_air_freshener_pivot.add_child(cord)

	var tex: ImageTexture = _make_air_freshener_texture()
	var card_mat: StandardMaterial3D = StandardMaterial3D.new()
	card_mat.albedo_texture = tex
	card_mat.roughness = 0.88
	card_mat.cull_mode = BaseMaterial3D.CULL_BACK
	card_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	card_mat.alpha_scissor_threshold = 0.5

	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(0.052, 0.072)

	var card: MeshInstance3D = MeshInstance3D.new()
	card.name = "AirFreshenerCard"
	card.mesh = qm
	card.position = Vector3(0.0, -0.094, 0.0009)
	card.material_override = card_mat
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_air_freshener_pivot.add_child(card)

	var card_back: MeshInstance3D = MeshInstance3D.new()
	card_back.name = "AirFreshenerCardBack"
	card_back.mesh = qm
	card_back.position = Vector3(0.0, 0.0, -0.0018)
	card_back.rotation.y = PI
	card_back.material_override = card_mat
	card_back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.add_child(card_back)


func _make_air_freshener_texture() -> ImageTexture:
	var w: int = 128
	var h: int = 176
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var clear: Color = Color(0.0, 0.0, 0.0, 0.0)
	var bg: Color = Color(0.95, 0.94, 0.91, 1.0)
	var ink: Color = Color(0.09, 0.09, 0.10, 1.0)
	img.fill(clear)
	# Crisp rounded-rectangle card silhouette + inner border
	var corner_r: float = 14.0
	var cx: float = float(w) * 0.5
	var cy: float = float(h) * 0.5
	var hx: float = float(w) * 0.5 - corner_r
	var hy: float = float(h) * 0.5 - corner_r
	for y: int in range(h):
		for x: int in range(w):
			var qx: float = maxf(absf(float(x) + 0.5 - cx) - hx, 0.0)
			var qy: float = maxf(absf(float(y) + 0.5 - cy) - hy, 0.0)
			var dist_out: float = sqrt(qx * qx + qy * qy) - corner_r
			if dist_out > 0.0:
				img.set_pixel(x, y, clear)
			elif dist_out > -4.0:
				img.set_pixel(x, y, bg)
			elif dist_out > -8.5:
				img.set_pixel(x, y, ink)
			else:
				img.set_pixel(x, y, bg)
	# Bold centered retro "37" centerpiece (y = 38..122, uniform ~12 px strokes)
	# Digit "3" (x = 22..59)
	for y: int in range(38, 123):
		for x: int in range(22, 60):
			var in_top: bool = y <= 49 and x >= 23 and x <= 57
			var in_mid: bool = y >= 74 and y <= 85 and x >= 32 and x <= 57
			var in_bot: bool = y >= 111 and x >= 23 and x <= 57
			var in_spine_top: bool = x >= 47 and x <= 59 and y >= 42 and y <= 77
			var in_spine_bot: bool = x >= 47 and x <= 59 and y >= 82 and y <= 118
			if in_top or in_mid or in_bot or in_spine_top or in_spine_bot:
				# Subtle rounded notches on outer right corners & middle pinch
				var corner_cut: bool = (x > 55 and y < 42) or (x > 55 and y > 118) or (x > 56 and y >= 77 and y <= 82)
				if not corner_cut:
					img.set_pixel(x, y, ink)
	# Digit "7" (x = 69..106)
	for y: int in range(38, 50):
		for x: int in range(69, 107):
			img.set_pixel(x, y, ink)
	for y: int in range(49, 57):
		for x: int in range(69, 78):
			img.set_pixel(x, y, ink)
	for y: int in range(46, 123):
		var t: float = float(y - 46) / 76.0
		var lx: int = clampi(int(round(lerpf(94.0, 74.0, t))), 69, 106)
		var rx: int = clampi(lx + 12, 69, 106)
		for x: int in range(lx, rx + 1):
			img.set_pixel(x, y, ink)
	# Small hole dot at top + crisp retro bottom badge bar ("94")
	for y: int in range(13, 25):
		for x: int in range(58, 70):
			var dx: float = float(x - 64)
			var dy: float = float(y - 19)
			if dx * dx + dy * dy <= 25.0:
				img.set_pixel(x, y, ink)
	for y: int in range(138, 158):
		for x: int in range(22, w - 22):
			img.set_pixel(x, y, ink)
	# Crisp white "94" cutout inside bottom bar
	for y: int in range(142, 154):
		for x: int in range(52, 62):
			if y == 142 or y == 147 or y == 153 or (x == 52 and y <= 147) or x == 61:
				img.set_pixel(x, y, bg)
		for x: int in range(66, 76):
			if (x == 66 and y <= 148) or y == 148 or x == 74:
				img.set_pixel(x, y, bg)
	return ImageTexture.create_from_image(img)


func _update_air_freshener(delta: float) -> void:
	if _air_freshener_pivot == null:
		return
	var dt: float = minf(delta, 0.05)
	if dt <= 0.0001:
		return
	var accel_l: Vector3 = Vector3.ZERO
	if _has_prev_car_vel:
		var accel_w: Vector3 = (linear_velocity - _prev_car_vel) / dt
		if accel_w.length() < 28.0:
			accel_l = global_basis.inverse() * accel_w
	_prev_car_vel = linear_velocity
	_has_prev_car_vel = true

	var breeze_z: float = sin(float(Time.get_ticks_msec()) * 0.0021) * 0.14
	var acc_z: float = -26.0 * _af_ang_z - 3.8 * _af_vel_z + clampf(-accel_l.x * 1.15, -14.0, 14.0) + breeze_z
	var acc_x: float = -26.0 * _af_ang_x - 3.8 * _af_vel_x + clampf(accel_l.z * 0.95, -12.0, 12.0)
	_af_vel_z += acc_z * dt
	_af_vel_x += acc_x * dt
	_af_ang_z = clampf(_af_ang_z + _af_vel_z * dt, -0.46, 0.46)
	_af_ang_x = clampf(_af_ang_x + _af_vel_x * dt, -0.36, 0.36)
	_air_freshener_pivot.rotation = Vector3(_af_ang_x, 0.0, _af_ang_z)


func _build_brake_bounce_light() -> void:
	# Strictly rearward-facing SpotLight3Ds outside rear lenses so ZERO red light bleeds into trunk or cabin!
	_brake_bounce_light = null
	var bl_pos: Vector3 = car_spec.brake_spot_l_pos if (car_spec != null and car_spec_id != "wagon") else Vector3(-0.71, 0.36, 2.38)
	var br_pos: Vector3 = car_spec.brake_spot_r_pos if (car_spec != null and car_spec_id != "wagon") else Vector3(0.71, 0.36, 2.38)
	for side_cfg: Array in [["BrakeSpotL", bl_pos, -1.0], ["BrakeSpotR", br_pos, 1.0]]:
		var sp: SpotLight3D = SpotLight3D.new()
		sp.name = String(side_cfg[0])
		sp.position = side_cfg[1] as Vector3
		sp.rotation_degrees = Vector3(-16.0, 180.0, 0.0)
		sp.light_color = Color(1.0, 0.10, 0.06)
		sp.light_energy = 0.0
		sp.spot_range = 6.2
		sp.spot_angle = 52.0
		sp.spot_attenuation = 1.5
		sp.shadow_enabled = false
		add_child(sp)
		if float(side_cfg[2]) < 0.0:
			_brake_spot_l = sp
		else:
			_brake_spot_r = sp


func _build_interior_door_latch() -> void:
	if _door_pivot_l == null:
		return
	var latch_pos: Vector3 = car_spec.door_latch_local_pos if car_spec != null else Vector3(0.098, 0.165, 0.44)
	var latch_root: Node3D = Node3D.new()
	latch_root.name = "InteriorDoorLatchL"
	latch_root.position = latch_pos
	_door_pivot_l.add_child(latch_root)

	var bezel_mat: StandardMaterial3D = StandardMaterial3D.new()
	bezel_mat.albedo_color = Color(0.11, 0.11, 0.13)
	bezel_mat.roughness = 0.76
	var bezel: MeshInstance3D = MeshInstance3D.new()
	bezel.name = "LatchBezel"
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.018, 0.046, 0.115)
	bezel.mesh = bm
	bezel.material_override = bezel_mat
	bezel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	latch_root.add_child(bezel)

	_interior_latch_lever = Node3D.new()
	_interior_latch_lever.name = "LatchLeverPivot"
	_interior_latch_lever.position = Vector3(0.008, 0.0, -0.036)
	latch_root.add_child(_interior_latch_lever)

	var chrome_mat: StandardMaterial3D = StandardMaterial3D.new()
	chrome_mat.albedo_color = Color(0.76, 0.78, 0.80)
	chrome_mat.metallic = 0.78
	chrome_mat.roughness = 0.28
	var lever_mesh: MeshInstance3D = MeshInstance3D.new()
	lever_mesh.name = "LatchLeverMesh"
	var lm: BoxMesh = BoxMesh.new()
	lm.size = Vector3(0.014, 0.020, 0.082)
	lever_mesh.mesh = lm
	lever_mesh.position = Vector3(0.006, 0.0, 0.036)
	lever_mesh.material_override = chrome_mat
	lever_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_interior_latch_lever.add_child(lever_mesh)

	_interior_latch_area = InteractablePart.new()
	_interior_latch_area.name = "InteractDoorLatchL"
	_interior_latch_area.part_action = "toggle_door_l_latch"
	_interior_latch_area.position = latch_pos + Vector3(0.02, 0.0, 0.0)
	_interior_latch_area.collision_layer = 0
	_interior_latch_area.collision_mask = 0
	_interior_latch_shape = CollisionShape3D.new()
	var l_box: BoxShape3D = BoxShape3D.new()
	l_box.size = Vector3(0.08, 0.09, 0.14)
	_interior_latch_shape.shape = l_box
	_interior_latch_shape.disabled = true
	_interior_latch_area.add_child(_interior_latch_shape)
	_door_pivot_l.add_child(_interior_latch_area)


func _build_interior_door_latch_r() -> void:
	if _door_pivot_r == null:
		return
	var l_pos: Vector3 = car_spec.door_latch_local_pos if car_spec != null else Vector3(0.098, 0.165, 0.44)
	var latch_pos: Vector3 = Vector3(-l_pos.x, l_pos.y, l_pos.z)
	var latch_root: Node3D = Node3D.new()
	latch_root.name = "InteriorDoorLatchR"
	latch_root.position = latch_pos
	_door_pivot_r.add_child(latch_root)

	var bezel_mat: StandardMaterial3D = StandardMaterial3D.new()
	bezel_mat.albedo_color = Color(0.11, 0.11, 0.13)
	bezel_mat.roughness = 0.76
	var bezel: MeshInstance3D = MeshInstance3D.new()
	bezel.name = "LatchBezelR"
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.018, 0.046, 0.115)
	bezel.mesh = bm
	bezel.material_override = bezel_mat
	bezel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	latch_root.add_child(bezel)

	_interior_latch_r_lever = Node3D.new()
	_interior_latch_r_lever.name = "LatchLeverPivotR"
	_interior_latch_r_lever.position = Vector3(-0.008, 0.0, -0.036)
	latch_root.add_child(_interior_latch_r_lever)

	var chrome_mat: StandardMaterial3D = StandardMaterial3D.new()
	chrome_mat.albedo_color = Color(0.76, 0.78, 0.80)
	chrome_mat.metallic = 0.78
	chrome_mat.roughness = 0.28
	var lever_mesh: MeshInstance3D = MeshInstance3D.new()
	lever_mesh.name = "LatchLeverMeshR"
	var lm: BoxMesh = BoxMesh.new()
	lm.size = Vector3(0.014, 0.020, 0.082)
	lever_mesh.mesh = lm
	lever_mesh.position = Vector3(-0.006, 0.0, 0.036)
	lever_mesh.material_override = chrome_mat
	lever_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_interior_latch_r_lever.add_child(lever_mesh)

	_interior_latch_r_area = InteractablePart.new()
	_interior_latch_r_area.name = "InteractDoorLatchR"
	_interior_latch_r_area.part_action = "toggle_door_r_latch"
	_interior_latch_r_area.position = latch_pos + Vector3(-0.02, 0.0, 0.0)
	_interior_latch_r_area.collision_layer = 0
	_interior_latch_r_area.collision_mask = 0
	_interior_latch_r_shape = CollisionShape3D.new()
	var l_box: BoxShape3D = BoxShape3D.new()
	l_box.size = Vector3(0.08, 0.09, 0.14)
	_interior_latch_r_shape.shape = l_box
	_interior_latch_r_shape.disabled = true
	_interior_latch_r_area.add_child(_interior_latch_r_shape)
	_door_pivot_r.add_child(_interior_latch_r_area)


func _build_seat_colliders() -> void:
	for old_c: Node in get_children():
		if old_c.name.begins_with("SeatCol_"):
			remove_child(old_c)
			old_c.queue_free()
	var sx: float = car_spec.front_seat_x if car_spec != null else 0.35
	var f_base: Vector2 = car_spec.front_seat_base_yz if car_spec != null else Vector2(0.20, 0.02)
	var f_back: Vector2 = car_spec.front_seat_back_yz if car_spec != null else Vector2(0.54, 0.24)
	var f_bh: float = car_spec.front_seat_back_height if car_spec != null else 0.62
	var con: Vector2 = car_spec.console_barrier_yz if car_spec != null else Vector2(0.32, 0.10)
	var defs: Array = [
		["SeatCol_FrontL_Base", Vector3(0.46, 0.14, 0.46), Vector3(-sx, f_base.x, f_base.y), 0.0],
		["SeatCol_FrontL_Back", Vector3(0.46, f_bh, 0.12), Vector3(-sx, f_back.x, f_back.y), -0.14],
		["SeatCol_FrontR_Base", Vector3(0.46, 0.14, 0.46), Vector3(sx, f_base.x, f_base.y), 0.0],
		["SeatCol_FrontR_Back", Vector3(0.46, f_bh, 0.12), Vector3(sx, f_back.x, f_back.y), -0.14],
		["SeatCol_CenterConsole", Vector3(0.22, 0.24, 0.68), Vector3(0.0, con.x, con.y), 0.0]
	]
	if car_spec == null or car_spec.has_rear_seat_collider:
		var r_base: Vector2 = car_spec.rear_seat_base_yz if car_spec != null else Vector2(0.20, 0.78)
		var r_back: Vector2 = car_spec.rear_seat_back_yz if car_spec != null else Vector2(0.50, 0.96)
		var r_bh: float = car_spec.rear_seat_back_height if car_spec != null else 0.72
		defs.append(["SeatCol_Rear_Base", Vector3(1.36, 0.18, 0.44), Vector3(0.0, r_base.x, r_base.y), 0.0])
		defs.append(["SeatCol_Rear_Back", Vector3(1.38, r_bh, 0.14), Vector3(0.0, r_back.x, r_back.y), 0.0])
	for d: Array in defs:
		var cs: CollisionShape3D = CollisionShape3D.new()
		cs.name = String(d[0])
		var bs: BoxShape3D = BoxShape3D.new()
		bs.size = d[1] as Vector3
		cs.shape = bs
		cs.position = d[2] as Vector3
		cs.rotation.x = float(d[3])
		add_child(cs)


func _cycle_mirror_shortcut() -> void:
	var next_mode: String = str(GRAPHICS_SETTINGS_REF.call("cycle_mirror_mode", get_tree()))
	AudioManager.play_sfx("radio_click", -9.0, 1.08)
	var lbl: String = "Mirrors: Off (Max FPS)" if next_mode == "off" else ("Mirrors: Low" if next_mode == "low" else "Mirrors: Normal")
	GameState.show_toast(lbl)


func _get_shared_mirror_environment() -> Environment:
	if _shared_mirror_env != null:
		return _shared_mirror_env
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.76, 0.80, 0.84)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.70, 0.82)
	env.ambient_light_energy = 0.45
	# Zero fog / zero post-processing in D3D12 mirrors (big CPU & pipeline win)
	env.fog_enabled = false
	env.ssao_enabled = false
	env.ssil_enabled = false
	env.ssr_enabled = false
	env.sdfgi_enabled = false
	env.glow_enabled = false
	env.volumetric_fog_enabled = false
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_shared_mirror_env = env
	return _shared_mirror_env


func _build_working_mirrors() -> void:
	_mirror_viewports.clear()
	_mirror_cameras.clear()
	_mirror_anchors.clear()
	_mirror_quads.clear()
	_mirror_live_mats.clear()
	_mirror_rr_idx = 0
	_mirror_frame_counter = 0
	_mirror_slot_accum = 0.0
	_mirror_env_sync_accum = 0.0
	_mirror_prime_remaining = 0
	_mirror_scheduled_idx = -1
	_mirror_mode = str(GRAPHICS_SETTINGS_REF.call("get_mirror_mode"))

	_mirror_off_mat = StandardMaterial3D.new()
	_mirror_off_mat.albedo_color = Color(0.28, 0.36, 0.44)
	_mirror_off_mat.metallic = 0.92
	_mirror_off_mat.roughness = 0.14

	var chassis: Node3D = get_node_or_null("ChassisVisuals") as Node3D
	var rear_mount: Node3D = chassis.get_node_or_null("RearviewMirrorMount") as Node3D if chassis != null else null
	var rv_cam_pos: Vector3 = car_spec.rearview_cam_pos if car_spec != null else Vector3(0.0, 0.92, 2.28)
	var out_yaw: float = car_spec.mirror_outward_yaw_deg if car_spec != null else 13.0
	var ml_off: Vector3 = car_spec.mirror_l_cam_offset if car_spec != null else Vector3(-0.085, 0.01, 0.065)
	var mr_off: Vector3 = car_spec.mirror_r_cam_offset if car_spec != null else Vector3(0.085, 0.01, 0.065)
	var rear_sz: Vector2i = MIRROR_REAR_SIZE_LOW if _mirror_mode == "low" else MIRROR_REAR_SIZE_NORMAL
	var side_sz: Vector2i = MIRROR_SIDE_SIZE_LOW if _mirror_mode == "low" else MIRROR_SIDE_SIZE_NORMAL
	var rear_far: float = MIRROR_REAR_FAR_LOW if _mirror_mode == "low" else MIRROR_REAR_FAR
	var side_far: float = MIRROR_SIDE_FAR_LOW if _mirror_mode == "low" else MIRROR_SIDE_FAR
	if rear_mount != null and chassis != null:
		_add_mirror_unit(
			"RearviewMirror",
			rear_mount,
			Vector3(0.0, -0.038, 0.0145),
			Vector3.ZERO,
			Vector2(0.166, 0.044),
			chassis,
			rv_cam_pos,
			Vector3(-3.0, 180.0, 0.0),
			rear_sz,
			54.0,
			rear_far
		)
	var side_glass_sz: Vector2 = car_spec.mirror_glass_size if car_spec != null else Vector2(0.140, 0.084)
	var ml_rot: Vector3 = car_spec.mirror_l_rot_deg if car_spec != null else Vector3(0.0, 22.0, 0.0)
	var mr_rot: Vector3 = car_spec.mirror_r_rot_deg if car_spec != null else Vector3(0.0, -35.0, 0.0)
	if _door_pivot_l != null:
		var ml_pos: Vector3 = car_spec.mirror_l_pos if car_spec != null else Vector3(-0.139, 0.335, 0.160)
		_add_mirror_unit(
			"SideMirrorL",
			_door_pivot_l,
			ml_pos,
			ml_rot,
			side_glass_sz,
			_door_pivot_l,
			ml_pos + ml_off,
			Vector3(-2.5, 180.0 - out_yaw, 0.0),
			side_sz,
			58.0,
			side_far,
			true
		)
	if _door_pivot_r != null:
		var mr_pos: Vector3 = car_spec.mirror_r_pos if car_spec != null else Vector3(0.141, 0.335, 0.161)
		_add_mirror_unit(
			"SideMirrorR",
			_door_pivot_r,
			mr_pos,
			mr_rot,
			side_glass_sz,
			_door_pivot_r,
			mr_pos + mr_off,
			Vector3(-2.5, -(180.0 - out_yaw), 0.0),
			side_sz,
			58.0,
			side_far,
			true
		)
	apply_mirror_quality(_mirror_mode)


func apply_mirror_quality(mode: String) -> void:
	var prev_mode: String = _mirror_mode
	var norm: String = mode.strip_edges().to_lower()
	if not (norm in ["off", "low", "normal"]):
		norm = "normal"
	_mirror_mode = norm
	var is_off: bool = (norm == "off")
	var rear_sz: Vector2i = MIRROR_REAR_SIZE_LOW if norm == "low" else MIRROR_REAR_SIZE_NORMAL
	var side_sz: Vector2i = MIRROR_SIDE_SIZE_LOW if norm == "low" else MIRROR_SIDE_SIZE_NORMAL
	var rear_far: float = MIRROR_REAR_FAR_LOW if norm == "low" else MIRROR_REAR_FAR
	var side_far: float = MIRROR_SIDE_FAR_LOW if norm == "low" else MIRROR_SIDE_FAR
	for i: int in range(_mirror_viewports.size()):
		var vp: SubViewport = _mirror_viewports[i]
		if is_instance_valid(vp):
			if is_off:
				vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			else:
				var want_sz: Vector2i = rear_sz if i == 0 else side_sz
				if vp.size != want_sz:
					vp.size = want_sz
				vp.scaling_3d_scale = 1.0
		if i < _mirror_cameras.size() and is_instance_valid(_mirror_cameras[i]):
			_mirror_cameras[i].far = rear_far if i == 0 else side_far
		if i < _mirror_quads.size() and is_instance_valid(_mirror_quads[i]):
			_mirror_quads[i].material_override = _mirror_off_mat if is_off else (_mirror_live_mats[i] if i < _mirror_live_mats.size() else null)
	if is_off:
		_mirror_prime_remaining = 0
		_mirror_scheduled_idx = -1
	elif (is_occupied or is_passenger_occupied) and prev_mode != norm:
		_prime_mirrors_on_entry()


func _sync_mirror_environments(force: bool = false) -> void:
	var m_env: Environment = _get_shared_mirror_environment()
	if not is_instance_valid(_cached_world_env):
		var scene_root: Node = get_tree().current_scene
		if scene_root != null:
			_cached_world_env = scene_root.find_child("WorldEnvironment", true, false) as WorldEnvironment
		if _cached_world_env == null:
			_cached_world_env = get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if _cached_world_env == null or _cached_world_env.environment == null:
		return
	var w_env: Environment = _cached_world_env.environment
	var fog_col: Color = w_env.fog_light_color
	var amb_e: float = w_env.ambient_light_energy
	var dr: float = absf(fog_col.r - _last_shared_mirror_tint.r)
	var dg: float = absf(fog_col.g - _last_shared_mirror_tint.g)
	var db: float = absf(fog_col.b - _last_shared_mirror_tint.b)
	var da: float = absf(amb_e - _last_shared_mirror_amb_e)
	if not force and dr < 0.02 and dg < 0.02 and db < 0.02 and da < 0.02:
		return
	_last_shared_mirror_tint = fog_col
	_last_shared_mirror_amb_e = amb_e
	m_env.background_color = fog_col
	m_env.ambient_light_color = w_env.ambient_light_color
	m_env.ambient_light_energy = amb_e
	m_env.tonemap_exposure = w_env.tonemap_exposure


func _build_oval_mirror_mesh(size: Vector2, segs: int = 24) -> ArrayMesh:
	var rx: float = size.x * 0.5
	var ry: float = size.y * 0.5
	var verts: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	verts.resize(segs * 3)
	normals.resize(segs * 3)
	uvs.resize(segs * 3)
	var n_fwd: Vector3 = Vector3(0.0, 0.0, 1.0)
	var c_uv: Vector2 = Vector2(0.5, 0.5)
	for i: int in range(segs):
		var a0: float = float(i) * TAU / float(segs)
		var a1: float = float(i + 1) * TAU / float(segs)
		var p0: Vector3 = Vector3(cos(a0) * rx, sin(a0) * ry, 0.0)
		var p1: Vector3 = Vector3(cos(a1) * rx, sin(a1) * ry, 0.0)
		var uv0: Vector2 = Vector2(0.5 + p0.x / size.x, 0.5 - p0.y / size.y)
		var uv1: Vector2 = Vector2(0.5 + p1.x / size.x, 0.5 - p1.y / size.y)
		var base_i: int = i * 3
		verts[base_i] = Vector3.ZERO
		verts[base_i + 1] = p1
		verts[base_i + 2] = p0
		normals[base_i] = n_fwd
		normals[base_i + 1] = n_fwd
		normals[base_i + 2] = n_fwd
		uvs[base_i] = c_uv
		uvs[base_i + 1] = uv1
		uvs[base_i + 2] = uv0
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _add_mirror_unit(
	unit_name: String,
	glass_parent: Node3D,
	glass_pos: Vector3,
	glass_rot_deg: Vector3,
	glass_size: Vector2,
	cam_anchor_parent: Node3D,
	cam_local_pos: Vector3,
	cam_rot_deg: Vector3,
	vp_size: Vector2i,
	fov_deg: float,
	far_dist: float,
	is_oval: bool = false
) -> void:
	var vp: SubViewport = SubViewport.new()
	vp.name = unit_name + "Viewport"
	vp.size = vp_size
	vp.transparent_bg = false
	vp.handle_input_locally = false
	vp.use_hdr_2d = false
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.use_taa = false
	vp.use_debanding = false
	vp.mesh_lod_threshold = MIRROR_LOD_THRESHOLD
	vp.positional_shadow_atlas_size = 0
	vp.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_DISABLED
	vp.positional_shadow_atlas_quad_1 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_DISABLED
	vp.positional_shadow_atlas_quad_2 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_DISABLED
	vp.positional_shadow_atlas_quad_3 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_DISABLED
	vp.scaling_3d_scale = 1.0 # Native compact resolution avoids D3D12 upscale pass overhead
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)

	var cam: Camera3D = Camera3D.new()
	cam.name = unit_name + "Camera"
	cam.fov = fov_deg
	cam.near = 0.16
	cam.far = far_dist
	cam.environment = _get_shared_mirror_environment()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Exclude Layer 10 (mirror glass quads), Layer 2 (car steam/splash particles), and Layer 11 (local FPP head)
	cam.cull_mask &= ~((1 << 9) | (1 << 1) | LOCAL_HEAD_LAYER_MASK)
	cam.current = true
	vp.add_child(cam)

	var anchor: Marker3D = Marker3D.new()
	anchor.name = unit_name + "CamAnchor"
	anchor.position = cam_local_pos
	anchor.rotation_degrees = cam_rot_deg
	cam_anchor_parent.add_child(anchor)

	var quad: MeshInstance3D = MeshInstance3D.new()
	quad.name = unit_name + "Glass"
	if is_oval:
		quad.mesh = _build_oval_mirror_mesh(glass_size, 24)
	else:
		var qm: QuadMesh = QuadMesh.new()
		qm.size = glass_size
		quad.mesh = qm
	quad.position = glass_pos
	quad.rotation_degrees = glass_rot_deg
	quad.layers = 1 << 9 # Layer 10: visible to cockpit camera, excluded from mirror cameras
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = vp.get_texture()
	# Horizontal mirror reflection flip
	mat.uv1_scale = Vector3(-1.0, 1.0, 1.0)
	mat.uv1_offset = Vector3(1.0, 0.0, 0.0)
	quad.material_override = mat
	glass_parent.add_child(quad)

	_mirror_viewports.append(vp)
	_mirror_cameras.append(cam)
	_mirror_anchors.append(anchor)
	_mirror_quads.append(quad)
	_mirror_live_mats.append(mat)


func _prime_mirrors_on_entry() -> void:
	if _mirror_mode == "off":
		_mirror_prime_remaining = 0
		return
	_mirror_prime_remaining = _mirror_viewports.size()
	_mirror_rr_idx = 0
	_mirror_frame_counter = 0
	_mirror_slot_accum = MIRROR_MIN_INTERVAL_NORMAL
	_mirror_env_sync_accum = 0.0
	_sync_mirror_environments(true)


func _is_mirror_in_cockpit_view(idx: int) -> bool:
	if _cockpit_camera == null or idx < 0 or idx >= _mirror_quads.size():
		return true
	var q: MeshInstance3D = _mirror_quads[idx]
	if not is_instance_valid(q):
		return false
	var qpos: Vector3 = q.global_position
	if _cockpit_camera.is_position_in_frustum(qpos):
		return true
	var to_m: Vector3 = qpos - _cockpit_camera.global_position
	if to_m.length_squared() < 0.0001:
		return true
	return (-_cockpit_camera.global_basis.z).dot(to_m.normalized()) > 0.35


func _sync_mirror_cameras_interpolated() -> void:
	if _mirror_mode == "off" or (not is_occupied and not is_passenger_occupied) or use_third_person:
		return
	if _mirror_scheduled_idx < 0 or _mirror_scheduled_idx >= _mirror_cameras.size():
		return
	var cam: Camera3D = _mirror_cameras[_mirror_scheduled_idx]
	var anc: Marker3D = _mirror_anchors[_mirror_scheduled_idx]
	if is_instance_valid(cam) and is_instance_valid(anc):
		cam.global_transform = anc.get_global_transform_interpolated()


func _update_mirrors(delta: float) -> void:
	_mirror_scheduled_idx = -1
	var count: int = _mirror_viewports.size()
	if count == 0:
		return
	if _mirror_mode == "off" or (not is_occupied and not is_passenger_occupied) or use_third_person:
		_mirror_prime_remaining = 0
		for i: int in range(count):
			var vp: SubViewport = _mirror_viewports[i]
			if vp.render_target_update_mode != SubViewport.UPDATE_DISABLED:
				vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			if i < _mirror_quads.size() and is_instance_valid(_mirror_quads[i]) and _mirror_quads[i].material_override != _mirror_off_mat:
				_mirror_quads[i].material_override = _mirror_off_mat
		return

	for i: int in range(_mirror_quads.size()):
		if is_instance_valid(_mirror_quads[i]) and i < _mirror_live_mats.size() and _mirror_quads[i].material_override != _mirror_live_mats[i]:
			_mirror_quads[i].material_override = _mirror_live_mats[i]

	_mirror_env_sync_accum += delta
	if _mirror_env_sync_accum >= 1.0:
		_mirror_env_sync_accum = 0.0
		_sync_mirror_environments(false)

	_mirror_frame_counter += 1
	_mirror_slot_accum += delta
	var stride: int = MIRROR_STRIDE_LOW if _mirror_mode == "low" else MIRROR_STRIDE_NORMAL
	var min_interval: float = MIRROR_MIN_INTERVAL_LOW if _mirror_mode == "low" else MIRROR_MIN_INTERVAL_NORMAL
	if _mirror_prime_remaining <= 0:
		if (_mirror_frame_counter % stride) != 0 or _mirror_slot_accum < min_interval:
			return

	var selected: int = -1
	if _mirror_prime_remaining > 0:
		selected = _mirror_rr_idx % count
		_mirror_rr_idx = (_mirror_rr_idx + 1) % count
		_mirror_prime_remaining -= 1
	else:
		_mirror_slot_accum = 0.0
		var sched_len: int = MIRROR_WEIGHTED_SCHEDULE.size()
		for offset: int in range(sched_len):
			var slot_i: int = (_mirror_rr_idx + offset) % sched_len
			var cand: int = MIRROR_WEIGHTED_SCHEDULE[slot_i]
			if cand < count and _is_mirror_in_cockpit_view(cand):
				selected = cand
				_mirror_rr_idx = (slot_i + 1) % sched_len
				break

	if selected < 0:
		return

	_mirror_viewports[selected].render_target_update_mode = SubViewport.UPDATE_ONCE
	_mirror_scheduled_idx = selected
	_sync_mirror_cameras_interpolated()


func _build_dome_light() -> void:
	var visuals: Node3D = get_node_or_null("ChassisVisuals") as Node3D
	if visuals == null:
		return
	var fixture: Node3D = Node3D.new()
	fixture.name = "InteriorDomeLight"
	fixture.position = car_spec.dome_light_pos if (car_spec != null and car_spec_id != "wagon") else Vector3(0.0, 1.005, 0.14)
	visuals.add_child(fixture)

	var bezel_mat: StandardMaterial3D = StandardMaterial3D.new()
	bezel_mat.albedo_color = Color(0.20, 0.20, 0.21)
	bezel_mat.roughness = 0.72

	var bezel: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.15, 0.018, 0.085)
	bezel.mesh = bm
	bezel.material_override = bezel_mat
	fixture.add_child(bezel)

	_dome_lens_mat = StandardMaterial3D.new()
	_dome_lens_mat.albedo_color = Color(0.76, 0.72, 0.66)
	_dome_lens_mat.roughness = 0.35
	_dome_lens_mat.emission_enabled = true
	_dome_lens_mat.emission = Color(1.0, 0.58, 0.22)
	_dome_lens_mat.emission_energy_multiplier = 0.0

	var lens: MeshInstance3D = MeshInstance3D.new()
	var lm: BoxMesh = BoxMesh.new()
	lm.size = Vector3(0.12, 0.014, 0.060)
	lens.mesh = lm
	lens.position = Vector3(0.0, -0.008, 0.0)
	lens.material_override = _dome_lens_mat
	fixture.add_child(lens)

	var switch_nub: MeshInstance3D = MeshInstance3D.new()
	var sm: BoxMesh = BoxMesh.new()
	sm.size = Vector3(0.016, 0.012, 0.022)
	switch_nub.mesh = sm
	switch_nub.position = Vector3(0.068, -0.008, 0.0)
	switch_nub.material_override = bezel_mat
	fixture.add_child(switch_nub)

	_dome_light = OmniLight3D.new()
	_dome_light.name = "DomeOmniLight"
	_dome_light.position = Vector3(0.0, -0.09, 0.0)
	_dome_light.light_color = Color(1.0, 0.62, 0.24)
	_dome_light.light_energy = 0.34
	_dome_light.omni_range = 1.65
	_dome_light.omni_attenuation = 2.4
	_dome_light.shadow_enabled = false
	_dome_light.visible = false
	fixture.add_child(_dome_light)


func _build_engine_steam_particles() -> void:
	_steam_particles = GPUParticles3D.new()
	_steam_particles.name = "EngineSteamParticles"
	_steam_particles.amount = 24
	_steam_particles.lifetime = 1.6
	_steam_particles.emitting = false
	_steam_particles.position = Vector3(0.0, 0.66, -1.62)
	_steam_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_steam_particles.layers = 1 << 1 # Layer 2: excluded from mirror cameras
	_steam_particles.visibility_aabb = AABB(Vector3(-2.0, -0.5, -2.0), Vector3(4.0, 5.0, 4.0))

	var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.28, 0.08, 0.24)
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 22.0
	proc.initial_velocity_min = 0.55
	proc.initial_velocity_max = 1.15
	proc.gravity = Vector3(0.12, 0.65, 0.0)
	proc.scale_min = 0.7
	proc.scale_max = 1.9
	_steam_particles.process_material = proc

	var puff_mesh: SphereMesh = SphereMesh.new()
	puff_mesh.radius = 0.14
	puff_mesh.height = 0.28
	puff_mesh.radial_segments = 6
	puff_mesh.rings = 3
	var puff_mat: StandardMaterial3D = StandardMaterial3D.new()
	puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff_mat.albedo_color = Color(0.92, 0.94, 0.96, 0.36)
	puff_mat.render_priority = 2
	puff_mesh.material = puff_mat
	_steam_particles.draw_pass_1 = puff_mesh
	add_child(_steam_particles)


func _update_engine_thermal(delta: float, car_speed: float, effective_throttle: float, forward_dir: Vector3) -> void:
	if _overheat_warn_cd > 0.0:
		_overheat_warn_cd = maxf(0.0, _overheat_warn_cd - delta)
	if _sizzle_cd > 0.0:
		_sizzle_cd = maxf(0.0, _sizzle_cd - delta)
	if _steam_burst_timer > 0.0:
		_steam_burst_timer = maxf(0.0, _steam_burst_timer - delta)

	var running: bool = is_occupied and fuel > 0.01 and (not engine_overheat_stalled)
	var hood_mult: float = 3.8 if is_hood_open else 1.0
	if running:
		var rpm_norm: float = clampf((engine_rpm - idle_rpm) / maxf(redline_rpm - idle_rpm, 1000.0), 0.0, 1.0)
		var thr: float = absf(effective_throttle)
		var uphill: float = clampf(forward_dir.y, 0.0, 0.35)
		var cargo_load: float = clampf(maxf(0.0, mass - base_mass) / 220.0, 0.0, 1.5)
		var mud_spin: float = 1.0 if (is_in_mud and thr > 0.4 and last_max_slip_ratio > 0.15) else (0.55 if (is_in_mud and thr > 0.4) else 0.0)
		var has_turbo: bool = int(upgrade_levels.get("engine", 1)) >= 2
		var turbo_stress: float = 1.38 if (has_turbo and cooling_efficiency < 1.2) else (1.14 if has_turbo else 1.0)
		var wear_heat: float = maxf(0.0, 40.0 - engine_condition) * 0.028
		var heat_gen: float = (2.1 + (thr * (1.2 + rpm_norm * 2.4) + thr * uphill * 14.5 + thr * cargo_load * 1.15 + mud_spin * 2.35) * turbo_stress + wear_heat) * 0.50

		var thermostat: float = clampf((engine_heat - 83.0) / 9.0, 0.05, 1.0)
		var airflow: float = 1.0 + clampf(car_speed / 16.0, 0.0, 1.65)
		var fan_boost: float = clampf((engine_heat - 95.0) / 15.0, 0.0, 1.0) * 0.45
		var cool_rate: float = (engine_heat - AMBIENT_TEMP_C) * 0.016 * thermostat * (airflow + fan_boost) * cooling_efficiency * hood_mult
		engine_heat = clampf(engine_heat + (heat_gen - cool_rate) * delta, AMBIENT_TEMP_C, 124.0)
	else:
		var passive_cool: float = (engine_heat - AMBIENT_TEMP_C) * 0.0038 * cooling_efficiency * hood_mult
		engine_heat = maxf(AMBIENT_TEMP_C, engine_heat - passive_cool * delta)

	# Non-punishing soft protection stall (zero permanent engine_condition damage!)
	if not engine_overheat_stalled and engine_heat >= TEMP_STALL_C:
		engine_overheat_stalled = true
		AudioManager.play_sfx("sputter", -6.0, 0.85)
		GameState.show_toast("Engine overheated and stalled to protect itself! Pop the hood [E] or wait to cool below 105°C.")
	elif engine_overheat_stalled and engine_heat < TEMP_RESTART_C:
		engine_overheat_stalled = false
		AudioManager.play_sfx("ignition", -9.0, 1.05)
		GameState.show_toast("Engine cooled down — ready to drive!")
	elif not engine_overheat_stalled and is_occupied and engine_heat >= TEMP_WARNING_C and _overheat_warn_cd <= 0.0:
		_overheat_warn_cd = 14.0
		GameState.show_toast("Engine running hot! Ease off the gas or pop the hood to cool down.")

	engine_temp = engine_heat


func _build_thermal_audio() -> void:
	var sfx_bus: String = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"

	_rad_fan_player = AudioStreamPlayer3D.new()
	_rad_fan_player.name = "RadiatorFanAudio3D"
	_rad_fan_player.position = Vector3(0.0, 0.36, -2.02)
	_rad_fan_player.unit_size = 3.2
	_rad_fan_player.max_distance = 16.0
	_rad_fan_player.volume_db = -60.0
	_rad_fan_player.bus = sfx_bus
	_rad_fan_player.stream = _gen_radiator_fan_loop()
	add_child(_rad_fan_player)

	_steam_hiss_player = AudioStreamPlayer3D.new()
	_steam_hiss_player.name = "SteamHissAudio3D"
	_steam_hiss_player.position = Vector3(0.0, 0.50, -1.96)
	_steam_hiss_player.unit_size = 2.8
	_steam_hiss_player.max_distance = 14.0
	_steam_hiss_player.volume_db = -60.0
	_steam_hiss_player.bus = sfx_bus
	_steam_hiss_player.stream = _gen_steam_hiss_loop()
	add_child(_steam_hiss_player)

	_sizzle_player = AudioStreamPlayer3D.new()
	_sizzle_player.name = "StreamSizzleAudio3D"
	_sizzle_player.position = Vector3(0.0, 0.42, -2.08)
	_sizzle_player.unit_size = 4.0
	_sizzle_player.max_distance = 18.0
	_sizzle_player.volume_db = -6.0
	_sizzle_player.bus = sfx_bus
	_sizzle_player.stream = _gen_stream_sizzle_sfx()
	add_child(_sizzle_player)


func _gen_radiator_fan_loop() -> AudioStreamWAV:
	var mix_rate: int = 22050
	var num_samples: int = 11025 # 0.5 s seamless loop
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples * 2)
	var lp: float = 0.0
	for i: int in range(num_samples):
		var t: float = float(i) / float(mix_rate)
		var hum: float = sin(t * TAU * 132.0) * 0.22 + sin(t * TAU * 264.0) * 0.09
		var air_n: float = sin(float(i) * 2.171) * cos(float(i) * 0.731)
		lp = lp * 0.88 + air_n * 0.12
		var s: float = clampf((hum + lp * 0.32) * 0.55, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = num_samples
	wav.data = data
	return wav


func _gen_steam_hiss_loop() -> AudioStreamWAV:
	var mix_rate: int = 22050
	var num_samples: int = 11025
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples * 2)
	var prev: float = 0.0
	for i: int in range(num_samples):
		var n: float = sin(float(i) * 12.9898) * 43758.5453
		n = n - floor(n)
		var white: float = n * 2.0 - 1.0
		var hp: float = white - prev * 0.72
		prev = white
		var s: float = clampf(hp * 0.26, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = num_samples
	wav.data = data
	return wav


func _gen_stream_sizzle_sfx() -> AudioStreamWAV:
	var mix_rate: int = 22050
	var num_samples: int = 26460 # 1.2 s crisp decay
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples * 2)
	var prev: float = 0.0
	for i: int in range(num_samples):
		var t_norm: float = float(i) / float(num_samples)
		var env: float = clampf(t_norm / 0.04, 0.0, 1.0) * pow(1.0 - t_norm, 1.65)
		var n: float = sin(float(i) * 19.317 + 0.7) * 28411.13
		n = n - floor(n)
		var white: float = n * 2.0 - 1.0
		var hp: float = white - prev * 0.62
		prev = white
		var s: float = clampf(hp * env * 0.58, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = data
	return wav


func _update_thermal_vfx_and_audio(delta: float) -> void:
	var burst_active: bool = _steam_burst_timer > 0.0
	var hood_hot_steam: bool = is_hood_open and engine_heat > 98.0
	var hot_seam_steam: bool = (not is_hood_open) and engine_heat >= TEMP_WARNING_C
	var worn_steam: bool = engine_condition < 42.0

	if _steam_particles != null:
		var emit_now: bool = burst_active or hood_hot_steam or hot_seam_steam or worn_steam
		_steam_particles.emitting = emit_now
		if burst_active:
			_steam_particles.position = Vector3(0.0, 0.54, -2.14)
			_steam_particles.amount_ratio = 1.0
		elif hood_hot_steam:
			_steam_particles.position = Vector3(0.0, 0.48, -1.85)
			_steam_particles.amount_ratio = clampf((engine_heat - 96.0) / 22.0, 0.35, 1.0)
		elif hot_seam_steam:
			_steam_particles.position = Vector3(0.0, 0.56, -2.02)
			_steam_particles.amount_ratio = clampf((engine_heat - 103.0) / 16.0, 0.25, 0.85)
		else:
			_steam_particles.position = Vector3(0.0, 0.62, -1.70)
			_steam_particles.amount_ratio = 0.50

	if _rad_fan_player != null:
		var fan_on: bool = (is_occupied or engine_overheat_stalled) and engine_heat >= 98.0
		var fan_norm: float = clampf((engine_heat - 98.0) / 20.0, 0.0, 1.0)
		var fan_target_db: float = lerpf(-34.0, -14.0, fan_norm) if fan_on else -60.0
		if fan_on and not _rad_fan_player.playing:
			_rad_fan_player.play()
		_rad_fan_player.pitch_scale = lerpf(0.92, 1.24, fan_norm)
		_rad_fan_player.volume_db = lerpf(_rad_fan_player.volume_db, fan_target_db, clampf(delta * 6.0, 0.0, 1.0))
		if not fan_on and _rad_fan_player.playing and _rad_fan_player.volume_db <= -55.0:
			_rad_fan_player.stop()

	if _steam_hiss_player != null:
		var hiss_on: bool = burst_active or engine_heat >= 106.0
		var hiss_norm: float = 0.85 if burst_active else clampf((engine_heat - 106.0) / 14.0, 0.0, 1.0)
		var hiss_target_db: float = lerpf(-36.0, -17.0, hiss_norm) if hiss_on else -60.0
		if hiss_on and not _steam_hiss_player.playing:
			_steam_hiss_player.play()
		_steam_hiss_player.volume_db = lerpf(_steam_hiss_player.volume_db, hiss_target_db, clampf(delta * 8.0, 0.0, 1.0))
		if not hiss_on and _steam_hiss_player.playing and _steam_hiss_player.volume_db <= -55.0:
			_steam_hiss_player.stop()


func _mud_timer_reset_stuck() -> void:
	_mud_stuck_timer = 0.0


func _build_hazard_splash_particles() -> void:
	_mud_splash_particles = _make_splash_emitter("MudSplashParticles", Color(0.28, 0.19, 0.11, 0.80), 0.11)
	_water_splash_particles = _make_splash_emitter("WaterSplashParticles", Color(0.84, 0.93, 0.96, 0.65), 0.13)


func _make_splash_emitter(node_name: String, col: Color, drop_radius: float) -> GPUParticles3D:
	var gp: GPUParticles3D = GPUParticles3D.new()
	gp.name = node_name
	gp.amount = 20
	gp.lifetime = 0.65
	gp.emitting = false
	gp.position = Vector3(0.0, 0.24, 0.0)
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.layers = 1 << 1 # Layer 2: excluded from mirror cameras
	gp.visibility_aabb = AABB(Vector3(-3.0, -0.5, -3.5), Vector3(6.0, 3.5, 7.0))

	var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.92, 0.08, 1.35)
	proc.direction = Vector3(0.0, 0.72, 0.68)
	proc.spread = 48.0
	proc.initial_velocity_min = 2.0
	proc.initial_velocity_max = 4.6
	proc.gravity = Vector3(0.0, -9.8, 0.0)
	proc.scale_min = 0.55
	proc.scale_max = 1.35
	gp.process_material = proc

	var sm: SphereMesh = SphereMesh.new()
	sm.radius = drop_radius
	sm.height = drop_radius * 2.0
	sm.radial_segments = 5
	sm.rings = 3
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = col
	smat.render_priority = 2
	sm.material = smat
	gp.draw_pass_1 = sm
	add_child(gp)
	return gp


func _build_fuel_cap_interactable() -> void:
	_interact_fuel_cap = InteractablePart.new()
	_interact_fuel_cap.name = "InteractFuelCap"
	_interact_fuel_cap.part_action = "refuel_cap"
	_interact_fuel_cap.position = car_spec.fuel_cap_pos if (car_spec != null and car_spec_id != "wagon") else Vector3(0.86, 0.56, 1.88)
	var col: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(0.46, 0.56, 0.56)
	col.shape = bs
	_interact_fuel_cap.add_child(col)

	# Visible retro low-poly fuel filler door on right-rear quarter panel
	var flap_rim: MeshInstance3D = MeshInstance3D.new()
	var rim_m: BoxMesh = BoxMesh.new()
	rim_m.size = Vector3(0.025, 0.16, 0.19)
	flap_rim.mesh = rim_m
	flap_rim.position = Vector3(0.01, 0.0, 0.0)
	var rim_mat: StandardMaterial3D = StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.14, 0.15, 0.17)
	rim_mat.roughness = 0.75
	flap_rim.material_override = rim_mat
	flap_rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_interact_fuel_cap.add_child(flap_rim)

	var flap_cap: MeshInstance3D = MeshInstance3D.new()
	var cap_m: CylinderMesh = CylinderMesh.new()
	cap_m.top_radius = 0.048
	cap_m.bottom_radius = 0.048
	cap_m.height = 0.03
	cap_m.radial_segments = 8
	flap_cap.mesh = cap_m
	flap_cap.position = Vector3(0.016, 0.0, 0.0)
	flap_cap.rotation.z = PI * 0.5
	var cap_mat: StandardMaterial3D = StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.76, 0.78, 0.80)
	cap_mat.metallic = 0.45
	cap_mat.roughness = 0.36
	flap_cap.material_override = cap_mat
	flap_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_interact_fuel_cap.add_child(flap_cap)
	add_child(_interact_fuel_cap)


func _build_performance_upgrade_nodes() -> void:
	var chassis: Node3D = get_node_or_null("ChassisVisuals") as Node3D
	if chassis == null:
		chassis = self

	var eb_off: Vector3 = car_spec.engine_bay_offset if car_spec != null else Vector3.ZERO
	var eb_scl: Vector3 = car_spec.engine_bay_scale if car_spec != null else Vector3.ONE
	var ex_pos: Vector3 = car_spec.exhaust_slot_pos if car_spec != null else Vector3(0.44, -0.050, 2.28)

	_turbo_manifold_node = MODEL_PART_TURBO.instantiate() as Node3D
	_turbo_manifold_node.name = "InstalledTurboManifold"
	_turbo_manifold_node.position = eb_off + Vector3(0.0, 0.415 * eb_scl.y, -1.62 * eb_scl.z)
	_turbo_manifold_node.scale = eb_scl
	_turbo_manifold_node.visible = false
	chassis.add_child(_turbo_manifold_node)

	_alu_radiator_node = MODEL_PART_RADIATOR.instantiate() as Node3D
	_alu_radiator_node.name = "InstalledAluRadiator"
	_alu_radiator_node.position = eb_off + Vector3(0.0, 0.345 * eb_scl.y, -2.09 * eb_scl.z)
	_alu_radiator_node.scale = eb_scl
	_alu_radiator_node.visible = false
	chassis.add_child(_alu_radiator_node)

	_gearbox_5spd_node = MODEL_PART_GEARBOX.instantiate() as Node3D
	_gearbox_5spd_node.name = "InstalledGearbox5Spd"
	_gearbox_5spd_node.position = eb_off + Vector3(0.0, 0.29 * eb_scl.y, -1.225 * eb_scl.z)
	_gearbox_5spd_node.scale = eb_scl
	_gearbox_5spd_node.visible = false
	chassis.add_child(_gearbox_5spd_node)

	_sport_exhaust_node = MODEL_PART_EXHAUST.instantiate() as Node3D
	_sport_exhaust_node.name = "InstalledSportExhaust"
	_sport_exhaust_node.position = ex_pos
	_sport_exhaust_node.visible = false
	chassis.add_child(_sport_exhaust_node)

	_interact_exhaust_slot = InteractablePart.new()
	_interact_exhaust_slot.name = "InteractExhaustSlot"
	_interact_exhaust_slot.part_action = "install_exhaust"
	_interact_exhaust_slot.position = ex_pos + Vector3(0.0, 0.14, 0.22)
	_interact_exhaust_slot.collision_layer = 0
	_interact_exhaust_slot.collision_mask = 0
	_exhaust_slot_shape = CollisionShape3D.new()
	var ex_box: BoxShape3D = BoxShape3D.new()
	ex_box.size = Vector3(0.68, 0.42, 0.56)
	_exhaust_slot_shape.shape = ex_box
	_exhaust_slot_shape.disabled = true
	_interact_exhaust_slot.add_child(_exhaust_slot_shape)
	add_child(_interact_exhaust_slot)

	_slot_beacon_mat = StandardMaterial3D.new()
	_slot_beacon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_slot_beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_slot_beacon_mat.albedo_color = Color(1.0, 0.78, 0.24, 0.18)
	_slot_beacon_mat.render_priority = 2

	_engine_slot_beacon = MeshInstance3D.new()
	_engine_slot_beacon.name = "EngineSlotBeacon"
	_engine_beacon_mesh = BoxMesh.new()
	_engine_beacon_mesh.size = Vector3(0.66, 0.22, 0.68)
	_engine_slot_beacon.mesh = _engine_beacon_mesh
	_engine_slot_beacon.position = car_spec.engine_slot_pos if car_spec != null else Vector3(0.0, 0.50, -1.62)
	_engine_slot_beacon.material_override = _slot_beacon_mat
	_engine_slot_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_engine_slot_beacon.visible = false
	add_child(_engine_slot_beacon)

	_exhaust_slot_beacon = MeshInstance3D.new()
	_exhaust_slot_beacon.name = "ExhaustSlotBeacon"
	_exhaust_beacon_mesh = BoxMesh.new()
	_exhaust_beacon_mesh.size = Vector3(0.36, 0.22, 0.48)
	_exhaust_slot_beacon.mesh = _exhaust_beacon_mesh
	_exhaust_slot_beacon.position = ex_pos
	_exhaust_slot_beacon.material_override = _slot_beacon_mat
	_exhaust_slot_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_exhaust_slot_beacon.visible = false
	add_child(_exhaust_slot_beacon)


func _setup_engine_bay_visuals() -> void:
	_engine_bay_model = get_node_or_null("ChassisVisuals/WagonEngineBayModel") as Node3D
	if _turbo_manifold_node != null:
		_turbo_base_pos = _turbo_manifold_node.position
	if _engine_bay_model == null:
		return

	_engine_core_node = _engine_bay_model.find_child("Engine_Core", true, false) as Node3D
	if _engine_core_node != null:
		_engine_core_base_pos = _engine_core_node.position

	_anim_fan_node = _engine_bay_model.find_child("Anim_Fan", true, false) as Node3D
	_anim_pulley_nodes.clear()
	var pulleys_parent: Node = _engine_bay_model.find_child("Anim_Pulleys", true, false)
	if pulleys_parent != null:
		for child: Node in pulleys_parent.get_children():
			if child is Node3D:
				_anim_pulley_nodes.append(child as Node3D)

	_stock_radiator_node = _engine_bay_model.find_child("Stock_Radiator", true, false) as Node3D
	_stock_air_filter_node = _engine_bay_model.find_child("Stock_AirFilter", true, false) as Node3D
	_upgraded_silicone_hoses_node = _engine_bay_model.find_child("Upgraded_SiliconeHoses", true, false) as Node3D
	_upgraded_turbo_piping_node = _engine_bay_model.find_child("Upgraded_TurboPiping", true, false) as Node3D
	_hood_prop_rod_node = _engine_bay_model.find_child("Hood_PropRod", true, false) as Node3D
	_cache_upgrade_slot_aabbs()


func _get_local_transform_to_car(node: Node3D) -> Transform3D:
	var xform: Transform3D = Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != self:
		if cur is Node3D:
			xform = (cur as Node3D).transform * xform
		cur = cur.get_parent()
	return xform


func _compute_node_aabb_in_car(target: Node3D) -> AABB:
	if target == null:
		return AABB()
	var merged: AABB = AABB()
	var has_bounds: bool = false
	var stack: Array[Node] = [target]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur as MeshInstance3D
			if mi.mesh != null:
				var m_aabb: AABB = mi.mesh.get_aabb()
				var to_car: Transform3D = _get_local_transform_to_car(mi)
				for ci: int in range(8):
					var pt: Vector3 = to_car * m_aabb.get_endpoint(ci)
					if not has_bounds:
						merged = AABB(pt, Vector3.ZERO)
						has_bounds = true
					else:
						merged = merged.expand(pt)
		for child: Node in cur.get_children():
			stack.append(child)
	return merged if has_bounds else AABB()


func _cache_upgrade_slot_aabbs() -> void:
	_upgrade_slot_aabbs.clear()
	if _engine_slot_shape != null and _engine_slot_shape.shape is BoxShape3D:
		_engine_slot_shape.shape = (_engine_slot_shape.shape as BoxShape3D).duplicate()

	if _turbo_manifold_node != null:
		var tb: AABB = _compute_node_aabb_in_car(_turbo_manifold_node)
		if tb.size.length_squared() > 0.0001:
			_upgrade_slot_aabbs["engine"] = tb
	if _alu_radiator_node != null:
		var rb: AABB = _compute_node_aabb_in_car(_alu_radiator_node)
		if rb.size.length_squared() > 0.0001:
			_upgrade_slot_aabbs["radiator"] = rb
	if _gearbox_5spd_node != null:
		var gb: AABB = _compute_node_aabb_in_car(_gearbox_5spd_node)
		if gb.size.length_squared() > 0.0001:
			_upgrade_slot_aabbs["gearbox"] = gb
	if _sport_exhaust_node != null:
		var exb: AABB = _compute_node_aabb_in_car(_sport_exhaust_node)
		if exb.size.length_squared() > 0.0001:
			_upgrade_slot_aabbs["exhaust"] = exb

	var def_aabb: AABB = _compute_node_aabb_in_car(_engine_core_node)
	if def_aabb.size.length_squared() <= 0.0001:
		var fallback_pos: Vector3 = car_spec.engine_slot_pos if car_spec != null else Vector3(0.0, 0.50, -1.62)
		def_aabb = AABB(fallback_pos - Vector3(0.24, 0.14, 0.28), Vector3(0.48, 0.28, 0.56))
	_upgrade_slot_aabbs["default"] = def_aabb

	# Immediately align engine & exhaust slot hitboxes/beacons to real mount AABBs
	if _engine_slot_beacon != null:
		_engine_slot_beacon.position = def_aabb.get_center()
		_engine_slot_beacon.rotation = Vector3.ZERO
	if _engine_beacon_mesh != null:
		_engine_beacon_mesh.size = def_aabb.size + Vector3(0.02, 0.02, 0.02)
	if _interact_engine_slot != null:
		_interact_engine_slot.position = def_aabb.get_center()
	if _engine_slot_shape != null and _engine_slot_shape.shape is BoxShape3D:
		(_engine_slot_shape.shape as BoxShape3D).size = def_aabb.size + Vector3(0.16, 0.16, 0.16)
	if _upgrade_slot_aabbs.has("exhaust"):
		var ex_init: AABB = _upgrade_slot_aabbs["exhaust"] as AABB
		if _exhaust_slot_beacon != null:
			_exhaust_slot_beacon.position = ex_init.get_center()
			_exhaust_slot_beacon.rotation = Vector3.ZERO
		if _exhaust_beacon_mesh != null:
			_exhaust_beacon_mesh.size = ex_init.size + Vector3(0.02, 0.02, 0.02)
		if _interact_exhaust_slot != null:
			_interact_exhaust_slot.position = ex_init.get_center()
		if _exhaust_slot_shape != null and _exhaust_slot_shape.shape is BoxShape3D:
			(_exhaust_slot_shape.shape as BoxShape3D).size = ex_init.size + Vector3(0.20, 0.20, 0.20)


func _update_engine_bay_animation(delta: float) -> void:
	var running: bool = (not engine_overheat_stalled) and fuel > 0.01 and engine_rpm > 100.0
	if running:
		var omega: float = (engine_rpm / 60.0) * TAU * 0.25
		var d_angle: float = omega * delta
		if _anim_fan_node != null:
			_anim_fan_node.rotation.z = wrapf(_anim_fan_node.rotation.z + d_angle, -TAU, TAU)
		for idx: int in range(_anim_pulley_nodes.size()):
			var pulley: Node3D = _anim_pulley_nodes[idx]
			if pulley != null:
				var ratio: float = 1.0 if idx == 0 else (1.18 if idx == 1 else 1.45)
				pulley.rotation.z = wrapf(pulley.rotation.z + d_angle * ratio, -TAU, TAU)

		_engine_vib_phase += delta * lerpf(28.0, 62.0, clampf((engine_rpm - idle_rpm) / 4500.0, 0.0, 1.0))
		var wear_boost: float = 1.8 if engine_condition < 50.0 else 1.0
		var vib_x: float = sin(_engine_vib_phase * 1.13) * 0.0014 * wear_boost
		var vib_y: float = cos(_engine_vib_phase * 1.91) * 0.0008 * wear_boost
		var vib_off: Vector3 = Vector3(vib_x, vib_y, 0.0)
		if _engine_core_node != null:
			_engine_core_node.position = _engine_core_base_pos + vib_off
		if _turbo_manifold_node != null and _turbo_manifold_node.visible:
			_turbo_manifold_node.position = _turbo_base_pos + vib_off
	else:
		if _engine_core_node != null:
			_engine_core_node.position = _engine_core_node.position.lerp(_engine_core_base_pos, clampf(delta * 10.0, 0.0, 1.0))
		if _turbo_manifold_node != null:
			_turbo_manifold_node.position = _turbo_manifold_node.position.lerp(_turbo_base_pos, clampf(delta * 10.0, 0.0, 1.0))

	if _hood_prop_rod_node != null:
		var hood_open_t: float = clampf(_hood_pivot.rotation.x / 1.08, 0.0, 1.0)
		var open_ang: float = car_spec.hood_prop_rod_open_angle if car_spec != null else 1.7736
		var open_scl_z: float = car_spec.hood_prop_rod_open_scale_z if car_spec != null else 1.0
		_hood_prop_rod_node.rotation.x = hood_open_t * open_ang
		_hood_prop_rod_node.scale = Vector3(1.0, 1.0, lerpf(1.0, open_scl_z, hood_open_t))


func _build_driver_window_controls() -> void:
	if _door_pivot_l == null:
		return

	_driver_window_glass = _door_pivot_l.find_child("DriverWindowGlass", true, false) as Node3D
	if _driver_window_glass != null:
		_driver_window_base_pos = _driver_window_glass.position

	# Retro 90s power-window rocker switch mounted flush on driver door armrest (clear of dashboard)
	var sw_pos: Vector3 = car_spec.window_switch_local_pos if car_spec != null else Vector3(0.112, 0.055, 0.55)
	var switch_mount: Node3D = Node3D.new()
	switch_mount.name = "DriverWindowSwitchMount"
	switch_mount.position = sw_pos
	switch_mount.rotation.z = -0.18
	_door_pivot_l.add_child(switch_mount)

	var bezel_mat: StandardMaterial3D = StandardMaterial3D.new()
	bezel_mat.albedo_color = Color(0.11, 0.11, 0.13)
	bezel_mat.roughness = 0.72

	var bezel: MeshInstance3D = MeshInstance3D.new()
	bezel.name = "SwitchBezel"
	var bezel_bm: BoxMesh = BoxMesh.new()
	bezel_bm.size = Vector3(0.046, 0.016, 0.066)
	bezel.mesh = bezel_bm
	bezel.material_override = bezel_mat
	bezel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	switch_mount.add_child(bezel)

	_window_switch_rocker = Node3D.new()
	_window_switch_rocker.name = "SwitchRockerPivot"
	_window_switch_rocker.position = Vector3(0.0, 0.008, 0.0)
	switch_mount.add_child(_window_switch_rocker)

	var btn_mat: StandardMaterial3D = StandardMaterial3D.new()
	btn_mat.albedo_color = Color(0.20, 0.21, 0.24)
	btn_mat.roughness = 0.54
	var btn_mesh: MeshInstance3D = MeshInstance3D.new()
	btn_mesh.name = "RockerButton"
	var btn_bm: BoxMesh = BoxMesh.new()
	btn_bm.size = Vector3(0.026, 0.016, 0.038)
	btn_mesh.mesh = btn_bm
	btn_mesh.position = Vector3(0.0, 0.004, 0.0)
	btn_mesh.material_override = btn_mat
	btn_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_window_switch_rocker.add_child(btn_mesh)

	var icon_mat: StandardMaterial3D = StandardMaterial3D.new()
	icon_mat.albedo_color = Color(0.95, 0.80, 0.42)
	icon_mat.emission_enabled = true
	icon_mat.emission = Color(0.95, 0.72, 0.28)
	icon_mat.emission_energy_multiplier = 0.35
	var icon_bar: MeshInstance3D = MeshInstance3D.new()
	var icon_bm: BoxMesh = BoxMesh.new()
	icon_bm.size = Vector3(0.016, 0.004, 0.006)
	icon_bar.mesh = icon_bm
	icon_bar.position = Vector3(0.0, 0.013, 0.0)
	icon_bar.material_override = icon_mat
	icon_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_window_switch_rocker.add_child(icon_bar)

	# Clickable Area3D offset slightly inboard (x=+0.130) so InteractDoorL never shadows it
	_window_switch_area = InteractablePart.new()
	_window_switch_area.name = "InteractDriverWindowSwitch"
	_window_switch_area.part_action = "driver_window_switch"
	_window_switch_area.position = sw_pos + Vector3(0.018, 0.005, 0.0)
	_window_switch_area.collision_layer = 16
	_window_switch_area.collision_mask = 0
	_window_switch_shape = CollisionShape3D.new()
	var sw_box: BoxShape3D = BoxShape3D.new()
	sw_box.size = Vector3(0.09, 0.08, 0.11)
	_window_switch_shape.shape = sw_box
	_window_switch_area.add_child(_window_switch_shape)
	_door_pivot_l.add_child(_window_switch_area)

	# Dedicated open-window sill interactable (no door highlight) for resting driver's left arm
	_window_sill_area = InteractablePart.new()
	_window_sill_area.name = "InteractWindowSillL"
	_window_sill_area.part_action = "toggle_window_arm"
	_window_sill_area.position = car_spec.window_sill_interact_local_pos if car_spec != null else Vector3(0.05, 0.285, 0.44)
	_window_sill_area.collision_layer = 0
	_window_sill_area.collision_mask = 0
	_window_sill_shape = CollisionShape3D.new()
	var sill_box: BoxShape3D = BoxShape3D.new()
	sill_box.size = Vector3(0.12, 0.09, 0.42)
	_window_sill_shape.shape = sill_box
	_window_sill_shape.disabled = true
	_window_sill_area.add_child(_window_sill_shape)
	_door_pivot_l.add_child(_window_sill_area)

	# Procedural looping 90s DC electric window motor sound
	_window_motor_player = AudioStreamPlayer3D.new()
	_window_motor_player.name = "WindowMotorAudio3D"
	_window_motor_player.position = Vector3(0.08, 0.18, 0.38)
	_window_motor_player.unit_size = 2.0
	_window_motor_player.max_distance = 10.0
	_window_motor_player.volume_db = -60.0
	if AudioServer.get_bus_index("SFX") != -1:
		_window_motor_player.bus = "SFX"
	_window_motor_player.stream = _gen_window_motor_loop()
	_door_pivot_l.add_child(_window_motor_player)


func _gen_window_motor_loop() -> AudioStreamWAV:
	var mix_rate: int = 22050
	var num_samples: int = 11025 # 0.5 s seamless loop
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples * 2)
	var lp: float = 0.0
	for i: int in range(num_samples):
		var t: float = float(i) / float(mix_rate)
		var hum: float = sin(t * TAU * 186.0) * 0.24 + sin(t * TAU * 372.0) * 0.10
		var gear: float = sin(t * TAU * 558.0) * 0.04
		var noise: float = sin(float(i) * 1.7321) * cos(float(i) * 0.618)
		lp = lp * 0.85 + noise * 0.15
		var s: float = clampf((hum + gear + lp * 0.14) * 0.52, -1.0, 1.0)
		var pcm: int = int(s * 32767.0)
		data.encode_s16(i * 2, pcm)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = num_samples
	wav.data = data
	return wav


func _on_window_switch_pressed(dir: int) -> void:
	AudioManager.play_sfx("radio_click", -9.0, 1.08 if dir > 0 else 0.90)
	if _window_auto_dir == dir:
		_window_auto_dir = 0
		_window_press_canceled_auto = true
	elif _window_auto_dir == -dir:
		_window_auto_dir = 0
		_window_press_canceled_auto = false
	else:
		_window_press_canceled_auto = false
	_window_btn_held = dir
	_window_hold_time = 0.0


func _on_window_switch_released(dir: int) -> void:
	if _window_btn_held != dir:
		return
	if _window_hold_time < WINDOW_HOLD_THRESHOLD and not _window_press_canceled_auto:
		_window_auto_dir = dir
	else:
		_window_auto_dir = 0
	_window_btn_held = 0
	_window_hold_time = 0.0
	_window_press_canceled_auto = false


func _update_driver_window(delta: float) -> void:
	if _window_switch_area != null and _window_switch_shape != null:
		var sw_ready: bool = is_occupied or is_door_l_open
		_window_switch_area.collision_layer = 16 if sw_ready else 0
		_window_switch_shape.disabled = not sw_ready

	var hb_busy_win: bool = handbrake_key_held or (handbrake_anim_timer > 0.0 and handbrake_anim_seat == 1)
	var sill_ready: bool = is_occupied and (not is_door_l_open) and driver_window_open >= 0.70 and (not hb_busy_win)
	if _window_sill_area != null and _window_sill_shape != null:
		_window_sill_area.collision_layer = 16 if sill_ready else 0
		_window_sill_shape.disabled = not sill_ready
	if window_arm_resting and ((not is_occupied) or is_door_l_open or driver_window_open < 0.65 or hb_busy_win):
		window_arm_resting = false

	if not is_occupied and _window_btn_held != 0:
		_on_window_switch_released(_window_btn_held)

	if _window_btn_held != 0:
		_window_hold_time += delta

	var move_dir: int = 0
	if _window_btn_held != 0:
		move_dir = _window_btn_held
	elif _window_auto_dir != 0:
		move_dir = _window_auto_dir

	var prev_open: float = driver_window_open
	if move_dir != 0:
		driver_window_open = clampf(driver_window_open + float(move_dir) * WINDOW_MOVE_SPEED * delta, 0.0, 1.0)
		if (move_dir > 0 and driver_window_open >= 1.0) or (move_dir < 0 and driver_window_open <= 0.0):
			if _window_auto_dir == move_dir:
				_window_auto_dir = 0
			if absf(driver_window_open - prev_open) > 0.0001:
				AudioManager.play_sfx("radio_click", -12.0, 0.72)

	var moving: bool = absf(driver_window_open - prev_open) > 0.0001

	if _driver_window_glass != null:
		_driver_window_glass.scale.y = lerpf(1.0, 0.01, driver_window_open)
		_driver_window_glass.position.y = _driver_window_base_pos.y - driver_window_open * 0.018
		_driver_window_glass.visible = driver_window_open < 0.995

	if _window_switch_rocker != null:
		var target_tilt: float = -0.26 if _window_btn_held > 0 else (0.26 if _window_btn_held < 0 else 0.0)
		_window_switch_rocker.rotation.x = lerpf(_window_switch_rocker.rotation.x, target_tilt, clampf(delta * 18.0, 0.0, 1.0))

	if _window_motor_player != null:
		if moving:
			if not _window_motor_player.playing:
				_window_motor_player.play()
			_window_motor_player.pitch_scale = 1.06 if move_dir > 0 else 0.94
			_window_motor_player.volume_db = lerpf(_window_motor_player.volume_db, -13.0, clampf(delta * 14.0, 0.0, 1.0))
		else:
			_window_motor_player.volume_db = lerpf(_window_motor_player.volume_db, -60.0, clampf(delta * 16.0, 0.0, 1.0))
			if _window_was_moving and _window_motor_player.volume_db <= -55.0:
				_window_motor_player.stop()
	_window_was_moving = moving


func _build_passenger_window_controls() -> void:
	if _door_pivot_r == null:
		return

	_passenger_window_glass = _door_pivot_r.find_child("PassengerWindowGlass", true, false) as Node3D
	if _passenger_window_glass != null:
		_pass_window_base_pos = _passenger_window_glass.position

	var sw_l: Vector3 = car_spec.window_switch_local_pos if car_spec != null else Vector3(0.112, 0.055, 0.55)
	var sw_pos: Vector3 = Vector3(-sw_l.x, sw_l.y, sw_l.z)
	var switch_mount: Node3D = Node3D.new()
	switch_mount.name = "PassengerWindowSwitchMount"
	switch_mount.position = sw_pos
	switch_mount.rotation.z = 0.18
	_door_pivot_r.add_child(switch_mount)

	var bezel_mat: StandardMaterial3D = StandardMaterial3D.new()
	bezel_mat.albedo_color = Color(0.11, 0.11, 0.13)
	bezel_mat.roughness = 0.72
	var bezel: MeshInstance3D = MeshInstance3D.new()
	var bezel_bm: BoxMesh = BoxMesh.new()
	bezel_bm.size = Vector3(0.046, 0.016, 0.066)
	bezel.mesh = bezel_bm
	bezel.material_override = bezel_mat
	bezel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	switch_mount.add_child(bezel)

	_pass_window_switch_rocker = Node3D.new()
	_pass_window_switch_rocker.name = "PassSwitchRockerPivot"
	_pass_window_switch_rocker.position = Vector3(0.0, 0.008, 0.0)
	switch_mount.add_child(_pass_window_switch_rocker)

	var btn_mat: StandardMaterial3D = StandardMaterial3D.new()
	btn_mat.albedo_color = Color(0.20, 0.21, 0.24)
	btn_mat.roughness = 0.54
	var btn_mesh: MeshInstance3D = MeshInstance3D.new()
	var btn_bm: BoxMesh = BoxMesh.new()
	btn_bm.size = Vector3(0.026, 0.016, 0.038)
	btn_mesh.mesh = btn_bm
	btn_mesh.position = Vector3(0.0, 0.004, 0.0)
	btn_mesh.material_override = btn_mat
	btn_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pass_window_switch_rocker.add_child(btn_mesh)

	var icon_mat: StandardMaterial3D = StandardMaterial3D.new()
	icon_mat.albedo_color = Color(0.95, 0.80, 0.42)
	icon_mat.emission_enabled = true
	icon_mat.emission = Color(0.95, 0.72, 0.28)
	icon_mat.emission_energy_multiplier = 0.35
	var icon_bar: MeshInstance3D = MeshInstance3D.new()
	var icon_bm: BoxMesh = BoxMesh.new()
	icon_bm.size = Vector3(0.016, 0.004, 0.006)
	icon_bar.mesh = icon_bm
	icon_bar.position = Vector3(0.0, 0.013, 0.0)
	icon_bar.material_override = icon_mat
	icon_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pass_window_switch_rocker.add_child(icon_bar)

	_pass_window_switch_area = InteractablePart.new()
	_pass_window_switch_area.name = "InteractPassengerWindowSwitch"
	_pass_window_switch_area.part_action = "passenger_window_switch"
	_pass_window_switch_area.position = sw_pos + Vector3(-0.018, 0.005, 0.0)
	_pass_window_switch_area.collision_layer = 0
	_pass_window_switch_area.collision_mask = 0
	_pass_window_switch_shape = CollisionShape3D.new()
	var sw_box: BoxShape3D = BoxShape3D.new()
	sw_box.size = Vector3(0.09, 0.08, 0.11)
	_pass_window_switch_shape.shape = sw_box
	_pass_window_switch_shape.disabled = true
	_pass_window_switch_area.add_child(_pass_window_switch_shape)
	_door_pivot_r.add_child(_pass_window_switch_area)

	var sill_l: Vector3 = car_spec.window_sill_interact_local_pos if car_spec != null else Vector3(0.05, 0.285, 0.44)
	_pass_window_sill_area = InteractablePart.new()
	_pass_window_sill_area.name = "InteractWindowSillR"
	_pass_window_sill_area.part_action = "toggle_passenger_window_arm"
	_pass_window_sill_area.position = Vector3(-sill_l.x, sill_l.y, sill_l.z)
	_pass_window_sill_area.collision_layer = 0
	_pass_window_sill_area.collision_mask = 0
	_pass_window_sill_shape = CollisionShape3D.new()
	var sill_box: BoxShape3D = BoxShape3D.new()
	sill_box.size = Vector3(0.12, 0.09, 0.42)
	_pass_window_sill_shape.shape = sill_box
	_pass_window_sill_shape.disabled = true
	_pass_window_sill_area.add_child(_pass_window_sill_shape)
	_door_pivot_r.add_child(_pass_window_sill_area)

	_pass_window_motor_player = AudioStreamPlayer3D.new()
	_pass_window_motor_player.name = "PassWindowMotorAudio3D"
	_pass_window_motor_player.position = Vector3(-0.08, 0.18, 0.38)
	_pass_window_motor_player.unit_size = 2.0
	_pass_window_motor_player.max_distance = 10.0
	_pass_window_motor_player.volume_db = -60.0
	if AudioServer.get_bus_index("SFX") != -1:
		_pass_window_motor_player.bus = "SFX"
	_pass_window_motor_player.stream = _gen_window_motor_loop()
	_door_pivot_r.add_child(_pass_window_motor_player)


func _on_pass_window_switch_pressed(dir: int) -> void:
	AudioManager.play_sfx("radio_click", -9.0, 1.08 if dir > 0 else 0.90)
	if _pass_window_auto_dir == dir:
		_pass_window_auto_dir = 0
		_pass_window_press_canceled_auto = true
	elif _pass_window_auto_dir == -dir:
		_pass_window_auto_dir = 0
		_pass_window_press_canceled_auto = false
	else:
		_pass_window_press_canceled_auto = false
	_pass_window_btn_held = dir
	_pass_window_hold_time = 0.0


func _on_pass_window_switch_released(dir: int) -> void:
	if _pass_window_btn_held != dir:
		return
	if _pass_window_hold_time < WINDOW_HOLD_THRESHOLD and not _pass_window_press_canceled_auto:
		_pass_window_auto_dir = dir
	else:
		_pass_window_auto_dir = 0
	_pass_window_btn_held = 0
	_pass_window_hold_time = 0.0
	_pass_window_press_canceled_auto = false


func _update_passenger_window(delta: float) -> void:
	if _pass_window_switch_area != null and _pass_window_switch_shape != null:
		var sw_ready: bool = is_passenger_occupied or is_door_r_open
		_pass_window_switch_area.collision_layer = 16 if sw_ready else 0
		_pass_window_switch_shape.disabled = not sw_ready

	var sill_ready: bool = is_passenger_occupied and (not is_door_r_open) and passenger_window_open >= 0.70
	if _pass_window_sill_area != null and _pass_window_sill_shape != null:
		_pass_window_sill_area.collision_layer = 16 if sill_ready else 0
		_pass_window_sill_shape.disabled = not sill_ready
	if passenger_window_arm_resting and ((not is_passenger_occupied) or is_door_r_open or passenger_window_open < 0.65):
		passenger_window_arm_resting = false

	if not is_passenger_occupied and _pass_window_btn_held != 0:
		_on_pass_window_switch_released(_pass_window_btn_held)

	if _pass_window_btn_held != 0:
		_pass_window_hold_time += delta

	var move_dir: int = 0
	if _pass_window_btn_held != 0:
		move_dir = _pass_window_btn_held
	elif _pass_window_auto_dir != 0:
		move_dir = _pass_window_auto_dir

	var prev_open: float = passenger_window_open
	if move_dir != 0:
		passenger_window_open = clampf(passenger_window_open + float(move_dir) * WINDOW_MOVE_SPEED * delta, 0.0, 1.0)
		if (move_dir > 0 and passenger_window_open >= 1.0) or (move_dir < 0 and passenger_window_open <= 0.0):
			if _pass_window_auto_dir == move_dir:
				_pass_window_auto_dir = 0
			if absf(passenger_window_open - prev_open) > 0.0001:
				AudioManager.play_sfx("radio_click", -12.0, 0.72)

	var moving: bool = absf(passenger_window_open - prev_open) > 0.0001

	if _passenger_window_glass != null:
		_passenger_window_glass.scale.y = lerpf(1.0, 0.01, passenger_window_open)
		_passenger_window_glass.position.y = _pass_window_base_pos.y - passenger_window_open * 0.018
		_passenger_window_glass.visible = passenger_window_open < 0.995

	if _pass_window_switch_rocker != null:
		var target_tilt: float = -0.26 if _pass_window_btn_held > 0 else (0.26 if _pass_window_btn_held < 0 else 0.0)
		_pass_window_switch_rocker.rotation.x = lerpf(_pass_window_switch_rocker.rotation.x, target_tilt, clampf(delta * 18.0, 0.0, 1.0))

	if _pass_window_motor_player != null:
		if moving:
			if not _pass_window_motor_player.playing:
				_pass_window_motor_player.play()
			_pass_window_motor_player.pitch_scale = 1.06 if move_dir > 0 else 0.94
			_pass_window_motor_player.volume_db = lerpf(_pass_window_motor_player.volume_db, -13.0, clampf(delta * 14.0, 0.0, 1.0))
		else:
			_pass_window_motor_player.volume_db = lerpf(_pass_window_motor_player.volume_db, -60.0, clampf(delta * 16.0, 0.0, 1.0))
			if _pass_window_was_moving and _pass_window_motor_player.volume_db <= -55.0:
				_pass_window_motor_player.stop()
	_pass_window_was_moving = moving


func _replace_child_glb(parent_node: Node, old_name: String, scene_path: String) -> Node3D:
	if parent_node == null or scene_path.is_empty():
		return null
	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		push_warning("CarSpec could not load model: %s" % scene_path)
		return null
	var old_node: Node = parent_node.get_node_or_null(old_name)
	if old_node != null:
		parent_node.remove_child(old_node)
		old_node.queue_free()
	var inst: Node3D = packed.instantiate() as Node3D
	inst.name = old_name
	parent_node.add_child(inst)
	return inst


func _apply_car_spec() -> void:
	car_spec = CarSpec.create_spec(car_spec_id)
	drive_type = car_spec.default_drive_type as DriveType
	base_mass = car_spec.base_mass
	mass = base_mass
	center_of_mass = car_spec.center_of_mass
	rest_length = car_spec.rest_length
	wheel_radius = car_spec.wheel_radius
	spring_stiffness = car_spec.spring_stiffness
	bump_damping = car_spec.bump_damping
	rebound_damping = car_spec.rebound_damping
	anti_roll_stiffness = car_spec.anti_roll_stiffness
	max_steer_angle = car_spec.max_steer_angle
	peak_engine_torque = car_spec.peak_engine_torque
	max_forward_speed = car_spec.max_forward_speed
	front_mu_lat = car_spec.front_mu_lat
	rear_mu_lat = car_spec.rear_mu_lat
	front_mu_long = car_spec.front_mu_long
	rear_mu_long = car_spec.rear_mu_long
	max_fuel = car_spec.max_fuel
	fuel_economy_multiplier = car_spec.fuel_economy_mult
	cooling_efficiency = car_spec.cooling_efficiency_base

	if _interact_seat_r != null:
		_interact_seat_r.position = car_spec.seat_r_pos
		if _interact_seat_r is InteractablePart:
			(_interact_seat_r as InteractablePart).part_action = "enter_passenger"
	if car_spec_id == "wagon":
		return

	_spec_wheel_scene = load(car_spec.wheel_model_path) as PackedScene

	var visuals: Node3D = get_node_or_null("ChassisVisuals") as Node3D
	if visuals != null:
		_replace_child_glb(visuals, "WagonBodyModel", car_spec.body_model_path)
		var eb: Node3D = visuals.get_node_or_null("WagonEngineBayModel") as Node3D
		if eb != null:
			eb.position = car_spec.engine_bay_offset
			eb.scale = car_spec.engine_bay_scale
		var eng_blk: Node3D = visuals.get_node_or_null("EngineBlockMesh") as Node3D
		if eng_blk != null:
			eng_blk.position = car_spec.engine_block_pos

	if _hood_pivot != null:
		_hood_pivot.position = car_spec.hood_pivot_pos
		_replace_child_glb(_hood_pivot, "WagonHoodModel", car_spec.hood_model_path)
		if _interact_hood != null:
			_interact_hood.position = car_spec.hood_interact_offset
			var hcs: CollisionShape3D = _interact_hood.get_node_or_null("CollisionShape3D") as CollisionShape3D
			if hcs != null and hcs.shape is BoxShape3D:
				var hbox: BoxShape3D = (hcs.shape as BoxShape3D).duplicate() as BoxShape3D
				hbox.size = car_spec.hood_col_size
				hcs.shape = hbox

	if _trunk_lid_pivot != null:
		_trunk_lid_pivot.position = car_spec.trunk_pivot_pos
		_replace_child_glb(_trunk_lid_pivot, "WagonTailgateModel", car_spec.trunk_model_path)
		if _interact_trunk != null:
			_interact_trunk.position = car_spec.trunk_interact_offset

	if _door_pivot_l != null:
		_door_pivot_l.position = car_spec.door_l_pivot_pos
		_replace_child_glb(_door_pivot_l, "DoorFLModel", car_spec.door_fl_model_path)
	if _door_pivot_r != null:
		_door_pivot_r.position = car_spec.door_r_pivot_pos
		_replace_child_glb(_door_pivot_r, "DoorFRModel", car_spec.door_fr_model_path)

	for i: int in range(mini(_wheel_rays.size(), car_spec.wheel_positions.size())):
		var wp: Vector3 = car_spec.wheel_positions[i]
		_wheel_rays[i].position = Vector3(wp.x, car_spec.wheel_ray_y, wp.z)
		_wheel_rays[i].target_position = Vector3(0.0, -car_spec.wheel_ray_length, 0.0)
		_wheel_pivots[i].position = Vector3(wp.x, car_spec.wheel_mesh_y, wp.z)

	if _headlight_left != null:
		_headlight_left.position = car_spec.headlight_l_pos
	if _headlight_right != null:
		_headlight_right.position = car_spec.headlight_r_pos
	if _cockpit_camera != null:
		_cockpit_camera.position = car_spec.cockpit_cam_pos
	if _steering_wheel != null:
		_steering_wheel.position = car_spec.steering_wheel_pos
	if _interact_seat_l != null:
		_interact_seat_l.position = car_spec.seat_l_pos
	if _interact_seat_r != null:
		_interact_seat_r.position = car_spec.seat_r_pos
	if _exit_left != null:
		_exit_left.position = car_spec.exit_l_pos
	if _exit_right != null:
		_exit_right.position = car_spec.exit_r_pos
	if _interact_push_door_l != null:
		_interact_push_door_l.position = car_spec.push_door_l_pos
	if _interact_push_rear != null:
		_interact_push_rear.position = car_spec.push_rear_pos
	var ipf: Node3D = get_node_or_null("InteractPushFront") as Node3D
	if ipf != null:
		ipf.position = car_spec.push_front_pos
	if _trunk_zone != null:
		_trunk_zone.position = car_spec.trunk_zone_pos
		var tcs: CollisionShape3D = _trunk_zone.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if tcs != null and tcs.shape is BoxShape3D:
			var tbox: BoxShape3D = (tcs.shape as BoxShape3D).duplicate() as BoxShape3D
			tbox.size = car_spec.trunk_zone_size
			tcs.shape = tbox
	if _interact_engine_slot != null:
		_interact_engine_slot.position = car_spec.engine_slot_pos
	if _wiper_l != null:
		_wiper_l.position = car_spec.wiper_l_pos
	if _wiper_r != null:
		_wiper_r.position = car_spec.wiper_r_pos
	if _roof_rack_visuals != null:
		_roof_rack_visuals.position = car_spec.roof_rack_pos
		if car_spec_id == "compact_4x4":
			_roof_rack_visuals.visible = false
	if _roof_cargo_zone != null:
		_roof_cargo_zone.position = car_spec.roof_cargo_pos
		if car_spec_id == "compact_4x4" and _roof_cargo_shape != null:
			_roof_cargo_shape.disabled = true

	var col_floor: CollisionShape3D = get_node_or_null("ColFloor") as CollisionShape3D
	if col_floor != null and col_floor.shape is BoxShape3D:
		var fbox: BoxShape3D = (col_floor.shape as BoxShape3D).duplicate() as BoxShape3D
		fbox.size = car_spec.chassis_floor_size
		col_floor.shape = fbox
		col_floor.position = car_spec.chassis_floor_pos
	var col_eng: CollisionShape3D = get_node_or_null("ColEngineBay") as CollisionShape3D
	if col_eng != null and col_eng.shape is BoxShape3D:
		var ebox: BoxShape3D = (col_eng.shape as BoxShape3D).duplicate() as BoxShape3D
		ebox.size = car_spec.engine_col_size
		col_eng.shape = ebox
		col_eng.position = car_spec.engine_col_pos
	var col_roof: CollisionShape3D = get_node_or_null("ColRoof") as CollisionShape3D
	if col_roof != null and col_roof.shape is BoxShape3D:
		var rbox: BoxShape3D = (col_roof.shape as BoxShape3D).duplicate() as BoxShape3D
		rbox.size = car_spec.roof_col_size
		col_roof.shape = rbox
		col_roof.position = car_spec.roof_col_pos
		col_roof.disabled = not car_spec.roof_col_enabled
	var col_bulkhead: CollisionShape3D = get_node_or_null("ColFrontBulkhead") as CollisionShape3D
	if col_bulkhead != null and col_bulkhead.shape is BoxShape3D:
		col_bulkhead.disabled = not car_spec.bulkhead_enabled
		var bbox: BoxShape3D = (col_bulkhead.shape as BoxShape3D).duplicate() as BoxShape3D
		bbox.size = car_spec.bulkhead_size
		col_bulkhead.shape = bbox
		col_bulkhead.position = car_spec.bulkhead_pos
	for side_pair: Array in [["ColTrunkLeft", -1.0], ["ColTrunkRight", 1.0]]:
		var col_ts: CollisionShape3D = get_node_or_null(side_pair[0] as String) as CollisionShape3D
		if col_ts != null and col_ts.shape is BoxShape3D:
			var tsbox: BoxShape3D = (col_ts.shape as BoxShape3D).duplicate() as BoxShape3D
			tsbox.size = car_spec.trunk_side_size
			col_ts.shape = tsbox
			col_ts.position = Vector3((side_pair[1] as float) * car_spec.trunk_side_x, car_spec.trunk_side_pos_yz.x, car_spec.trunk_side_pos_yz.y)
	var col_lip: CollisionShape3D = get_node_or_null("ColTrunkLip") as CollisionShape3D
	if col_lip != null:
		col_lip.position = car_spec.trunk_lip_pos


func set_remote_drive_input(peer_id: int, inp: Dictionary) -> void:
	if peer_id <= 0 or peer_id != remote_driver_peer_id or is_occupied:
		return
	_remote_drive_input = inp
	sleeping = false
	parking_brake_engaged = false


func clear_remote_driver() -> void:
	remote_driver_peer_id = 0
	_remote_drive_input.clear()
	handbrake_on = parking_brake_engaged


func apply_remote_part_command(action: String) -> bool:
	match action:
		"toggle_door_l", "toggle_door_l_latch":
			is_door_l_open = not is_door_l_open
			AudioManager.play_sfx("door", -7.5, 1.04 if is_door_l_open else 0.88)
			return true
		"toggle_door_r":
			is_door_r_open = not is_door_r_open
			AudioManager.play_sfx("door", -7.5, 1.04 if is_door_r_open else 0.88)
			return true
		"toggle_hood":
			is_hood_open = not is_hood_open
			AudioManager.play_sfx("door", -8.0, 1.04 if is_hood_open else 0.88)
			return true
		"toggle_trunk":
			is_trunk_open = not is_trunk_open
			AudioManager.play_sfx("door", -8.0, 0.96 if is_trunk_open else 0.86)
			if not is_trunk_open:
				_update_trunk_cargo(1.0)
			return true
		"driver_window_switch":
			_window_auto_dir = -1 if driver_window_open > 0.5 else 1
			AudioManager.play_sfx("radio_click", -10.0, 1.05 if _window_auto_dir > 0 else 0.92)
			return true
		"passenger_window_switch":
			_pass_window_auto_dir = -1 if passenger_window_open > 0.5 else 1
			AudioManager.play_sfx("radio_click", -10.0, 1.05 if _pass_window_auto_dir > 0 else 0.92)
			return true
	return false


func get_handbrake_grip_local() -> Vector3:
	if _handbrake_pivot != null:
		return to_local(_handbrake_pivot.to_global(Vector3(0.0, 0.068, -0.245)))
	var hb_base: Vector3 = car_spec.handbrake_pos if (car_spec != null and car_spec_id != "wagon") else Vector3(0.0, 0.30, 0.06)
	return hb_base + Vector3(0.0, 0.068, -0.245)


func get_seat_anchor_local(seat_index: int) -> Vector3:
	var hip_l: Vector3 = car_spec.seat_hip_pos_l if car_spec != null else Vector3(-0.35, 0.315, 0.08)
	return hip_l if seat_index == 1 else Vector3(-hip_l.x, hip_l.y, hip_l.z)


func get_cockpit_look_yaw() -> float:
	return _cockpit_yaw


func get_cargo_anchor_node() -> Node3D:
	return _cargo_anchor
