class_name TrafficCar
extends RigidBody3D

const SEDAN_MODEL: PackedScene = preload("res://assets/models/traffic_sedan.glb")
const PICKUP_MODEL: PackedScene = preload("res://assets/models/traffic_pickup.glb")
const VAN_MODEL: PackedScene = preload("res://assets/models/traffic_van.glb")
const HATCHBACK_MODEL: PackedScene = preload("res://assets/models/traffic_hatchback.glb")
const CAMPER_MODEL: PackedScene = preload("res://assets/models/traffic_camper.glb")
const FLATBED_MODEL: PackedScene = preload("res://assets/models/traffic_flatbed.glb")
const WHEEL_MODEL: PackedScene = preload("res://assets/models/wagon_wheel.glb")

const WHEEL_RADIUS: float = 0.30
const REST_LENGTH: float = 0.44
const RAY_ORIGIN_Y: float = 0.60 # Equilibrium comp 0.14 -> susp_len 0.30 -> wheel center y = 0.30
const MAX_STEER_ANGLE: float = 0.52

var crash_state: String = "cruising" # "cruising", "fender_recover", "wrecked"
var steer_angle: float = 0.0
var vehicle_style_id: String = "sedan"

var _curve: Curve3D = null
var _total_len: float = 100.0
var _min_dist: float = 55.0
var _max_dist: float = 950.0
var _has_start_tunnel: bool = false
var _dist: float = 120.0
var _direction: float = 1.0 # +1 northbound, -1 southbound
var _lane_offset: float = 2.25
var _dodge_offset: float = 0.0
var _cruise_speed: float = 11.5
var _current_speed: float = 11.5
var _spring_k: float = 20000.0
var _damp_k: float = 2850.0
var _wheel_rays: Array[RayCast3D] = []
var _wheel_steer_pivots: Array[Node3D] = []
var _wheel_spin_nodes: Array[Node3D] = []
var _brake_mats: Array[StandardMaterial3D] = []
var _head_mats: Array[StandardMaterial3D] = []
var _hazard_mats: Array[StandardMaterial3D] = []
var _is_braking: bool = false
var _hazards_on: bool = false
var _hazard_t: float = 0.0
var _horn_cd: float = 0.0
var _impact_cd: float = 0.0
var _recover_timer: float = 0.0
var _wreck_age: float = 0.0
var _flash_t: float = 0.0
var _body_len: float = 4.28
var _axle_z: float = 1.31
var _track_x: float = 0.78
var _prev_linear_velocity: Vector3 = Vector3.ZERO
var _horn_audio_3d: AudioStreamPlayer3D = null
var _smoke_particles: GPUParticles3D = null
var _high_beam_exposure: float = 0.0
var _high_beam_horn_cd: float = 0.0
var _angry_horn_timer: float = 0.0
var _angry_flash_timer: float = 0.0
var _sustained_horn_stream: AudioStreamWAV = null


func _ready() -> void:
	add_to_group("traffic_cars")
	collision_layer = 4 # Vehicle layer
	collision_mask = 5 # World + Vehicle
	contact_monitor = true
	max_contacts_reported = 6
	continuous_cd = true
	can_sleep = false
	linear_damp = 0.08
	angular_damp = 0.45
	gravity_scale = 1.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.36, 0.0)
	body_entered.connect(_on_body_entered)
	_ignore_passthrough_barriers()


func _ignore_passthrough_barriers() -> void:
	if get_tree() == null:
		return
	for node: Node in get_tree().get_nodes_in_group("traffic_passthrough_barriers"):
		var pb: PhysicsBody3D = node as PhysicsBody3D
		if pb == null:
			continue
		add_collision_exception_with(pb)
		for ray: RayCast3D in _wheel_rays:
			if ray != null:
				ray.add_exception(pb)


