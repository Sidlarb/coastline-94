class_name RemoteCarProxy
extends AnimatableBody3D

## Solid interpolated proxy representing a remote friend's vehicle in Online Convoy.
## Builds real Blender meshes from CarSpec.create_spec(spec_id), syncs paint, lights,
## doors/hood/trunk hinges, wheel steer/spin, overheat steam, procedural 3D dual-tone horn,
## billboard nametag with live distance, and safe bumper-tap collision impulse reporting.

signal bump_detected(peer_id: int, impulse: Vector3)
signal part_interact_requested(owner_peer_id: int, action: String)

const CAR_SPEC_SCRIPT: Script = preload("res://scripts/vehicle/car_spec.gd")
const INTERACTABLE_SCRIPT: Script = preload("res://scripts/vehicle/interactable_part.gd")
const WAGON_WEAR_SHADER: Shader = preload("res://resources/shaders/wagon_paint_wear.gdshader")

const INTERP_DELAY_SEC: float = 0.095
const MAX_EXTRAP_SEC: float = 0.14
const SPAWN_GHOST_SEC: float = 3.0
const TELEPORT_GHOST_SEC: float = 2.0
const SAFE_CLEAR_DIST_XZ: float = 3.8
const SAFE_CLEAR_DIST_Y: float = 2.4
const SNAP_DISTANCE: float = 25.0
const MAX_SNAP_BUF: int = 12
const BUMP_COOLDOWN_SEC: float = 0.25
const MAX_BUMP_IMPULSE: float = 1400.0

var peer_id: int = 0
var display_name: String = "Driver"
var current_spec_id: String = ""

var _target_pos: Vector3 = Vector3.ZERO
var _target_vel: Vector3 = Vector3.ZERO
var _target_rot: Vector3 = Vector3.ZERO
var _target_steer: float = 0.0
var _target_paint: Color = Color(0.28, 0.56, 0.55)
var _target_headlight_mode: int = 0
var _target_braking: bool = false
var _target_hazards: bool = false
var _target_door_l: bool = false
var _target_door_r: bool = false
var _target_hood: bool = false
var _target_trunk: bool = false
var _target_steam: bool = false
var _target_horn: bool = false
var _target_window_open: float = 0.0
var _target_pass_window_open: float = 0.0
var _smoothed_pass_window_open: float = 0.0
var _smoothed_window_open: float = 0.0
var _window_drop_y: float = 0.40
var _driver_occupant_id: int = 0
var _passenger_occupant_id: int = 0

var _has_snapshot: bool = false
var _last_seq: int = -1
var _last_snapshot_time: float = 0.0
var _snap_buf: Array[Dictionary] = []
var _ghost_timer: float = SPAWN_GHOST_SEC
var _is_ghosted: bool = true
var _smoothed_steer: float = 0.0
var _wheel_spin_angle: float = 0.0
var _wheel_radius: float = 0.30
var _hazard_timer: float = 0.0
var _hazard_lit: bool = false
var _bump_cooldown: float = 0.0
var _horn_phase_a: float = 0.0
var _horn_phase_b: float = 0.0

var _visual_root: Node3D = null
var _hood_pivot: Node3D = null
var _trunk_pivot: Node3D = null
var _door_l_pivot: Node3D = null
var _door_r_pivot: Node3D = null
var _driver_window_glass: Node3D = null
var _driver_window_base_pos: Vector3 = Vector3.ZERO
var _passenger_window_glass: Node3D = null
var _pass_window_base_pos: Vector3 = Vector3.ZERO
var _steering_wheel: Node3D = null
var _engine_bay_model: Node3D = null
var _hood_prop_rod: Node3D = null
var _anim_fan: Node3D = null
var _anim_pulleys: Array[Node3D] = []
var _hood_prop_open_angle: float = 1.7736
var _hood_prop_open_scale_z: float = 1.0
var _cargo_anchor: Node3D = null
var _current_spec: Resource = null
var _interact_seat_l: Area3D = null
var _interact_seat_r: Area3D = null
var _seat_l_shape: CollisionShape3D = null
var _seat_r_shape: CollisionShape3D = null
var _wheel_pivots: Array[Node3D] = []
var _wheel_spin_nodes: Array[Node3D] = []
var _headlight_l: SpotLight3D = null
var _headlight_r: SpotLight3D = null
var _steam_particles: GPUParticles3D = null
var _bump_area: Area3D = null
var _nametag: Label3D = null
var _horn_player: AudioStreamPlayer3D = null
var _horn_playback: AudioStreamGeneratorPlayback = null

var _body_paint_mats: Array[ShaderMaterial] = []
var _fallback_body_mat: StandardMaterial3D = null
var _headlight_mat: StandardMaterial3D = null
var _taillight_mat: StandardMaterial3D = null
var _amber_mat: StandardMaterial3D = null
var _glass_mat: StandardMaterial3D = null
var _trunk_open_angle_x: float = -2.35


func _ready() -> void:
	# Update smoothly in _process (144 Hz) and stay ghosted on spawn so Jolt never explodes cars.
	sync_to_physics = false
	visible = false
	collision_layer = 0
	collision_mask = 0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	_build_collision_and_bump_area()
	if _bump_area != null:
		_bump_area.monitoring = false
	_build_nametag()
	_build_horn_audio()
	_rebuild_visuals("wagon")
	_apply_paint(_target_paint)
	_set_ghost_mode(true)


func _build_collision_and_bump_area() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "ProxyCollision"
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.82, 1.32, 4.45)
	col.shape = box
	col.position = Vector3(0.0, 0.58, 0.0)
	add_child(col)

	_bump_area = Area3D.new()
	_bump_area.name = "BumpDetector"
	_bump_area.monitoring = true
	_bump_area.monitorable = false
	_bump_area.collision_layer = 0
	_bump_area.collision_mask = 4 # Layer 3: CarController
	var bcol: CollisionShape3D = CollisionShape3D.new()
	var bbox: BoxShape3D = BoxShape3D.new()
	bbox.size = Vector3(2.04, 1.48, 4.72)
	bcol.shape = bbox
	bcol.position = Vector3(0.0, 0.62, 0.0)
	_bump_area.add_child(bcol)
	_bump_area.body_entered.connect(_on_bump_body_entered)
	add_child(_bump_area)


