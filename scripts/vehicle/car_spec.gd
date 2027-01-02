class_name CarSpec
extends Resource

## Data-driven profile defining visuals, physics, capacities, and exact local anchors
## for each playable Coastline '94 vehicle. Wagon defaults match scenes/vehicle/car.tscn.

@export var spec_id: String = "wagon"
@export var display_name: String = "90s Station Wagon"
@export var subtitle: String = "Balanced All-Rounder • Spacious Estate"

# Model paths (Godot res:// GLBs)
@export var body_model_path: String = "res://assets/models/wagon_body.glb"
@export var hood_model_path: String = "res://assets/models/wagon_hood.glb"
@export var trunk_model_path: String = "res://assets/models/wagon_tailgate.glb"
@export var door_fl_model_path: String = "res://assets/models/wagon_door_fl.glb"
@export var door_fr_model_path: String = "res://assets/models/wagon_door_fr.glb"
@export var wheel_model_path: String = "res://assets/models/wagon_wheel.glb"
@export var engine_bay_model_path: String = "res://assets/models/wagon_engine_bay.glb"

# Default visual paint
@export var default_paint_id: String = "teal"
@export var default_paint_color: Color = Color(0.28, 0.56, 0.55)

# Physics & tuning
@export var default_drive_type: int = 0 # 0 = RWD, 1 = FWD, 2 = AWD
@export var base_mass: float = 1150.0
@export var rest_length: float = 0.50
@export var wheel_radius: float = 0.30
@export var spring_stiffness: float = 14800.0
@export var bump_damping: float = 1950.0
@export var rebound_damping: float = 3050.0
@export var anti_roll_stiffness: float = 3800.0
@export var max_steer_angle: float = 0.54
@export var peak_engine_torque: float = 210.0
@export var max_forward_speed: float = 30.5
@export var front_mu_lat: float = 1.16
@export var rear_mu_lat: float = 1.18
@export var front_mu_long: float = 1.14
@export var rear_mu_long: float = 1.14
@export var max_fuel: float = 45.0
@export var fuel_economy_mult: float = 1.0
@export var mud_drag_mult: float = 1.0
@export var mud_grip_mult: float = 1.0
@export var washboard_mult: float = 1.0
@export var stream_clearance_bonus: float = 0.0
@export var cooling_efficiency_base: float = 1.0

# Exact local anchor/pivot coordinates (Godot space: -Z forward, +Y up, +X right)
@export var wheel_positions: Array[Vector3] = [
	Vector3(-0.79, 0.04, -1.34),
	Vector3(0.79, 0.04, -1.34),
	Vector3(-0.79, 0.04, 1.30),
	Vector3(0.79, 0.04, 1.30)
]
@export var wheel_ray_y: float = 0.35
@export var wheel_ray_length: float = 0.88
@export var wheel_mesh_y: float = 0.04

@export var hood_pivot_pos: Vector3 = Vector3(0.0, 0.56, -0.86)
@export var trunk_pivot_pos: Vector3 = Vector3(0.0, 1.04, 2.14)
@export var trunk_interact_offset: Vector3 = Vector3(0.0, -0.28, 0.08)
@export var trunk_open_angle_x: float = 1.25
@export var hood_interact_offset: Vector3 = Vector3(0.0, 0.0, -0.72)
@export var hood_col_size: Vector3 = Vector3(1.48, 0.14, 1.44)
@export var door_l_pivot_pos: Vector3 = Vector3(-0.79, 0.30, -0.76)
@export var door_r_pivot_pos: Vector3 = Vector3(0.79, 0.30, -0.76)

@export var headlight_l_pos: Vector3 = Vector3(-0.55, 0.38, -2.36)
@export var headlight_r_pos: Vector3 = Vector3(0.55, 0.38, -2.36)
@export var brake_spot_l_pos: Vector3 = Vector3(-0.68, 0.42, 2.38)
@export var brake_spot_r_pos: Vector3 = Vector3(0.68, 0.42, 2.38)