func setup(
	curve: Curve3D,
	start_dist: float,
	direction: float,
	lane_offset: float,
	cruise_speed: float,
	body_color: Color,
	vehicle_style: String,
	has_start_tunnel: bool = false
) -> void:
	_curve = curve
	_has_start_tunnel = has_start_tunnel
	_total_len = curve.get_baked_length()
	_min_dist = 8.0 if _has_start_tunnel else 55.0
	_max_dist = maxf(_min_dist + 40.0, _total_len - 65.0)
	_dist = clampf(start_dist, _min_dist, _max_dist)
	_direction = 1.0 if direction >= 0.0 else -1.0
	_lane_offset = lane_offset
	_cruise_speed = cruise_speed
	_current_speed = cruise_speed
	crash_state = "cruising"
	gravity_scale = 1.0
	vehicle_style_id = vehicle_style

	if vehicle_style == "van":
		mass = 1550.0
		_axle_z = 1.38
		_track_x = 0.82
		_body_len = 4.48
	elif vehicle_style == "pickup":
		mass = 1350.0
		_axle_z = 1.41
		_track_x = 0.80
		_body_len = 4.52
	elif vehicle_style == "hatchback":
		mass = 960.0
		_axle_z = 1.14
		_track_x = 0.76
		_body_len = 3.64
	elif vehicle_style == "camper":
		mass = 1780.0
		_axle_z = 1.40
		_track_x = 0.82
		_body_len = 4.64
	elif vehicle_style == "flatbed":
		mass = 2150.0
		_axle_z = 1.52
		_track_x = 0.84
		_body_len = 5.08
	else:
		mass = 1150.0
		_axle_z = 1.31
		_track_x = 0.78
		_body_len = 4.28

	# Equilibrium compression = 0.14m on rest_length 0.44m -> exact wheel center y = 0.30m
	_spring_k = (mass * 9.81 * 0.25) / 0.14
	_damp_k = 2.0 * sqrt(_spring_k * (mass * 0.25)) * 0.62

	_build_visuals_and_collision(body_color, vehicle_style)
	_ignore_passthrough_barriers()
	_snap_to_curve_point()


func _physics_process(delta: float) -> void:
	if _curve == null:
		return

	if _horn_cd > 0.0:
		_horn_cd = maxf(0.0, _horn_cd - delta)
	if _impact_cd > 0.0:
		_impact_cd = maxf(0.0, _impact_cd - delta)

	var target_speed: float = 0.0
	var drive_enabled: bool = false

	match crash_state:
		"cruising":
			drive_enabled = true
			target_speed = _update_cruising_ai(delta)
		"fender_recover":
			_tick_fender_recover(delta)
		"wrecked":
			_tick_wrecked(delta)

	_apply_four_wheel_suspension_and_tires(delta, drive_enabled, target_speed)
	_update_high_beam_reaction(delta)
	var fwd_spd_now: float = linear_velocity.dot(-global_basis.z)
	if crash_state == "cruising":
		if target_speed < fwd_spd_now - 0.8 or fwd_spd_now < 0.8:
			_is_braking = true
	elif crash_state == "fender_recover":
		_is_braking = true
	_anti_submerge_guard()
	_update_lights(delta)
	_prev_linear_velocity = linear_velocity


func rebind_curve(new_curve: Curve3D, has_start_tunnel: bool = false) -> bool:
	if new_curve == null:
		return false
	_has_start_tunnel = has_start_tunnel
	var new_total: float = new_curve.get_baked_length()
	var new_min: float = 8.0 if _has_start_tunnel else 55.0
	var new_max: float = maxf(new_min + 40.0, new_total - 65.0)
	var proj: float = new_curve.get_closest_offset(global_position)
	var closest_pt: Vector3 = new_curve.sample_baked(proj)
	var err_xz: float = Vector2(closest_pt.x - global_position.x, closest_pt.z - global_position.z).length()
	var min_proj: float = 4.0 if _has_start_tunnel else 18.0
	if err_xz > 32.0 or proj < min_proj or proj >= new_total - 18.0:
		return false
	_curve = new_curve
	_total_len = new_total
	_min_dist = new_min
	_max_dist = new_max
	_dist = clampf(proj, _min_dist, _max_dist)
	_ignore_passthrough_barriers()
	return true


func _pick_safe_wrap_dist() -> float:
	var player_d: float = _curve.get_closest_offset(_get_listener_position())
	var others: Array[Node] = get_tree().get_nodes_in_group("traffic_cars")
	if _has_start_tunnel and _direction > 0.0 and player_d >= 56.0:
		var tun_clear: bool = true
		for o_t: Node in others:
			if o_t == self or not is_instance_valid(o_t):
				continue
			var o3d_t: Node3D = o_t as Node3D
			if o3d_t == null:
				continue
			if absf(10.0 - _curve.get_closest_offset(o3d_t.global_position)) < 55.0:
				tun_clear = false
				break
		if tun_clear:
			return 10.0

	var candidates: Array[float] = []
	if _direction < 0.0:
		candidates = [player_d + 360.0, player_d + 540.0, player_d + 720.0, _max_dist, player_d - 340.0]
	else:
		candidates = [player_d - 320.0, player_d + 420.0, player_d - 500.0, player_d + 640.0, _min_dist]

	for raw_d: float in candidates:
		var cand: float = clampf(raw_d, _min_dist, _max_dist)
		if absf(cand - player_d) < 240.0:
			continue
		var clear_others: bool = true
		for o: Node in others:
			if o == self or not is_instance_valid(o):
				continue
			var o3d: Node3D = o as Node3D
			if o3d == null:
				continue
			var od: float = _curve.get_closest_offset(o3d.global_position)
			if absf(cand - od) < 120.0:
				clear_others = false
				break
		if clear_others:
			return cand

	return _max_dist if absf(_max_dist - player_d) >= absf(_min_dist - player_d) else _min_dist