func _build_nametag() -> void:
	_nametag = Label3D.new()
	_nametag.name = "Nametag"
	_nametag.position = Vector3(0.0, 1.95, 0.0)
	_nametag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_nametag.no_depth_test = true
	_nametag.fixed_size = false
	_nametag.pixel_size = 0.0085
	_nametag.font_size = 38
	_nametag.outline_size = 8
	_nametag.modulate = Color(1.0, 0.90, 0.68, 0.96)
	_nametag.outline_modulate = Color(0.06, 0.08, 0.11, 0.92)
	_nametag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nametag.render_priority = 2
	_nametag.text = display_name
	add_child(_nametag)


func _build_horn_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.25
	_horn_player = AudioStreamPlayer3D.new()
	_horn_player.name = "HornPlayer3D"
	_horn_player.stream = gen
	_horn_player.unit_size = 10.0
	_horn_player.max_distance = 160.0
	_horn_player.volume_db = -8.0
	add_child(_horn_player)


func set_display_name(new_name: String) -> void:
	var clean: String = new_name.strip_edges()
	display_name = clean if not clean.is_empty() else "Driver"
	if _nametag != null:
		_nametag.text = display_name


func set_nametag_visible(is_vis: bool) -> void:
	if _nametag != null:
		_nametag.visible = is_vis


func apply_snapshot(state: Dictionary, now_sec: float) -> void:
	if state.is_empty():
		return
	var seq: int = int(state.get("seq", 0))
	if _has_snapshot and _last_seq >= 0 and not _is_newer_seq(seq, _last_seq):
		return
	_last_seq = seq
	_last_snapshot_time = now_sec

	var new_pos: Vector3 = state.get("pos", _target_pos) as Vector3
	var new_vel: Vector3 = state.get("vel", Vector3.ZERO) as Vector3
	var new_rot: Vector3 = state.get("rot_euler", Vector3.ZERO) as Vector3
	_target_pos = new_pos
	_target_vel = new_vel
	_target_rot = new_rot
	_target_steer = float(state.get("steer", 0.0))
	_target_headlight_mode = clampi(int(state.get("headlight_mode", 0)), 0, 2)
	_target_braking = bool(state.get("braking", false))
	_target_hazards = bool(state.get("hazards", false))
	_target_door_l = bool(state.get("door_l", false))
	_target_door_r = bool(state.get("door_r", false))
	_target_hood = bool(state.get("hood", false))
	_target_trunk = bool(state.get("trunk", false))
	_target_steam = bool(state.get("overheat_steam", false))
	_target_horn = bool(state.get("horn", false))
	_target_window_open = clampf(float(state.get("driver_window_open", _target_window_open)), 0.0, 1.0)
	_target_pass_window_open = clampf(float(state.get("passenger_window_open", _target_pass_window_open)), 0.0, 1.0)
	set_nametag_visible(not bool(state.get("on_foot", false)))

	var incoming_spec: String = str(state.get("spec_id", "wagon"))
	if incoming_spec != current_spec_id:
		_rebuild_visuals(incoming_spec)

	var incoming_paint: Color = state.get("paint_color", _target_paint) as Color
	if not incoming_paint.is_equal_approx(_target_paint):
		_target_paint = incoming_paint
		_apply_paint(_target_paint)

	var rot_q: Quaternion = Basis.from_euler(new_rot).get_rotation_quaternion().normalized()
	if not _has_snapshot or global_position.distance_to(new_pos) > SNAP_DISTANCE:
		_snap_buf.clear()
		_ghost_timer = SPAWN_GHOST_SEC if not _has_snapshot else TELEPORT_GHOST_SEC
		_set_ghost_mode(true)
		global_transform = Transform3D(Basis(rot_q), new_pos)
		visible = true
		_has_snapshot = true

	_snap_buf.append({
		"t": now_sec,
		"pos": new_pos,
		"vel": new_vel,
		"rot_q": rot_q
	})
	while _snap_buf.size() > MAX_SNAP_BUF:
		_snap_buf.pop_front()


func trigger_ghost_grace(sec: float = 2.5) -> void:
	_ghost_timer = maxf(_ghost_timer, sec)
	_set_ghost_mode(true)


func is_ghosted() -> bool:
	return _is_ghosted


func _set_ghost_mode(ghost: bool) -> void:
	_is_ghosted = ghost
	if ghost:
		collision_layer = 0
		collision_mask = 0
		if _bump_area != null:
			_bump_area.monitoring = false
	else:
		collision_layer = 1
		collision_mask = 1
		if _bump_area != null:
			_bump_area.monitoring = true


func _is_overlapping_any_local_car() -> bool:
	var tree: SceneTree = get_tree()
	if tree == null:
		return false
	for cn: Node in tree.get_nodes_in_group("player_vehicle"):
		if cn is Node3D and is_instance_valid(cn):
			var cp: Vector3 = (cn as Node3D).global_position
			var dx: float = cp.x - global_position.x
			var dz: float = cp.z - global_position.z
			if (dx * dx + dz * dz) < (SAFE_CLEAR_DIST_XZ * SAFE_CLEAR_DIST_XZ) and absf(cp.y - global_position.y) < SAFE_CLEAR_DIST_Y:
				return true
	return false


func get_target_world_position() -> Vector3:
	return _target_pos if _has_snapshot else global_position


func get_current_velocity() -> Vector3:
	return _target_vel


func update_distance_label(local_ref_pos: Vector3) -> void:
	if _nametag == null:
		return
	var dist_m: int = int(round(global_position.distance_to(local_ref_pos)))
	_nametag.text = "%s • %d m" % [display_name, dist_m]


func _physics_process(delta: float) -> void:
	if _bump_cooldown > 0.0:
		_bump_cooldown = maxf(0.0, _bump_cooldown - delta)


func _process(delta: float) -> void:
	if _bump_cooldown > 0.0:
		_bump_cooldown = maxf(0.0, _bump_cooldown - delta)
	_update_interpolated_pose(delta)
	_animate_hinges_and_wheels(delta)
	_update_lights_and_steam(delta)
	_update_horn_audio()