@export var cockpit_cam_pos: Vector3 = Vector3(-0.36, 0.84, -0.02)
@export var steering_wheel_pos: Vector3 = Vector3(-0.36, 0.555, -0.35)
@export var dashboard_cluster_pos: Vector3 = Vector3(-0.36, 0.605, -0.492)
@export var radio_pos: Vector3 = Vector3(0.0, 0.545, -0.515)
@export var radio_rot_x: float = -0.18
@export var handbrake_pos: Vector3 = Vector3(0.0, 0.30, 0.06)
@export var pbrake_led_pos: Vector3 = Vector3(-0.205, 0.530, -0.495)
@export var glovebox_pos: Vector3 = Vector3(0.38, 0.448, -0.53)
@export var charm_pos: Vector3 = Vector3(0.0, 0.98, -0.48)
@export var dice_pos: Vector3 = Vector3(-0.07, 0.98, -0.48)
@export var compass_pos: Vector3 = Vector3(0.18, 0.62, -0.62)
@export var compass_rot_x: float = 0.34
@export var dome_light_pos: Vector3 = Vector3(0.0, 1.005, 0.14)

@export var seat_l_pos: Vector3 = Vector3(-0.42, 0.48, 0.08)
@export var seat_r_pos: Vector3 = Vector3(0.42, 0.48, 0.08)
@export var seat_hip_pos_l: Vector3 = Vector3(-0.35, 0.315, 0.08)
@export var seat_avatar_scale: float = 0.84
@export var pedal_base_pos: Vector3 = Vector3(-0.34, 0.25, -0.65)
@export var window_sill_hand_l_pos: Vector3 = Vector3(-0.75, 0.580, -0.20)
@export var window_sill_elbow_l_pos: Vector3 = Vector3(-0.88, 0.575, 0.06)
@export var window_sill_interact_local_pos: Vector3 = Vector3(0.05, 0.285, 0.44)
@export var exit_l_pos: Vector3 = Vector3(-1.82, 0.25, 0.16)
@export var exit_r_pos: Vector3 = Vector3(1.68, 0.25, -0.08)
@export var push_door_l_pos: Vector3 = Vector3(-0.68, 1.08, -0.52)
@export var push_rear_pos: Vector3 = Vector3(0.0, 0.22, 2.48)
@export var push_front_pos: Vector3 = Vector3(0.0, 0.22, -2.42)

@export var trunk_zone_pos: Vector3 = Vector3(0.0, 0.58, 1.48)
@export var trunk_zone_size: Vector3 = Vector3(1.38, 0.74, 1.48)
@export var engine_bay_offset: Vector3 = Vector3.ZERO
@export var engine_bay_scale: Vector3 = Vector3.ONE
@export var engine_slot_pos: Vector3 = Vector3(0.0, 0.50, -1.62)
@export var engine_block_pos: Vector3 = Vector3(0.0, 0.36, -1.62)
@export var exhaust_slot_pos: Vector3 = Vector3(0.44, -0.050, 2.28)
@export var fuel_cap_pos: Vector3 = Vector3(0.84, 0.46, 1.62)

@export var door_latch_local_pos: Vector3 = Vector3(0.098, 0.165, 0.44)
@export var window_switch_local_pos: Vector3 = Vector3(0.112, 0.055, 0.55)
@export var window_drop_y: float = 0.40

@export var mirror_l_pos: Vector3 = Vector3(-0.139, 0.335, 0.160)
@export var mirror_r_pos: Vector3 = Vector3(0.141, 0.335, 0.161)
@export var mirror_l_cam_offset: Vector3 = Vector3(-0.075, 0.005, 0.085)
@export var mirror_r_cam_offset: Vector3 = Vector3(0.075, 0.005, 0.085)
@export var mirror_outward_yaw_deg: float = 13.0
@export var mirror_l_rot_deg: Vector3 = Vector3(0.0, 22.0, 0.0)
@export var mirror_r_rot_deg: Vector3 = Vector3(0.0, -35.0, 0.0)
@export var mirror_glass_size: Vector2 = Vector2(0.140, 0.084)
@export var rearview_mirror_pos: Vector3 = Vector3(0.0, 1.005, -0.47)
@export var rearview_cam_pos: Vector3 = Vector3(0.0, 0.92, 2.28)