func _update_cruising_ai(delta: float) -> float:
	# Track curve progress monotonically without hairpin jumping
	var proj_dist: float = _curve.get_closest_offset(global_position)
	if absf(proj_dist - _dist) < 22.0:
		_dist = proj_dist
	if _has_start_tunnel and _direction < 0.0 and _dist <= _min_dist + 2.5:
		_dist = _pick_safe_wrap_dist()
		_snap_to_curve_point()
		return _cruise_speed
	var at_end: bool = (_direction > 0.0 and _dist >= _max_dist) or (_direction < 0.0 and _dist <= _min_dist)
	var at_extreme_end: bool = (_direction > 0.0 and _dist >= _total_len - 12.0) or (_direction < 0.0 and _dist <= 12.0)
	if at_end:
		var player_dist: float = global_position.distance_to(_get_listener_position())
		if player_dist >= 180.0 or (at_extreme_end and player_dist >= 120.0):
			_dist = _pick_safe_wrap_dist()
			_snap_to_curve_point()
			return _cruise_speed

	var hazard_info: Dictionary = _evaluate_player_hazard()
	var should_yield: bool = bool(hazard_info["yield"])
	var fwd_d: float = float(hazard_info["fwd_dist"])
	var target_speed: float = _cruise_speed

	if should_yield:
		_is_braking = true
		_dodge_offset = float(hazard_info["dodge"])
		_flash_t += delta * 12.0
		if fwd_d < 18.0 and _horn_cd <= 0.0:
			_play_horn("horn_short", -4.5)
			_horn_cd = 2.4
		# Actively steer out in an arc while rolling, then stop cleanly with front wheels turned
		target_speed = 5.2 if fwd_d > 7.5 else 0.0
	else:
		_is_braking = false
		_dodge_offset = 0.0
		_flash_t = 0.0

	var fwd_speed: float = linear_velocity.dot(-global_basis.z)
	_current_speed = fwd_speed

	# Pure-pursuit lookahead steering (zero sideways crab sliding!)
	var lookahead: float = 4.6 if should_yield else clampf(5.8 + maxf(fwd_speed, 0.0) * 0.45, 5.2, 13.0)
	var sample_d: float = clampf(_dist + _direction * lookahead, 0.0, _total_len)
	var tgt_xf: Transform3D = _sample_curve_transform_at(sample_d, _dodge_offset)
	var local_tgt: Vector3 = to_local(tgt_xf.origin)
	var steer_gain: float = 1.95 if should_yield else 1.45
	var desired_steer: float = clampf(atan2(-local_tgt.x, maxf(-local_tgt.z, 1.8)) * steer_gain, -MAX_STEER_ANGLE, MAX_STEER_ANGLE)
	steer_angle = move_toward(steer_angle, desired_steer, delta * 3.8)

	# Visually turn front wheels (indices 0 = FL, 1 = FR)
	if _wheel_steer_pivots.size() >= 2:
		_wheel_steer_pivots[0].rotation.y = steer_angle
		_wheel_steer_pivots[1].rotation.y = steer_angle

	return target_speed