func _update_interpolated_pose(delta: float) -> void:
	if not _has_snapshot or _snap_buf.is_empty():
		return
	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	var render_t: float = now_sec - INTERP_DELAY_SEC
	var desired_pos: Vector3 = _target_pos
	var desired_q: Quaternion = Basis.from_euler(_target_rot).get_rotation_quaternion().normalized()

	var buf_cnt: int = _snap_buf.size()
	var found_bracket: bool = false
	if buf_cnt >= 2:
		for i: int in range(buf_cnt - 1):
			var s0: Dictionary = _snap_buf[i] as Dictionary
			var s1: Dictionary = _snap_buf[i + 1] as Dictionary
			var t0: float = float(s0["t"])
			var t1: float = float(s1["t"])
			if t0 <= render_t and render_t <= t1:
				var dt: float = maxf(t1 - t0, 0.001)
				var u: float = clampf((render_t - t0) / dt, 0.0, 1.0)
				var p0: Vector3 = s0["pos"] as Vector3
				var p1: Vector3 = s1["pos"] as Vector3
				var v0: Vector3 = s0["vel"] as Vector3
				var v1: Vector3 = s1["vel"] as Vector3
				var q0: Quaternion = s0["rot_q"] as Quaternion
				var q1: Quaternion = s1["rot_q"] as Quaternion
				var u2: float = u * u
				var u3: float = u2 * u
				var h00: float = 2.0 * u3 - 3.0 * u2 + 1.0
				var h10: float = u3 - 2.0 * u2 + u
				var h01: float = -2.0 * u3 + 3.0 * u2
				var h11: float = u3 - u2
				var herm: Vector3 = p0 * h00 + v0 * (dt * h10) + p1 * h01 + v1 * (dt * h11)
				var lin: Vector3 = p0.lerp(p1, u)
				desired_pos = lin if herm.distance_to(lin) > 3.0 else herm
				desired_q = q0.slerp(q1, u).normalized()
				found_bracket = true
				break

	if not found_bracket:
		var newest: Dictionary = _snap_buf[buf_cnt - 1] as Dictionary
		var newest_t: float = float(newest["t"])
		var newest_pos: Vector3 = newest["pos"] as Vector3
		var newest_vel: Vector3 = newest["vel"] as Vector3
		var newest_q: Quaternion = newest["rot_q"] as Quaternion
		if render_t >= newest_t:
			var extrap: float = clampf(render_t - newest_t, 0.0, MAX_EXTRAP_SEC)
			desired_pos = newest_pos + newest_vel * (extrap * (1.0 - extrap * 2.2))
			desired_q = newest_q
		else:
			var oldest: Dictionary = _snap_buf[0] as Dictionary
			desired_pos = oldest["pos"] as Vector3
			desired_q = oldest["rot_q"] as Quaternion

	if global_position.distance_to(desired_pos) > SNAP_DISTANCE:
		_ghost_timer = maxf(_ghost_timer, TELEPORT_GHOST_SEC)
		_set_ghost_mode(true)
		global_transform = Transform3D(Basis(desired_q), desired_pos)
	else:
		var blend: float = 1.0 - exp(-delta / 0.045)
		var next_pos: Vector3 = global_position.lerp(desired_pos, blend)
		var cur_q: Quaternion = global_basis.get_rotation_quaternion().normalized()
		var next_q: Quaternion = cur_q.slerp(desired_q, blend).normalized()
		global_transform = Transform3D(Basis(next_q), next_pos)

	if _ghost_timer > 0.0:
		_ghost_timer = maxf(0.0, _ghost_timer - delta)
	var should_ghost: bool = (_ghost_timer > 0.0) or _is_overlapping_any_local_car()
	if should_ghost != _is_ghosted:
		_set_ghost_mode(should_ghost)


func _animate_hinges_and_wheels(delta: float) -> void:
	var target_trunk_x: float = _trunk_open_angle_x if _target_trunk else 0.0
	var target_hood_x: float = 1.08 if _target_hood else 0.0
	if _trunk_pivot != null:
		_trunk_pivot.rotation.x = lerpf(_trunk_pivot.rotation.x, target_trunk_x, clampf(delta * 8.0, 0.0, 1.0))
	if _hood_pivot != null:
		_hood_pivot.rotation.x = lerpf(_hood_pivot.rotation.x, target_hood_x, clampf(delta * 8.0, 0.0, 1.0))
	if _door_l_pivot != null:
		_door_l_pivot.rotation.y = lerpf(_door_l_pivot.rotation.y, -1.15 if _target_door_l else 0.0, clampf(delta * 8.5, 0.0, 1.0))
	if _door_r_pivot != null:
		_door_r_pivot.rotation.y = lerpf(_door_r_pivot.rotation.y, 1.15 if _target_door_r else 0.0, clampf(delta * 8.5, 0.0, 1.0))

	_smoothed_window_open = lerpf(_smoothed_window_open, _target_window_open, clampf(delta * 7.5, 0.0, 1.0))
	if _driver_window_glass != null:
		_driver_window_glass.scale.y = lerpf(1.0, 0.01, _smoothed_window_open)
		_driver_window_glass.position.y = _driver_window_base_pos.y - _smoothed_window_open * 0.018
		_driver_window_glass.visible = _smoothed_window_open < 0.995
	_smoothed_pass_window_open = lerpf(_smoothed_pass_window_open, _target_pass_window_open, clampf(delta * 7.5, 0.0, 1.0))
	if _passenger_window_glass != null:
		_passenger_window_glass.scale.y = lerpf(1.0, 0.01, _smoothed_pass_window_open)
		_passenger_window_glass.position.y = _pass_window_base_pos.y - _smoothed_pass_window_open * 0.018
		_passenger_window_glass.visible = _smoothed_pass_window_open < 0.995

	if _hood_prop_rod != null and _hood_pivot != null:
		var hood_open_t: float = clampf(_hood_pivot.rotation.x / 1.08, 0.0, 1.0)
		_hood_prop_rod.rotation.x = hood_open_t * _hood_prop_open_angle
		_hood_prop_rod.scale = Vector3(1.0, 1.0, lerpf(1.0, _hood_prop_open_scale_z, hood_open_t))

	_smoothed_steer = lerpf(_smoothed_steer, _target_steer, clampf(delta * 10.0, 0.0, 1.0))
	if _steering_wheel != null:
		_steering_wheel.rotation.z = _smoothed_steer * 2.4
	if _anim_fan != null:
		_anim_fan.rotation.z = wrapf(_anim_fan.rotation.z + delta * 14.0, -TAU, TAU)
	for p_idx: int in range(_anim_pulleys.size()):
		var pulley: Node3D = _anim_pulleys[p_idx]
		if pulley != null:
			var ratio: float = 1.0 if p_idx == 0 else (1.18 if p_idx == 1 else 1.45)
			pulley.rotation.z = wrapf(pulley.rotation.z + delta * 14.0 * ratio, -TAU, TAU)

	_update_seat_interactable_states()

	var fwd_speed: float = _target_vel.dot(-global_basis.z)
	var omega: float = fwd_speed / maxf(_wheel_radius, 0.15)
	_wheel_spin_angle = wrapf(_wheel_spin_angle + omega * delta, -TAU * 16.0, TAU * 16.0)

	for i: int in range(_wheel_pivots.size()):
		if i < 2:
			_wheel_pivots[i].rotation.y = _smoothed_steer
	for spin_node: Node3D in _wheel_spin_nodes:
		spin_node.rotation.x = -_wheel_spin_angle