@export var wiper_l_pos: Vector3 = Vector3(-0.34, 0.58, -0.84)
@export var wiper_r_pos: Vector3 = Vector3(0.24, 0.58, -0.84)
@export var roof_rack_pos: Vector3 = Vector3(0.0, 1.10, 0.88)
@export var roof_cargo_pos: Vector3 = Vector3(0.0, 1.32, 0.88)
@export var steam_pos: Vector3 = Vector3(0.0, 0.58, -1.85)
@export var chassis_floor_size: Vector3 = Vector3(1.62, 0.24, 4.62)
@export var chassis_floor_pos: Vector3 = Vector3(0.0, 0.12, -0.02)
@export var bulkhead_enabled: bool = true
@export var bulkhead_pos: Vector3 = Vector3(0.0, 0.36, 0.78)
@export var bulkhead_size: Vector3 = Vector3(1.52, 0.42, 0.16)
@export var trunk_side_x: float = 0.75
@export var trunk_side_pos_yz: Vector2 = Vector2(0.36, 1.50)
@export var trunk_side_size: Vector3 = Vector3(0.12, 0.44, 1.56)
@export var hood_prop_rod_open_angle: float = 1.7736
@export var hood_prop_rod_open_scale_z: float = 1.0
@export var engine_col_pos: Vector3 = Vector3(0.0, 0.34, -1.62)
@export var engine_col_size: Vector3 = Vector3(1.56, 0.36, 1.44)
@export var roof_col_pos: Vector3 = Vector3(0.0, 1.05, 0.88)
@export var roof_col_size: Vector3 = Vector3(1.28, 0.07, 2.52)
@export var roof_col_enabled: bool = true
@export var trunk_lip_pos: Vector3 = Vector3(0.0, 0.22, 2.26)
@export var center_of_mass: Vector3 = Vector3(0.0, 0.16, -0.04)

# Solid seat & console physics hitboxes (Godot coords)
@export var front_seat_x: float = 0.35
@export var front_seat_base_yz: Vector2 = Vector2(0.20, 0.02)
@export var front_seat_back_yz: Vector2 = Vector2(0.54, 0.24)
@export var front_seat_back_height: float = 0.62
@export var console_barrier_yz: Vector2 = Vector2(0.32, 0.10)
@export var has_rear_seat_collider: bool = true
@export var rear_seat_base_yz: Vector2 = Vector2(0.20, 0.78)
@export var rear_seat_back_yz: Vector2 = Vector2(0.50, 0.96)
@export var rear_seat_back_height: float = 0.72