func _apply_four_wheel_suspension_and_tires(delta: float, drive_enabled: bool, target_speed: float) -> void:
	if _wheel_rays.size() < 4:
		return

	var up_dir: Vector3 = global_basis.y.normalized()
	var fwd_dir: Vector3 = (-global_basis.z).normalized()
	var fwd_speed: float = linear_velocity.dot(fwd_dir)
	var wheel_comp: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var wheel_grounded: Array[bool] = [false, false, false, false]
	var ray_origins: Array[Vector3] = []
	var grounded_count: int = 0

	var grip_mult: float = 2.45 if drive_enabled else 1.05
	var max_lat_f: float = mass * (4.6 if drive_enabled else 2.4)

	for i: int in range(4):
		var ray: RayCast3D = _wheel_rays[i]
		var pivot: Node3D = _wheel_steer_pivots[i]
		ray.force_raycast_update()
		var r_origin: Vector3 = ray.global_position
		ray_origins.append(r_origin)

		if ray.is_colliding():
			var hit_pos: Vector3 = ray.get_collision_point()
			var hit_normal: Vector3 = ray.get_collision_normal().normalized()
			var raw_dist: float = r_origin.distance_to(hit_pos)
			var susp_len: float = clampf(raw_dist - WHEEL_RADIUS, 0.0, REST_LENGTH)
			var comp: float = REST_LENGTH - susp_len
			wheel_comp[i] = comp
			wheel_grounded[i] = true
			grounded_count += 1

			# Update visible wheel travel
			pivot.position.y = lerpf(pivot.position.y, ray.position.y - susp_len, clampf(delta * 24.0, 0.0, 1.0))

			var offset: Vector3 = hit_pos - global_position
			var pt_vel: Vector3 = linear_velocity + angular_velocity.cross(offset)
			var vel_up: float = pt_vel.dot(hit_normal)
			var spring_f: float = maxf(0.0, comp * _spring_k - vel_up * _damp_k)
			apply_force(hit_normal * spring_f, offset)

			# Wheel heading basis (front wheels steer physically!)
			var w_basis: Basis = global_basis.rotated(up_dir, steer_angle) if i < 2 else global_basis
			var w_fwd: Vector3 = (-w_basis.z).normalized()
			var w_right: Vector3 = w_basis.x.normalized()

			# Lateral tire friction (zero crab slide!)
			var lat_v: float = pt_vel.dot(w_right)
			var lat_force: float = clampf(-lat_v * mass * grip_mult, -max_lat_f, max_lat_f)
			apply_force(w_right * lat_force, offset)

			# Longitudinal drive / brake force
			if drive_enabled:
				var spd_err: float = target_speed - fwd_speed
				var long_f: float = clampf(spd_err * mass * 0.95, -mass * 4.2, mass * 2.8)
				apply_force(w_fwd * long_f, offset)
			else:
				# Natural rolling brake drag so wrecked cars skid & stop smoothly
				var drag_v: float = pt_vel.dot(w_fwd)
				apply_force(-w_fwd * clampf(drag_v * mass * 0.55, -mass * 2.2, mass * 2.2), offset)
		else:
			pivot.position.y = lerpf(pivot.position.y, ray.position.y - REST_LENGTH, clampf(delta * 10.0, 0.0, 1.0))

		# Spin wheel visually from real ground speed
		_wheel_spin_nodes[i].rotation.x -= (fwd_speed * delta) / WHEEL_RADIUS

	# Mild anti-roll bar keeps corner lean authentic & prevents cruising flips
	_apply_anti_roll(0, 1, wheel_grounded, wheel_comp, ray_origins, up_dir)
	_apply_anti_roll(2, 3, wheel_grounded, wheel_comp, ray_origins, up_dir)

	# Mild yaw stability damping when cruising through tight Timber Pass curves
	if drive_enabled and grounded_count >= 2:
		var yaw_rate: float = angular_velocity.dot(up_dir)
		if absf(yaw_rate) > 1.35:
			apply_torque(-up_dir * yaw_rate * mass * 0.95)
		if global_basis.y.y < 0.72:
			_enter_wrecked_state(false)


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
	var arb: float = (comp_l - comp_r) * mass * 3.8
	if grounded[left_idx]:
		apply_force(up_dir * arb, origins[left_idx] - global_position)
	if grounded[right_idx]:
		apply_force(-up_dir * arb, origins[right_idx] - global_position)


func _tick_fender_recover(delta: float) -> void:
	_recover_timer -= delta
	var proj_d: float = clampf(_curve.get_closest_offset(global_position), _min_dist, _max_dist)
	var target_xf: Transform3D = _sample_curve_transform_at(proj_d, 0.0)
	if global_basis.y.y < 0.72 or global_position.distance_to(target_xf.origin) > 8.5:
		_enter_wrecked_state(false)
		return

	if _recover_timer <= 0.0:
		var player_car: Node3D = GameState.get_active_vehicle(global_position) as Node3D
		var clear_of_player: bool = (player_car == null or player_car.global_position.distance_to(global_position) > 6.5)
		if clear_of_player:
			_dist = proj_d
			_hazards_on = false
			_is_braking = false
			_dodge_offset = 0.0
			crash_state = "cruising"


func _tick_wrecked(delta: float) -> void:
	_wreck_age += delta
	if _wreck_age > 3.0:
		var listener_pos: Vector3 = _get_listener_position()
		if global_position.y < -25.0 or listener_pos.distance_to(global_position) >= 140.0:
			reset_to_cruise()