func _update_lights_and_steam(delta: float) -> void:
	var hl_on: bool = _target_headlight_mode > 0
	var is_high: bool = _target_headlight_mode == 2
	for hl: SpotLight3D in [_headlight_l, _headlight_r]:
		if hl == null:
			continue
		hl.visible = hl_on
		if hl_on:
			hl.spot_range = 88.0 if is_high else 36.0
			hl.spot_angle = 52.0 if is_high else 42.0
			hl.light_energy = 7.6 if is_high else 5.8
			hl.light_color = Color(1.0, 0.90, 0.72) if is_high else Color(1.0, 0.84, 0.58)
			hl.rotation_degrees.x = -0.5 if is_high else -8.5

	if _headlight_mat != null:
		_headlight_mat.emission_energy_multiplier = 6.2 if is_high else (3.0 if hl_on else 0.18)

	if _taillight_mat != null:
		if _target_braking:
			_taillight_mat.emission = Color(1.0, 0.10, 0.06)
			_taillight_mat.emission_energy_multiplier = 6.0
		elif hl_on:
			_taillight_mat.emission = Color(1.0, 0.18, 0.12)
			_taillight_mat.emission_energy_multiplier = 0.85
		else:
			_taillight_mat.emission = Color(1.0, 0.18, 0.12)
			_taillight_mat.emission_energy_multiplier = 0.12

	if _amber_mat != null:
		if _target_hazards:
			_hazard_timer += delta
			if _hazard_timer >= 0.48:
				_hazard_timer = 0.0
				_hazard_lit = not _hazard_lit
			_amber_mat.emission_energy_multiplier = 3.8 if _hazard_lit else 0.12
		else:
			_hazard_timer = 0.0
			_hazard_lit = false
			_amber_mat.emission_energy_multiplier = 0.12

	if _steam_particles != null:
		_steam_particles.emitting = _target_steam


func _update_horn_audio() -> void:
	if _horn_player == null:
		return
	if not _target_horn:
		if _horn_player.playing:
			_horn_player.stop()
		_horn_playback = null
		return
	if not _horn_player.playing:
		_horn_player.play()
		_horn_playback = _horn_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if _horn_playback == null:
		return
	var mix_rate: float = 22050.0
	var frames_avail: int = _horn_playback.get_frames_available()
	var inc_a: float = 415.0 / mix_rate
	var inc_b: float = 495.0 / mix_rate
	for _i: int in range(frames_avail):
		var s: float = (sin(_horn_phase_a * TAU) + sin(_horn_phase_b * TAU)) * 0.5
		# Soft clip gives a classic warm 90s dual-tone diaphragm horn bite
		s = clampf(s * 1.45, -1.0, 1.0) * 0.32
		_horn_playback.push_frame(Vector2(s, s))
		_horn_phase_a = fposmod(_horn_phase_a + inc_a, 1.0)
		_horn_phase_b = fposmod(_horn_phase_b + inc_b, 1.0)


func _on_bump_body_entered(body: Node) -> void:
	if _is_ghosted or _ghost_timer > 0.0 or collision_layer == 0:
		return
	if _bump_cooldown > 0.0:
		return
	if not (body is RigidBody3D) or not body.is_in_group("player_vehicle"):
		return
	var local_car: RigidBody3D = body as RigidBody3D
	var diff: Vector3 = local_car.global_position - global_position
	diff.y = 0.0
	if diff.length_squared() < 0.001:
		diff = -global_basis.z
	var normal: Vector3 = diff.normalized()
	var rel_vel: Vector3 = _target_vel - local_car.linear_velocity
	var closing_speed: float = maxf(0.5, rel_vel.length())
	var raw_mag: float = clampf(closing_speed * 260.0, 240.0, MAX_BUMP_IMPULSE)
	var impulse: Vector3 = normal * raw_mag
	_bump_cooldown = BUMP_COOLDOWN_SEC
	bump_detected.emit(peer_id, impulse)