static func create_spec(id: String) -> CarSpec:
	var s: CarSpec = CarSpec.new()
	match id:
		"touring_sedan":
			s.spec_id = "touring_sedan"
			s.display_name = "90s Touring Sedan"
			s.subtitle = "Fast Tarmac Runner • Sharp Handling"
			s.body_model_path = "res://assets/models/sedan_body.glb"
			s.hood_model_path = "res://assets/models/sedan_hood.glb"
			s.trunk_model_path = "res://assets/models/sedan_trunk.glb"
			s.door_fl_model_path = "res://assets/models/sedan_door_fl.glb"
			s.door_fr_model_path = "res://assets/models/sedan_door_fr.glb"
			s.wheel_model_path = "res://assets/models/sedan_wheel.glb"
			s.engine_bay_model_path = "res://assets/models/wagon_engine_bay.glb"

			s.default_paint_id = "burgundy"
			s.default_paint_color = Color(0.46, 0.14, 0.17)

			s.default_drive_type = 0 # RWD
			s.base_mass = 1090.0
			s.rest_length = 0.43
			s.wheel_radius = 0.29
			s.spring_stiffness = 17200.0
			s.bump_damping = 2150.0
			s.rebound_damping = 3300.0
			s.anti_roll_stiffness = 4600.0
			s.max_steer_angle = 0.58
			s.peak_engine_torque = 245.0
			s.max_forward_speed = 36.5
			s.front_mu_lat = 1.28
			s.rear_mu_lat = 1.26
			s.front_mu_long = 1.22
			s.rear_mu_long = 1.22
			s.max_fuel = 48.0
			s.fuel_economy_mult = 1.08
			s.mud_drag_mult = 1.38
			s.mud_grip_mult = 0.78
			s.washboard_mult = 1.32
			s.stream_clearance_bonus = -0.05
			s.cooling_efficiency_base = 1.02

			s.wheel_positions = [
				Vector3(-0.78, 0.01, -1.29),
				Vector3(0.78, 0.01, -1.29),
				Vector3(-0.78, 0.01, 1.29),
				Vector3(0.78, 0.01, 1.29)
			]
			s.wheel_ray_y = 0.31
			s.wheel_ray_length = 0.80
			s.wheel_mesh_y = 0.01

			s.hood_pivot_pos = Vector3(0.0, 0.51, -0.82)
			s.trunk_pivot_pos = Vector3(0.0, 0.55, 1.26)
			s.trunk_interact_offset = Vector3(0.0, 0.02, 0.42)
			s.trunk_open_angle_x = 0.95
			s.hood_interact_offset = Vector3(0.0, 0.0, -0.68)
			s.hood_col_size = Vector3(1.44, 0.14, 1.34)
			s.door_l_pivot_pos = Vector3(-0.78, 0.25, -0.72)
			s.door_r_pivot_pos = Vector3(0.78, 0.25, -0.72)

			s.headlight_l_pos = Vector3(-0.54, 0.34, -2.24)
			s.headlight_r_pos = Vector3(0.54, 0.34, -2.24)
			s.brake_spot_l_pos = Vector3(-0.62, 0.38, 2.26)
			s.brake_spot_r_pos = Vector3(0.62, 0.38, 2.26)

			s.cockpit_cam_pos = Vector3(-0.35, 0.78, -0.02)
			s.steering_wheel_pos = Vector3(-0.35, 0.515, -0.34)
			s.dashboard_cluster_pos = Vector3(-0.35, 0.572, -0.402)
			s.radio_pos = Vector3(0.02, 0.596, -0.50)
			s.radio_rot_x = 0.0
			s.handbrake_pos = Vector3(0.0, 0.28, 0.06)
			s.pbrake_led_pos = Vector3(-0.19, 0.50, -0.43)
			s.glovebox_pos = Vector3(0.36, 0.43, -0.44)
			s.charm_pos = Vector3(0.02, 0.89, -0.49)
			s.dice_pos = Vector3(-0.08, 0.89, -0.49)
			s.compass_pos = Vector3(0.22, 0.578, -0.55)
			s.compass_rot_x = 0.0
			s.dome_light_pos = Vector3(0.0, 0.94, 0.12)

			s.seat_l_pos = Vector3(-0.40, 0.42, 0.08)
			s.seat_r_pos = Vector3(0.40, 0.42, 0.08)
			s.seat_hip_pos_l = Vector3(-0.36, 0.250, 0.05)
			s.seat_avatar_scale = 0.80
			s.pedal_base_pos = Vector3(-0.34, 0.20, -0.64)
			s.window_sill_hand_l_pos = Vector3(-0.73, 0.545, -0.18)
			s.window_sill_elbow_l_pos = Vector3(-0.85, 0.538, 0.04)
			s.window_sill_interact_local_pos = Vector3(0.05, 0.295, 0.44)
			s.exit_l_pos = Vector3(-1.76, 0.22, 0.14)
			s.exit_r_pos = Vector3(1.66, 0.22, -0.06)
			s.push_door_l_pos = Vector3(-0.67, 1.00, -0.46)
			s.push_rear_pos = Vector3(0.0, 0.20, 2.38)
			s.push_front_pos = Vector3(0.0, 0.20, -2.32)

			s.trunk_zone_pos = Vector3(0.0, 0.28, 1.58)
			s.trunk_zone_size = Vector3(1.08, 0.50, 1.02)
			s.engine_bay_offset = Vector3(0.0, -0.05, 0.02)
			s.engine_bay_scale = Vector3(0.95, 0.88, 0.92)
			s.engine_slot_pos = Vector3(0.0, 0.45, -1.48)
			s.engine_block_pos = Vector3(0.0, 0.30, -1.48)
			s.exhaust_slot_pos = Vector3(-0.45, -0.045, 2.20)
			s.fuel_cap_pos = Vector3(0.82, 0.40, 1.52)

			s.door_latch_local_pos = Vector3(0.104, 0.180, 0.44)
			s.window_switch_local_pos = Vector3(0.114, 0.088, 0.55)
			s.window_drop_y = 0.36

			s.mirror_l_pos = Vector3(-0.159, 0.320, 0.150)
			s.mirror_r_pos = Vector3(0.161, 0.320, 0.151)
			s.mirror_l_cam_offset = Vector3(-0.075, 0.005, 0.085)
			s.mirror_r_cam_offset = Vector3(0.075, 0.005, 0.085)
			s.mirror_outward_yaw_deg = 13.0
			s.mirror_l_rot_deg = Vector3(0.0, 22.0, 0.0)
			s.mirror_r_rot_deg = Vector3(0.0, -35.0, 0.0)
			s.mirror_glass_size = Vector2(0.140, 0.084)
			s.rearview_mirror_pos = Vector3(0.0, 0.925, -0.47)
			s.rearview_cam_pos = Vector3(0.0, 0.86, 2.24)

			s.wiper_l_pos = Vector3(-0.33, 0.53, -0.80)
			s.wiper_r_pos = Vector3(0.23, 0.53, -0.80)
			s.roof_rack_pos = Vector3(0.0, 1.02, 0.16)
			s.roof_cargo_pos = Vector3(0.0, 1.24, 0.16)
			s.steam_pos = Vector3(0.0, 0.52, -1.78)
			s.chassis_floor_size = Vector3(1.56, 0.13, 4.42)
			s.chassis_floor_pos = Vector3(0.0, -0.04, 0.0)
			s.bulkhead_enabled = true
			s.bulkhead_pos = Vector3(0.0, 0.29, 1.04)
			s.bulkhead_size = Vector3(1.44, 0.56, 0.10)
			s.trunk_side_x = 0.64
			s.trunk_side_pos_yz = Vector2(0.28, 1.58)
			s.trunk_side_size = Vector3(0.10, 0.50, 1.10)
			s.front_seat_x = 0.36
			s.front_seat_base_yz = Vector2(0.14, -0.02)
			s.front_seat_back_yz = Vector2(0.48, 0.20)
			s.front_seat_back_height = 0.60
			s.console_barrier_yz = Vector2(0.26, 0.04)
			s.has_rear_seat_collider = true
			s.rear_seat_base_yz = Vector2(0.16, 0.72)
			s.rear_seat_back_yz = Vector2(0.45, 0.96)
			s.rear_seat_back_height = 0.62
			s.engine_col_pos = Vector3(0.0, 0.30, -1.52)
			s.engine_col_size = Vector3(1.52, 0.34, 1.32)
			s.roof_col_pos = Vector3(0.0, 0.98, 0.18)
			s.roof_col_size = Vector3(1.24, 0.07, 1.56)
			s.trunk_lip_pos = Vector3(0.0, 0.12, 2.18)
			s.center_of_mass = Vector3(0.0, 0.12, -0.02)

		"compact_4x4":
			s.spec_id = "compact_4x4"
			s.display_name = "Compact 90s 4x4"
			s.subtitle = "AWD Trail Goat • Mud & Alpine Specialist"
			s.body_model_path = "res://assets/models/compact4x4_body.glb"
			s.hood_model_path = "res://assets/models/compact4x4_hood.glb"
			s.trunk_model_path = "res://assets/models/compact4x4_tailgate.glb"
			s.door_fl_model_path = "res://assets/models/compact4x4_door_fl.glb"
			s.door_fr_model_path = "res://assets/models/compact4x4_door_fr.glb"
			s.wheel_model_path = "res://assets/models/compact4x4_wheel.glb"
			s.engine_bay_model_path = "res://assets/models/wagon_engine_bay.glb"

			s.default_paint_id = "mustard"
			s.default_paint_color = Color(0.78, 0.60, 0.16)

			s.default_drive_type = 2 # AWD
			s.base_mass = 980.0
			s.rest_length = 0.60
			s.wheel_radius = 0.33
			s.spring_stiffness = 13600.0
			s.bump_damping = 1850.0
			s.rebound_damping = 2850.0
			s.anti_roll_stiffness = 3200.0
			s.max_steer_angle = 0.56
			s.peak_engine_torque = 198.0
			s.max_forward_speed = 26.0
			s.front_mu_lat = 1.12
			s.rear_mu_lat = 1.14
			s.front_mu_long = 1.18
			s.rear_mu_long = 1.20
			s.max_fuel = 36.0
			s.fuel_economy_mult = 0.92
			s.mud_drag_mult = 0.48
			s.mud_grip_mult = 1.48
			s.washboard_mult = 0.65
			s.stream_clearance_bonus = 0.14
			s.cooling_efficiency_base = 1.10

			s.wheel_positions = [
				Vector3(-0.75, 0.04, -1.12),
				Vector3(0.75, 0.04, -1.12),
				Vector3(-0.75, 0.04, 1.12),
				Vector3(0.75, 0.04, 1.12)
			]
			s.wheel_ray_y = 0.39
			s.wheel_ray_length = 0.98
			s.wheel_mesh_y = 0.04

			s.hood_pivot_pos = Vector3(0.0, 0.66, -0.68)
			s.trunk_pivot_pos = Vector3(0.0, 0.24, 1.72)
			s.trunk_interact_offset = Vector3(0.0, 0.24, 0.14)
			s.trunk_open_angle_x = 1.50
			s.hood_interact_offset = Vector3(0.0, 0.0, -0.54)
			s.hood_col_size = Vector3(1.36, 0.14, 1.08)
			s.door_l_pivot_pos = Vector3(-0.74, 0.36, -0.60)
			s.door_r_pivot_pos = Vector3(0.74, 0.36, -0.60)

			s.headlight_l_pos = Vector3(-0.48, 0.46, -1.84)
			s.headlight_r_pos = Vector3(0.48, 0.46, -1.84)
			s.brake_spot_l_pos = Vector3(-0.62, 0.48, 1.88)
			s.brake_spot_r_pos = Vector3(0.62, 0.48, 1.88)

			s.cockpit_cam_pos = Vector3(-0.33, 0.96, 0.06)
			s.steering_wheel_pos = Vector3(-0.33, 0.66, -0.26)
			s.dashboard_cluster_pos = Vector3(-0.33, 0.695, -0.312)
			s.radio_pos = Vector3(0.02, 0.726, -0.43)
			s.radio_rot_x = 0.0
			s.handbrake_pos = Vector3(0.0, 0.36, 0.04)
			s.pbrake_led_pos = Vector3(-0.18, 0.63, -0.34)
			s.glovebox_pos = Vector3(0.34, 0.57, -0.35)
			s.charm_pos = Vector3(0.02, 1.155, -0.43)
			s.dice_pos = Vector3(-0.08, 1.155, -0.43)
			s.compass_pos = Vector3(0.22, 0.708, -0.46)
			s.compass_rot_x = 0.0
			s.dome_light_pos = Vector3(0.0, 1.182, 0.36)

			s.seat_l_pos = Vector3(-0.38, 0.56, 0.14)
			s.seat_r_pos = Vector3(0.38, 0.56, 0.14)
			s.seat_hip_pos_l = Vector3(-0.34, 0.375, 0.10)
			s.seat_avatar_scale = 0.83
			s.pedal_base_pos = Vector3(-0.32, 0.31, -0.61)
			s.window_sill_hand_l_pos = Vector3(-0.69, 0.665, -0.14)
			s.window_sill_elbow_l_pos = Vector3(-0.81, 0.658, 0.08)
			s.window_sill_interact_local_pos = Vector3(0.05, 0.310, 0.40)
			s.exit_l_pos = Vector3(-1.72, 0.28, 0.18)
			s.exit_r_pos = Vector3(1.62, 0.28, -0.04)
			s.push_door_l_pos = Vector3(-0.64, 1.14, -0.44)
			s.push_rear_pos = Vector3(0.0, 0.28, 1.98)
			s.push_front_pos = Vector3(0.0, 0.28, -1.94)

			s.trunk_zone_pos = Vector3(0.0, 0.48, 1.04)
			s.trunk_zone_size = Vector3(1.18, 0.66, 1.24)
			s.engine_bay_offset = Vector3(0.0, 0.14, -0.08)
			s.engine_bay_scale = Vector3(0.84, 0.82, 0.70)
			s.hood_prop_rod_open_angle = 1.62
			s.hood_prop_rod_open_scale_z = 1.55
			s.engine_slot_pos = Vector3(0.0, 0.56, -1.22)
			s.engine_block_pos = Vector3(0.0, 0.40, -1.22)
			s.exhaust_slot_pos = Vector3(-0.40, 0.08, 1.78)
			s.fuel_cap_pos = Vector3(0.77, 0.54, 1.28)

			s.door_latch_local_pos = Vector3(0.102, 0.200, 0.40)
			s.window_switch_local_pos = Vector3(0.112, 0.115, 0.51)
			s.window_drop_y = 0.42

			s.mirror_l_pos = Vector3(-0.159, 0.375, 0.150)
			s.mirror_r_pos = Vector3(0.161, 0.375, 0.151)
			s.mirror_l_cam_offset = Vector3(-0.075, 0.005, 0.085)
			s.mirror_r_cam_offset = Vector3(0.075, 0.005, 0.085)
			s.mirror_outward_yaw_deg = 13.0
			s.mirror_l_rot_deg = Vector3(0.0, 22.0, 0.0)
			s.mirror_r_rot_deg = Vector3(0.0, -35.0, 0.0)
			s.mirror_glass_size = Vector2(0.140, 0.084)
			s.rearview_mirror_pos = Vector3(0.0, 1.160, -0.425)
			s.rearview_cam_pos = Vector3(0.0, 1.08, 1.86)

			s.wiper_l_pos = Vector3(-0.30, 0.68, -0.66)
			s.wiper_r_pos = Vector3(0.22, 0.68, -0.66)
			s.roof_rack_pos = Vector3(0.0, 1.26, 0.56)
			s.roof_cargo_pos = Vector3(0.0, 1.48, 0.56)
			s.steam_pos = Vector3(0.0, 0.68, -1.48)
			s.chassis_floor_size = Vector3(1.50, 0.26, 3.60)
			s.chassis_floor_pos = Vector3(0.0, 0.16, 0.0)
			s.bulkhead_enabled = false
			s.trunk_side_x = 0.70
			s.trunk_side_pos_yz = Vector2(0.46, 1.06)
			s.trunk_side_size = Vector3(0.10, 0.56, 1.34)
			s.front_seat_x = 0.34
			s.front_seat_base_yz = Vector2(0.26, 0.04)
			s.front_seat_back_yz = Vector2(0.60, 0.25)
			s.front_seat_back_height = 0.68
			s.console_barrier_yz = Vector2(0.38, 0.10)
			s.has_rear_seat_collider = false
			s.engine_col_pos = Vector3(0.0, 0.44, -1.24)
			s.engine_col_size = Vector3(1.40, 0.38, 1.06)
			s.roof_col_pos = Vector3(0.0, 1.22, 0.62)
			s.roof_col_size = Vector3(1.22, 0.07, 1.88)
			s.roof_col_enabled = false
			s.trunk_lip_pos = Vector3(0.0, 0.28, 1.78)
			s.center_of_mass = Vector3(0.0, 0.22, -0.02)

		_:
			# Default: "wagon" (Volvo 240 Estate)
			s.spec_id = "wagon"
			s.display_name = "90s Station Wagon"
			s.subtitle = "Balanced All-Rounder • Spacious Estate"
	return s