func _anti_submerge_guard() -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0.0, 2.5, 0.0),
		global_position + Vector3(0.0, -0.30, 0.0),
		1
	)
	q.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		var hit_y: float = (hit["position"] as Vector3).y
		if hit_y > global_position.y + 0.08 and hit_y < global_position.y + 2.25:
			global_position.y = hit_y + 0.42
			linear_velocity.y = maxf(0.0, linear_velocity.y)
			angular_velocity *= 0.45
			reset_physics_interpolation()


func _on_body_entered(body: Node) -> void:
	if _impact_cd > 0.0:
		return
	var is_player_car: bool = (body is CarController)
	var is_other_traffic: bool = (body is TrafficCar and (body as TrafficCar).crash_state != "cruising")
	if not is_player_car and not is_other_traffic:
		return

	_impact_cd = 0.35
	var other_vel: Vector3 = Vector3.ZERO
	if body is RigidBody3D:
		var ov_prev: Variant = body.get("_prev_linear_velocity")
		other_vel = (ov_prev as Vector3) if (ov_prev is Vector3 and (ov_prev as Vector3).length_squared() > (body as RigidBody3D).linear_velocity.length_squared()) else (body as RigidBody3D).linear_velocity
	var self_pre_v: Vector3 = _prev_linear_velocity if _prev_linear_velocity.length_squared() > linear_velocity.length_squared() else linear_velocity
	var rel_v: float = maxf((self_pre_v - other_vel).length(), other_vel.length() * 0.85)

	var away: Vector3 = global_position - (body as Node3D).global_position
	away.y = 0.0
	if away.length_squared() < 0.001:
		away = global_basis.x
	away = (away.normalized() + Vector3(0.0, 0.14, 0.0)).normalized()
	apply_central_impulse(away * mass * clampf(rel_v * 0.42, 2.2, 11.5))
	var spin_dir: float = 1.0 if randf() >= 0.5 else -1.0
	apply_torque_impulse(Vector3(0.0, spin_dir * mass * clampf(rel_v * 0.25, 0.8, 4.5), 0.0))

	if rel_v >= 6.5 or global_basis.y.y < 0.78 or crash_state == "fender_recover":
		_enter_wrecked_state(true)
	else:
		crash_state = "fender_recover"
		_hazards_on = true
		_is_braking = true
		_recover_timer = 6.5
		_play_horn("horn_short", -3.0)


func _enter_wrecked_state(with_horn: bool) -> void:
	crash_state = "wrecked"
	_hazards_on = true
	_is_braking = true
	_wreck_age = 0.0
	if _smoke_particles != null:
		_smoke_particles.emitting = true
	if with_horn:
		_play_horn("horn_long", -2.0)


func reset_to_cruise() -> void:
	if _curve == null:
		return
	crash_state = "cruising"
	gravity_scale = 1.0
	_hazards_on = false
	_is_braking = false
	_dodge_offset = 0.0
	_recover_timer = 0.0
	_wreck_age = 0.0
	steer_angle = 0.0
	_current_speed = _cruise_speed
	if _smoke_particles != null:
		_smoke_particles.emitting = false
	if _wheel_steer_pivots.size() >= 2:
		_wheel_steer_pivots[0].rotation.y = 0.0
		_wheel_steer_pivots[1].rotation.y = 0.0
	_snap_to_curve_point()


func _evaluate_player_hazard() -> Dictionary:
	var result: Dictionary = {"yield": false, "dodge": 0.0, "fwd_dist": 999.0}
	var player_car: Node3D = GameState.get_active_vehicle(global_position) as Node3D
	if player_car == null:
		return result
	var to_player: Vector3 = player_car.global_position - global_position
	var dist: float = to_player.length()
	if dist > 26.0 or dist < 0.5:
		return result
	var fwd: Vector3 = -global_basis.z
	var right: Vector3 = global_basis.x
	var fwd_dist: float = to_player.dot(fwd)
	var lat_dist: float = to_player.dot(right)
	if fwd_dist > 1.8 and fwd_dist < 25.0 and absf(lat_dist) < 3.0:
		var dodge_sign: float = -1.0 if lat_dist >= 0.0 else 1.0
		result["yield"] = true
		result["dodge"] = dodge_sign * 2.05
		result["fwd_dist"] = fwd_dist
	return result