func _rebuild_visuals(spec_id: String) -> void:
	current_spec_id = spec_id
	if _visual_root != null:
		_visual_root.queue_free()
		_visual_root = null
	_wheel_pivots.clear()
	_wheel_spin_nodes.clear()
	_body_paint_mats.clear()
	_hood_pivot = null
	_trunk_pivot = null
	_door_l_pivot = null
	_door_r_pivot = null
	_driver_window_glass = null
	_passenger_window_glass = null
	_steering_wheel = null
	_engine_bay_model = null
	_hood_prop_rod = null
	_anim_fan = null
	_anim_pulleys.clear()
	_cargo_anchor = null
	_interact_seat_l = null
	_interact_seat_r = null
	_seat_l_shape = null
	_seat_r_shape = null
	_headlight_l = null
	_headlight_r = null
	_steam_particles = null

	var spec: Resource = CAR_SPEC_SCRIPT.call("create_spec", spec_id) as Resource
	if spec == null:
		return
	_current_spec = spec
	_wheel_radius = float(spec.get("wheel_radius"))
	_window_drop_y = float(spec.get("window_drop_y"))
	_hood_prop_open_angle = float(spec.get("hood_prop_rod_open_angle"))
	_hood_prop_open_scale_z = float(spec.get("hood_prop_rod_open_scale_z"))
	if spec_id == "touring_sedan":
		_trunk_open_angle_x = -float(spec.get("trunk_open_angle_x"))
	elif spec_id == "compact_4x4":
		_trunk_open_angle_x = float(spec.get("trunk_open_angle_x"))
	else:
		_trunk_open_angle_x = -2.35

	_visual_root = Node3D.new()
	_visual_root.name = "RemoteCarVisuals"
	add_child(_visual_root)

	_spawn_model(_visual_root, str(spec.get("body_model_path")), "BodyModel")

	_engine_bay_model = _spawn_model(_visual_root, str(spec.get("engine_bay_model_path")), "RemoteEngineBayModel")
	if _engine_bay_model != null:
		_engine_bay_model.position = spec.get("engine_bay_offset") as Vector3
		_engine_bay_model.scale = spec.get("engine_bay_scale") as Vector3
		_hood_prop_rod = _engine_bay_model.find_child("Hood_PropRod", true, false) as Node3D
		_anim_fan = _engine_bay_model.find_child("Anim_Fan", true, false) as Node3D
		for pn: String in ["Anim_Pulley_Crank", "Anim_Pulley_WaterPump", "Anim_Pulley_Alt"]:
			var pn_node: Node3D = _engine_bay_model.find_child(pn, true, false) as Node3D
			if pn_node != null:
				_anim_pulleys.append(pn_node)

	_cargo_anchor = Node3D.new()
	_cargo_anchor.name = "CargoAnchor"
	_visual_root.add_child(_cargo_anchor)

	_build_remote_interior(spec)

	_hood_pivot = Node3D.new()
	_hood_pivot.name = "HoodPivot"
	_hood_pivot.position = spec.get("hood_pivot_pos") as Vector3
	_visual_root.add_child(_hood_pivot)
	_spawn_model(_hood_pivot, str(spec.get("hood_model_path")), "HoodModel")

	_trunk_pivot = Node3D.new()
	_trunk_pivot.name = "TrunkPivot"
	_trunk_pivot.position = spec.get("trunk_pivot_pos") as Vector3
	_visual_root.add_child(_trunk_pivot)
	_spawn_model(_trunk_pivot, str(spec.get("trunk_model_path")), "TrunkModel")

	_door_l_pivot = Node3D.new()
	_door_l_pivot.name = "DoorPivotL"
	_door_l_pivot.position = spec.get("door_l_pivot_pos") as Vector3
	_visual_root.add_child(_door_l_pivot)
	_spawn_model(_door_l_pivot, str(spec.get("door_fl_model_path")), "DoorFLModel")
	_driver_window_glass = _door_l_pivot.find_child("DriverWindowGlass", true, false) as Node3D
	if _driver_window_glass != null:
		_driver_window_base_pos = _driver_window_glass.position
	_build_door_mirror_glass(_door_l_pivot, spec.get("mirror_l_pos") as Vector3, spec.get("mirror_l_rot_deg") as Vector3)

	_door_r_pivot = Node3D.new()
	_door_r_pivot.name = "DoorPivotR"
	_door_r_pivot.position = spec.get("door_r_pivot_pos") as Vector3
	_visual_root.add_child(_door_r_pivot)
	_spawn_model(_door_r_pivot, str(spec.get("door_fr_model_path")), "DoorFRModel")
	_passenger_window_glass = _door_r_pivot.find_child("PassengerWindowGlass", true, false) as Node3D
	if _passenger_window_glass != null:
		_pass_window_base_pos = _passenger_window_glass.position
	_build_door_mirror_glass(_door_r_pivot, spec.get("mirror_r_pos") as Vector3, spec.get("mirror_r_rot_deg") as Vector3)

	_build_remote_interactables(spec)

	var wheel_path: String = str(spec.get("wheel_model_path"))
	var wheel_positions: Array = spec.get("wheel_positions") as Array
	for i: int in range(wheel_positions.size()):
		var wp: Vector3 = wheel_positions[i] as Vector3
		var wpivot: Node3D = Node3D.new()
		wpivot.name = "WheelPivot_%d" % i
		wpivot.position = wp
		_visual_root.add_child(wpivot)
		var spin_node: Node3D = Node3D.new()
		spin_node.name = "SpinMesh"
		wpivot.add_child(spin_node)
		var wm: Node3D = _spawn_model(spin_node, wheel_path, "WheelModel")
		# Right-side wheels (indices 1 and 3) are rotated 180 deg around Y in car.tscn
		if wm != null and (i == 1 or i == 3):
			wm.rotation.y = PI
		_wheel_pivots.append(wpivot)
		_wheel_spin_nodes.append(spin_node)

	_headlight_l = _create_headlight_spot("HeadlightL", spec.get("headlight_l_pos") as Vector3)
	_headlight_r = _create_headlight_spot("HeadlightR", spec.get("headlight_r_pos") as Vector3)
	_visual_root.add_child(_headlight_l)
	_visual_root.add_child(_headlight_r)

	_steam_particles = _create_steam_particles(spec.get("steam_pos") as Vector3)
	_visual_root.add_child(_steam_particles)

	_bind_materials_and_disable_shadows(_visual_root)
	_apply_paint(_target_paint)


func _spawn_model(parent: Node3D, path: String, node_name: String) -> Node3D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		return null
	var inst: Node3D = packed.instantiate() as Node3D
	if inst != null:
		inst.name = node_name
		parent.add_child(inst)
	return inst


func _create_headlight_spot(spot_name: String, pos: Vector3) -> SpotLight3D:
	var sp: SpotLight3D = SpotLight3D.new()
	sp.name = spot_name
	sp.position = pos
	sp.light_color = Color(1.0, 0.84, 0.58)
	sp.light_energy = 5.8
	sp.spot_range = 36.0
	sp.spot_angle = 42.0
	sp.shadow_enabled = false
	sp.visible = false
	return sp


func _create_steam_particles(pos: Vector3) -> GPUParticles3D:
	var gp: GPUParticles3D = GPUParticles3D.new()
	gp.name = "RemoteEngineSteam"
	gp.amount = 18
	gp.lifetime = 1.45
	gp.emitting = false
	gp.position = pos
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.visibility_aabb = AABB(Vector3(-2.0, -0.5, -2.0), Vector3(4.0, 4.5, 4.0))

	var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.26, 0.08, 0.22)
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 22.0
	proc.initial_velocity_min = 0.55
	proc.initial_velocity_max = 1.15
	proc.gravity = Vector3(0.10, 0.65, 0.0)
	proc.scale_min = 0.7
	proc.scale_max = 1.7
	gp.process_material = proc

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
	gp.draw_pass_1 = puff_mesh
	return gp


func _bind_materials_and_disable_shadows(root: Node3D) -> void:
	_body_paint_mats.clear()
	var body_mat: ShaderMaterial = _make_paint_mat(_target_paint, 0.0)
	var hood_mat: ShaderMaterial = _make_paint_mat(_target_paint, 0.56)
	var gate_mat: ShaderMaterial = _make_paint_mat(_target_paint, 1.04)
	var door_mat: ShaderMaterial = _make_paint_mat(_target_paint, 0.30)
	_body_paint_mats = [body_mat, hood_mat, gate_mat, door_mat]

	_fallback_body_mat = StandardMaterial3D.new()
	_fallback_body_mat.albedo_color = _target_paint
	_fallback_body_mat.roughness = 0.38

	_headlight_mat = StandardMaterial3D.new()
	_headlight_mat.albedo_color = Color(1.0, 0.78, 0.50)
	_headlight_mat.roughness = 0.22
	_headlight_mat.emission_enabled = true
	_headlight_mat.emission = Color(1.0, 0.68, 0.30)
	_headlight_mat.emission_energy_multiplier = 0.18

	_taillight_mat = StandardMaterial3D.new()
	_taillight_mat.albedo_color = Color(0.76, 0.14, 0.13)
	_taillight_mat.roughness = 0.26
	_taillight_mat.emission_enabled = true
	_taillight_mat.emission = Color(1.0, 0.18, 0.12)
	_taillight_mat.emission_energy_multiplier = 0.12

	_amber_mat = StandardMaterial3D.new()
	_amber_mat.albedo_color = Color(0.92, 0.50, 0.10)
	_amber_mat.roughness = 0.28
	_amber_mat.emission_enabled = true
	_amber_mat.emission = Color(1.0, 0.52, 0.08)
	_amber_mat.emission_energy_multiplier = 0.12

	_glass_mat = StandardMaterial3D.new()
	_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glass_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_glass_mat.albedo_color = Color(0.55, 0.76, 0.84, 0.14)
	_glass_mat.roughness = 0.08
	_glass_mat.metallic = 0.05
	_glass_mat.render_priority = 2

	for node: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = node as GeometryInstance3D
		if gi == null:
			continue
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not (gi is MeshInstance3D):
			continue
		var mi: MeshInstance3D = gi as MeshInstance3D
		if mi.mesh == null:
			continue
		var target_body: Material = body_mat if WAGON_WEAR_SHADER != null else _fallback_body_mat
		if _hood_pivot != null and _hood_pivot.is_ancestor_of(mi):
			target_body = hood_mat if WAGON_WEAR_SHADER != null else _fallback_body_mat
		elif _trunk_pivot != null and _trunk_pivot.is_ancestor_of(mi):
			target_body = gate_mat if WAGON_WEAR_SHADER != null else _fallback_body_mat
		elif (_door_l_pivot != null and _door_l_pivot.is_ancestor_of(mi)) or (_door_r_pivot != null and _door_r_pivot.is_ancestor_of(mi)):
			target_body = door_mat if WAGON_WEAR_SHADER != null else _fallback_body_mat

		for surf_idx: int in range(mi.mesh.get_surface_count()):
			var src_mat: Material = mi.get_active_material(surf_idx)
			if src_mat == null:
				continue
			var mname: String = src_mat.resource_name
			if mname.begins_with("Mat_Body"):
				mi.set_surface_override_material(surf_idx, target_body)
			elif mname.begins_with("Mat_Headlight"):
				mi.set_surface_override_material(surf_idx, _headlight_mat)
			elif mname.begins_with("Mat_Taillight"):
				mi.set_surface_override_material(surf_idx, _taillight_mat)
			elif mname.begins_with("Mat_Amber"):
				mi.set_surface_override_material(surf_idx, _amber_mat)
			elif mname.begins_with("Mat_Glass"):
				mi.set_surface_override_material(surf_idx, _glass_mat)


func _make_paint_mat(base_col: Color, y_offset: float) -> ShaderMaterial:
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = WAGON_WEAR_SHADER
	sm.set_shader_parameter("paint_color", base_col)
	sm.set_shader_parameter("local_y_offset", y_offset)
	sm.set_shader_parameter("wear_amount", 0.65)
	sm.set_shader_parameter("dirt_level", 0.08)
	return sm


func _apply_paint(col: Color) -> void:
	for sm: ShaderMaterial in _body_paint_mats:
		sm.set_shader_parameter("paint_color", col)
	if _fallback_body_mat != null:
		_fallback_body_mat.albedo_color = col


func _is_newer_seq(incoming: int, previous: int) -> bool:
	var diff: int = (incoming - previous) & 0xFFFF
	return diff > 0 and diff < 32768


func set_seat_occupants(driver_id: int, passenger_id: int) -> void:
	_driver_occupant_id = driver_id
	_passenger_occupant_id = passenger_id
	_update_seat_interactable_states()


func get_driver_occupant_id() -> int:
	return _driver_occupant_id


func get_passenger_occupant_id() -> int:
	return _passenger_occupant_id


func get_cargo_anchor() -> Node3D:
	return _cargo_anchor


func get_seat_anchor_local(seat_index: int) -> Vector3:
	var eye: Vector3 = _current_spec.get("cockpit_cam_pos") as Vector3 if _current_spec != null else Vector3(-0.36, 0.84, -0.02)
	var x_pos: float = eye.x if seat_index == 1 else -eye.x
	return Vector3(x_pos, eye.y - 0.68, eye.z + 0.06)


func get_seat_eye_local(seat_index: int) -> Vector3:
	var eye: Vector3 = _current_spec.get("cockpit_cam_pos") as Vector3 if _current_spec != null else Vector3(-0.36, 0.84, -0.02)
	var x_pos: float = eye.x if seat_index == 1 else -eye.x
	return Vector3(x_pos, eye.y, eye.z)