func _sample_curve_transform_at(sample_d: float, extra_dodge: float) -> Transform3D:
	var pos: Vector3 = _curve.sample_baked(sample_d)
	var ahead_dist: float = clampf(sample_d + _direction * 2.5, 0.0, _total_len)
	var behind_dist: float = clampf(sample_d - _direction * 2.5, 0.0, _total_len)
	var fwd: Vector3 = _curve.sample_baked(ahead_dist) - _curve.sample_baked(behind_dist)
	if fwd.length_squared() < 0.001:
		fwd = Vector3(0.0, 0.0, -_direction)
	fwd = fwd.normalized()

	var flat_fwd: Vector3 = Vector3(fwd.x, 0.0, fwd.z).normalized()
	var lane_right: Vector3 = flat_fwd.cross(Vector3.UP).normalized()
	var world_pos: Vector3 = pos + lane_right * (_lane_offset + extra_dodge)
	var target_basis: Basis = Basis.looking_at(fwd, Vector3.UP)
	return Transform3D(target_basis, world_pos)


func _snap_to_curve_point() -> void:
	var xf: Transform3D = _sample_curve_transform_at(_dist, 0.0)
	global_transform = xf
	linear_velocity = (-xf.basis.z) * _current_speed
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()


func _update_lights(delta: float) -> void:
	var blink_on: bool = false
	if _hazards_on:
		_hazard_t += delta
		blink_on = int(floor(_hazard_t / 0.42)) % 2 == 0
	else:
		_hazard_t = 0.0

	var head_e: float = 1.4
	if _flash_t > 0.0:
		head_e = 4.8 if sin(_flash_t) >= 0.0 else 1.4
	for hm: StandardMaterial3D in _head_mats:
		hm.emission_energy_multiplier = head_e

	var tod: float = fposmod(GameState.time_of_day, 24.0)
	var is_dark: bool = tod >= 18.8 or tod <= 5.8
	var tail_e: float = 0.95 if is_dark else 0.35
	var brake_e: float = 6.0 if _is_braking else tail_e
	var brake_col: Color = Color(1.0, 0.08, 0.05) if _is_braking else Color(1.0, 0.18, 0.12)
	if _hazards_on and blink_on:
		brake_e = 6.5
		brake_col = Color(1.0, 0.10, 0.06)
	for bm: StandardMaterial3D in _brake_mats:
		bm.emission = brake_col
		bm.emission_energy_multiplier = brake_e

	var haz_e: float = 4.2 if (_hazards_on and blink_on) else 0.05
	for hzm: StandardMaterial3D in _hazard_mats:
		hzm.emission_energy_multiplier = haz_e


func _play_horn(sfx_name: String, vol_db: float) -> void:
	if _horn_audio_3d == null:
		return
	var stream: AudioStreamWAV = AudioManager.get_sfx_stream(sfx_name)
	if stream == null:
		return
	_horn_audio_3d.stream = stream
	_horn_audio_3d.volume_db = vol_db
	_horn_audio_3d.pitch_scale = randf_range(0.92, 1.08)
	_horn_audio_3d.play()


func _get_listener_position() -> Vector3:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if is_instance_valid(cam):
		return cam.global_position
	var player_car: Node3D = GameState.get_active_vehicle(global_position) as Node3D
	if is_instance_valid(player_car):
		return player_car.global_position
	return Vector3.ZERO