func get_exit_local(seat_index: int) -> Vector3:
	if _current_spec == null:
		return Vector3(-1.82, 0.25, 0.16) if seat_index == 1 else Vector3(1.68, 0.25, -0.08)
	return (_current_spec.get("exit_l_pos") as Vector3) if seat_index == 1 else (_current_spec.get("exit_r_pos") as Vector3)


func is_door_open_for_seat(seat_index: int) -> bool:
	return _target_door_l if seat_index == 1 else _target_door_r


func is_point_in_cargo_volume(world_pos: Vector3) -> bool:
	if _current_spec == null:
		return false
	var local_pt: Vector3 = to_local(world_pos)
	var z_pos: Vector3 = _current_spec.get("trunk_zone_pos") as Vector3
	var z_size: Vector3 = _current_spec.get("trunk_zone_size") as Vector3
	var half: Vector3 = z_size * 0.5 + Vector3(0.14, 0.22, 0.14)
	return absf(local_pt.x - z_pos.x) <= half.x and absf(local_pt.y - z_pos.y) <= half.y and absf(local_pt.z - z_pos.z) <= half.z


func apply_immediate_part_state(door_l: bool, door_r: bool, hood: bool, trunk: bool, window_open: float) -> void:
	_target_door_l = door_l
	_target_door_r = door_r
	_target_hood = hood
	_target_trunk = trunk
	_target_window_open = clampf(window_open, 0.0, 1.0)
	_update_seat_interactable_states()


func get_part_prompt(action: String) -> String:
	var car_label: String = str(_current_spec.get("display_name")) if _current_spec != null else "Car"
	match action:
		"toggle_door_l", "toggle_door_l_latch":
			return "[E] Close %s's Driver Door" % display_name if _target_door_l else "[E] Open %s's Driver Door" % display_name
		"toggle_door_r":
			return "[E] Close %s's Passenger Door" % display_name if _target_door_r else "[E] Open %s's Passenger Door" % display_name
		"toggle_hood":
			return "[E] Close %s's Hood" % display_name if _target_hood else "[E] Open %s's Hood" % display_name
		"toggle_trunk":
			return "[E] Close %s's Trunk" % display_name if _target_trunk else "[E] Open %s's Trunk" % display_name
		"driver_window_switch":
			return "[E] Close %s's Driver Window" % display_name if _target_window_open > 0.5 else "[E] Roll Down %s's Driver Window" % display_name
		"passenger_window_switch":
			return "[E] Close %s's Passenger Window" % display_name if _target_pass_window_open > 0.5 else "[E] Roll Down %s's Passenger Window" % display_name
		"enter_driver_seat":
			return "[E] Drive %s's %s" % [display_name, car_label]
		"enter_passenger_seat":
			return "[E] Ride Passenger (%s's %s)" % [display_name, car_label]
		_:
			return "[E] Interact"


func interact_part(action: String, _player: Node3D) -> void:
	part_interact_requested.emit(peer_id, action)


func _update_seat_interactable_states() -> void:
	var d_ready: bool = _target_door_l and _driver_occupant_id == 0
	var p_ready: bool = _target_door_r and _passenger_occupant_id == 0
	if _interact_seat_l != null and _seat_l_shape != null:
		_interact_seat_l.collision_layer = 16 if d_ready else 0
		_seat_l_shape.disabled = not d_ready
	if _interact_seat_r != null and _seat_r_shape != null:
		_interact_seat_r.collision_layer = 16 if p_ready else 0
		_seat_r_shape.disabled = not p_ready


func _build_remote_interior(spec: Resource) -> void:
	var dark_mat: StandardMaterial3D = StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.14, 0.14, 0.16)
	dark_mat.roughness = 0.85

	var gauge_mat: StandardMaterial3D = StandardMaterial3D.new()
	gauge_mat.albedo_color = Color(0.10, 0.12, 0.14)
	gauge_mat.emission_enabled = true
	gauge_mat.emission = Color(0.95, 0.68, 0.30)
	gauge_mat.emission_energy_multiplier = 0.45

	var lcd_mat: StandardMaterial3D = StandardMaterial3D.new()
	lcd_mat.albedo_color = Color(0.92, 0.72, 0.24)
	lcd_mat.emission_enabled = true
	lcd_mat.emission = Color(0.95, 0.74, 0.26)
	lcd_mat.emission_energy_multiplier = 0.65

	# Steering wheel (rotates live with _smoothed_steer)
	_steering_wheel = Node3D.new()
	_steering_wheel.name = "SteeringWheelPivot"
	_steering_wheel.position = spec.get("steering_wheel_pos") as Vector3
	_steering_wheel.rotation.x = -0.35
	_visual_root.add_child(_steering_wheel)

	var rim_mi: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.145
	torus.outer_radius = 0.180
	torus.rings = 16
	torus.ring_segments = 8
	rim_mi.mesh = torus
	rim_mi.rotation.x = PI * 0.5
	rim_mi.material_override = dark_mat
	_steering_wheel.add_child(rim_mi)

	var hub_mi: MeshInstance3D = MeshInstance3D.new()
	var hub_m: BoxMesh = BoxMesh.new()
	hub_m.size = Vector3(0.11, 0.08, 0.04)
	hub_mi.mesh = hub_m
	hub_mi.material_override = dark_mat
	_steering_wheel.add_child(hub_mi)

	var spoke_mi: MeshInstance3D = MeshInstance3D.new()
	var sp_m: BoxMesh = BoxMesh.new()
	sp_m.size = Vector3(0.30, 0.028, 0.022)
	spoke_mi.mesh = sp_m
	spoke_mi.position.y = -0.02
	spoke_mi.material_override = dark_mat
	_steering_wheel.add_child(spoke_mi)

	# Instrument binnacle / dashboard cluster
	var dash: Node3D = Node3D.new()
	dash.name = "RemoteDashCluster"
	dash.position = spec.get("dashboard_cluster_pos") as Vector3
	dash.rotation.x = -0.22
	_visual_root.add_child(dash)
	var dash_box: MeshInstance3D = MeshInstance3D.new()
	var dbm: BoxMesh = BoxMesh.new()
	dbm.size = Vector3(0.42, 0.16, 0.09)
	dash_box.mesh = dbm
	dash_box.material_override = dark_mat
	dash.add_child(dash_box)
	var dash_face: MeshInstance3D = MeshInstance3D.new()
	var dfm: BoxMesh = BoxMesh.new()
	dfm.size = Vector3(0.36, 0.11, 0.015)
	dash_face.mesh = dfm
	dash_face.position = Vector3(0.0, 0.0, 0.044)
	dash_face.material_override = gauge_mat
	dash.add_child(dash_face)

	# Radio unit with yellow retro strip
	var radio: Node3D = Node3D.new()
	radio.name = "RemoteRadioUnit"
	radio.position = spec.get("radio_pos") as Vector3
	radio.rotation.x = float(spec.get("radio_rot_x"))
	_visual_root.add_child(radio)
	var r_body: MeshInstance3D = MeshInstance3D.new()
	var rbm: BoxMesh = BoxMesh.new()
	rbm.size = Vector3(0.20, 0.075, 0.11)
	r_body.mesh = rbm
	r_body.material_override = dark_mat
	radio.add_child(r_body)
	var r_lcd: MeshInstance3D = MeshInstance3D.new()
	var rlm: BoxMesh = BoxMesh.new()
	rlm.size = Vector3(0.11, 0.024, 0.012)
	r_lcd.mesh = rlm
	r_lcd.position = Vector3(-0.02, 0.01, 0.056)
	r_lcd.material_override = lcd_mat
	radio.add_child(r_lcd)

	# Analog dash compass
	var comp: MeshInstance3D = MeshInstance3D.new()
	comp.name = "RemoteDashCompass"
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.042
	cm.bottom_radius = 0.048
	cm.height = 0.042
	cm.radial_segments = 12
	comp.mesh = cm
	comp.position = spec.get("compass_pos") as Vector3
	comp.rotation.x = float(spec.get("compass_rot_x"))
	comp.material_override = dark_mat
	_visual_root.add_child(comp)

	# Handbrake lever
	var hb: MeshInstance3D = MeshInstance3D.new()
	hb.name = "RemoteHandbrake"
	var hbm: BoxMesh = BoxMesh.new()
	hbm.size = Vector3(0.036, 0.04, 0.24)
	hb.mesh = hbm
	hb.position = spec.get("handbrake_pos") as Vector3
	hb.rotation.x = 0.25
	hb.material_override = dark_mat
	_visual_root.add_child(hb)

	# Interior rearview mirror
	var rvm: MeshInstance3D = MeshInstance3D.new()
	rvm.name = "RemoteRearviewMirror"
	var rvm_m: BoxMesh = BoxMesh.new()
	rvm_m.size = Vector3(0.18, 0.055, 0.022)
	rvm.mesh = rvm_m
	rvm.position = spec.get("rearview_mirror_pos") as Vector3
	rvm.material_override = dark_mat
	_visual_root.add_child(rvm)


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
		var base_i: int = i * 3
		verts[base_i] = Vector3.ZERO
		verts[base_i + 1] = p1
		verts[base_i + 2] = p0
		normals[base_i] = n_fwd
		normals[base_i + 1] = n_fwd
		normals[base_i + 2] = n_fwd
		uvs[base_i] = c_uv
		uvs[base_i + 1] = Vector2(0.5 + p1.x / size.x, 0.5 - p1.y / size.y)
		uvs[base_i + 2] = Vector2(0.5 + p0.x / size.x, 0.5 - p0.y / size.y)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_door_mirror_glass(door_pivot: Node3D, local_pos: Vector3, rot_deg: Vector3) -> void:
	var glass: MeshInstance3D = MeshInstance3D.new()
	glass.name = "MirrorGlass"
	glass.mesh = _build_oval_mirror_mesh(Vector2(0.140, 0.084), 24)
	glass.position = local_pos
	glass.rotation_degrees = rot_deg
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = Color(0.68, 0.78, 0.84)
	m.metallic = 0.90
	m.roughness = 0.12
	glass.material_override = m
	door_pivot.add_child(glass)


func _make_remote_area(parent: Node3D, node_name: String, action: String, pos: Vector3, size: Vector3) -> Array:
	var area: Area3D = INTERACTABLE_SCRIPT.new() as Area3D
	area.name = node_name
	area.set("part_action", action)
	area.position = pos
	area.collision_layer = 16
	area.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	cs.shape = box
	area.add_child(cs)
	parent.add_child(area)
	return [area, cs]


func _build_remote_interactables(spec: Resource) -> void:
	_make_remote_area(_door_l_pivot, "RemoteDoorLArea", "toggle_door_l", Vector3(0.0, 0.04, 0.45), Vector3(0.18, 0.50, 0.86))
	_make_remote_area(_door_l_pivot, "RemoteWindowSwitchArea", "driver_window_switch", spec.get("window_switch_local_pos") as Vector3, Vector3(0.12, 0.12, 0.14))
	var psw_l: Vector3 = spec.get("window_switch_local_pos") as Vector3
	_make_remote_area(_door_r_pivot, "RemotePassWindowSwitchArea", "passenger_window_switch", Vector3(-psw_l.x, psw_l.y, psw_l.z), Vector3(0.12, 0.12, 0.14))
	_make_remote_area(_door_r_pivot, "RemoteDoorRArea", "toggle_door_r", Vector3(0.0, 0.04, 0.45), Vector3(0.18, 0.50, 0.86))
	_make_remote_area(_hood_pivot, "RemoteHoodArea", "toggle_hood", spec.get("hood_interact_offset") as Vector3, spec.get("hood_col_size") as Vector3)
	_make_remote_area(_trunk_pivot, "RemoteTrunkArea", "toggle_trunk", spec.get("trunk_interact_offset") as Vector3, Vector3(1.36, 0.58, 0.36))

	var sl: Array = _make_remote_area(_visual_root, "RemoteSeatLArea", "enter_driver_seat", spec.get("seat_l_pos") as Vector3, Vector3(0.56, 0.62, 0.58))
	_interact_seat_l = sl[0] as Area3D
	_seat_l_shape = sl[1] as CollisionShape3D
	var sr: Array = _make_remote_area(_visual_root, "RemoteSeatRArea", "enter_passenger_seat", spec.get("seat_r_pos") as Vector3, Vector3(0.56, 0.62, 0.58))
	_interact_seat_r = sr[0] as Area3D
	_seat_r_shape = sr[1] as CollisionShape3D
	_update_seat_interactable_states()