func _build_visuals_and_collision(body_color: Color, vehicle_style: String) -> void:
	var body_mat: StandardMaterial3D = StandardMaterial3D.new()
	body_mat.albedo_color = body_color
	body_mat.roughness = 0.50
	body_mat.metallic = 0.14

	var head_mat: StandardMaterial3D = StandardMaterial3D.new()
	head_mat.albedo_color = Color(1.0, 0.94, 0.76)
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.72, 0.34)
	head_mat.emission_energy_multiplier = 1.4
	_head_mats.append(head_mat)

	var brake_mat: StandardMaterial3D = StandardMaterial3D.new()
	brake_mat.albedo_color = Color(0.76, 0.14, 0.12)
	brake_mat.emission_enabled = true
	brake_mat.emission = Color(1.0, 0.16, 0.12)
	brake_mat.emission_energy_multiplier = 0.45
	_brake_mats.append(brake_mat)

	var hazard_mat: StandardMaterial3D = StandardMaterial3D.new()
	hazard_mat.albedo_color = Color(1.0, 0.62, 0.18)
	hazard_mat.emission_enabled = true
	hazard_mat.emission = Color(1.0, 0.56, 0.14)
	hazard_mat.emission_energy_multiplier = 0.05
	_hazard_mats.append(hazard_mat)

	var body_h: float = 0.54
	var cab_h: float = 0.50
	var model_scene: PackedScene = SEDAN_MODEL
	if vehicle_style == "van":
		body_h = 0.64
		cab_h = 0.88
		model_scene = VAN_MODEL
	elif vehicle_style == "pickup":
		body_h = 0.58
		cab_h = 0.56
		model_scene = PICKUP_MODEL
	elif vehicle_style == "hatchback":
		body_h = 0.52
		cab_h = 0.52
		model_scene = HATCHBACK_MODEL
	elif vehicle_style == "camper":
		body_h = 0.68
		cab_h = 1.02
		model_scene = CAMPER_MODEL
	elif vehicle_style == "flatbed":
		body_h = 0.70
		cab_h = 0.96
		model_scene = FLATBED_MODEL

	var col: CollisionShape3D = CollisionShape3D.new()
	var cs: BoxShape3D = BoxShape3D.new()
	cs.size = Vector3(1.68, body_h + cab_h, _body_len - 0.08)
	col.shape = cs
	col.position.y = 0.34 + (body_h + cab_h) * 0.5
	add_child(col)

	var model_inst: Node3D = model_scene.instantiate() as Node3D
	model_inst.name = "VehicleModel"
	add_child(model_inst)
	for node: Node in model_inst.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for surf_idx: int in range(mi.mesh.get_surface_count()):
			var src_mat: Material = mi.get_active_material(surf_idx)
			if src_mat == null:
				continue
			var mname: String = src_mat.resource_name
			if mname.begins_with("Mat_Body"):
				mi.set_surface_override_material(surf_idx, body_mat)
			elif mname.begins_with("Mat_Headlight"):
				mi.set_surface_override_material(surf_idx, head_mat)
			elif mname.begins_with("Mat_Taillight"):
				mi.set_surface_override_material(surf_idx, brake_mat)
			elif mname.begins_with("Mat_Amber"):
				mi.set_surface_override_material(surf_idx, hazard_mat)

	# 4-wheel raycast suspension + front steering pivots (0=FL, 1=FR, 2=RL, 3=RR)
	var wheel_coords: Array[Vector3] = [
		Vector3(-_track_x, 0.30, -_axle_z), # FL
		Vector3(_track_x, 0.30, -_axle_z),  # FR
		Vector3(-_track_x, 0.30, _axle_z),  # RL
		Vector3(_track_x, 0.30, _axle_z)    # RR
	]
	for i: int in range(4):
		var wc: Vector3 = wheel_coords[i]
		var ray: RayCast3D = RayCast3D.new()
		ray.name = "WheelRay_%d" % i
		ray.position = Vector3(wc.x, RAY_ORIGIN_Y, wc.z)
		ray.target_position = Vector3(0.0, -(REST_LENGTH + WHEEL_RADIUS + 0.12), 0.0)
		ray.collision_mask = 1 # World road/terrain only
		ray.enabled = true
		add_child(ray)
		_wheel_rays.append(ray)

		var steer_pivot: Node3D = Node3D.new()
		steer_pivot.name = "WheelSteer_%d" % i
		steer_pivot.position = wc
		add_child(steer_pivot)
		_wheel_steer_pivots.append(steer_pivot)

		var spin_node: Node3D = Node3D.new()
		spin_node.name = "WheelSpin_%d" % i
		steer_pivot.add_child(spin_node)
		_wheel_spin_nodes.append(spin_node)

		var w_inst: Node3D = WHEEL_MODEL.instantiate() as Node3D
		if wc.x > 0.0:
			w_inst.rotation.y = PI
		spin_node.add_child(w_inst)

	# 3D spatial horn audio (muffled naturally inside closed player cabin)
	_horn_audio_3d = AudioStreamPlayer3D.new()
	_horn_audio_3d.name = "TrafficHorn3D"
	_horn_audio_3d.position = Vector3(0.0, 0.8, -_body_len * 0.42)
	_horn_audio_3d.bus = "Exterior"
	_horn_audio_3d.unit_size = 9.0
	_horn_audio_3d.max_distance = 96.0
	_horn_audio_3d.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
	add_child(_horn_audio_3d)
	_sustained_horn_stream = _gen_sustained_horn_loop(vehicle_style)

	# Hood smoke particles for heavy crashes (render_priority = 2)
	_smoke_particles = GPUParticles3D.new()
	_smoke_particles.name = "CrashSmokeParticles"
	_smoke_particles.amount = 28
	_smoke_particles.lifetime = 1.65
	_smoke_particles.emitting = false
	_smoke_particles.position = Vector3(0.0, 0.95, -_body_len * 0.36)
	_smoke_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_smoke_particles.visibility_aabb = AABB(Vector3(-3.0, -1.0, -3.0), Vector3(6.0, 6.0, 6.0))

	var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 22.0
	proc.initial_velocity_min = 0.9
	proc.initial_velocity_max = 1.9
	proc.gravity = Vector3(0.25, 0.45, 0.0)
	proc.scale_min = 0.75
	proc.scale_max = 2.0
	_smoke_particles.process_material = proc

	var puff_mesh: SphereMesh = SphereMesh.new()
	puff_mesh.radius = 0.22
	puff_mesh.height = 0.44
	puff_mesh.radial_segments = 6
	puff_mesh.rings = 3
	var puff_mat: StandardMaterial3D = StandardMaterial3D.new()
	puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff_mat.albedo_color = Color(0.28, 0.28, 0.30, 0.48)
	puff_mat.render_priority = 2
	puff_mesh.material = puff_mat
	_smoke_particles.draw_pass_1 = puff_mesh
	add_child(_smoke_particles)


func _gen_sustained_horn_loop(vehicle_style: String) -> AudioStreamWAV:
	var mix_rate: int = 22050
	var num_samples: int = 11025 # 0.5 s seamless loop
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples * 2)
	var f1: float = 392.0
	var f2: float = 494.0
	if vehicle_style in ["flatbed", "camper"]:
		f1 = 294.0
		f2 = 370.0
	elif vehicle_style == "van":
		f1 = 330.0
		f2 = 415.0
	elif vehicle_style == "pickup":
		f1 = 350.0
		f2 = 440.0
	elif vehicle_style == "hatchback":
		f1 = 440.0
		f2 = 554.0
	for i: int in range(num_samples):
		var t: float = float(i) / float(mix_rate)
		# Classic dual-tone brassy 90s car horn waveform
		var a: float = sin(t * TAU * f1) + 0.35 * sin(t * TAU * f1 * 2.0) + 0.16 * sin(t * TAU * f1 * 3.0)
		var b: float = sin(t * TAU * f2) + 0.35 * sin(t * TAU * f2 * 2.0) + 0.16 * sin(t * TAU * f2 * 3.0)
		var s: float = clampf((a + b) * 0.24, -1.0, 1.0)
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


func _update_high_beam_reaction(delta: float) -> void:
	if _high_beam_horn_cd > 0.0:
		_high_beam_horn_cd = maxf(0.0, _high_beam_horn_cd - delta)

	if _angry_flash_timer > 0.0:
		_angry_flash_timer = maxf(0.0, _angry_flash_timer - delta)
		_flash_t += delta * 14.0
		if _angry_flash_timer <= 0.0 and not _is_braking:
			_flash_t = 0.0

	if _angry_horn_timer > 0.0:
		_angry_horn_timer = maxf(0.0, _angry_horn_timer - delta)
		if _angry_horn_timer <= 0.0 and _horn_audio_3d != null and _horn_audio_3d.stream == _sustained_horn_stream:
			_horn_audio_3d.stop()

	var player_car: Node3D = GameState.get_active_vehicle(global_position) as Node3D
	var exposed: bool = false
	if player_car != null and crash_state == "cruising":
		var hl_mode_var: Variant = player_car.get("headlight_mode")
		var hl_mode: int = int(hl_mode_var) if hl_mode_var != null else 0
		if hl_mode == 2:
			var to_npc: Vector3 = global_position - player_car.global_position
			var dist: float = to_npc.length()
			if dist >= 6.0 and dist <= 88.0:
				var p_fwd: Vector3 = (-player_car.global_basis.z).normalized()
				var n_fwd: Vector3 = (-global_basis.z).normalized()
				var dir_to_npc: Vector3 = to_npc / dist
				var in_beam: bool = p_fwd.dot(dir_to_npc) > 0.88
				var oncoming: bool = n_fwd.dot(p_fwd) < -0.55 and (-to_npc).dot(n_fwd) > 4.0
				exposed = in_beam and oncoming

	if exposed and _high_beam_horn_cd <= 0.0:
		_high_beam_exposure += delta
		if _high_beam_exposure > 2.0:
			_high_beam_exposure = 0.0
			_angry_horn_timer = randf_range(2.6, 3.4)
			_angry_flash_timer = 1.6
			_high_beam_horn_cd = 25.0
			if _horn_audio_3d != null and _sustained_horn_stream != null:
				_horn_audio_3d.stream = _sustained_horn_stream
				_horn_audio_3d.volume_db = -1.5
				_horn_audio_3d.pitch_scale = randf_range(0.97, 1.03)
				_horn_audio_3d.play()
	else:
		_high_beam_exposure = maxf(0.0, _high_beam_exposure - delta * 2.5)
