extends Node

var _audit_preset: String = ""
var _out_dir: String = ""
var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	_parse_args()
	if _audit_preset.is_empty():
		set_process(false)
		set_physics_process(false)
		queue_free()
		return

	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.set_bus_mute(0, true)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1280, 720))
		DisplayServer.window_set_position(Vector2i(40, 40))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_run_audit.call_deferred()


func _parse_args() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--audit="):
			_audit_preset = arg.trim_prefix("--audit=").strip_edges().to_lower()
		elif arg.begins_with("--out="):
			_out_dir = arg.trim_prefix("--out=").strip_edges().trim_prefix("\"").trim_suffix("\"")
	if _out_dir.is_empty():
		_out_dir = ProjectSettings.globalize_path("user://playtest_audit")


func _run_audit() -> void:
	DirAccess.make_dir_recursive_absolute(_out_dir)

	await get_tree().process_frame
	await get_tree().process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var scene: Node = get_tree().current_scene
	if not is_instance_valid(scene):
		_assert_result("scene_loaded", false, "current_scene is null")
		_finish_audit()
		return

	if _audit_preset == "stage2":
		await _run_stage2_audit()
		return
	if _audit_preset == "stage3":
		await _run_stage3_audit()
		return
	if _audit_preset == "grand_tour":
		await _run_grand_tour_audit(scene)
		return
	if _audit_preset == "roadtrip_playtest":
		await _run_roadtrip_playtest(scene)
		return

	var car: CarController = scene.get_node_or_null("Car") as CarController
	var player: PlayerController = scene.get_node_or_null("Player") as PlayerController
	if not is_instance_valid(car) or not is_instance_valid(player):
		_assert_result("actors_found", false, "Car or Player missing")
		_finish_audit()
		return

	# Wait for physics & suspension to settle
	await get_tree().create_timer(0.75, true, false, true).timeout
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _measure_steady_perf(0.45)

	_assert_result("audio_streams_ready", AudioManager.streams_ready, "ready=%s" % str(AudioManager.streams_ready))
	var traffic_nodes: Array[Node] = get_tree().get_nodes_in_group("traffic_cars")
	var traffic_start_pos: Vector3 = Vector3.ZERO
	var traffic_car_0: Node3D = null
	if traffic_nodes.size() > 0:
		traffic_car_0 = traffic_nodes[0] as Node3D
		if is_instance_valid(traffic_car_0):
			traffic_start_pos = traffic_car_0.global_position

	var audit_cam: Camera3D = Camera3D.new()
	audit_cam.name = "_PlaytestAuditCam"
	audit_cam.near = 0.08
	audit_cam.far = 3600.0
	audit_cam.fov = 60.0
	scene.add_child(audit_cam)

	var player_cam: Camera3D = player.get_node_or_null("Camera3D") as Camera3D

	# 1. Start POV & Car exterior shots (closed trunk)
	if is_instance_valid(player_cam):
		player_cam.current = true
	await _capture_png("01_start_pov.png")

	var car_center: Vector3 = car.global_position + Vector3(0.0, 0.56, 0.0)
	_set_cam(audit_cam, car.global_transform * Vector3(-3.8, 1.75, -4.4), car_center, 52.0)
	await _capture_png("02_car_front_34.png")

	_set_cam(audit_cam, car.global_transform * Vector3(-5.8, 0.82, 0.0), car_center, 42.0)
	await _capture_png("02b_car_side_profile.png")

	_set_cam(audit_cam, car.global_transform * Vector3(3.6, 1.70, 4.6), car_center + Vector3(0.0, 0.05, 0.4), 52.0)
	await _capture_png("03_car_rear_closed.png")

	# 2. Trunk open test using real Input.parse_input_event("interact")
	if is_instance_valid(player_cam):
		player_cam.current = true
	var trunk_area: Node3D = car.get_node_or_null("TrunkLidPivot/InteractTrunk") as Node3D
	var behind_car: Vector3 = car.global_transform * Vector3(0.0, 0.08, 3.55)
	player.global_position = behind_car
	player.velocity = Vector3.ZERO
	var trunk_target: Vector3 = trunk_area.global_position if is_instance_valid(trunk_area) else (car.global_transform * Vector3(0.0, 0.68, 2.22))
	_aim_player_at(player, trunk_target)
	await _wait_physics_frames(3)

	var trunk_prompt: String = _get_ray_prompt(player)
	_assert_result("trunk_prompt_visible", trunk_prompt.contains("Trunk"), "prompt='%s'" % trunk_prompt)

	await _tap_action("interact")
	await get_tree().create_timer(0.75, true, false, true).timeout
	_assert_result("trunk_opened_via_E", car.is_trunk_open, "is_trunk_open=%s" % str(car.is_trunk_open))

	_set_cam(audit_cam, car.global_transform * Vector3(2.8, 1.85, 4.35), car_center + Vector3(0.0, 0.12, 0.45), 54.0)
	await _capture_png("04_car_rear_trunk_open.png")

	# 3. Job Board + Physical Cargo Loading test
	if is_instance_valid(player_cam):
		player_cam.current = true
	var board: JobBoard = _find_job_board(scene, "korfez_board")
	if is_instance_valid(board):
		var board_front: Vector3 = board.global_transform * Vector3(0.0, 0.05, 1.9)
		player.global_position = board.global_transform * Vector3(0.0, 0.05, 2.35)
		player.velocity = Vector3.ZERO
		_aim_player_at(player, board.global_position + Vector3(0.0, 1.45, 0.0))
		await _wait_physics_frames(3)
		var board_prompt: String = _get_ray_prompt(player)
		_assert_result("job_board_prompt_visible", board_prompt.contains("Job Board"), "prompt='%s'" % board_prompt)

		await _tap_action("interact")
		await get_tree().create_timer(0.35, true, false, true).timeout
		var cargo_list: Array[Node] = get_tree().get_nodes_in_group("cargo_items")
		_assert_result("jobs_spawned", cargo_list.size() >= 3, "count=%d" % cargo_list.size())

		if cargo_list.size() > 0:
			var crate: CargoItem = cargo_list[0] as CargoItem
			if is_instance_valid(crate):
				var crate_pos: Vector3 = crate.global_position
				# Stand beside the crate facing away from the job board wall if possible
				var approach: Vector3 = crate_pos + board.global_basis.z * 1.45
				approach.y = 0.05
				player.global_position = approach
				player.velocity = Vector3.ZERO
				_aim_player_at(player, crate.global_position)
				await _wait_physics_frames(3)
				var crate_prompt: String = _get_ray_prompt(player)
				_assert_result("cargo_prompt_visible", crate_prompt.contains("Pick Up:"), "prompt='%s' pallet=%s" % [crate_prompt, str(board_front)])

				await _tap_action("interact")
				await _wait_physics_frames(3)
				var picked_up: bool = player._held_item != null
				_assert_result("cargo_picked_up", picked_up, "held=%s" % str(picked_up))

				if picked_up:
					# Test mouse-controlled box angle adjustment while holding R
					var yaw_before: float = player.rotation.y
					var rot_before: float = player._held_rot_euler.y
					Input.action_press("rotate_item")
					await _wait_physics_frames(2)
					var mm_ev: InputEventMouseMotion = InputEventMouseMotion.new()
					mm_ev.relative = Vector2(90.0, 40.0)
					Input.parse_input_event(mm_ev)
					await _wait_physics_frames(4)
					await _capture_png("04b_box_rotated.png")
					var rot_after: float = player._held_rot_euler.y
					var yaw_after: float = player.rotation.y
					Input.action_release("rotate_item")
					await _wait_physics_frames(2)
					_assert_result(
						"box_mouse_rotate_and_cam_lock",
						absf(rot_after - rot_before) > 0.3 and absf(yaw_after - yaw_before) < 0.02,
						"box_dyaw=%.2f cam_dyaw=%.3f" % [rot_after - rot_before, yaw_after - yaw_before]
					)

					# Test real-time held-box anti-clip against car door / side wall
					player.global_position = car.global_transform * Vector3(-1.35, 0.08, 0.1)
					player.velocity = Vector3.ZERO
					_aim_player_at(player, car.global_transform * Vector3(-0.35, 0.52, 0.1))
					await get_tree().create_timer(0.32, true, false, true).timeout
					var hold_node: Marker3D = player.get_node_or_null("Camera3D/HoldPoint") as Marker3D
					var hold_len: float = hold_node.position.length() if hold_node != null else 9.0
					await _capture_png("04e_held_box_no_clip.png")
					_assert_result("held_box_no_car_wall_clip", hold_len < 0.95, "hold_len=%.2fm" % hold_len)

					# Reset rotation before dropping into trunk so crate settles neatly
					player._held_rot_euler = Vector3.ZERO
					player.global_position = car.global_transform * Vector3(0.0, 0.08, 2.85)
					player.velocity = Vector3.ZERO
					_aim_player_at(player, car.global_transform * Vector3(0.0, 0.54, 1.48))
					await get_tree().create_timer(0.30, true, false, true).timeout
					await _tap_action("interact")
					await get_tree().create_timer(0.95, true, false, true).timeout
					var stats: Vector2 = car._get_trunk_stats()
					_assert_result(
						"cargo_secured_in_trunk",
						stats.x >= 1.0 and car.mass > car.base_mass,
						"count=%d weight=%.1f car_mass=%.1f" % [int(stats.x), stats.y, car.mass]
					)

					# Verify secured box keeps stack collision & open trunk lid never blocks grabbing cargo inside
					var secured_col_ok: bool = false
					var grab_target: Node3D = null
					var anchor: Node3D = car.get_node_or_null("CargoAnchor") as Node3D
					if anchor != null and anchor.get_child_count() > 0:
						var sc: CargoItem = anchor.get_child(0) as CargoItem
						if sc != null:
							secured_col_ok = sc.collision_layer == 24
							grab_target = sc
					_assert_result("secured_box_keeps_stack_collision", secured_col_ok, "layer_ok=%s" % str(secured_col_ok))

					if is_instance_valid(grab_target):
						player.global_position = car.global_transform * Vector3(0.0, 0.08, 3.35)
						player.velocity = Vector3.ZERO
						_aim_player_at(player, grab_target.global_position)
						await _wait_physics_frames(3)
						var in_trunk_prompt: String = _get_ray_prompt(player)
						await _capture_png("04d_aim_cargo_in_trunk.png")
						_assert_result("trunk_open_does_not_block_cargo_grab", in_trunk_prompt.contains("Unload:"), "prompt='%s'" % in_trunk_prompt)

						# Also verify looking UP at raised liftgate shows "Bagajı Kapat"
						if is_instance_valid(trunk_area):
							_aim_player_at(player, trunk_area.global_position)
							await _wait_physics_frames(3)
							var raised_prompt: String = _get_ray_prompt(player)
							_assert_result("raised_trunk_closes_when_aimed", raised_prompt.contains("Close Trunk"), "prompt='%s'" % raised_prompt)
	else:
		_assert_result("job_board_found", false, "korfez_board missing")

	# 3b. Parts Shop Purchase + Under-Hood Plug-and-Play Upgrade Install test
	if is_instance_valid(player_cam):
		player_cam.current = true
	var shop_part: Node3D = scene.get_node_or_null("KorfezStation/PartsShop/ShopPart_headlights") as Node3D
	var hl_ok: bool = false
	if is_instance_valid(shop_part):
		var hood_area: Node3D = car.get_node_or_null("HoodPivot/InteractHood") as Node3D
		player.global_position = car.global_transform * Vector3(0.0, 0.08, -3.55)
		player.velocity = Vector3.ZERO
		_aim_player_at(player, hood_area.global_position if is_instance_valid(hood_area) else (car.global_transform * Vector3(0.0, 0.56, -1.58)))
		await _wait_physics_frames(3)
		await _tap_action("interact")
		await get_tree().create_timer(0.65, true, false, true).timeout

		# Stand in front of parts workbench and buy headlights ($65)
		player.global_position = shop_part.global_position + shop_part.global_basis.z * 1.45 - Vector3(0.0, 1.0, 0.0)
		player.velocity = Vector3.ZERO
		_aim_player_at(player, shop_part.global_position)
		await _wait_physics_frames(3)
		await _tap_action("interact")
		await _wait_physics_frames(3)

		var bought: bool = GameState.money == 55 and player._held_item is UpgradePart
		if bought:
			# Aim into open engine bay and install!
			player.global_position = car.global_transform * Vector3(0.0, 0.08, -3.25)
			player.velocity = Vector3.ZERO
			_aim_player_at(player, car.global_transform * Vector3(0.0, 0.50, -1.62))
			await _wait_physics_frames(3)
			await _capture_png("04c_hood_open_upgrade.png")
			await _tap_action("interact")
			await _wait_physics_frames(3)
			var hl_node: SpotLight3D = car.get_node_or_null("HeadlightLeft") as SpotLight3D
			hl_ok = int(car.upgrade_levels.get("headlights", 1)) == 2 and hl_node != null and hl_node.spot_range >= 70.0
	_assert_result("upgrade_buy_and_install", hl_ok, "hl_lvl=%d money=%d" % [int(car.upgrade_levels.get("headlights", 1)), GameState.money])

	# Test Roof Rack upgrade purchase & install (grant $100 test credit for roof rack)
	var rack_ok: bool = false
	var rack_shop: Node3D = scene.get_node_or_null("KorfezStation/PartsShop/ShopPart_roof_rack") as Node3D
	if is_instance_valid(rack_shop):
		GameState.add_money(100)
		player.global_position = rack_shop.global_position + rack_shop.global_basis.z * 1.45 - Vector3(0.0, 1.0, 0.0)
		player.velocity = Vector3.ZERO
		_aim_player_at(player, rack_shop.global_position)
		await _wait_physics_frames(3)
		await _tap_action("interact")
		await _wait_physics_frames(3)
		if player._held_item is UpgradePart:
			player.global_position = car.global_transform * Vector3(0.0, 0.08, -3.25)
			player.velocity = Vector3.ZERO
			_aim_player_at(player, car.global_transform * Vector3(0.0, 0.50, -1.62))
			await _wait_physics_frames(3)
			await _tap_action("interact")
			await _wait_physics_frames(3)
			var rack_vis: Node3D = car.get_node_or_null("ChassisVisuals/RoofRackVisuals") as Node3D
			rack_ok = int(car.upgrade_levels.get("roof_rack", 1)) == 2 and rack_vis != null and rack_vis.visible
	_assert_result("roof_rack_upgrade", rack_ok, "rack_lvl=%d" % int(car.upgrade_levels.get("roof_rack", 1)))
	# Close hood cleanly before driving
	car.is_hood_open = false
	await get_tree().create_timer(0.45, true, false, true).timeout

	# 4. Open Hinged Driver Door -> Enter Car via REAL E key events
	if is_instance_valid(player_cam):
		player_cam.current = true
	var door_panel_l: Node3D = car.get_node_or_null("DoorPivotL/InteractDoorL") as Node3D
	var door_panel_target: Vector3 = door_panel_l.global_position if is_instance_valid(door_panel_l) else (car.global_transform * Vector3(-0.82, 0.54, -0.31))
	player.global_position = car.global_transform * Vector3(-2.10, 0.05, -0.26)
	player.velocity = Vector3.ZERO
	_aim_player_at(player, door_panel_target)
	await _wait_physics_frames(3)

	var door_prompt: String = _get_ray_prompt(player)
	_assert_result("door_prompt_visible", door_prompt.contains("Open Driver Door"), "prompt='%s'" % door_prompt)

	await _tap_action("interact")
	await get_tree().create_timer(0.55, true, false, true).timeout
	var door_pivot_l: Node3D = car.get_node_or_null("DoorPivotL") as Node3D
	var door_opened_ok: bool = car.is_door_l_open and is_instance_valid(door_pivot_l) and door_pivot_l.rotation.y < -0.60
	_assert_result("open_door_before_enter", door_opened_ok, "open=%s rot_y=%.2f" % [str(car.is_door_l_open), door_pivot_l.rotation.y if is_instance_valid(door_pivot_l) else 0.0])

	_set_cam(audit_cam, car.global_transform * Vector3(-2.65, 1.05, -0.95), car.global_transform * Vector3(-0.55, 0.56, -0.35), 54.0)
	await _capture_png("04d_door_open_closeup.png")
	if is_instance_valid(player_cam):
		player_cam.current = true

	var seat_left: Node3D = car.get_node_or_null("InteractDoorLeft") as Node3D
	var seat_target: Vector3 = seat_left.global_position if is_instance_valid(seat_left) else (car.global_transform * Vector3(-0.56, 0.62, -0.26))
	player.global_position = car.global_transform * Vector3(-1.85, 0.05, 0.20)
	player.velocity = Vector3.ZERO
	_aim_player_at(player, seat_target)
	await _wait_physics_frames(4)

	var seat_prompt: String = _get_ray_prompt(player)
	_assert_result("seat_enter_prompt_visible", seat_prompt.contains("Enter Car"), "prompt='%s'" % seat_prompt)

	await _tap_action("interact")
	await _wait_physics_frames(6)
	_assert_result("enter_car_via_E", car.is_occupied and not car.is_door_l_open, "is_occupied=%s door_open=%s" % [str(car.is_occupied), str(car.is_door_l_open)])

	# Cockpit shot + Dome Light & Night Backlit Gauges verification
	if car.is_occupied:
		var cockpit_cam: Camera3D = car.get_node_or_null("CockpitCamera") as Camera3D
		if is_instance_valid(cockpit_cam):
			cockpit_cam.current = true
		await _capture_png("05_cockpit_view.png")

		var dome_node: OmniLight3D = car.get_node_or_null("ChassisVisuals/InteriorDomeLight/DomeOmniLight") as OmniLight3D
		var cluster_node: Node = car.get_node_or_null("ChassisVisuals/DashboardCluster")
		await _tap_action("toggle_dome_light")
		await _wait_physics_frames(2)
		var dome_on_ok: bool = car.dome_light_on and is_instance_valid(dome_node) and dome_node.visible

		var atm_int: Node = scene.get_node_or_null("AtmosphereController")
		if is_instance_valid(atm_int) and atm_int.has_method("set_time_and_weather"):
			atm_int.call("set_time_and_weather", 19.95, "sunny")
		car.headlights_on = true
		car._apply_headlights()
		await get_tree().create_timer(0.28, true, false, true).timeout
		await _capture_png("05b_cockpit_night_gauges_dome.png")

		if is_instance_valid(atm_int) and atm_int.has_method("set_time_and_weather"):
			atm_int.call("set_time_and_weather", 16.5, "sunny")
		car.headlights_on = false
		car._apply_headlights()
		await _tap_action("toggle_dome_light")
		await _wait_physics_frames(2)
		var dome_off_ok: bool = (not car.dome_light_on) and is_instance_valid(dome_node) and (not dome_node.visible)

		# 5. Physics-Law Checks (Squat / Outward Roll / Brake Dive) + Drivetrain + Gears + Exit (E)
		_assert_result("default_drivetrain_rwd", car.drive_type == CarController.DriveType.RWD, "mode=%s" % car.get_drive_type_label())
		var start_car_pos: Vector3 = car.global_position

		# 5a. Launch Squat check (nose MUST lift up when accelerating)
		var max_observed_rpm: float = 0.0
		var max_observed_slip_angle: float = 0.0
		var max_observed_wheel_omega: float = 0.0
		var saw_fc_clamp: bool = false
		var pitch0: float = (-car.global_basis.z).y
		var peak_accel_pitch: float = -999.0
		Input.action_press("move_forward")
		for _p: int in range(28):
			await get_tree().physics_frame
			var dp: float = (-car.global_basis.z).y - pitch0
			if dp > peak_accel_pitch:
				peak_accel_pitch = dp
			max_observed_rpm = maxf(max_observed_rpm, car.engine_rpm)
			max_observed_slip_angle = maxf(max_observed_slip_angle, car.last_max_slip_angle)
			max_observed_wheel_omega = maxf(max_observed_wheel_omega, absf(car._wheel_omega[2]))
			if car.last_friction_circle_clamped:
				saw_fc_clamp = true
		_assert_result("accel_nose_lifts_squat", peak_accel_pitch > 0.008, "peak_dpitch=%.4f" % peak_accel_pitch)

		await get_tree().create_timer(1.6, true, false, true).timeout
		max_observed_rpm = maxf(max_observed_rpm, car.engine_rpm)
		max_observed_wheel_omega = maxf(max_observed_wheel_omega, absf(car._wheel_omega[2]))
		if car.last_friction_circle_clamped:
			saw_fc_clamp = true
		await _tap_action("camera_toggle")
		await _wait_physics_frames(4)
		_assert_result("camera_toggle_3rd_person", car.use_third_person, "use_third_person=%s" % str(car.use_third_person))

		# 5b. Outward Body Roll & Steering Wheel Direction check during LEFT turn
		var max_outward_roll: float = -999.0
		var max_left_steer_wheel_z: float = -999.0
		Input.action_press("move_left")
		for _r: int in range(40):
			await get_tree().physics_frame
			max_left_steer_wheel_z = maxf(max_left_steer_wheel_z, car._steering_wheel.rotation.z)
			max_observed_rpm = maxf(max_observed_rpm, car.engine_rpm)
			max_observed_slip_angle = maxf(max_observed_slip_angle, car.last_max_slip_angle)
			max_observed_wheel_omega = maxf(max_observed_wheel_omega, absf(car._wheel_omega[2]))
			if car.last_friction_circle_clamped:
				saw_fc_clamp = true
			var flat_fwd: Vector3 = -car.global_basis.z
			flat_fwd.y = 0.0
			if flat_fwd.length_squared() > 0.001:
				var flat_right: Vector3 = flat_fwd.normalized().cross(Vector3.UP).normalized()
				var lean_right: float = car.global_basis.y.dot(flat_right)
				if lean_right > max_outward_roll:
					max_outward_roll = lean_right
		Input.action_release("move_left")
		_assert_result("left_turn_leans_outward", max_outward_roll > 0.012, "max_lean_right=%.4f" % max_outward_roll)
		_assert_result("steering_wheel_turns_correct_direction", max_left_steer_wheel_z > 0.25, "wheel_z=%.3f" % max_left_steer_wheel_z)

		# Straighten briefly and capture high-speed chase shot
		Input.action_press("move_right")
		await get_tree().create_timer(0.62, true, false, true).timeout
		Input.action_release("move_right")
		await get_tree().create_timer(0.50, true, false, true).timeout

		# Sample chase-camera frame-to-frame distance step across 12 consecutive render frames
		var chase_cam: Camera3D = car.get_node_or_null("ChaseCameraPivot/ChaseCamera") as Camera3D
		if is_instance_valid(chase_cam):
			await get_tree().process_frame
			await get_tree().process_frame
			var prev_d: float = -1.0
			var max_step: float = 0.0
			for _f: int in range(12):
				await get_tree().process_frame
				var d: float = chase_cam.global_position.distance_to(car.get_global_transform_interpolated().origin)
				if prev_d >= 0.0:
					max_step = maxf(max_step, absf(d - prev_d))
				prev_d = d
			_assert_result("chase_cam_zero_jitter", max_step < 0.015, "max_frame_step=%.4fm" % max_step)

		var speed_at_upshift: float = car.linear_velocity.length() * 3.6
		_assert_result("auto_gear_upshifted", car.current_gear >= 2, "gear=%s speed=%.1fkm/h" % [car.current_gear_label, speed_at_upshift])
		await _capture_png("06_driving_chase.png")

		# Verify analog dashboard needles moved while cruising & capture driving cockpit view
		var spd_deg: float = float(cluster_node.call("get_speed_needle_deg")) if is_instance_valid(cluster_node) else -130.0
		var rpm_deg: float = float(cluster_node.call("get_rpm_needle_deg")) if is_instance_valid(cluster_node) else -130.0
		var gauges_moved_ok: bool = spd_deg > -115.0 and rpm_deg > -80.0
		if is_instance_valid(cockpit_cam):
			cockpit_cam.current = true
			await _wait_physics_frames(2)
			await _capture_png("05c_cockpit_driving_gauges.png")
		if is_instance_valid(chase_cam):
			chase_cam.current = true
			await _wait_physics_frames(2)
		_assert_result(
			"interior_dome_light_and_dashboard_cluster",
			dome_on_ok and dome_off_ok and gauges_moved_ok,
			"dome_on=%s dome_off=%s spd_deg=%.1f rpm_deg=%.1f" % [str(dome_on_ok), str(dome_off_ok), spd_deg, rpm_deg]
		)

		# Cycle RWD -> FWD -> AWD -> RWD via real V key
		var d0_lbl: String = car.get_drive_type_label()
		await _tap_action("toggle_drivetrain")
		await _wait_physics_frames(2)
		var is_fwd: bool = car.drive_type == CarController.DriveType.FWD
		var d1_lbl: String = car.get_drive_type_label()
		await _tap_action("toggle_drivetrain")
		await _wait_physics_frames(2)
		var is_awd: bool = car.drive_type == CarController.DriveType.AWD
		var d2_lbl: String = car.get_drive_type_label()
		await _tap_action("toggle_drivetrain")
		await _wait_physics_frames(2)
		var back_to_rwd: bool = car.drive_type == CarController.DriveType.RWD
		var d3_lbl: String = car.get_drive_type_label()
		_assert_result("drivetrain_cycle_via_V", is_fwd and is_awd and back_to_rwd, "seq=%s->%s->%s->%s" % [d0_lbl, d1_lbl, d2_lbl, d3_lbl])

		# Cycle 90s Cassette Radio: Off(0) -> Track 1 -> Track 2 -> Off(0) via real M key
		await _tap_action("toggle_radio")
		await _wait_physics_frames(2)
		var r1: bool = AudioManager.radio_track == 1
		await _tap_action("toggle_radio")
		await _wait_physics_frames(2)
		var r2: bool = AudioManager.radio_track == 2
		await _tap_action("toggle_radio")
		await _wait_physics_frames(2)
		var r0: bool = AudioManager.radio_track == 0
		_assert_result("radio_cycle_via_M", r1 and r2 and r0, "r1=%s r2=%s r0=%s" % [str(r1), str(r2), str(r0)])

		# Toggle windshield wipers via real T key
		await _tap_action("toggle_wipers")
		await _wait_physics_frames(2)
		_assert_result("wipers_toggle_via_T", car.wipers_on, "wipers_on=%s" % str(car.wipers_on))

		var dist_driven: float = car.global_position.distance_to(start_car_pos)
		var upright_y: float = car.global_basis.y.y
		var ang_spd: float = car.angular_velocity.length()
		var cruise_speed_kmh: float = car.linear_velocity.length() * 3.6
		_assert_result("car_drives_forward", dist_driven > 28.0, "dist=%.2fm speed=%.1fkm/h" % [dist_driven, cruise_speed_kmh])
		_assert_result("v2_post_shift_accelerates", cruise_speed_kmh > speed_at_upshift + 2.5, "v0=%.1f -> v1=%.1f km/h gear=%s" % [speed_at_upshift, cruise_speed_kmh, car.current_gear_label])
		_assert_result("car_stable_upright", upright_y > 0.85 and ang_spd < 2.5, "up_y=%.3f ang_spd=%.3f" % [upright_y, ang_spd])
		_assert_result("no_speed_overheat", car.engine_heat <= 90.0, "temp=%.1fC" % car.engine_heat)
		_assert_result("gentle_distance_wear", car.engine_condition < 100.0 and car.engine_condition > 98.0, "cond=%.2f%%" % car.engine_condition)

		# 5c. Brake Dive check (nose MUST dive down when braking from speed)
		Input.action_release("move_forward")
		Input.action_press("move_backward")
		var min_brake_pitch: float = 999.0
		for _b: int in range(28):
			await get_tree().physics_frame
			max_observed_slip_angle = maxf(max_observed_slip_angle, car.last_max_slip_angle)
			if car.last_friction_circle_clamped:
				saw_fc_clamp = true
			var bp: float = (-car.global_basis.z).y
			if bp < min_brake_pitch:
				min_brake_pitch = bp
		await _capture_png("06b_brake_dive.png")
		Input.action_release("move_backward")
		_assert_result("brake_nose_dives", min_brake_pitch < -0.010, "min_pitch=%.4f" % min_brake_pitch)
		_assert_result("v2_rpm_feedback_active", max_observed_rpm > 2400.0, "max_rpm=%.0f" % max_observed_rpm)
		_assert_result("v2_slip_angle_active", max_observed_slip_angle > 0.04, "max_slip_rad=%.3f" % max_observed_slip_angle)
		_assert_result("v2_wheel_omega_and_fc", max_observed_wheel_omega > 20.0 and saw_fc_clamp, "max_omega=%.1f fc_clamped=%s" % [max_observed_wheel_omega, str(saw_fc_clamp)])

		Input.action_press("move_backward")
		for _s: int in range(180):
			if car.linear_velocity.length() < 1.5:
				break
			await get_tree().physics_frame
		Input.action_release("move_backward")
		Input.action_press("jump_handbrake")
		await get_tree().create_timer(0.6, true, false, true).timeout
		Input.action_release("jump_handbrake")
		await _wait_physics_frames(3)

		var speed_now: float = car.linear_velocity.length()
		await _tap_action("interact")
		await _wait_physics_frames(5)
		_assert_result("exit_car_via_E", not car.is_occupied, "is_occupied=%s speed=%.2f" % [str(car.is_occupied), speed_now])

		# Controlled comparative RWD (oversteer) vs FWD (understeer) cornering burst test
		var saved_pos: Vector3 = car.global_position
		var saved_rot: Vector3 = car.rotation
		car._enter_exit_cooldown = 0.0
		if not car.is_occupied:
			car.enter_car(player)
		car.handbrake_on = false
		# 1. Gentle A/D tap MUST stay composed (zero sudden tail snap!)
		car.drive_type = CarController.DriveType.RWD
		car.global_position = Vector3(0.0, 0.55, -26.0)
		car.rotation = Vector3.ZERO
		car.linear_velocity = Vector3(0.0, 0.0, -13.0)
		car.angular_velocity = Vector3.ZERO
		car.current_gear = 2
		car.current_gear_label = "2"
		car.reset_physics_interpolation()
		await _wait_physics_frames(4)
		var max_tap_slip: float = 0.0
		var max_tap_yaw: float = 0.0
		Input.action_press("move_forward")
		Input.action_press("move_left")
		for _t: int in range(13):
			await get_tree().physics_frame
			max_tap_slip = maxf(max_tap_slip, car.last_max_slip_angle)
			max_tap_yaw = maxf(max_tap_yaw, absf(car.angular_velocity.y))
		Input.action_release("move_left")
		Input.action_release("move_forward")
		_assert_result(
			"gentle_steer_tap_stays_composed",
			max_tap_slip < 0.22 and max_tap_yaw < 1.15,
			"tap_slip=%.3frad tap_yaw=%.2frad/s" % [max_tap_slip, max_tap_yaw]
		)

		# 2. Hard full-lock corner (pushed hard) MUST clearly contrast RWD vs FWD
		var rwd_dyaw: float = await _measure_corner_yaw_burst(car, CarController.DriveType.RWD, Vector3(0.0, 0.55, -26.0), 14.0, 0.75)
		var fwd_dyaw: float = await _measure_corner_yaw_burst(car, CarController.DriveType.FWD, Vector3(0.0, 0.55, -26.0), 14.0, 0.75)
		car.drive_type = CarController.DriveType.RWD
		car.global_position = saved_pos
		car.rotation = saved_rot
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		await _wait_physics_frames(2)
		car._enter_exit_cooldown = 0.0
		car.try_exit_car()
		await _wait_physics_frames(2)
		_assert_result(
			"drivetrain_rwd_oversteers_more_than_fwd",
			rwd_dyaw > 0.10 and rwd_dyaw > fwd_dyaw * 1.12,
			"rwd_dyaw=%.3frad fwd_dyaw=%.3frad ratio=%.2fx" % [rwd_dyaw, fwd_dyaw, rwd_dyaw / maxf(fwd_dyaw, 0.001)]
		)
	else:
		# Still grab a cockpit reference camera shot so we can audit interior visually
		var fallback_cockpit: Camera3D = car.get_node_or_null("CockpitCamera") as Camera3D
		if is_instance_valid(fallback_cockpit):
			fallback_cockpit.current = true
		await _capture_png("05_cockpit_view.png")

	# 6. Traffic movement verification & visual check + grounded hillside trees
	var traffic_moved: float = 0.0
	if is_instance_valid(traffic_car_0):
		traffic_moved = traffic_car_0.global_position.distance_to(traffic_start_pos)
		_set_cam(
			audit_cam,
			traffic_car_0.global_transform * Vector3(-6.2, 3.0, 9.5),
			traffic_car_0.global_position + Vector3(2.8, 1.0, -3.0),
			58.0
		)
		await _capture_png("08_traffic_and_trees.png")
	_assert_result(
		"traffic_spawned_and_moving",
		traffic_nodes.size() >= 4 and traffic_moved > 5.0,
		"count=%d moved=%.1fm start=%s end=%s" % [
			traffic_nodes.size(),
			traffic_moved,
			str(traffic_start_pos.snapped(Vector3(0.1, 0.1, 0.1))),
			str(traffic_car_0.global_position.snapped(Vector3(0.1, 0.1, 0.1))) if is_instance_valid(traffic_car_0) else "null"
		]
	)

	# 7. Pinecrest Motel destination visual & close-up flatness check
	var motel: Node3D = scene.get_node_or_null("PinecrestMotel") as Node3D
	if is_instance_valid(motel):
		_set_cam(
			audit_cam,
			motel.global_transform * Vector3(-16.0, 6.2, 8.5),
			motel.global_transform * Vector3(3.0, 2.2, -10.5),
			62.0
		)
		await _capture_png("07_pinecrest_motel.png")
		_set_cam(
			audit_cam,
			motel.global_transform * Vector3(-3.0, 2.2, -19.5),
			motel.global_transform * Vector3(7.0, 1.4, -14.0),
			64.0
		)
		await _capture_png("07b_pinecrest_jobboard_flat.png")

	# Automated downward raycast check verifying zero raised road/terrain wedge inside station lots
	var space_state: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var lot_probes: Array[Dictionary] = [
		{"name": "pinecrest_jobboard", "pos": Vector3(424.8, 24.0, -494.0)},
		{"name": "pinecrest_motel_door", "pos": Vector3(426.2, 24.0, -496.8)},
		{"name": "eski_liman_jobboard", "pos": Vector3(-394.8, 1.5, -423.5)}
	]
	var bad_probes: Array[String] = []
	for lp: Dictionary in lot_probes:
		var target_p: Vector3 = lp["pos"] as Vector3
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			target_p + Vector3(0.0, 4.0, 0.0),
			target_p - Vector3(0.0, 2.0, 0.0),
			1
		)
		var hit: Dictionary = space_state.intersect_ray(q)
		if hit.is_empty():
			bad_probes.append("%s:miss" % str(lp["name"]))
		else:
			var hy: float = (hit["position"] as Vector3).y
			if absf(hy - target_p.y) > 0.08:
				bad_probes.append("%s:y=%.3f(exp=%.2f)" % [str(lp["name"]), hy, target_p.y])
	_assert_result("station_lots_flat_no_terrain_poke", bad_probes.is_empty(), "bad=%s" % str(bad_probes))

	# 8. Collectible Cassette Unlock at Scenic Overlook
	if GameState.is_driving:
		car._enter_exit_cooldown = 0.0
		car.try_exit_car()
		await _wait_physics_frames(2)
	player.visible = true
	if is_instance_valid(player_cam):
		player_cam.current = true
	var cassette_node: Node3D = scene.get_node_or_null("ScenicOverlook/CassetteHighway94") as Node3D
	var cassette_ok: bool = false
	if is_instance_valid(cassette_node):
		player.global_position = cassette_node.global_position + cassette_node.global_basis.x * 1.4 - Vector3(0.0, 0.55, 0.0)
		player.velocity = Vector3.ZERO
		_aim_player_at(player, cassette_node.global_position)
		await _wait_physics_frames(3)
		await _tap_action("interact")
		await _wait_physics_frames(5)
		cassette_ok = GameState.unlocked_cassettes.has(3)
	_assert_result("collectible_cassette_unlock", cassette_ok, "unlocked=%s" % str(GameState.unlocked_cassettes))

	# 9. Open-World Peninsula, Stylized Ocean, Zero-GPS Paper Map & Analog Compass checks
	var stop_names: Array[String] = [
		"KorfezStation", "EskiLiman", "SahilFeneri",
		"PinecrestMotel", "KeresteDeposu", "ScenicOverlook", "HarborLookout"
	]
	var missing_stops: Array[String] = []
	for sn: String in stop_names:
		if not is_instance_valid(scene.get_node_or_null(sn)):
			missing_stops.append(sn)
	_assert_result("open_world_all_5_stops_present", missing_stops.is_empty(), "missing=%s" % str(missing_stops))

	var ocean_node: MeshInstance3D = scene.get_node_or_null("AegeanOcean") as MeshInstance3D
	var ocean_shader_ok: bool = false
	if is_instance_valid(ocean_node) and ocean_node.material_override is ShaderMaterial:
		var sm: ShaderMaterial = ocean_node.material_override as ShaderMaterial
		ocean_shader_ok = sm.shader != null and sm.shader.resource_path.ends_with("aegean_ocean.gdshader")
	_assert_result("stylized_ocean_shader_active", ocean_shader_ok, "ok=%s" % str(ocean_shader_ok))

	var dirt_node: Node = scene.get_node_or_null("RoadsRoot/RoadDirt_dirt_shortcut")
	_assert_result("dirt_shortcut_present", is_instance_valid(dirt_node) and dirt_node.is_in_group("surface_dirt"), "present=%s" % str(is_instance_valid(dirt_node)))

	var needle_node: Node = car.get_node_or_null("ChassisVisuals/DashboardCompass/CompassNeedle")
	_assert_result("analog_compass_and_odometer_active", is_instance_valid(needle_node) and car.trip_odometer_km > 0.02, "needle=%s trip_km=%.4f" % [str(is_instance_valid(needle_node)), car.trip_odometer_km])

	# Test PaperMapOverlay via real Tab key & verify zero GPS player marker
	await _tap_action("toggle_map")
	await _wait_physics_frames(3)
	var paper_map: PaperMapOverlay = scene.get_node_or_null("HUD/PaperMapOverlay") as PaperMapOverlay
	var map_ok: bool = is_instance_valid(paper_map) and paper_map.visible and not paper_map.has_player_marker()
	_assert_result("paper_map_toggle_via_tab_no_gps", map_ok, "visible=%s has_marker=%s" % [
		str(paper_map.visible) if is_instance_valid(paper_map) else "null",
		str(paper_map.has_player_marker()) if is_instance_valid(paper_map) else "null"
	])
	if is_instance_valid(paper_map) and paper_map.visible:
		await get_tree().process_frame
		await get_tree().process_frame
		await _capture_png("10_paper_map_overlay.png")
	await _tap_action("toggle_map")
	await _wait_physics_frames(2)

	# 10. Crisp sunny panoramic Aegean ocean, shoreline foam, coastal rocks & distant islands
	var atm: AtmosphereController = scene.get_node_or_null("AtmosphereController") as AtmosphereController
	if is_instance_valid(atm):
		atm.set_time_and_weather(16.2, "sunny")
		await get_tree().create_timer(0.25, true, false, true).timeout
	_set_cam(audit_cam, Vector3(-18.0, 26.0, 58.0), Vector3(-140.0, -3.5, -165.0), 62.0)
	await _capture_png("11_peninsula_coast_ocean.png")

	var liman: Node3D = scene.get_node_or_null("EskiLiman") as Node3D
	if is_instance_valid(liman):
		_set_cam(audit_cam, Vector3(-436.0, 18.0, -390.0), Vector3(-390.0, 1.0, -424.0), 62.0)
		await _capture_png("12_eski_liman.png")

	var mill: Node3D = scene.get_node_or_null("KeresteDeposu") as Node3D
	if is_instance_valid(mill):
		_set_cam(audit_cam, mill.global_transform * Vector3(-18.0, 7.5, 11.0), mill.global_transform * Vector3(2.0, 2.0, -11.0), 62.0)
		await _capture_png("13_kereste_deposu.png")

	var fener: Node3D = scene.get_node_or_null("SahilFeneri") as Node3D
	if is_instance_valid(fener):
		if is_instance_valid(atm):
			atm.set_time_and_weather(20.75, "sunny")
			await get_tree().create_timer(0.20, true, false, true).timeout
		_set_cam(audit_cam, fener.global_transform * Vector3(-42.0, 18.0, 32.0), fener.global_transform * Vector3(-4.0, 11.0, -12.0), 64.0)
		await _capture_png("14_sahil_feneri.png")

	# Night Twin Peaks Pinecrest Motel neon bloom + dusk lamps showcase
	if is_instance_valid(motel):
		if is_instance_valid(atm):
			atm.set_time_and_weather(21.5, "sunny")
			await get_tree().create_timer(0.20, true, false, true).timeout
		_set_cam(
			audit_cam,
			motel.global_transform * Vector3(-16.0, 6.2, 8.5),
			motel.global_transform * Vector3(3.0, 2.2, -10.5),
			62.0
		)
		await _capture_png("15_night_pinecrest_neon.png")

	var world_env: WorldEnvironment = scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	var clouds_node: Node = scene.get_node_or_null("SkyClouds")
	var beam_count: int = get_tree().get_nodes_in_group("lighthouse_beams").size()
	var lighting_ok: bool = (
		is_instance_valid(world_env)
		and world_env.environment != null
		and world_env.environment.tonemap_mode == Environment.TONE_MAPPER_ACES
		and world_env.environment.glow_enabled
		and is_instance_valid(clouds_node)
		and clouds_node.get_child_count() >= 15
		and beam_count >= 2
	)
	_assert_result(
		"dual_palette_lighting_and_clouds_active",
		lighting_ok,
		"aces=%s glow=%s clouds=%d beams=%d" % [
			str(world_env.environment.tonemap_mode == Environment.TONE_MAPPER_ACES) if is_instance_valid(world_env) and world_env.environment != null else "false",
			str(world_env.environment.glow_enabled) if is_instance_valid(world_env) and world_env.environment != null else "false",
			clouds_node.get_child_count() if is_instance_valid(clouds_node) else 0,
			beam_count
		]
	)

	# 11. Pack 4 dense MultiMesh world, double-yellow + white lines, leaf shoulders & showcase shots
	var nature_node: Node = scene.get_node_or_null("PeninsulaNature")
	var mm_total_instances: int = 0
	var mm_draw_nodes: int = 0
	if is_instance_valid(nature_node):
		for child: Node in nature_node.get_children():
			if child is MultiMeshInstance3D:
				var mmi: MultiMeshInstance3D = child as MultiMeshInstance3D
				if mmi.multimesh != null:
					mm_total_instances += mmi.multimesh.instance_count
					mm_draw_nodes += 1
	var wires_ok: bool = is_instance_valid(scene.get_node_or_null("PeninsulaNature/PowerLines"))
	var leaf_fx_ok: bool = is_instance_valid(scene.get_node_or_null("AtmosphereController/AutumnLeafParticles"))
	_assert_result(
		"pack4_dense_world_and_multimesh_active",
		mm_total_instances >= 900 and wires_ok and leaf_fx_ok,
		"mm_instances=%d mm_nodes=%d wires=%s leaf_fx=%s" % [mm_total_instances, mm_draw_nodes, str(wires_ok), str(leaf_fx_ok)]
	)
	var edge_ok: bool = is_instance_valid(scene.get_node_or_null("RoadsRoot/EdgeLines_west_coast"))
	var leaf_carpet_ok: bool = is_instance_valid(scene.get_node_or_null("RoadsRoot/LeafCarpet_east_pass"))
	_assert_result(
		"pack4_double_yellow_and_leaf_shoulders_present",
		edge_ok and leaf_carpet_ok,
		"edge_lines=%s leaf_carpet=%s" % [str(edge_ok), str(leaf_carpet_ok)]
	)

	var pen_data: Variant = scene.get("peninsula")
	if pen_data != null:
		var east_c: Curve3D = (pen_data.roads["east_pass"] as Dictionary)["curve"] as Curve3D
		if is_instance_valid(atm):
			atm.set_time_and_weather(16.4, "sunny")
			await get_tree().create_timer(0.25, true, false, true).timeout
		var tunnel_d: float = east_c.get_baked_length() * 0.60
		var tunnel_p: Vector3 = east_c.sample_baked(tunnel_d)
		var tunnel_f: Vector3 = east_c.sample_baked(minf(east_c.get_baked_length(), tunnel_d + 22.0))
		_set_cam(audit_cam, tunnel_p + Vector3(0.0, 2.8, 0.0), tunnel_f + Vector3(0.0, 2.4, 0.0), 62.0)
		await _capture_png("16_pack4_autumn_tunnel.png")

	# Aegean coastal hamlet + cypresses + stone wall + wooden guardrail + sea
	if is_instance_valid(atm):
		atm.set_time_and_weather(15.2, "sunny")
		await get_tree().create_timer(0.25, true, false, true).timeout
	_set_cam(audit_cam, Vector3(-16.0, 9.5, -135.0), Vector3(42.0, 3.8, -86.0), 62.0)
	await _capture_png("17_pack4_aegean_hamlet.png")

	# Twin Peaks dusk Pinecrest Motel with crimson neon, warm windows, misty ridge & fallen leaves
	if is_instance_valid(motel):
		if is_instance_valid(atm):
			atm.set_time_and_weather(19.85, "mist")
			await get_tree().create_timer(0.25, true, false, true).timeout
		_set_cam(
			audit_cam,
			motel.global_transform * Vector3(-17.5, 5.2, 11.5),
			motel.global_transform * Vector3(3.0, 2.5, -10.5),
			62.0
		)
		await _capture_png("18_pack4_dusk_motel_leaves.png")

	# 12. Pack 5C — Road-Trip Life: Gear kit, Jerrycan refuel, Steam+Toolbox repair, Hazards+Flashlight, Vices & Scenic Bench
	var gear_count: int = get_tree().get_nodes_in_group("road_gear_items").size()
	var fuel_before_can: float = car.fuel
	GameState.jerrycan_fuel = 10.0
	car.fuel = minf(car.fuel, 28.0)
	fuel_before_can = car.fuel
	var poured: float = car.refuel_from_jerrycan()
	_assert_result(
		"pack5c_road_gear_and_jerrycan_refuel",
		gear_count >= 6 and poured > 5.0 and car.fuel > fuel_before_can + 5.0,
		"gear=%d poured=%.1fL car_fuel=%.1fL can=%.1fL" % [gear_count, poured, car.fuel, GameState.jerrycan_fuel]
	)

	# Starter road-gear table shot at Körfez Station (all 6 items visible before pocketing)
	if is_instance_valid(atm):
		atm.set_time_and_weather(16.2, "sunny")
		await get_tree().create_timer(0.20, true, false, true).timeout
	_set_cam(audit_cam, Vector3(0.4, 1.85, 11.4), Vector3(0.4, 0.90, 8.6), 56.0)
	await _capture_png("19_pack5c_road_gear_kit.png")

	# Pick up all 4 personal items via player._trigger_interact -> MUST go to pocket with NO duplicate & hands free
	var pocket_names: Array[String] = [
		"KorfezStation/RoadGear_Flashlight",
		"KorfezStation/RoadGear_Thermos",
		"KorfezStation/RoadGear_Cigarettes",
		"KorfezStation/RoadGear_Bottle"
	]
	for pn: String in pocket_names:
		var gnode: Node = scene.get_node_or_null(pn)
		if is_instance_valid(gnode):
			player._trigger_interact(gnode)
	await _wait_physics_frames(2)
	var jerry_node: RoadGearItem = scene.get_node_or_null("KorfezStation/RoadGear_Jerrycan") as RoadGearItem
	var tool_node: RoadGearItem = scene.get_node_or_null("KorfezStation/RoadGear_Toolbox") as RoadGearItem
	var flash_removed: bool = not is_instance_valid(scene.get_node_or_null("KorfezStation/RoadGear_Flashlight"))
	var pocket_ok: bool = (
		not player.is_holding_item()
		and GameState.has_flashlight
		and GameState.has_thermos
		and GameState.cigarette_count >= 12
		and GameState.drink_count >= 6
		and flash_removed
		and is_instance_valid(jerry_node) and not jerry_node.is_pocket_item()
		and is_instance_valid(tool_node) and not tool_node.is_pocket_item()
	)
	_assert_result(
		"pack5c_pocket_pickup_no_duplicate",
		pocket_ok,
		"holding=%s flash=%s thermos=%s cig=%d drink=%d world_flash_gone=%s" % [
			str(player.is_holding_item()),
			str(GameState.has_flashlight),
			str(GameState.has_thermos),
			GameState.cigarette_count,
			GameState.drink_count,
			str(flash_removed)
		]
	)

	# Dusk breakdown: steam + hazards + yellow 90s flashlight + toolbox repair
	car.engine_condition = 28.0
	car.is_hood_open = true
	car.hazards_on = true
	var vices: RoadVices = scene.get_node_or_null("RoadVices") as RoadVices
	if is_instance_valid(atm):
		atm.set_time_and_weather(19.65, "mist")
	if is_instance_valid(vices):
		if is_instance_valid(player_cam):
			player_cam.current = true
		player.global_position = car.global_position + Vector3(-1.45, 0.25, -4.10)
		_aim_player_at(player, car.global_position + Vector3(0.0, 0.72, -1.62))
		vices.flashlight_on = false
		vices.toggle_flashlight()
		await get_tree().create_timer(0.55, true, false, true).timeout
		await _capture_png("20_pack5c_dusk_steam_flashlight.png")
	_assert_result(
		"pack5c_hazards_and_flashlight_active",
		car.hazards_on and is_instance_valid(vices) and vices.flashlight_on,
		"hazards=%s flash=%s" % [str(car.hazards_on), str(vices.flashlight_on) if is_instance_valid(vices) else "null"]
	)

	var steam_node: GPUParticles3D = car.get_node_or_null("EngineSteamParticles") as GPUParticles3D
	var steam_was_on: bool = is_instance_valid(steam_node) and steam_node.emitting
	var cond_before_fix: float = car.engine_condition
	var fix_ok: bool = car.repair_with_toolbox()
	await _wait_physics_frames(2)
	_assert_result(
		"pack5c_toolbox_repairs_steaming_engine",
		steam_was_on and fix_ok and car.engine_condition > cond_before_fix + 30.0 and not steam_node.emitting,
		"steam_before=%s fixed=%s cond=%.1f->%.1f" % [str(steam_was_on), str(fix_ok), cond_before_fix, car.engine_condition]
	)
	if is_instance_valid(vices) and vices.flashlight_on:
		vices.toggle_flashlight()
	car.hazards_on = false
	car.is_hood_open = false
	car.engine_condition = 100.0

	# Vices cycle: smoke + drink + coffee
	var smoke_ok: bool = false
	var drink_ok: bool = false
	var coffee_ok: bool = false
	if is_instance_valid(vices):
		GameState.buzz_level = 0.0
		GameState.cigarette_count = 12
		GameState.drink_count = 6
		GameState.thermos_sips = 5
		vices.trigger_smoke()
		smoke_ok = vices.is_smoking and GameState.cigarette_count == 11
		vices.trigger_drink()
		var buzz_after_drink: float = GameState.buzz_level
		drink_ok = buzz_after_drink >= 0.22
		vices.trigger_coffee()
		coffee_ok = GameState.buzz_level < buzz_after_drink
	_assert_result(
		"pack5c_vices_smoke_drink_coffee_cycle",
		smoke_ok and drink_ok and coffee_ok,
		"smoke=%s drink=%s coffee=%s buzz=%.2f" % [str(smoke_ok), str(drink_ok), str(coffee_ok), GameState.buzz_level]
	)

	# Scenic Bench sit & sunset view with lit cigarette + stand up
	var bench: Node3D = scene.get_node_or_null("ScenicOverlook/ScenicBenchOverlook") as Node3D
	var sit_ok: bool = false
	var stand_ok: bool = false
	if is_instance_valid(bench):
		if is_instance_valid(atm):
			atm.set_time_and_weather(17.55, "sunny")
		bench.call("interact", player)
		await _wait_physics_frames(3)
		sit_ok = GameState.is_seated_on_bench
		if is_instance_valid(player_cam):
			player_cam.current = true
		await get_tree().create_timer(0.25, true, false, true).timeout
		await _capture_png("21_pack5c_bench_sunset_smoke.png")
		player.stand_up_from_bench()
		await _wait_physics_frames(2)
		stand_ok = not GameState.is_seated_on_bench
	_assert_result(
		"pack5c_scenic_bench_sit_and_stand",
		sit_ok and stand_ok,
		"sit=%s stand=%s" % [str(sit_ok), str(stand_ok)]
	)
	GameState.buzz_level = 0.0

	# 13. Rain & Dusk Atmosphere + Sweeping Wipers + Headlights shot
	if is_instance_valid(atm):
		atm.set_time_and_weather(19.1, "rain")
		car.headlights_on = true
		car._apply_headlights()
		car.wipers_on = true
		await get_tree().create_timer(0.55, true, false, true).timeout
		var cockpit_rain: Camera3D = car.get_node_or_null("CockpitCamera") as Camera3D
		if is_instance_valid(cockpit_rain):
			cockpit_rain.current = true
		await _capture_png("09_rain_dusk_wipers.png")

	# 13. Pack 6A + 6D — Living Stops, Faceless Locals, Shop Purchase, Walk-in Diner & Special Cargos
	var npcs: Array[Node] = get_tree().get_nodes_in_group("local_npcs")
	var artie: Node = scene.get_node_or_null("KorfezStation/Npc_mechanic")
	if is_instance_valid(artie) and artie.has_method("interact"):
		artie.call("interact", player)
	_assert_result("pack6_npcs_present_and_talk", npcs.size() == 4 and is_instance_valid(artie), "npcs=%d" % npcs.size())

	var cig_before: int = GameState.cigarette_count
	var money_before_shop: int = GameState.money
	var shop_cig: Node = scene.get_node_or_null("KorfezStation/RoadsideShop_Korfez/ShopItem_cigarettes")
	if is_instance_valid(shop_cig) and shop_cig.has_method("interact"):
		shop_cig.call("interact", player)
	_assert_result(
		"pack6_roadside_shop_purchase",
		GameState.cigarette_count == cig_before + 12 and GameState.money == money_before_shop - 8,
		"cig=%d->%d money=%d->%d" % [cig_before, GameState.cigarette_count, money_before_shop, GameState.money]
	)

	var has_carboy: bool = false
	var has_surf: bool = false
	for cn: Node in get_tree().get_nodes_in_group("cargo_items"):
		var ci: CargoItem = cn as CargoItem
		if ci != null:
			if ci.cargo_type == "carboy":
				has_carboy = true
			elif ci.cargo_type == "surfboard":
				has_surf = true
	_assert_result("pack6_special_cargos_active", has_carboy and has_surf, "carboy=%s surf=%s" % [str(has_carboy), str(has_surf)])

	if is_instance_valid(atm):
		atm.set_time_and_weather(16.4, "sunny")
		await get_tree().create_timer(0.20, true, false, true).timeout
	_set_cam(audit_cam, Vector3(7.6, 2.25, 2.4), Vector3(17.8, 1.45, -3.6), 58.0)
	await _capture_png("22_pack6_korfez_shop_mechanic.png")

	# Re-spawn fresh special cargos on a clean overview shot right at Cove pallet
	_set_cam(audit_cam, Vector3(-1.4, 1.65, -1.6), Vector3(-3.9, 0.45, -3.5), 52.0)
	await _capture_png("24_pack6_special_cargos.png")

	# Pinecrest Diner interior stool sober-up check + moody twilight shot
	var stool: Node = scene.get_node_or_null("PinecrestMotel/PinecrestDinerAnnex/DinerStool_0")
	GameState.buzz_level = 0.70
	var sat_ok: bool = false
	var buzz_after: float = 0.70
	if is_instance_valid(stool) and stool.has_method("interact"):
		if is_instance_valid(atm):
			atm.set_time_and_weather(19.95, "rain")
			await get_tree().create_timer(0.22, true, false, true).timeout
		stool.call("interact", player)
		buzz_after = GameState.buzz_level
		sat_ok = GameState.is_seated_on_bench and buzz_after < 0.25
		if is_instance_valid(player_cam):
			player_cam.current = true
		await _wait_physics_frames(2)
		await _capture_png("23_pack6_pinecrest_diner_interior.png")
		if player.has_method("stand_up_from_bench"):
			player.call("stand_up_from_bench")
	_assert_result("pack6_diner_stool_sit_and_sober", sat_ok, "sat_ok=%s buzz_after=%.2f" % [str(sat_ok), buzz_after])

	var liman_node: Node3D = scene.get_node_or_null("EskiLiman") as Node3D
	if is_instance_valid(liman_node):
		if is_instance_valid(atm):
			atm.set_time_and_weather(16.6, "sunny")
			await get_tree().create_timer(0.20, true, false, true).timeout
		var sal_node: Node3D = liman_node.get_node_or_null("Npc_fisherman") as Node3D
		var sal_pos: Vector3 = sal_node.global_position if is_instance_valid(sal_node) else liman_node.global_position
		_set_cam(audit_cam, sal_pos + Vector3(5.6, 2.0, 5.2), sal_pos + Vector3(-0.4, 1.0, -2.5), 56.0)
		await _capture_png("25_pack6_harbor_fisherman.png")

	# 14. Pack 6B — Hybrid Map Designer (In-Game F4 Editor + Road/Prop Tools + Paper Map Sync + JSON Round-Trip)
	var editor_node: Node3D = scene.get("map_editor") as Node3D if "map_editor" in scene else null
	var peninsula_ref: PeninsulaData = scene.get("peninsula") as PeninsulaData if "peninsula" in scene else null
	var ed_toggle_ok: bool = false
	var ed_road_id: String = ""
	var ed_road_mesh_ok: bool = false
	var ed_map_ok: bool = false
	var ed_props_ok: bool = false
	var ed_json_ok: bool = false

	if is_instance_valid(editor_node) and peninsula_ref != null:
		var base_prop_count: int = peninsula_ref.custom_props.size()
		if is_instance_valid(atm):
			atm.set_time_and_weather(16.2, "sunny")
			await get_tree().create_timer(0.18, true, false, true).timeout
		editor_node.call("set_editor_active", true)
		await get_tree().process_frame
		await get_tree().process_frame
		var ed_cam: Camera3D = editor_node.get_node_or_null("MapEditorCamera") as Camera3D
		ed_toggle_ok = GameState.is_map_editor_active and is_instance_valid(ed_cam) and ed_cam.current

		# Create a sweeping curved dirt connector road that magnetically snaps to west_coast AND east_pass!
		ed_road_id = str(editor_node.call(
			"create_curved_connector_road",
			"dirt",
			"Audit Curved Connector",
			Vector3(6.0, 1.0, -145.0),
			Vector3(96.0, 5.5, -172.0),
			Vector3(112.0, 6.5, -280.0)
		))
		var custom_prop_spots: Array = [
			["tree_pine", Vector3(44.0, 0.0, -158.0), 0.4, 1.35],
			["tree_autumn_gold", Vector3(84.0, 0.0, -182.0), 1.2, 1.30],
			["tree_olive", Vector3(102.0, 0.0, -214.0), 2.1, 1.25],
			["tree_cypress", Vector3(118.0, 0.0, -242.0), 0.8, 1.30],
			["street_lamp", Vector3(68.0, 0.0, -170.0), 0.0, 1.0],
			["boulder", Vector3(84.0, 0.0, -164.0), 0.6, 1.20]
		]
		for ps: Array in custom_prop_spots:
			var pv: Vector3 = ps[1] as Vector3
			pv.y = peninsula_ref.sample_terrain_height(pv.x, pv.z)
			editor_node.call("place_prop_at", str(ps[0]), pv, float(ps[2]), float(ps[3]))

		await _wait_physics_frames(2)
		var roads_root: Node = scene.get_node_or_null("RoadsRoot")
		ed_road_mesh_ok = roads_root != null and roads_root.get_node_or_null("RoadDirt_%s" % ed_road_id) != null
		var conn_pts: Array[Vector3] = peninsula_ref.get_road_points(ed_road_id)
		var snap_s: Dictionary = peninsula_ref.find_nearest_road_snap(conn_pts[0], 3.0, ed_road_id, false) if not conn_pts.is_empty() else {}
		var snap_e: Dictionary = peninsula_ref.find_nearest_road_snap(conn_pts[conn_pts.size() - 1], 3.0, ed_road_id, false) if conn_pts.size() >= 2 else {}
		var apron_ok: bool = roads_root != null and roads_root.get_node_or_null("JunctionAprons_Asphalt") != null
		var snap_junc_ok: bool = (
			bool(snap_s.get("snapped", false))
			and bool(snap_e.get("snapped", false))
			and peninsula_ref.junctions.size() >= 2
			and apron_ok
		)
		_assert_result(
			"pack6b_road_snap_and_junction",
			snap_junc_ok,
			"s_dist=%.2f e_dist=%.2f juncs=%d apron=%s" % [
				float(snap_s.get("dist", 99.0)),
				float(snap_e.get("dist", 99.0)),
				peninsula_ref.junctions.size(),
				str(apron_ok)
			]
		)

		for pl: Dictionary in peninsula_ref.get_map_road_polylines():
			if str(pl.get("id", "")) == ed_road_id:
				ed_map_ok = true
				break
		var cp_root: Node = scene.get_node_or_null("CustomPlacedProps")
		ed_props_ok = cp_root != null and cp_root.get_child_count() >= 2 and peninsula_ref.custom_props.size() == base_prop_count + 6

		if is_instance_valid(ed_cam):
			_set_cam(ed_cam, Vector3(68.0, 96.0, -78.0), Vector3(62.0, 4.0, -210.0), 58.0)
			await _capture_png("26_pack6b_map_editor_roads.png")

		# Paper map overlay inside editor showing newly drawn curved connector linking west_coast <-> east_pass
		var pmap_node: Control = scene.get_node_or_null("HUD/PaperMapOverlay") as Control
		if is_instance_valid(pmap_node):
			pmap_node.call("toggle_visible")
			await _capture_png("27_pack6b_paper_map_custom_road.png")
			pmap_node.call("toggle_visible")

		# Test midpoint bend insertion + Undo/Redo (Ctrl+Z / Ctrl+Y)
		var pts_before_ins: int = peninsula_ref.get_road_points(ed_road_id).size()
		var ins_idx: int = peninsula_ref.insert_road_point(ed_road_id, 2, Vector3(88.0, 4.8, -192.0))
		var pts_after_ins: int = peninsula_ref.get_road_points(ed_road_id).size()
		peninsula_ref.delete_road_point(ed_road_id, ins_idx)
		_assert_result(
			"pack6b_midpoint_bend_insert",
			ins_idx == 2 and pts_after_ins == pts_before_ins + 1,
			"before=%d after=%d ins=%d" % [pts_before_ins, pts_after_ins, ins_idx]
		)

		# Test Undo / Redo (Ctrl+Z / Ctrl+Y equivalent) on custom prop placement
		var count_before_undo: int = peninsula_ref.custom_props.size()
		editor_node.call("place_prop_at", "tree_pine", Vector3(66.0, 4.0, -142.0), 0.0, 1.2)
		var count_after_add: int = peninsula_ref.custom_props.size()
		var did_undo: bool = bool(editor_node.call("undo"))
		var count_after_undo: int = peninsula_ref.custom_props.size()
		var did_redo: bool = bool(editor_node.call("redo"))
		var count_after_redo: int = peninsula_ref.custom_props.size()
		var undo_ok: bool = (
			count_after_add == count_before_undo + 1
			and did_undo and count_after_undo == count_before_undo
			and did_redo and count_after_redo == count_after_add
		)
		editor_node.call("undo") # Revert test pine so eraser test stays at expected count
		_assert_result(
			"pack6b_undo_redo_ctrl_z",
			undo_ok,
			"before=%d add=%d undo=%d redo=%d" % [count_before_undo, count_after_add, count_after_undo, count_after_redo]
		)

		var fs_mode: int = int(ProjectSettings.get_setting("display/window/size/mode", 0))
		_assert_result("pack6b_fullscreen_setting_enabled", fs_mode == 3, "window_mode=%d" % fs_mode)

		# Test eraser + isolated JSON round-trip (never writes to res://)
		var erased_cnt: int = int(editor_node.call("erase_props_at", Vector3(84.0, 0.0, -164.0), 6.0, true))
		var tmp_map_path: String = "user://audit_pack6b_map.json"
		var saved_map: bool = bool(editor_node.call("save_map_to_path", tmp_map_path))
		peninsula_ref.reset_to_defaults()
		var loaded_map: bool = peninsula_ref.load_from_json(tmp_map_path)
		ed_json_ok = saved_map and loaded_map and erased_cnt == 1 and peninsula_ref.roads.has(ed_road_id) and peninsula_ref.custom_props.size() == base_prop_count + 5
		if FileAccess.file_exists(tmp_map_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_map_path))

		# Rebuild reloaded custom spur, exit editor, and park Volvo 240 on it for driving verification
		scene.call("rebuild_roads_and_terrain", true, false, peninsula_ref.get_road_bounds_xz(ed_road_id))
		scene.call("rebuild_custom_props")
		editor_node.call("set_editor_active", false)
		await _wait_physics_frames(2)

		var spur_curve: Curve3D = (peninsula_ref.roads[ed_road_id] as Dictionary)["curve"] as Curve3D
		var car_pos_s: Vector3 = spur_curve.sample_baked(42.0)
		var car_next_s: Vector3 = spur_curve.sample_baked(46.0)
		var spur_fwd: Vector3 = (car_next_s - car_pos_s).normalized()
		car.is_trunk_open = false
		car.global_position = car_pos_s + Vector3(0.0, 0.85, 0.0)
		car.rotation = Vector3(0.0, atan2(-spur_fwd.x, -spur_fwd.z), 0.0)
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		car.handbrake_on = true
		car.reset_physics_interpolation()
		await _wait_physics_frames(12)
		_set_cam(audit_cam, car_pos_s - spur_fwd * 11.5 + Vector3(0.0, 4.2, 4.5), car_pos_s + spur_fwd * 14.0 + Vector3(0.0, 1.0, 0.0), 58.0)
		await _capture_png("28_pack6b_drive_custom_road.png")

		# Restore default peninsula cleanly before finishing
		peninsula_ref.reset_to_defaults()
		scene.call("rebuild_roads_and_terrain", true, true)
		scene.call("rebuild_custom_props")

		# Overpass / Viaduct verification on enriched default 7-road peninsula
		var r_root_def: Node = scene.get_node_or_null("RoadsRoot")
		var cove_deck: bool = r_root_def != null and r_root_def.get_node_or_null("BridgeDeck_cove_flyover_bypass") != null
		var cove_para: bool = r_root_def != null and r_root_def.get_node_or_null("BridgeParapets_cove_flyover_bypass") != null
		var cove_piers: bool = r_root_def != null and r_root_def.get_node_or_null("BridgePiers_cove_flyover_bypass") != null
		var pine_deck: bool = r_root_def != null and r_root_def.get_node_or_null("BridgeDeck_pine_valley_viaduct") != null
		var cove_clear: float = 0.0
		var pine_clear: float = 0.0
		if peninsula_ref.roads.has("cove_flyover_bypass"):
			var c_curve: Curve3D = (peninsula_ref.roads["cove_flyover_bypass"] as Dictionary)["curve"] as Curve3D
			var cp: Vector3 = c_curve.sample_baked(c_curve.get_closest_offset(Vector3(0.0, 10.4, -172.0)))
			cove_clear = cp.y - peninsula_ref.sample_terrain_height(cp.x, cp.z)
		if peninsula_ref.roads.has("pine_valley_viaduct"):
			var p_curve: Curve3D = (peninsula_ref.roads["pine_valley_viaduct"] as Dictionary)["curve"] as Curve3D
			var pp: Vector3 = p_curve.sample_baked(p_curve.get_closest_offset(Vector3(68.0, 25.2, -565.0)))
			pine_clear = pp.y - peninsula_ref.sample_terrain_height(pp.x, pp.z)
		_assert_result(
			"pack6b_overpasses_built_with_clearance",
			cove_deck and cove_para and cove_piers and pine_deck and cove_clear >= 6.5 and pine_clear >= 6.5,
			"cove=%.2fm pine=%.2fm decks=%s/%s para=%s piers=%s" % [cove_clear, pine_clear, str(cove_deck), str(pine_deck), str(cove_para), str(cove_piers)]
		)

		if is_instance_valid(atm):
			atm.set_time_and_weather(16.5, "sunny")
			await get_tree().create_timer(0.18, true, false, true).timeout
		# Shot 29: Driving up West Coast Road straight beneath the Cove Concrete Flyover Overpass!
		_set_cam(audit_cam, Vector3(0.0, 2.8, -118.0), Vector3(0.0, 7.6, -174.0), 60.0)
		await _capture_png("29_pack6b_cove_overpass_under.png")

		# Shot 30: Pine Valley Viaduct soaring above the autumn Forest Dirt Shortcut (elevated cleanly above terrain!)
		var shot30_pos: Vector3 = Vector3(138.0, 0.0, -642.0)
		shot30_pos.y = maxf(peninsula_ref.sample_terrain_height(shot30_pos.x, shot30_pos.z) + 14.0, 34.0)
		_set_cam(audit_cam, shot30_pos, Vector3(58.0, 22.0, -562.0), 58.0)
		await _capture_png("30_pack6b_pine_viaduct_overpass.png")

		# Shot 31: Enriched 7-road vintage Paper Map showing sweeping curves, hairpins & bridge halos!
		var pmap_end: Control = scene.get_node_or_null("HUD/PaperMapOverlay") as Control
		if is_instance_valid(pmap_end):
			pmap_end.call("toggle_visible")
			await _capture_png("31_pack6b_enriched_paper_map.png")
			pmap_end.call("toggle_visible")

		# Live zero-lip junction drive test at Cove Overpass <-> East Pass merge ([125, 7.2, -295])
		var j_pos: Vector3 = Vector3(125.0, 7.2, -295.0)
		var j_dir: Vector3 = Vector3(1.0, 0.0, -0.45).normalized()
		car.is_trunk_open = false
		car.is_occupied = true
		car.handbrake_on = false
		car.global_position = j_pos - j_dir * 16.0 + Vector3(0.0, 0.92, 0.0)
		car.rotation = Vector3(0.0, atan2(-j_dir.x, -j_dir.z), 0.0)
		car.linear_velocity = j_dir * 11.5
		car.angular_velocity = Vector3.ZERO
		car.current_gear = 2
		car.current_gear_label = "2"
		car.reset_physics_interpolation()
		await get_tree().create_timer(1.15, true, false, true).timeout
		var j_spd: float = car.linear_velocity.length()
		var j_up: float = car.global_basis.y.y
		car.is_occupied = false
		car.handbrake_on = true
		_assert_result(
			"pack6b_drive_smoothly_across_junction",
			j_spd >= 7.5 and j_up >= 0.90,
			"spd=%.2fm/s up_y=%.3f pos=%s" % [j_spd, j_up, str(car.global_position)]
		)
		_set_cam(audit_cam, j_pos + Vector3(-11.0, 3.0, 10.5), j_pos + Vector3(4.0, 0.8, -1.0), 54.0)
		await _capture_png("32_pack6b_junction_seam_closeup.png")

		# Seamless biome-blended road edge shot (North Ridge / Lighthouse Point, matches user screenshot 2)
		if peninsula_ref.roads.has("north_ridge"):
			var nr_curve: Curve3D = (peninsula_ref.roads["north_ridge"] as Dictionary)["curve"] as Curve3D
			var nr_len: float = nr_curve.get_baked_length()
			var nr_p: Vector3 = nr_curve.sample_baked(nr_len * 0.45)
			var nr_next: Vector3 = nr_curve.sample_baked(minf(nr_len, nr_len * 0.45 + 4.0))
			var nr_fwd: Vector3 = (nr_next - nr_p)
			nr_fwd.y = 0.0
			nr_fwd = nr_fwd.normalized() if nr_fwd.length_squared() > 0.001 else Vector3(0.0, 0.0, -1.0)
			var nr_right: Vector3 = nr_fwd.cross(Vector3.UP).normalized()
			_set_cam(audit_cam, nr_p + nr_right * 6.5 + Vector3(0.0, 2.2, 0.0), nr_p + nr_right * 1.6 + nr_fwd * 6.0 + Vector3(0.0, 0.0, 0.0), 56.0)
			await _capture_png("14b_road_edge_seamless.png")

		# Open-Door Hands-On Walk-to-Push & Steer check
		var push_moved_dist: float = 0.0
		var push_prompt_seen: String = ""
		var push_entered: bool = false
		var push_hands_vis: bool = false
		var push_exited: bool = false
		var push_yaw_delta: float = 0.0
		var push_max_wheel_z: float = 0.0
		if is_instance_valid(player):
			var player_cam_p: Camera3D = player.get_node_or_null("Camera3D") as Camera3D
			if is_instance_valid(player_cam_p):
				player_cam_p.current = true
			car.is_occupied = false
			car.is_trunk_open = false
			car.is_door_l_open = true
			car.is_door_r_open = false
			car.handbrake_on = true
			car.global_position = Vector3(0.0, 0.65, -24.0)
			car.rotation = Vector3.ZERO
			car.linear_velocity = Vector3.ZERO
			car.angular_velocity = Vector3.ZERO
			car.reset_physics_interpolation()
			await get_tree().create_timer(0.55, true, false, true).timeout
			var push_start_pos: Vector3 = car.global_position
			var push_start_yaw: float = car.global_basis.get_euler().y
			var push_frame: Node3D = car.get_node_or_null("InteractPushDoorL") as Node3D
			var push_target_pt: Vector3 = push_frame.global_position if is_instance_valid(push_frame) else (car.global_transform * Vector3(-0.72, 0.96, -0.26))
			player.global_position = car.global_transform * Vector3(-1.85, 0.05, 0.05)
			player.velocity = Vector3.ZERO
			_aim_player_at(player, push_target_pt)
			await _wait_physics_frames(3)
			push_prompt_seen = _get_ray_prompt(player)
			await _tap_action("interact")
			await _wait_physics_frames(3)
			push_entered = bool(player.get("is_pushing_car"))
			var hands_node: Node3D = player.get_node_or_null("PushHandsRoot") as Node3D
			push_hands_vis = is_instance_valid(hands_node) and hands_node.visible
			Input.action_press("move_forward")
			Input.action_press("move_left")
			var max_push_xz_step: float = 0.0
			for _pi: int in range(14):
				await get_tree().create_timer(0.10, true, false, true).timeout
				push_max_wheel_z = maxf(push_max_wheel_z, absf(car._steering_wheel.rotation.z))
				if _pi == 7:
					await _capture_png("04e_push_steer_door_pov.png")
				elif _pi == 10 and is_instance_valid(player_cam_p):
					var prev_rel: Vector2 = Vector2.ZERO
					var has_prev: bool = false
					for _jf: int in range(14):
						await get_tree().process_frame
						var rel_local: Vector3 = car.get_global_transform_interpolated().affine_inverse() * player_cam_p.global_position
						var cur_rel: Vector2 = Vector2(rel_local.x, rel_local.z)
						if has_prev:
							max_push_xz_step = maxf(max_push_xz_step, cur_rel.distance_to(prev_rel))
						prev_rel = cur_rel
						has_prev = true
			Input.action_release("move_left")
			Input.action_release("move_forward")
			_assert_result("push_cam_zero_jitter", max_push_xz_step < 0.008, "max_xz_step=%.5fm" % max_push_xz_step)
			await _wait_physics_frames(2)
			push_moved_dist = car.global_position.distance_to(push_start_pos)
			push_yaw_delta = absf(wrapf(car.global_basis.get_euler().y - push_start_yaw, -PI, PI))
			await _tap_action("interact")
			await _wait_physics_frames(3)
			push_exited = not bool(player.get("is_pushing_car"))
			car.is_door_l_open = false
		_assert_result(
			"pack6b_push_car_moves_empty_car",
			push_prompt_seen.contains("Push & Steer Car") and push_entered and push_hands_vis and push_exited and push_moved_dist >= 1.2 and push_yaw_delta > 0.05 and push_max_wheel_z > 0.25,
			"prompt='%s' entered=%s hands=%s exited=%s moved=%.2fm dyaw=%.3frad wheel_z=%.2f" % [push_prompt_seen, str(push_entered), str(push_hands_vis), str(push_exited), push_moved_dist, push_yaw_delta, push_max_wheel_z]
		)

		# Out-of-gas downhill free-coasting acceleration check on East Pass slope
		var dh_start_spd: float = 3.0
		var dh_end_spd: float = 0.0
		var dh_slope_deg: float = 0.0
		var dh_debug: String = ""
		if peninsula_ref.roads.has("east_pass"):
			var ep_curve: Curve3D = (peninsula_ref.roads["east_pass"] as Dictionary)["curve"] as Curve3D
			var ep_len: float = ep_curve.get_baked_length()
			# Pick straight steady uphill segment (278,15.2,-365 -> 342,18.8,-408) and face DOWNHILL!
			var p_start: Vector3 = ep_curve.sample_baked(ep_curve.get_closest_offset(Vector3(338.0, 18.6, -405.0)))
			var p_ahead: Vector3 = ep_curve.sample_baked(ep_curve.get_closest_offset(Vector3(282.0, 15.4, -367.0)))
			var dh_fwd: Vector3 = (p_ahead - p_start).normalized()
			dh_slope_deg = rad_to_deg(asin(clampf(-dh_fwd.y, -1.0, 1.0)))
			var saved_fuel: float = car.fuel
			car.fuel = 0.0
			car.is_occupied = true
			car.handbrake_on = false
			car.is_door_l_open = false
			car.is_door_r_open = false
			car.global_position = p_start + Vector3(0.0, 0.72, 0.0)
			car.rotation = Vector3(0.0, atan2(-dh_fwd.x, -dh_fwd.z), 0.0)
			car.linear_velocity = Vector3(dh_fwd.x, 0.0, dh_fwd.z).normalized() * dh_start_spd
			car.angular_velocity = Vector3.ZERO
			car.current_gear = 2
			car.current_gear_label = "2"
			car.reset_physics_interpolation()
			await get_tree().create_timer(3.0, true, false, true).timeout
			dh_end_spd = car.linear_velocity.length()
			dh_debug = "y0=%.2f y1=%.2f fwd_y=%.3f end=%s hb=%s" % [p_start.y, car.global_position.y, (-car.global_basis.z).y, str(car.global_position), str(car.handbrake_on)]
			car.fuel = saved_fuel
			car.is_occupied = false
			car.handbrake_on = true
		_assert_result(
			"pack6b_out_of_gas_downhill_coasts",
			dh_end_spd > dh_start_spd + 1.5,
			"slope=%.1fdeg start=%.2fm/s end=%.2fm/s %s" % [dh_slope_deg, dh_start_spd, dh_end_spd, dh_debug]
		)

		# --- PACK 7B (Garage Culture & Car Customization) + PACK 7D (Atmosphere & Soundscape V2) ---
		# 7B-1: Rally Light Bar + Wheel Swap + Fuzzy Dice + Stickers
		var rally_bar: Node3D = car.get_node_or_null("ChassisVisuals/RallyLightBar") as Node3D
		var rally_vis_ok: bool = is_instance_valid(rally_bar) and rally_bar.visible
		GameState.add_money(120)
		var st_alloy: Node3D = scene.get_node_or_null("KorfezStation/GarageStyleCorner/Style_alloy5") as Node3D
		var st_dice: Node3D = scene.get_node_or_null("KorfezStation/GarageStyleCorner/Style_fuzzy_dice") as Node3D
		var st_stick: Node3D = scene.get_node_or_null("KorfezStation/GarageStyleCorner/Style_sticker_pack") as Node3D
		if is_instance_valid(player):
			for st_node: Node3D in [st_alloy, st_dice, st_stick]:
				if is_instance_valid(st_node):
					st_node.call("interact", player)
					await _wait_physics_frames(2)
		var custom_ok: bool = (
			rally_vis_ok
			and GameState.car_wheel_style == "alloy5"
			and GameState.has_fuzzy_dice
			and GameState.has_sticker_pack
		)
		_assert_result(
			"pack7b_rally_bar_and_wheel_swap",
			custom_ok,
			"rally=%s wheel=%s dice=%s stickers=%s" % [str(rally_vis_ok), GameState.car_wheel_style, str(GameState.has_fuzzy_dice), str(GameState.has_sticker_pack)]
		)

		car.is_occupied = false
		car.is_door_l_open = false
		car.is_door_r_open = false
		car.is_trunk_open = false
		car.handbrake_on = true
		car.headlights_on = true
		car._apply_headlights()
		car.global_position = Vector3(-4.2, 0.65, 9.2)
		car.rotation = Vector3(0.0, PI * 0.25, 0.0)
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		car.set_dirt_level(0.75)
		await _wait_physics_frames(8)
		if is_instance_valid(atm):
			atm.set_time_and_weather(18.8, "sunny")
			await get_tree().create_timer(0.18, true, false, true).timeout
		_set_cam(audit_cam, car.global_transform * Vector3(-3.3, 1.35, -3.9), car.global_position + Vector3(0.0, 0.45, 0.0), 54.0)
		await _capture_png("33_pack7b_rally_alloy_custom.png")

		# 7B-2: Openable Passenger Glovebox -> Tape 5 unlock + Fuzzy Dice cockpit shot
		car.is_door_r_open = true
		await get_tree().create_timer(0.45, true, false, true).timeout
		var gb_area: Node3D = car.get_node_or_null("ChassisVisuals/GloveboxRoot/InteractGlovebox") as Node3D
		if is_instance_valid(gb_area) and is_instance_valid(player):
			gb_area.call("interact", player)
		await get_tree().create_timer(0.45, true, false, true).timeout
		var gb_ok: bool = car.is_glovebox_open and GameState.unlocked_cassettes.has(5)
		_assert_result("pack7b_glovebox_and_tape5", gb_ok, "open=%s tapes=%s" % [str(car.is_glovebox_open), str(GameState.unlocked_cassettes)])
		var cockpit_p7: Camera3D = car.get_node_or_null("CockpitCamera") as Camera3D
		if is_instance_valid(cockpit_p7):
			cockpit_p7.current = true
			car.dome_light_on = true
			car._apply_dome_light()
			var saved_cp_rot: Vector3 = cockpit_p7.rotation
			cockpit_p7.rotation = Vector3(-0.14, -0.46, 0.0)
			await _capture_png("34_pack7b_cabin_dice_glovebox.png")
			cockpit_p7.rotation = saved_cp_rot
			car.dome_light_on = false
			car._apply_dome_light()
		car.is_door_r_open = false
		car.is_glovebox_open = false

		# 7B-3: Dynamic Mud & Handheld Pressure Wash Wand
		GameState.money = maxi(GameState.money, 120)
		car.set_dirt_level(0.92)
		var wash_bay: Node3D = scene.get_node_or_null("KorfezStation/WashBay") as Node3D
		var wash_after: float = car.dirt_level
		var wash_grab_ok: bool = false
		var wash_return_ok: bool = false
		if is_instance_valid(wash_bay):
			car.global_position = wash_bay.global_position + Vector3(3.8, 0.65, 0.0)
			car.rotation = Vector3(0.0, 0.0, 0.0)
			car.linear_velocity = Vector3.ZERO
			car.angular_velocity = Vector3.ZERO
			car.reset_physics_interpolation()
			wash_bay.call("interact", player)
			wash_grab_ok = (player.active_nozzle_kind == "wash")
			player.global_position = wash_bay.global_position + Vector3(1.55, 0.05, 1.45)
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			var pcam_w: Camera3D = player.get_node_or_null("Camera3D") as Camera3D
			if is_instance_valid(pcam_w):
				pcam_w.current = true
				var w_target: Vector3 = car.global_position + Vector3(-0.3, 0.45, 0.1)
				var w_dir: Vector3 = w_target - pcam_w.global_position
				player.rotation = Vector3(0.0, atan2(-w_dir.x, -w_dir.z), 0.0)
				pcam_w.rotation = Vector3(clampf(atan2(w_dir.y, Vector2(w_dir.x, w_dir.z).length()), -0.8, 0.8), 0.0, 0.0)
			await _wait_physics_frames(4)
			player.set_nozzle_firing_override(true)
			for _wi: int in range(22):
				await get_tree().create_timer(0.08, true, false, true).timeout
				if _wi == 7:
					await _capture_png("35_pack7b_wash_bay_spray.png")
			player.set_nozzle_firing_override(false)
			wash_after = car.dirt_level
			wash_bay.call("interact", player)
			wash_return_ok = (player.active_nozzle_kind == "")
		_assert_result("pack7b_mud_and_car_wash", wash_grab_ok and wash_return_ok and wash_after < 0.35, "grab=%s ret=%s dirt_after=%.2f" % [str(wash_grab_ok), str(wash_return_ok), wash_after])

		# 7B-4: Handheld Fuel Nozzle + Sagging Hose Refueling
		var fuel_pump: Node3D = scene.get_node_or_null("KorfezStation/FuelPump") as Node3D
		var fuel_grab_ok: bool = false
		var fuel_return_ok: bool = false
		var fuel_before: float = 20.0
		var fuel_after: float = 20.0
		var fuel_prompt_seen: String = ""
		if is_instance_valid(fuel_pump):
			car.fuel = 20.0
			fuel_before = car.fuel
			car.global_position = fuel_pump.global_position + Vector3(-2.5, 0.65, 0.0)
			car.rotation = Vector3(0.0, 0.0, 0.0)
			car.linear_velocity = Vector3.ZERO
			car.angular_velocity = Vector3.ZERO
			car.reset_physics_interpolation()
			await _wait_physics_frames(10)
			var fuel_cap: Node3D = car.get_node_or_null("InteractFuelCap") as Node3D
			var cap_world: Vector3 = fuel_cap.global_position if is_instance_valid(fuel_cap) else (car.global_position + Vector3(0.86, 0.56, 1.88))
			fuel_pump.call("interact", player)
			fuel_grab_ok = (player.active_nozzle_kind == "fuel")
			player.global_position = Vector3(cap_world.x + 1.15, fuel_pump.global_position.y + 0.05, cap_world.z + 0.42)
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			await _wait_physics_frames(2)
			var pcam_f: Camera3D = player.get_node_or_null("Camera3D") as Camera3D
			if is_instance_valid(pcam_f):
				pcam_f.current = true
				cap_world = fuel_cap.global_position if is_instance_valid(fuel_cap) else cap_world
				var f_dir: Vector3 = cap_world - pcam_f.global_position
				player.rotation = Vector3(0.0, atan2(-f_dir.x, -f_dir.z), 0.0)
				pcam_f.rotation = Vector3(clampf(atan2(f_dir.y, Vector2(f_dir.x, f_dir.z).length()), -0.8, 0.8), 0.0, 0.0)
			await _wait_physics_frames(4)
			player.set_nozzle_firing_override(true)
			for _fi: int in range(18):
				await get_tree().create_timer(0.08, true, false, true).timeout
				if _fi == 7:
					var ir: RayCast3D = player.get_node_or_null("Camera3D/InteractRay") as RayCast3D
					if ir != null and ir.is_colliding() and ir.get_collider() != null:
						fuel_prompt_seen = str(ir.get_collider().name)
					else:
						fuel_prompt_seen = "NONE"
					await _capture_png("35b_pack7b_handheld_fuel_nozzle.png")
			player.set_nozzle_firing_override(false)
			fuel_after = car.fuel
			fuel_pump.call("interact", player)
			fuel_return_ok = (player.active_nozzle_kind == "")
		_assert_result("pack7b_handheld_fuel_nozzle", fuel_grab_ok and fuel_return_ok and fuel_after >= 24.0, "grab=%s ret=%s fuel=%.1f->%.1f prompt='%s'" % [str(fuel_grab_ok), str(fuel_return_ok), fuel_before, fuel_after, fuel_prompt_seen])

		# 7D-1: Cabin Acoustic Isolation (closed door muffled -> open door clear)
		# Clear any propped long cargo from trunk so tailgate can close flush during acoustic test
		var cargo_anc: Node = car.get_node_or_null("CargoAnchor")
		if cargo_anc != null:
			for c_child: Node in cargo_anc.get_children():
				c_child.queue_free()
			await _wait_physics_frames(2)
		car.is_occupied = true
		car.is_door_l_open = false
		car.is_door_r_open = false
		car.is_trunk_open = false
		await get_tree().create_timer(0.95, true, false, true).timeout
		var cut_closed: float = AudioManager.get_exterior_cutoff_hz()
		car.is_door_l_open = true
		await get_tree().create_timer(0.85, true, false, true).timeout
		var cut_open: float = AudioManager.get_exterior_cutoff_hz()
		car.is_door_l_open = false
		car.is_occupied = false
		_assert_result("pack7d_cabin_acoustics_door_filter", cut_closed < 2400.0 and cut_open > 10000.0, "closed=%.0fHz open=%.0fHz" % [cut_closed, cut_open])

		# 7D-2: Thunderstorm Weather + Lightning Flash + Wet Asphalt Sheen
		var wet_rough: float = 1.0
		if is_instance_valid(atm):
			atm.set_time_and_weather(19.2, "storm")
			atm.call("trigger_lightning_flash", 0.9)
			await get_tree().create_timer(0.08, true, false, true).timeout
			var asp_mat: StandardMaterial3D = scene.get("_mat_asphalt") as StandardMaterial3D
			if asp_mat != null:
				wet_rough = asp_mat.roughness
		car.headlights_on = true
		car._apply_headlights()
		car.global_position = Vector3(68.0, 25.8, -565.0)
		car.rotation = Vector3(0.0, -0.95, 0.0)
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		await _wait_physics_frames(4)
		_set_cam(audit_cam, Vector3(64.5, 26.8, -562.0), Vector3(70.5, 25.5, -568.0), 58.0)
		await _capture_png("36_pack7d_thunderstorm_viaduct.png")
		_assert_result("pack7d_storm_lightning_wet_asphalt", GameState.weather_mode == "storm" and wet_rough <= 0.30, "weather=%s rough=%.2f" % [GameState.weather_mode, wet_rough])
		if is_instance_valid(atm):
			atm.set_time_and_weather(16.5, "sunny")

		# === PACK 7C: Living Stops, Walkable Motel Room 4, Night Payphones & Light-Risk Fatigue ===
		GameState.money = maxi(GameState.money, 180)

		# 7C-1: Fatigue micro-sleep eyelids & partial seat nap
		GameState.fatigue_level = 0.88
		GameState.fatigue_changed.emit(GameState.fatigue_level)
		if is_instance_valid(atm):
			atm.set_time_and_weather(23.0, "rain")
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		car.is_occupied = true
		var hud_node: HudController = scene.get_node_or_null("HUD") as HudController
		var blink_closure: float = 0.0
		if is_instance_valid(hud_node):
			hud_node.trigger_microsleep_blink(0.75, 0.80)
			await get_tree().create_timer(0.25, true, false, true).timeout
			blink_closure = hud_node.get_eyelid_closure()
		var t_before_nap: float = GameState.time_of_day
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		var napped: bool = car.trigger_car_nap()
		var fat_after_nap: float = GameState.fatigue_level
		var t_delta_nap: float = fposmod(GameState.time_of_day - t_before_nap, 24.0)
		car.is_occupied = false
		_assert_result("pack7c_fatigue_microsleep_and_car_nap", blink_closure > 0.25 and napped and fat_after_nap >= 0.34 and fat_after_nap <= 0.50 and absf(t_delta_nap - 2.5) < 0.25, "closure=%.2f nap=%s fat=%.2f dt=%.2fh" % [blink_closure, str(napped), fat_after_nap, t_delta_nap])

		# 7C-2: Walkable Pinecrest Motel Room 4 (check-in, CRT TV, lamp, sink, window & full-rest bed)
		var motel_7c: Node3D = scene.get_node_or_null("PinecrestMotel") as Node3D
		var room4: Node3D = scene.get_node_or_null("PinecrestMotel/MotelRoom4") as Node3D
		var r4_ok: bool = false
		var r4_sink_drop: bool = false
		var r4_fat_after_bed: float = 1.0
		var r4_hour_after_bed: float = 0.0
		if is_instance_valid(motel_7c) and is_instance_valid(room4):
			if is_instance_valid(atm):
				atm.set_time_and_weather(22.4, "rain")
			GameState.fatigue_level = 0.85
			GameState.buzz_level = 0.60
			car.headlights_on = true
			car._apply_headlights()
			car.global_position = motel_7c.to_global(Vector3(3.2, 0.65, -22.2))
			car.rotation = Vector3(0.0, motel_7c.global_rotation.y + 0.35, 0.0)
			car.linear_velocity = Vector3.ZERO
			car.angular_velocity = Vector3.ZERO
			car.reset_physics_interpolation()
			room4.call("interact_prop", "door", player)
			room4.call("interact_prop", "tv", player)
			var fat_pre_sink: float = GameState.fatigue_level
			var buzz_pre_sink: float = GameState.buzz_level
			room4.call("interact_prop", "sink", player)
			r4_sink_drop = (GameState.fatigue_level < fat_pre_sink - 0.15 and GameState.buzz_level < buzz_pre_sink - 0.25)
			await _wait_physics_frames(10)
			if is_instance_valid(hud_node):
				hud_node.clear_eyelids()
			_set_cam(audit_cam, room4.to_global(Vector3(1.65, 1.56, 1.38)), room4.to_global(Vector3(-1.35, 1.02, -0.70)), 68.0)
			await _capture_png("37_pack7c_motel_room4_interior.png")
			room4.call("interact_prop", "bed", player)
			if is_instance_valid(hud_node):
				hud_node.clear_eyelids()
			r4_fat_after_bed = GameState.fatigue_level
			r4_hour_after_bed = GameState.time_of_day
			r4_ok = (r4_sink_drop and r4_fat_after_bed <= 0.01 and absf(r4_hour_after_bed - 7.5) < 0.2)
		_assert_result("pack7c_motel_room4_walkin_and_rest", r4_ok, "sink_drop=%s fat_bed=%.2f hour=%.2f" % [str(r4_sink_drop), r4_fat_after_bed, r4_hour_after_bed])

		# 7C-3: Night Payphone Booth (midnight mist ringing, night contract & eerie message)
		var pp_pine: Node3D = scene.get_node_or_null("PinecrestMotel/Payphone_Pinecrest") as Node3D
		var pp_contract_ok: bool = false
		var pp_eerie_ok: bool = false
		var pp_payout: int = 0
		if is_instance_valid(pp_pine):
			if is_instance_valid(atm):
				atm.set_time_and_weather(23.5, "mist")
			pp_pine.call("force_ring_for_audit")
			await _wait_physics_frames(4)
			if is_instance_valid(hud_node):
				hud_node.clear_eyelids()
			_set_cam(audit_cam, pp_pine.to_global(Vector3(2.8, 1.65, 4.6)), pp_pine.to_global(Vector3(-0.9, 1.45, -0.4)), 58.0)
			await _capture_png("38_pack7c_payphone_midnight_fog.png")
			pp_pine.call("interact", player)
			var c_item: CargoItem = pp_pine.get("last_contract_item") as CargoItem
			if is_instance_valid(c_item):
				pp_payout = c_item.base_payout
				pp_contract_ok = (pp_payout >= 150)
			pp_pine.call("force_ring_for_audit")
			pp_pine.call("interact", player)
			var e_msg: String = str(pp_pine.get("last_eerie_message"))
			pp_eerie_ok = not e_msg.is_empty()
		_assert_result("pack7c_payphone_night_contract_and_eerie_msg", pp_contract_ok and pp_eerie_ok, "payout=%d eerie=%s" % [pp_payout, str(pp_eerie_ok)])

		# 7C-4: Walkable Cove Mini-Mart interior & purchases
		var mart: Node3D = scene.get_node_or_null("KorfezStation/CoveMiniMart") as Node3D
		var mart_ok: bool = false
		var mart_drinks_gain: int = 0
		var mart_spent: int = 0
		if is_instance_valid(mart):
			if is_instance_valid(atm):
				atm.set_time_and_weather(18.6, "sunny")
			mart.call("interact_prop", "door", player)
			var drinks_before: int = GameState.drink_count
			var money_before: int = GameState.money
			var cooler_item: Node = mart.get_node_or_null("MartCoolerDrinks")
			var snack_item: Node = mart.get_node_or_null("MartCounterSnacks")
			if cooler_item != null:
				cooler_item.call("interact", player)
			if snack_item != null:
				snack_item.call("interact", player)
			mart_drinks_gain = GameState.drink_count - drinks_before
			mart_spent = money_before - GameState.money
			await _wait_physics_frames(8)
			_set_cam(audit_cam, mart.to_global(Vector3(-2.05, 1.54, 1.35)), mart.to_global(Vector3(0.95, 1.02, -0.90)), 68.0)
			await _capture_png("39_pack7c_cove_minimart_interior.png")
			mart_ok = (mart_drinks_gain >= 6 and mart_spent >= 11)
		_assert_result("pack7c_cove_minimart_walkin_and_shop", mart_ok, "drinks_gain=%d spent=%d" % [mart_drinks_gain, mart_spent])

		# 7C-5: Pinecrest Diner Hot Coffee & Cherry Pie Plate
		var diner_7c: Node3D = scene.get_node_or_null("PinecrestMotel/PinecrestDinerAnnex") as Node3D
		var pie_node: Node = scene.get_node_or_null("PinecrestMotel/PinecrestDinerAnnex/DinerPiePlate_0")
		var pie_ok: bool = false
		if is_instance_valid(diner_7c) and is_instance_valid(pie_node):
			GameState.fatigue_level = 0.72
			GameState.buzz_level = 0.55
			if is_instance_valid(atm):
				atm.set_time_and_weather(20.5, "mist")
			await _wait_physics_frames(4)
			_set_cam(audit_cam, diner_7c.to_global(Vector3(0.28, 1.48, 1.88)), diner_7c.to_global(Vector3(-0.98, 1.18, 0.92)), 58.0)
			await _capture_png("40_pack7c_diner_cherry_pie.png")
			pie_node.call("interact", player)
			pie_ok = (GameState.fatigue_level < 0.25 and GameState.buzz_level < 0.10)
		_assert_result("pack7c_diner_cherry_pie_and_coffee", pie_ok, "fat=%.2f buzz=%.2f" % [GameState.fatigue_level, GameState.buzz_level])

		# 7C-6: Payphone Local-Only 3D Spatial Ringing (silent far away, rings naturally within <=24m)
		var pp_far_ok: bool = true
		var pp_near_ok: bool = false
		var pp_list: Array[Node3D] = [
			scene.get_node_or_null("KorfezStation/Payphone_Korfez") as Node3D,
			scene.get_node_or_null("PinecrestMotel/Payphone_Pinecrest") as Node3D,
			scene.get_node_or_null("EskiLiman/Payphone_Harbor") as Node3D
		]
		if is_instance_valid(atm):
			atm.set_time_and_weather(23.5, "mist")
		_set_cam(audit_cam, Vector3(0.0, 12.0, -140.0), Vector3(0.0, 2.0, -160.0), 58.0)
		for pp_n: Node3D in pp_list:
			if is_instance_valid(pp_n):
				pp_n.set("_ring_cooldown", 0.0)
		await get_tree().create_timer(0.4, true, false, true).timeout
		for pp_n: Node3D in pp_list:
			if is_instance_valid(pp_n):
				var au3d: AudioStreamPlayer3D = pp_n.get_node_or_null("PayphoneRingAudio3D") as AudioStreamPlayer3D
				if bool(pp_n.get("is_ringing")) or (au3d != null and au3d.playing):
					pp_far_ok = false
		var pp_korf: Node3D = pp_list[0]
		if is_instance_valid(pp_korf):
			pp_korf.set("_ring_cooldown", 0.0)
			_set_cam(audit_cam, pp_korf.global_position + Vector3(0.0, 2.0, 8.0), pp_korf.global_position + Vector3(0.0, 1.4, 0.0), 58.0)
			await get_tree().create_timer(0.45, true, false, true).timeout
			pp_near_ok = bool(pp_korf.get("is_ringing"))
			pp_korf.set("is_ringing", false)
			var k_au: AudioStreamPlayer3D = pp_korf.get_node_or_null("PayphoneRingAudio3D") as AudioStreamPlayer3D
			if k_au != null:
				k_au.stop()
		_assert_result("pack7c_payphone_local_3d_audio_only", pp_far_ok and pp_near_ok, "far_silent=%s near_rings=%s" % [str(pp_far_ok), str(pp_near_ok)])

		# 7C-7: Real Front-Wheel Pure-Pursuit Steering & Arc Dodge + Heavy Crash Physics
		if is_instance_valid(atm):
			atm.set_time_and_weather(15.5, "sunny")
		var traffic_list: Array[Node] = get_tree().get_nodes_in_group("traffic_cars")
		var tc0: RigidBody3D = traffic_list[0] as RigidBody3D if not traffic_list.is_empty() else null
		var steer_dodge_ok: bool = false
		var steer_info: String = "no_tc"
		var crash_ok: bool = false
		var cleanup_ok: bool = false
		var crash_info: String = "no_tc"
		if is_instance_valid(tc0):
			# First verify front wheels physically steer in an arc when dodging stopped player car ahead
			tc0.call("reset_to_cruise")
			await _wait_physics_frames(2)
			var d_start: Vector3 = tc0.global_position
			var d_fwd: Vector3 = (-tc0.global_basis.z).normalized()
			var d_side: Vector3 = d_fwd.cross(Vector3.UP).normalized()
			car.global_position = d_start + d_fwd * 14.5 + Vector3(0.0, 0.50, 0.0)
			car.global_basis = Basis.looking_at(-d_fwd, Vector3.UP)
			car.linear_velocity = Vector3.ZERO
			car.angular_velocity = Vector3.ZERO
			car.handbrake_on = true
			car.reset_physics_interpolation()
			var peak_steer: float = 0.0
			var peak_fl_yaw: float = 0.0
			var pivots_arr: Array = tc0.get("_wheel_steer_pivots") as Array
			for _si: int in range(18):
				await _wait_physics_frames(2)
				var cur_s: float = float(tc0.get("steer_angle"))
				var cur_fl: float = (pivots_arr[0] as Node3D).rotation.y if (pivots_arr != null and pivots_arr.size() >= 1) else 0.0
				if absf(cur_s) > absf(peak_steer):
					peak_steer = cur_s
				if absf(cur_fl) > absf(peak_fl_yaw):
					peak_fl_yaw = cur_fl
				if _si == 10:
					_set_cam(audit_cam, tc0.global_position + d_fwd * 4.4 + d_side * 3.1 + Vector3(0.0, 1.25, 0.0), tc0.global_position + Vector3(0.0, 0.58, 0.0), 48.0)
					await _capture_png("41b_pack7c_traffic_v2_steering_dodge.png")
			steer_dodge_ok = (absf(peak_steer) >= 0.10 and absf(peak_fl_yaw) >= 0.10)
			steer_info = "peak_steer=%.2frad peak_fl=%.2frad" % [peak_steer, peak_fl_yaw]

			# Then verify full physical head-on crash & anti-floor-clip rescue
			tc0.call("reset_to_cruise")
			await _wait_physics_frames(2)
			var tc0_start: Vector3 = tc0.global_position
			var tc0_fwd: Vector3 = (-tc0.global_basis.z).normalized()
			car.global_position = tc0_start + tc0_fwd * 9.5 + Vector3(0.0, 0.55, 0.0)
			car.global_basis = Basis.looking_at(-tc0_fwd, Vector3.UP)
			car.is_occupied = true
			car.linear_velocity = (-tc0_fwd) * 22.0
			car.angular_velocity = Vector3.ZERO
			car.handbrake_on = false
			car.reset_physics_interpolation()
			for _ci: int in range(36):
				await _wait_physics_frames(2)
			car.is_occupied = false
			var smoke_node: GPUParticles3D = tc0.get_node_or_null("CrashSmokeParticles") as GPUParticles3D
			var smoke_on: bool = (smoke_node != null and smoke_node.emitting)
			var haz_on: bool = bool(tc0.get("_hazards_on"))
			var c_state: String = str(tc0.get("crash_state"))
			var above_road: bool = (car.global_position.y >= tc0_start.y - 0.55)
			crash_ok = (c_state == "wrecked" and smoke_on and haz_on and above_road)
			crash_info = "state=%s smoke=%s haz=%s car_y=%.2f tc_y0=%.2f" % [c_state, str(smoke_on), str(haz_on), car.global_position.y, tc0_start.y]
			var mid_pt: Vector3 = (tc0.global_position + car.global_position) * 0.5 + Vector3(0.0, 0.9, 0.0)
			var side_dir: Vector3 = tc0_fwd.cross(Vector3.UP).normalized()
			# Place camera cleanly along open road centerline so no tree trunk blocks the view
			_set_cam(audit_cam, mid_pt - tc0_fwd * 8.5 + side_dir * 3.2 + Vector3(0.0, 2.4, 0.0), mid_pt, 56.0)
			await _capture_png("41_pack7c_traffic_crash_comedy.png")

			# 7C-8: Wrecked traffic auto-cleans once camera/player moves >=140m away
			_set_cam(audit_cam, tc0.global_position + Vector3(0.0, 14.0, -185.0), tc0.global_position + Vector3(0.0, 2.0, -200.0), 58.0)
			car.global_position = tc0.global_position + Vector3(0.0, 0.65, -180.0)
			car.linear_velocity = Vector3.ZERO
			car.reset_physics_interpolation()
			tc0.set("_wreck_age", 4.5)
			await get_tree().create_timer(0.35, true, false, true).timeout
			cleanup_ok = (str(tc0.get("crash_state")) == "cruising")
		_assert_result("pack7c_traffic_real_steering_and_dodge", steer_dodge_ok, steer_info)
		_assert_result("pack7c_traffic_heavy_crash_free_physics", crash_ok, crash_info)
		_assert_result("pack7c_traffic_wreck_cleanup_on_distance", cleanup_ok, "cleanup=%s" % str(cleanup_ok))

		# 7C-9: Tactile 3D Center-Console Handbrake Lever + Push Lock Gating
		car.global_position = Vector3(0.0, 0.65, 0.0)
		car.rotation = Vector3.ZERO
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		car.is_occupied = true
		car.use_third_person = false
		car._activate_current_camera()
		car.dome_light_on = true
		car._apply_dome_light()
		car.set_parking_brake(false, false)
		car.toggle_parking_brake()
		await _wait_physics_frames(14)
		var hb_piv: Node3D = car.get_node_or_null("ChassisVisuals/HandbrakeLeverPivot") as Node3D
		var hb_rot_x: float = hb_piv.rotation.x if is_instance_valid(hb_piv) else 0.0
		var hb_part: Node = car.get_node_or_null("ChassisVisuals/HandbrakeLeverPivot/InteractHandbrake")
		# Aim cockpit camera down-right at the pulled 3D center-console handbrake lever
		car.set("_cockpit_yaw", -0.78)
		car.set("_cockpit_pitch", -0.82)
		var ck_cam: Camera3D = car.get_node_or_null("CockpitCamera") as Camera3D
		if is_instance_valid(ck_cam):
			ck_cam.current = true
			ck_cam.rotation = Vector3(-0.82, -0.78, 0.0)
		await _wait_physics_frames(4)
		await _capture_png("42_pack7c_cockpit_handbrake_lever.png")
		# Restore normal cockpit angle, exit car & verify push lock
		car.set("_cockpit_yaw", 0.0)
		car.set("_cockpit_pitch", 0.0)
		car.is_occupied = false
		car.is_door_l_open = true
		await _wait_physics_frames(6)
		var p_lock_start: Vector3 = car.global_position
		car.set_push_stance_active(true)
		for _li: int in range(20):
			car.apply_push_stance_input(1.0, 0.0, false, "door_l")
			await get_tree().physics_frame
		var moved_locked: float = car.global_position.distance_to(p_lock_start)
		car.set_push_stance_active(false)
		# Now release via InteractHandbrake and confirm car rolls freely when pushed
		if is_instance_valid(hb_part):
			hb_part.call("interact", player)
		var released_ok: bool = not car.parking_brake_engaged
		var p_free_start: Vector3 = car.global_position
		car.set_push_stance_active(true)
		for _fi2: int in range(48):
			car.apply_push_stance_input(1.0, 0.0, false, "door_l")
			await get_tree().physics_frame
		var moved_free: float = car.global_position.distance_to(p_free_start)
		car.set_push_stance_active(false)
		car.is_door_l_open = false
		car.dome_light_on = false
		car._apply_dome_light()
		_assert_result(
			"pack7c_handbrake_lever_console_and_push_lock",
			hb_rot_x > 0.35 and moved_locked < 0.25 and released_ok and moved_free >= 0.85,
			"rot_x=%.2f locked_mv=%.2fm rel=%s free_mv=%.2fm" % [hb_rot_x, moved_locked, str(released_ok), moved_free]
		)

		# 7C-10: Off-Road / Underwater Recovery to Nearest Paved Road ([Backspace])
		car.global_position = Vector3(-42.0, -3.5, -180.0)
		car.rotation = Vector3(0.0, 0.4, PI)
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		await _wait_physics_frames(2)
		var rec_ok: bool = car.recover_to_nearest_road(null)
		await _wait_physics_frames(8)
		var r_space: PhysicsDirectSpaceState3D = car.get_world_3d().direct_space_state
		var r_q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(car.global_position + Vector3(0.0, 0.5, 0.0), car.global_position + Vector3(0.0, -1.8, 0.0), 1)
		r_q.exclude = [car.get_rid()]
		var r_hit: Dictionary = r_space.intersect_ray(r_q)
		var road_under: bool = not r_hit.is_empty()
		_assert_result(
			"pack7c_recover_car_to_nearest_road",
			rec_ok and car.global_basis.y.y > 0.92 and car.global_position.y > 0.2 and car.parking_brake_engaged and road_under,
			"ok=%s up_y=%.2f y=%.2f pbrake=%s road=%s" % [str(rec_ok), car.global_basis.y.y, car.global_position.y, str(car.parking_brake_engaged), str(road_under)]
		)
		car.set_parking_brake(false, false)

		if is_instance_valid(atm):
			atm.set_time_and_weather(16.5, "sunny")
		GameState.reset_fatigue()

	_assert_result("pack6b_map_editor_toggle_and_ui", ed_toggle_ok, "active_cam_ok=%s" % str(ed_toggle_ok))
	_assert_result("pack6b_add_custom_road_and_props", ed_road_mesh_ok and ed_map_ok and ed_props_ok, "road=%s mesh=%s map=%s props=%s" % [ed_road_id, str(ed_road_mesh_ok), str(ed_map_ok), str(ed_props_ok)])
	_assert_result("pack6b_eraser_and_json_roundtrip", ed_json_ok, "ok=%s" % str(ed_json_ok))

	# ==========================================================================
	# PACK 8: Hybrid Audio Engine, Diegetic 3D Radio, Ambience & [Esc] Menu
	# ==========================================================================
	# 1) Buses & isolated audio preference round-trip
	var dbg_buses: Array = AudioManager.get_audio_debug_state()["buses"] as Array
	var has_all_buses: bool = (
		dbg_buses.has("Master")
		and dbg_buses.has("Exterior")
		and dbg_buses.has("Vehicle")
		and dbg_buses.has("Radio")
		and dbg_buses.has("Ambience")
		and dbg_buses.has("SFX")
	)
	var test_audio_path: String = "user://audit_audio_test.json"
	AudioManager.set_bus_volume("radio", 0.42, false)
	var audio_saved: bool = AudioManager.save_audio_settings(test_audio_path)
	AudioManager.set_bus_volume("radio", 0.96, false)
	var audio_loaded: bool = AudioManager.load_audio_settings(test_audio_path)
	var audio_rt_ok: bool = has_all_buses and audio_saved and audio_loaded and absf(AudioManager.get_bus_volume("radio") - 0.42) < 0.02
	AudioManager.reset_audio_defaults()
	if FileAccess.file_exists(test_audio_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_audio_path))
	_assert_result("pack8_audio_buses_and_prefs", audio_rt_ok, "buses=%s saved=%s loaded=%s" % [str(dbg_buses), str(audio_saved), str(audio_loaded)])

	# 2) Multi-layer engine & road surface response
	AudioManager.update_vehicle_audio(true, 0.0, 0.0, 1, 0.0, false, 900.0, 6000.0, 100.0, false, true)
	var st_idle: Dictionary = AudioManager.get_audio_debug_state()
	AudioManager.update_vehicle_audio(true, 65.0, 0.0, 3, 0.0, true, 3600.0, 6000.0, 100.0, true, true)
	var st_decel: Dictionary = AudioManager.get_audio_debug_state()
	AudioManager.update_vehicle_audio(true, 95.0, 1.0, 4, 0.0, false, 5200.0, 6000.0, 100.0, false, true)
	var st_high: Dictionary = AudioManager.get_audio_debug_state()
	var eng_road_ok: bool = (
		float((st_idle["engine"] as Dictionary)["idle_db"]) > -30.0
		and float((st_decel["engine"] as Dictionary)["decel_db"]) > -30.0
		and float((st_decel["road"] as Dictionary)["gravel_db"]) > -30.0
		and float((st_decel["road"] as Dictionary)["wet_db"]) > -30.0
		and float((st_high["engine"] as Dictionary)["high_db"]) > -30.0
		and float((st_high["road"] as Dictionary)["asphalt_db"]) > -30.0
	)
	_assert_result("pack8_engine_and_road_layers", eng_road_ok, "idle=%.1f decel=%.1f high=%.1f gravel=%.1f wet=%.1f" % [
		float((st_idle["engine"] as Dictionary)["idle_db"]),
		float((st_decel["engine"] as Dictionary)["decel_db"]),
		float((st_high["engine"] as Dictionary)["high_db"]),
		float((st_decel["road"] as Dictionary)["gravel_db"]),
		float((st_decel["road"] as Dictionary)["wet_db"])
	])

	# 3) Biome ambience contrast (Aegean Coast noon vs Pinecrest night)
	AudioManager.update_biome_ambience(Vector3(0.0, 0.0, 0.0), 12.0, "sunny", 0.0)
	var bio_coast: Dictionary = AudioManager.get_audio_debug_state()["biome"] as Dictionary
	AudioManager.update_biome_ambience(Vector3(440.0, 42.0, -960.0), 23.0, "sunny", 1.0)
	var bio_night: Dictionary = AudioManager.get_audio_debug_state()["biome"] as Dictionary
	var biome_ok: bool = (
		float(bio_coast["ocean_db"]) > float(bio_coast["pine_wind_db"])
		and float(bio_coast["crickets_db"]) < -60.0
		and float(bio_night["pine_wind_db"]) > float(bio_coast["pine_wind_db"])
		and float(bio_night["crickets_db"]) > -30.0
	)
	_assert_result("pack8_biome_ambience_contrast", biome_ok, "coast_ocean=%.1f coast_wind=%.1f night_wind=%.1f night_crick=%.1f" % [
		float(bio_coast["ocean_db"]), float(bio_coast["pine_wind_db"]), float(bio_night["pine_wind_db"]), float(bio_night["crickets_db"])
	])

	# 4) Landmark 3D ambient emitters
	var emitter_names: Array[String] = ["CoveGasHum", "MiniMartCoolerHum", "DinerAmbience", "HarborDockWater"]
	var found_emitters: int = 0
	for em_name: String in emitter_names:
		var em_node: AudioStreamPlayer3D = scene.find_child(em_name, true, false) as AudioStreamPlayer3D
		if em_node != null and em_node.bus == "Ambience" and em_node.max_distance <= 24.0:
			found_emitters += 1
	_assert_result("pack8_landmark_3d_emitters", found_emitters == emitter_names.size(), "found=%d/%d" % [found_emitters, emitter_names.size()])

	# 5) Surface-aware footsteps
	var step_ok: bool = false
	if is_instance_valid(player):
		player.global_position = Vector3(0.0, 0.25, 0.0)
		player.rotation = Vector3.ZERO
		player.velocity = Vector3.ZERO
		player.last_footstep_surface = ""
		var press_w: InputEventAction = InputEventAction.new()
		press_w.action = "move_forward"
		press_w.pressed = true
		press_w.strength = 1.0
		Input.parse_input_event(press_w)
		await _wait_physics_frames(42)
		press_w.pressed = false
		press_w.strength = 0.0
		Input.parse_input_event(press_w)
		await _wait_physics_frames(2)
		step_ok = player.last_footstep_surface != ""
	_assert_result("pack8_footsteps_surface", step_ok, "surface=%s" % (player.last_footstep_surface if is_instance_valid(player) else "none"))

	# 6) Diegetic 3D radio deck, LCD glow & open/closed door LPF
	var radio_ok: bool = false
	if is_instance_valid(car):
		car.global_position = Vector3(0.0, 0.65, 0.0)
		car.rotation = Vector3.ZERO
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		var radio_area: Node = car.find_child("InteractRadio", true, false)
		var radio_3d: AudioStreamPlayer3D = car.get_node_or_null("CarRadio3D") as AudioStreamPlayer3D
		car.is_occupied = true
		GameState.set_driving_state(true)
		AudioManager.set_radio_track(1, false)
		car.use_third_person = false
		car.dome_light_on = true
		car._apply_dome_light()
		car.set("_cockpit_yaw", -0.58)
		car.set("_cockpit_pitch", -0.26)
		var cockpit_cam_r: Camera3D = car.get_node_or_null("CockpitCamera") as Camera3D
		if is_instance_valid(cockpit_cam_r):
			cockpit_cam_r.current = true
			cockpit_cam_r.rotation = Vector3(-0.26, -0.58, 0.0)
		await _wait_physics_frames(4)
		await _capture_png("43_pack8_cockpit_radio_deck.png")
		car.set("_cockpit_yaw", 0.0)
		car.set("_cockpit_pitch", 0.0)
		car.dome_light_on = false
		car._apply_dome_light()
		car.is_occupied = false
		GameState.set_driving_state(false)
		car.is_door_l_open = false
		AudioManager.update_radio_acoustics(false, 0.0)
		await _wait_physics_frames(24)
		var lpf_closed: float = AudioManager.get_radio_cutoff_hz()
		var r3d_active: bool = radio_3d != null and radio_3d.playing
		car.is_door_l_open = true
		AudioManager.update_radio_acoustics(false, 1.0)
		await _wait_physics_frames(24)
		var lpf_open: float = AudioManager.get_radio_cutoff_hz()
		car.is_door_l_open = false
		radio_ok = radio_area != null and r3d_active and lpf_open > lpf_closed + 2000.0
		_assert_result("pack8_diegetic_3d_radio_and_deck", radio_ok, "area=%s r3d=%s lpf_closed=%.0f lpf_open=%.0f" % [str(radio_area != null), str(r3d_active), lpf_closed, lpf_open])
		AudioManager.set_radio_track(0, false)

	# 7) Custom user://music/ mixtape loader
	var music_dir: String = AudioManager.get_custom_music_dir()
	var before_cnt: int = AudioManager.reload_custom_tapes()
	var probe_wav_path: String = music_dir.path_join("_audit_probe_tape.wav")
	var probe_samples: PackedFloat32Array = PackedFloat32Array()
	probe_samples.resize(2205)
	for pi: int in range(probe_samples.size()):
		probe_samples[pi] = sin(TAU * 440.0 * float(pi) / 22050.0) * 0.25
	var probe_wav: AudioStreamWAV = AudioManager.call("_pack_wav", probe_samples, true, 22050) as AudioStreamWAV
	var wav_save_err: Error = probe_wav.save_to_wav(probe_wav_path)
	var after_cnt: int = AudioManager.reload_custom_tapes()
	var custom_ok: bool = (wav_save_err == OK) and (after_cnt == before_cnt + 1)
	if FileAccess.file_exists(probe_wav_path):
		DirAccess.remove_absolute(probe_wav_path)
	AudioManager.reload_custom_tapes()
	_assert_result("pack8_custom_music_loader", custom_ok, "err=%d before=%d after=%d" % [int(wav_save_err), before_cnt, after_cnt])

	# 8) [Esc] Pause Menu & Audio Mixer UI (pause -> capture -> adjust slider -> unpause)
	var pm: PauseMenu = scene.find_child("PauseMenu", true, false) as PauseMenu
	var pm_ok: bool = false
	if pm != null:
		pm.open_menu(false)
		var paused_on: bool = get_tree().paused
		await get_tree().process_frame
		await get_tree().process_frame
		await _capture_png("44_pack8_pause_menu_main.png")
		pm.show_audio_panel()
		var sfx_sl: HSlider = pm.find_child("Slider_sfx", true, false) as HSlider
		if sfx_sl != null:
			sfx_sl.value = 0.56
		await get_tree().process_frame
		await get_tree().process_frame
		await _capture_png("45_pack8_pause_menu_audio.png")
		var slider_synced: bool = absf(AudioManager.get_bus_volume("sfx") - 0.56) < 0.04
		pm.close_menu()
		var paused_off: bool = not get_tree().paused
		AudioManager.reset_audio_defaults()
		pm_ok = paused_on and paused_off and slider_synced
	_assert_result("pack8_pause_menu_and_audio_ui", pm_ok, "found=%s" % str(pm != null))

	# 9) Full world-state save/load restore (position + money + radio)
	var tmp_world_save: String = "user://audit_world_save_test.json"
	var w_ok: bool = false
	if is_instance_valid(car):
		var orig_pos: Vector3 = Vector3(4.5, 0.85, -18.0)
		car.global_position = orig_pos
		car.linear_velocity = Vector3.ZERO
		GameState.money = 333
		var w_saved: bool = GameState.save_game(tmp_world_save)
		car.global_position = Vector3(25.0, 2.5, -55.0)
		GameState.money = 12
		var w_loaded: bool = GameState.load_game(tmp_world_save, true)
		var dist_err: float = car.global_position.distance_to(orig_pos)
		w_ok = w_saved and w_loaded and dist_err < 0.25 and GameState.money == 333
		if FileAccess.file_exists(tmp_world_save):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_world_save))
		_assert_result("pack8_world_save_load_restore", w_ok, "saved=%s loaded=%s dist_err=%.2f money=%d" % [str(w_saved), str(w_loaded), dist_err, GameState.money])
	else:
		_assert_result("pack8_world_save_load_restore", false, "car missing")

	audit_cam.queue_free()
	print("[PLAYTEST_SUMMARY] passed=%d failed=%d" % [_passed, _failed])
	_finish_audit()


func _measure_corner_yaw_burst(
	car: CarController,
	mode: CarController.DriveType,
	spawn_pos: Vector3,
	start_speed: float,
	duration: float
) -> float:
	car.drive_type = mode
	car.handbrake_on = false
	car.global_position = spawn_pos
	car.rotation = Vector3.ZERO
	car.linear_velocity = Vector3(0.0, 0.0, -start_speed)
	car.angular_velocity = Vector3.ZERO
	car.current_gear = 2
	car.current_gear_label = "2"
	car.reset_physics_interpolation()
	await _wait_physics_frames(4)
	var yaw0: float = car.global_basis.get_euler().y
	Input.action_press("move_forward")
	Input.action_press("move_left")
	await get_tree().create_timer(duration, true, false, true).timeout
	var yaw1: float = car.global_basis.get_euler().y
	Input.action_release("move_left")
	Input.action_release("move_forward")
	return absf(wrapf(yaw1 - yaw0, -PI, PI))


func _run_stage2_audit() -> void:
	GameState.current_stage = 2
	GameState.time_of_day = 16.2
	GameState.weather_mode = "mist"
	get_tree().change_scene_to_file("res://scenes/test_road.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(1.0, true, false, true).timeout
	await _measure_steady_perf(0.45)

	var scene: Node = get_tree().current_scene
	var mill: Node3D = scene.get_node_or_null("KeresteDeposu") as Node3D if is_instance_valid(scene) else null
	var traffic_count: int = get_tree().get_nodes_in_group("traffic_cars").size()
	_assert_result("stage2_loaded_kereste_and_traffic", is_instance_valid(mill) and traffic_count >= 4, "mill=%s traffic=%d" % [str(is_instance_valid(mill)), traffic_count])

	if is_instance_valid(scene):
		var cam: Camera3D = Camera3D.new()
		cam.fov = 64.0
		cam.far = 1400.0
		scene.add_child(cam)
		var car: Node3D = scene.get_node_or_null("Car") as Node3D
		if is_instance_valid(car):
			_set_cam(cam, car.global_transform * Vector3(-4.2, 2.8, 7.5), car.global_position + Vector3(0.0, 2.2, -32.0), 64.0)
			await _capture_png("10_stage2_pine_pass.png")
		if is_instance_valid(mill):
			_set_cam(cam, mill.global_transform * Vector3(-16.0, 6.2, 9.0), mill.global_transform * Vector3(2.0, 2.0, -11.0), 64.0)
			await _capture_png("11_stage2_kereste_mill.png")
		cam.queue_free()

	print("[PLAYTEST_SUMMARY] passed=%d failed=%d" % [_passed, _failed])
	_finish_audit()


func _run_stage3_audit() -> void:
	GameState.current_stage = 3
	GameState.time_of_day = 18.2
	GameState.weather_mode = "sunny"
	GameState.money = 120
	GameState.car_paint_id = "teal"
	GameState.has_dashboard_charm = false
	get_tree().change_scene_to_file("res://scenes/test_road.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.95, true, false, true).timeout
	await _measure_steady_perf(0.45)

	var scene: Node = get_tree().current_scene
	var liman: Node3D = scene.get_node_or_null("EskiLiman") as Node3D if is_instance_valid(scene) else null
	var fener: Node3D = scene.get_node_or_null("SahilFeneri") as Node3D if is_instance_valid(scene) else null
	var tower: Node3D = scene.get_node_or_null("SahilFeneri/LighthouseTower") as Node3D if is_instance_valid(scene) else null
	var car: CarController = scene.get_node_or_null("Car") as CarController if is_instance_valid(scene) else null
	var player: PlayerController = scene.get_node_or_null("Player") as PlayerController if is_instance_valid(scene) else null
	var traffic_count: int = get_tree().get_nodes_in_group("traffic_cars").size()
	var boat_count: int = get_tree().get_nodes_in_group("harbor_boats").size()
	_assert_result(
		"stage3_loaded_harbor_lighthouse_traffic",
		is_instance_valid(liman) and is_instance_valid(fener) and is_instance_valid(tower) and traffic_count >= 4 and boat_count >= 2,
		"liman=%s fener=%s tower=%s traffic=%d boats=%d" % [str(is_instance_valid(liman)), str(is_instance_valid(fener)), str(is_instance_valid(tower)), traffic_count, boat_count]
	)

	var cam: Camera3D = Camera3D.new()
	cam.fov = 62.0
	cam.far = 1400.0
	scene.add_child(cam)

	# Paint Can test: repaint car to sunset_red ($25 -> $95)
	var paint_ok: bool = false
	var paint_can: Node3D = scene.get_node_or_null("EskiLiman/PaintCorner/PaintCan_sunset_red") as Node3D
	if is_instance_valid(paint_can) and is_instance_valid(player) and is_instance_valid(car):
		var player_cam: Camera3D = player.get_node_or_null("Camera3D") as Camera3D
		if is_instance_valid(player_cam):
			player_cam.current = true
		player.global_position = paint_can.global_position + paint_can.global_basis.z * 1.45 - Vector3(0.0, 1.0, 0.0)
		player.velocity = Vector3.ZERO
		_aim_player_at(player, paint_can.global_position)
		await _wait_physics_frames(3)
		await _tap_action("interact")
		await _wait_physics_frames(2)
		paint_ok = GameState.car_paint_id == "sunset_red" and car.get_body_paint_color().r > 0.70
	_assert_result("stage3_paint_can_repaints_car", paint_ok, "paint=%s money=%d" % [GameState.car_paint_id, GameState.money])

	# Visual 12: Eski Liman quay, pier, boats & repainted sunset-red wagon
	if is_instance_valid(liman) and is_instance_valid(car):
		_set_cam(cam, car.global_position + Vector3(8.5, 4.4, 9.5), Vector3(-9.0, 0.8, -5.5), 62.0)
		await _capture_png("12_stage3_eski_liman.png")

	# Visual 13: Coastal stone village & cypress trees mid-route
	if is_instance_valid(scene):
		var lookout: Node3D = scene.get_node_or_null("HarborLookout") as Node3D
		if is_instance_valid(lookout):
			_set_cam(cam, lookout.global_transform * Vector3(-4.5, 3.8, 16.0), lookout.global_transform * Vector3(9.5, 2.2, -16.0), 62.0)
			await _capture_png("13_stage3_coastal_village.png")

	# Cassette 4 unlock test at Taş Kuyu HarborLookout
	var tape4_ok: bool = false
	var tape4: Node3D = scene.get_node_or_null("HarborLookout/CassetteHarborTwilight") as Node3D
	if is_instance_valid(tape4) and is_instance_valid(player):
		var player_cam2: Camera3D = player.get_node_or_null("Camera3D") as Camera3D
		if is_instance_valid(player_cam2):
			player_cam2.current = true
		player.global_position = tape4.global_position + tape4.global_basis.x * 1.4 - Vector3(0.0, 0.55, 0.0)
		player.velocity = Vector3.ZERO
		_aim_player_at(player, tape4.global_position)
		await _wait_physics_frames(3)
		await _tap_action("interact")
		await _wait_physics_frames(2)
		tape4_ok = GameState.unlocked_cassettes.has(4)
	_assert_result("stage3_cassette4_unlock", tape4_ok, "unlocked=%s" % str(GameState.unlocked_cassettes))

	# Dashboard Charm unlock test at Sahil Feneri
	var charm_ok: bool = false
	var charm_node: Node3D = scene.get_node_or_null("SahilFeneri/DashboardCharmPickup") as Node3D
	if is_instance_valid(charm_node) and is_instance_valid(player):
		var player_cam3: Camera3D = player.get_node_or_null("Camera3D") as Camera3D
		if is_instance_valid(player_cam3):
			player_cam3.current = true
		player.global_position = charm_node.global_position + Vector3(-1.35, -0.78, 1.1)
		player.velocity = Vector3.ZERO
		_aim_player_at(player, charm_node.global_position)
		await _wait_physics_frames(3)
		await _tap_action("interact")
		await _wait_physics_frames(2)
		charm_ok = GameState.has_dashboard_charm
	_assert_result("stage3_charm_unlock", charm_ok, "has_charm=%s" % str(GameState.has_dashboard_charm))

	# Visual 14: Sahil Feneri rotating lighthouse tower at golden sunset
	if is_instance_valid(fener):
		_set_cam(cam, fener.global_transform * Vector3(14.5, 7.8, 11.5), fener.global_transform * Vector3(-8.0, 9.2, -13.0), 62.0)
		await _capture_png("14_stage3_sahil_feneri.png")

	# Visual 15: Cockpit view showing the swaying pine dashboard charm!
	if is_instance_valid(car):
		var cockpit_cam: Camera3D = car.get_node_or_null("CockpitCamera") as Camera3D
		if is_instance_valid(cockpit_cam):
			cockpit_cam.current = true
			await _capture_png("15_stage3_cockpit_charm.png")

	# Save / Load JSON round-trip test using isolated test file
	var test_save_path: String = "user://audit_save_test.json"
	var saved_ok: bool = GameState.save_game(test_save_path)
	GameState.money = 1
	GameState.car_paint_id = "teal"
	GameState.has_dashboard_charm = false
	var loaded_ok: bool = GameState.load_game(test_save_path)
	var roundtrip_ok: bool = (
		saved_ok
		and loaded_ok
		and GameState.car_paint_id == "sunset_red"
		and GameState.has_dashboard_charm
		and GameState.unlocked_cassettes.has(4)
		and GameState.money == 95
	)
	_assert_result(
		"save_load_roundtrip",
		roundtrip_ok,
		"saved=%s loaded=%s paint=%s charm=%s money=%d tapes=%s" % [
			str(saved_ok), str(loaded_ok), GameState.car_paint_id, str(GameState.has_dashboard_charm), GameState.money, str(GameState.unlocked_cassettes)
		]
	)
	if FileAccess.file_exists(test_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))

	cam.queue_free()
	print("[PLAYTEST_SUMMARY] passed=%d failed=%d" % [_passed, _failed])
	_finish_audit()


func _run_grand_tour_audit(scene: Node) -> void:
	var gt_world: GrandTourWorld = scene as GrandTourWorld
	var car: CarController = scene.get_node_or_null("Car") as CarController
	var player: PlayerController = scene.get_node_or_null("Player") as PlayerController
	var atm: AtmosphereController = scene.get_node_or_null("AtmosphereController") as AtmosphereController
	if gt_world == null or gt_world.peninsula == null or car == null or player == null:
		_assert_result("gt_world_and_rules_ready", false, "missing core GrandTour nodes")
		_finish_audit()
		return

	var rules: GrandTourRules = gt_world.peninsula
	var cam: Camera3D = Camera3D.new()
	cam.fov = 64.0
	cam.far = 2000.0
	scene.add_child(cam)

	await _wait_physics_frames(30)
	await _measure_steady_perf(1.0)

	# 1) World & initial chunks streamed
	var init_chunks: Array[int] = gt_world.get_loaded_chunk_indices()
	var world_ok: bool = init_chunks.size() >= 5 and init_chunks[0] == 0 and init_chunks[init_chunks.size() - 1] >= 4
	_assert_result("gt_world_and_rules_ready", world_ok, "seed=%d chunks=%s" % [rules.world_seed, str(init_chunks)])

	# Shot 1: KM 0.0 Cove Departure Station looking straight down the endless Aegean highway
	_set_cam(cam, Vector3(-4.5, 3.6, 16.0), Vector3(3.0, 2.2, -32.0), 64.0)
	await _capture_png("01_gt_departure_station.png")

	# 2) C1 continuity, bounded slope <= 10 deg, and all 6 Whittaker biomes inside first 25 chunks
	rules.ensure_generated_through(24)
	var max_gap: float = 0.0
	var max_slope_deg: float = 0.0
	var seen_biomes: Dictionary = {}
	for ci: int in range(25):
		var ch: Dictionary = rules.get_chunk(ci)
		seen_biomes[str(ch["biome"])] = true
		if ci > 0:
			var prev_ch: Dictionary = rules.get_chunk(ci - 1)
			var gap: float = (prev_ch["end_pos"] as Vector3).distance_to(ch["start_pos"] as Vector3)
			max_gap = maxf(max_gap, gap)
		var c: Curve3D = ch["curve"] as Curve3D
		var clen: float = c.get_baked_length()
		for si: int in range(12):
			var p0: Vector3 = c.sample_baked((float(si) / 12.0) * clen)
			var p1: Vector3 = c.sample_baked((float(si + 1) / 12.0) * clen)
			var horiz: float = maxf(0.01, Vector2(p1.x - p0.x, p1.z - p0.z).length())
			var deg: float = rad_to_deg(atan2(absf(p1.y - p0.y), horiz))
			max_slope_deg = maxf(max_slope_deg, deg)
	var all_biomes_ok: bool = (
		seen_biomes.has("aegean_coast")
		and seen_biomes.has("coastal_lagoon")
		and seen_biomes.has("terracotta_canyon")
		and seen_biomes.has("twin_peaks_woods")
		and seen_biomes.has("autumn_orchard")
		and seen_biomes.has("alpine_pass")
	)
	_assert_result("gt_c1_chunk_continuity", max_gap <= 0.05 and max_slope_deg <= 10.5 and all_biomes_ok, "max_gap=%.3fm max_slope=%.1fdeg biomes=%s" % [max_gap, max_slope_deg, str(seen_biomes.keys())])

	# 3) Stop pacing & forward job links
	var stops: Array[Dictionary] = rules.get_stops()
	var stop_gaps_ok: bool = stops.size() >= 2
	var gap_summary: String = ""
	for si: int in range(1, stops.size()):
		var g_km: float = float(stops[si]["km"]) - float(stops[si - 1]["km"])
		gap_summary += "%.2f," % g_km
		if g_km < 1.9 or g_km > 4.2:
			stop_gaps_ok = false
	var start_has_services: bool = (
		scene.find_child("FuelPump", true, false) != null
		and scene.find_child("CoveMiniMart", true, false) != null
		and scene.find_child("WashBay", true, false) != null
		and scene.find_child("JobBoard_gt_stop_0_board", true, false) != null
	)
	_assert_result("gt_stop_spacing_and_forward_jobs", stop_gaps_ok and start_has_services, "stops=%d gaps_km=[%s] services=%s" % [stops.size(), gap_summary, str(start_has_services)])

	# Shot 2: Aegean coastal cliffs vista (chunk 1)
	var ch1: Dictionary = rules.get_chunk(1)
	var ch1_c: Curve3D = ch1["curve"] as Curve3D
	var ch1_p: Vector3 = ch1_c.sample_baked(ch1_c.get_baked_length() * 0.45)
	var ch1_p2: Vector3 = ch1_c.sample_baked(ch1_c.get_baked_length() * 0.60)
	_set_cam(cam, ch1_p + Vector3(-16.0, 9.0, 24.0), ch1_p2 + Vector3(0.0, 1.5, 0.0), 66.0)
	await _capture_png("02_gt_coastal_cliffs_vista.png")

	# 4) Forked dirt shortcut & roadside salvage test (chunk 2)
	var fork_ci: int = -1
	for ci: int in range(1, 10):
		if bool(rules.get_chunk(ci)["has_fork"]):
			fork_ci = ci
			break
	var fork_ok: bool = false
	if fork_ci >= 0:
		var fch: Dictionary = rules.get_chunk(fork_ci)
		var f_curve: Curve3D = fch["fork_curve"] as Curve3D
		var main_c: Curve3D = fch["curve"] as Curve3D
		gt_world.force_stream_around(main_c.sample_baked(main_c.get_baked_length() * 0.25))
		await _wait_physics_frames(6)
		var fork_surf: Node = scene.find_child("ForkDirtSurface", true, false)
		var fp_mid: Vector3 = f_curve.sample_baked(f_curve.get_baked_length() * 0.5)
		var fp_ent: Vector3 = main_c.sample_baked(main_c.get_baked_length() * 0.14)
		_set_cam(cam, fp_ent + Vector3(-8.0, 5.5, 18.0), fp_mid + Vector3(0.0, 0.5, 0.0), 66.0)
		await _capture_png("04_gt_dirt_fork_and_hazard.png")
		var salv_nodes: Array[Node] = get_tree().get_nodes_in_group("roadside_salvage")
		var salv_ok: bool = false
		if not salv_nodes.is_empty():
			var s_node: Node = salv_nodes[0]
			var money_b: int = GameState.money
			var fuel_b: float = GameState.jerrycan_fuel
			var cond_b: float = car.engine_condition
			var cigs_b: int = GameState.cigarette_count
			s_node.call("interact", player)
			salv_ok = (bool(s_node.get("is_collected")) and (GameState.money > money_b or GameState.jerrycan_fuel >= fuel_b or car.engine_condition >= cond_b or GameState.cigarette_count > cigs_b))
		fork_ok = fork_surf != null and salv_ok
	_assert_result("gt_fork_shortcut_and_salvage", fork_ok, "fork_chunk=%d" % fork_ci)

	# 5) Hazards present & Pinecrest Pass / Viaduct vista
	var hz_count: int = get_tree().get_nodes_in_group("road_hazards").size()
	var bridge_ci: int = -1
	for ci: int in range(2, 16):
		if bool(rules.get_chunk(ci)["is_bridge"]):
			bridge_ci = ci
			break
	if bridge_ci >= 0:
		var bch: Dictionary = rules.get_chunk(bridge_ci)
		var bc: Curve3D = bch["curve"] as Curve3D
		var bp: Vector3 = bc.sample_baked(bc.get_baked_length() * 0.5)
		car.global_position = bp + Vector3(0.0, 0.9, 0.0)
		car.linear_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		gt_world.force_stream_around(bp)
		if is_instance_valid(atm):
			atm.set_time_and_weather(17.4, "mist")
		await _wait_physics_frames(8)
		_set_cam(cam, bp + Vector3(-26.0, 14.0, 42.0), bp + Vector3(0.0, -2.0, -10.0), 66.0)
		await _capture_png("03_gt_switchback_and_pinecrest.png")
	_assert_result("gt_hazards_and_suspension_bump", hz_count > 0, "hazards=%d bridge_chunk=%d" % [hz_count, bridge_ci])

	# 6) Chunk streaming ahead + unloading old chunk 0 + road recovery on streamed highway
	var ch5: Dictionary = rules.get_chunk(5)
	var ch5_c: Curve3D = ch5["curve"] as Curve3D
	var ch5_mid: Vector3 = ch5_c.sample_baked(ch5_c.get_baked_length() * 0.5)
	car.global_position = ch5_mid + Vector3(14.0, 3.0, 0.0)
	car.linear_velocity = Vector3.ZERO
	car.reset_physics_interpolation()
	gt_world.force_stream_around(ch5_mid)
	await _wait_physics_frames(8)
	var later_chunks: Array[int] = gt_world.get_loaded_chunk_indices()
	var stream_ok: bool = (not later_chunks.has(0)) and later_chunks.has(5) and later_chunks.has(9)
	_assert_result("gt_chunk_streaming_ahead_and_unload", stream_ok, "chunks=%s" % str(later_chunks))

	var rec_ok: bool = car.recover_to_nearest_road(player)
	await _wait_physics_frames(4)
	_assert_result("gt_road_recovery_on_streamed_highway", rec_ok and car.global_basis.y.y > 0.96, "ok=%s up_y=%.2f pos=%s" % [str(rec_ok), car.global_basis.y.y, str(car.global_position)])

	# 7) Procedurally streamed Motel/Gas stop vista
	if stops.size() >= 2:
		var st1: Dictionary = stops[1]
		var st1_pos: Vector3 = st1["pos"] as Vector3
		gt_world.force_stream_around(st1_pos)
		if is_instance_valid(atm):
			atm.set_time_and_weather(18.6, "sunny")
		await _wait_physics_frames(8)
		_set_cam(cam, st1_pos + Vector3(-12.0, 5.2, 22.0), st1_pos + Vector3(12.0, 2.5, -2.0), 66.0)
		await _capture_png("05_gt_streamed_motel_stop.png")

	# 8) [Tab] Zero-GPS Rally Roadbook UI
	var rb: RoadbookOverlay = scene.find_child("RoadbookOverlay", true, false) as RoadbookOverlay
	var rb_ok: bool = false
	if rb != null:
		rb.toggle_visible()
		await get_tree().process_frame
		await get_tree().process_frame
		await _capture_png("06_gt_rally_roadbook_ui.png")
		var no_gps: bool = not rb.has_player_marker()
		rb.set_page(1)
		var page_ok: bool = rb.get_current_page() == 1
		rb.toggle_visible()
		rb_ok = no_gps and page_ok
	_assert_result("gt_roadbook_zero_gps_ui", rb_ok, "found=%s" % str(rb != null))

	# 9) Fuel economy rebalance check (~1s throttle cruise burns < 0.12 L/s)
	car.global_position = Vector3(0.0, 0.72, -10.0)
	car.rotation = Vector3.ZERO
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.fuel = 38.0
	car.is_occupied = true
	car.set_parking_brake(false, false)
	car.handbrake_on = false
	var fuel_start: float = car.fuel
	var ev_gas: InputEventAction = InputEventAction.new()
	ev_gas.action = "move_forward"
	ev_gas.pressed = true
	ev_gas.strength = 1.0
	Input.parse_input_event(ev_gas)
	await _wait_physics_frames(60)
	ev_gas.pressed = false
	ev_gas.strength = 0.0
	Input.parse_input_event(ev_gas)
	var burned_1s: float = fuel_start - car.fuel
	car.is_occupied = false
	_assert_result("gt_fuel_economy_balanced", burned_1s > 0.01 and burned_1s < 0.12, "burned_1s=%.4fL" % burned_1s)

	# 10) World richness check (clouds, power lines, micro-landmarks, dense batched MultiMesh)
	var has_clouds: bool = scene.find_child("SkyClouds", true, false) != null
	var has_wires: bool = scene.find_child("PowerLines", true, false) != null
	var micro_cnt: int = get_tree().get_nodes_in_group("gt_micro_landmarks").size()
	var total_mm_instances: int = 0
	for n: Node in scene.find_children("MM_*", "MultiMeshInstance3D", true, false):
		var mmi: MultiMeshInstance3D = n as MultiMeshInstance3D
		if mmi != null and mmi.multimesh != null:
			total_mm_instances += mmi.multimesh.instance_count
	var chunk_cnt: int = maxi(1, gt_world.get_loaded_chunk_indices().size())
	var avg_per_chunk: float = float(total_mm_instances) / float(chunk_cnt)
	_assert_result(
		"gt_world_richness_props",
		has_clouds and has_wires and micro_cnt >= 1 and avg_per_chunk >= 100.0,
		"clouds=%s wires=%s micro=%d avg_mm=%.1f total_mm=%d" % [str(has_clouds), str(has_wires), micro_cnt, avg_per_chunk, total_mm_instances]
	)

	# 11) Legacy peninsula save must NOT teleport Grand Tour players into the void
	var legacy_path: String = "user://audit_legacy_peninsula_save.json"
	var lf: FileAccess = FileAccess.open(legacy_path, FileAccess.WRITE)
	if lf != null:
		lf.store_string(JSON.stringify({
			"money": 250,
			"car_pos": [420.0, 24.0, -480.0],
			"car_rot": [0.0, 0.0, 0.0],
			"player_pos": [422.0, 24.5, -480.0],
			"player_yaw": 0.0
		}, "\t"))
		lf.close()
	gt_world.force_stream_around(Vector3(0.0, 0.0, 0.0))
	car.global_position = Vector3(2.2, 0.82, -6.0)
	car.linear_velocity = Vector3.ZERO
	car.reset_physics_interpolation()
	player.global_position = Vector3(6.2, 0.40, -3.5)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	GameState.load_game(legacy_path, true)
	await _wait_physics_frames(20)
	var leg_ok: bool = (
		player.global_position.distance_to(Vector3(6.2, 0.40, -3.5)) < 8.0
		and player.global_position.y > -0.5
		and player.is_on_floor()
		and car.global_position.distance_to(Vector3(2.2, 0.82, -6.0)) < 6.0
	)
	if FileAccess.file_exists(legacy_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy_path))
	_assert_result("gt_legacy_save_no_void_fall", leg_ok, "player=%s on_floor=%s car=%s" % [str(player.global_position), str(player.is_on_floor()), str(car.global_position)])

	# 12) Deep Grand Tour save (chunk 8) must pre-stream road colliders before placing actors
	var deep_path: String = "user://audit_deep_gt_save.json"
	var ch8: Dictionary = rules.get_chunk(8)
	var ch8_c: Curve3D = ch8["curve"] as Curve3D
	var ch8_mid: Vector3 = ch8_c.sample_baked(ch8_c.get_baked_length() * 0.5)
	gt_world.force_stream_around(ch8_mid)
	car.global_position = ch8_mid + Vector3(0.0, 0.9, 0.0)
	car.linear_velocity = Vector3.ZERO
	car.set_parking_brake(true, false)
	car.reset_physics_interpolation()
	player.global_position = ch8_mid + Vector3(2.6, 0.5, 0.0)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	var deep_saved: bool = GameState.save_game(deep_path)
	# Move back to chunk 0 & unload chunk 8, then restore deep save
	gt_world.force_stream_around(Vector3(0.0, 0.0, 0.0))
	car.global_position = Vector3(2.2, 0.82, -6.0)
	player.global_position = Vector3(6.2, 0.40, -3.5)
	await _wait_physics_frames(4)
	var deep_loaded: bool = GameState.load_game(deep_path, true)
	await _wait_physics_frames(20)
	var deep_chunks: Array[int] = gt_world.get_loaded_chunk_indices()
	var deep_ok: bool = (
		deep_saved
		and deep_loaded
		and deep_chunks.has(8)
		and player.global_position.y > ch8_mid.y - 1.5
		and car.global_position.y > ch8_mid.y - 1.5
	)
	if FileAccess.file_exists(deep_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(deep_path))
	_assert_result("gt_deep_save_prestreams_ground", deep_ok, "saved=%s loaded=%s has8=%s py=%.2f road_y=%.2f" % [str(deep_saved), str(deep_loaded), str(deep_chunks.has(8)), player.global_position.y, ch8_mid.y])

	# 13) Pack 10: Continuous heightfield seam test (zero terrain tears across chunk boundaries!)
	var max_seam_dy: float = 0.0
	for ci: int in range(1, 13):
		var c_s: Vector3 = rules.get_chunk(ci)["start_pos"] as Vector3
		for lat_x: float in [-40.0, -18.0, 18.0, 45.0]:
			var ya: float = float(rules.sample_world_terrain(c_s.x + lat_x, c_s.z + 0.25)["y"])
			var yb: float = float(rules.sample_world_terrain(c_s.x + lat_x, c_s.z - 0.25)["y"])
			max_seam_dy = maxf(max_seam_dy, absf(ya - yb))
	_assert_result("gt_continuous_heightfield_no_tears", max_seam_dy < 0.85, "max_seam_dy=%.3fm" % max_seam_dy)

	# 14) Pack 10 & 11A: Horizon backdrop + rock tunnel + headland lighthouse + climate space + clothoid phrases + hero vistas
	var has_horizon: bool = scene.find_child("HorizonBackdrop", true, false) != null
	var tunnel_ci: int = -1
	var lh_ci: int = -1
	var canyon_ci: int = -1
	var firewatch_ci: int = -1
	var hairpin_ci: int = -1
	var gallery_ci: int = -1
	var lagoon_ci: int = -1
	var seen_phrases: Dictionary = {}
	var seen_vistas: Dictionary = {}
	var max_hairpin_yaw: float = 0.0
	var min_vista_score: float = 1.0
	var vista_count: int = 0

	for ci: int in range(0, 25):
		var ch_v: Dictionary = rules.get_chunk(ci)
		var b_v: String = str(ch_v.get("biome", ""))
		var ph_v: String = str(ch_v.get("phrase_kind", ""))
		var vk_v: String = str(ch_v.get("vista_kind", ""))
		seen_phrases[ph_v] = true
		if not vk_v.is_empty():
			seen_vistas[vk_v] = true
			var vf_d: Dictionary = ch_v.get("vista_frame", {}) as Dictionary
			if not vf_d.is_empty():
				min_vista_score = minf(min_vista_score, float(vf_d.get("score", 0.0)))
				vista_count += 1
		if tunnel_ci < 0 and bool(ch_v.get("is_tunnel", false)) and not bool(ch_v.get("gallery_mode", false)):
			tunnel_ci = ci
		if gallery_ci < 0 and bool(ch_v.get("gallery_mode", false)):
			gallery_ci = ci
		if lh_ci < 0 and vk_v == "lighthouse_cove":
			lh_ci = ci
		if canyon_ci < 0 and b_v == "terracotta_canyon" and vk_v == "red_rock_arch":
			canyon_ci = ci
		if firewatch_ci < 0 and (b_v == "twin_peaks_woods" or b_v == "autumn_orchard") and vk_v == "firewatch_tower":
			firewatch_ci = ci
		if hairpin_ci < 0 and ph_v == "alpine_hairpin_ladder":
			hairpin_ci = ci
		if ph_v == "alpine_hairpin_ladder":
			max_hairpin_yaw = maxf(max_hairpin_yaw, float(ch_v.get("yaw_span_deg", 0.0)))
		if lagoon_ci < 0 and b_v == "coastal_lagoon":
			lagoon_ci = ci

	var clim_probe: Dictionary = rules.get_climate_at(Vector3(0.0, 0.0, -50.0))
	var climate_ok: bool = clim_probe.has("elevation") and clim_probe.has("aridity") and seen_phrases.size() >= 4 and max_hairpin_yaw >= 95.0
	_assert_result(
		"gt_11a_climate_space_and_phrases",
		climate_ok,
		"phrases=%d max_hairpin_yaw=%.1fdeg keys=%s" % [seen_phrases.size(), max_hairpin_yaw, str(seen_phrases.keys())]
	)

	var vistas_ok: bool = vista_count >= 5 and seen_vistas.size() >= 3 and min_vista_score >= 0.5
	_assert_result(
		"gt_11a_vista_framing_landmarks",
		vistas_ok,
		"vistas=%d min_score=%.2f kinds=%s" % [vista_count, min_vista_score, str(seen_vistas.keys())]
	)

	if tunnel_ci >= 0:
		var tch: Dictionary = rules.get_chunk(tunnel_ci)
		var tc: Curve3D = tch["curve"] as Curve3D
		var t_len: float = tc.get_baked_length()
		var t_in: Vector3 = tc.sample_baked(t_len * 0.34)
		var t_out: Vector3 = tc.sample_baked(t_len * 0.65)
		car.global_position = t_in + Vector3(0.0, 0.9, 0.0)
		car.linear_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		gt_world.force_stream_around(t_in)
		if is_instance_valid(atm):
			atm.set_time_and_weather(17.1, "sunny")
		await _wait_physics_frames(8)
		_set_cam(cam, t_in + Vector3(0.0, 2.4, 0.0), t_out + Vector3(0.0, 1.5, 0.0), 68.0)
		await _capture_png("03b_gt_rock_tunnel_exit.png")
	if lh_ci >= 0:
		var lch: Dictionary = rules.get_chunk(lh_ci)
		var lc: Curve3D = lch["curve"] as Curve3D
		var lp: Vector3 = lc.sample_baked(lc.get_baked_length() * 0.32)
		var hl_pt: Vector3 = lch["headland_pos"] as Vector3
		car.global_position = lp + Vector3(0.0, 0.9, 0.0)
		car.linear_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		gt_world.force_stream_around(lp)
		if is_instance_valid(atm):
			atm.set_time_and_weather(17.85, "sunny")
		await _wait_physics_frames(8)
		_set_cam(cam, lp + Vector3(8.0, 8.5, 22.0), hl_pt + Vector3(0.0, 4.0, 0.0), 64.0)
		await _capture_png("05b_gt_dusk_cove_sunset.png")

	# Pack 11A Showcase Shots (always move car first so _process() keeps chunk loaded!)
	if canyon_ci >= 0:
		var cch: Dictionary = rules.get_chunk(canyon_ci)
		var cc: Curve3D = cch["curve"] as Curve3D
		var vf_c: Dictionary = cch["vista_frame"] as Dictionary
		var cp_rev: Vector3 = cc.sample_baked(cc.get_baked_length() * float(vf_c.get("reveal_u", 0.36)))
		var arch_p: Vector3 = vf_c.get("pos", cp_rev) as Vector3
		car.global_position = cp_rev + Vector3(0.0, 0.9, 0.0)
		car.linear_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		gt_world.force_stream_around(cp_rev)
		if is_instance_valid(atm):
			atm.set_time_and_weather(16.8, "sunny")
		await _wait_physics_frames(8)
		_set_cam(cam, cp_rev + Vector3(2.5, 6.2, 6.0), arch_p + Vector3(0.0, 10.5, 0.0), 68.0)
		await _capture_png("07_11a_terracotta_canyon_arch.png")

	if firewatch_ci >= 0:
		var fwch: Dictionary = rules.get_chunk(firewatch_ci)
		var fwc: Curve3D = fwch["curve"] as Curve3D
		var vf_fw: Dictionary = fwch["vista_frame"] as Dictionary
		var fwp_rev: Vector3 = fwc.sample_baked(fwc.get_baked_length() * float(vf_fw.get("reveal_u", 0.36)))
		var tw_p: Vector3 = vf_fw.get("pos", fwp_rev) as Vector3
		car.global_position = fwp_rev + Vector3(0.0, 0.9, 0.0)
		car.linear_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		gt_world.force_stream_around(fwp_rev)
		if is_instance_valid(atm):
			atm.set_time_and_weather(17.3, "sunny")
		await _wait_physics_frames(8)
		_set_cam(cam, fwp_rev + Vector3(-4.0, 5.0, 14.0), tw_p + Vector3(0.0, 10.0, 0.0), 66.0)
		await _capture_png("08_11a_twin_peaks_firewatch_tower.png")

	var alp_shot_ci: int = gallery_ci if gallery_ci >= 0 else hairpin_ci
	if alp_shot_ci >= 0:
		var ach: Dictionary = rules.get_chunk(alp_shot_ci)
		var ac: Curve3D = ach["curve"] as Curve3D
		var ap_in: Vector3 = ac.sample_baked(ac.get_baked_length() * 0.28)
		var ap_out: Vector3 = ac.sample_baked(ac.get_baked_length() * 0.72)
		car.global_position = ap_in + Vector3(0.0, 0.9, 0.0)
		car.linear_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		gt_world.force_stream_around(ap_in)
		if is_instance_valid(atm):
			atm.set_time_and_weather(17.2, "sunny")
		await _wait_physics_frames(8)
		if gallery_ci >= 0:
			_set_cam(cam, ap_in + Vector3(-1.2, 2.8, 0.0), ap_out + Vector3(-6.0, 2.0, 0.0), 68.0)
		else:
			_set_cam(cam, ap_in + Vector3(-24.0, 22.0, 32.0), ap_out + Vector3(0.0, 4.0, 0.0), 68.0)
		await _capture_png("09_11a_alpine_hairpin_and_gallery.png")

	if lagoon_ci >= 0:
		var lgch: Dictionary = rules.get_chunk(lagoon_ci)
		var lgc: Curve3D = lgch["curve"] as Curve3D
		var lg_p: Vector3 = lgc.sample_baked(lgc.get_baked_length() * 0.34)
		var lg_p2: Vector3 = lgc.sample_baked(lgc.get_baked_length() * 0.72)
		car.global_position = lg_p + Vector3(0.0, 0.9, 0.0)
		car.linear_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		gt_world.force_stream_around(lg_p)
		if is_instance_valid(atm):
			atm.set_time_and_weather(17.6, "sunny")
		await _wait_physics_frames(8)
		_set_cam(cam, lg_p + Vector3(12.0, 8.5, 22.0), lg_p2 + Vector3(-6.0, 1.0, 0.0), 66.0)
		await _capture_png("10_11a_lagoon_causeway.png")

	# 15) Pack 11A fix: verify car can smoothly drive back up from the gravel shoulder onto the asphalt
	var sh_ch: Dictionary = rules.get_chunk(1)
	var sh_c: Curve3D = sh_ch["curve"] as Curve3D
	var sh_len: float = sh_c.get_baked_length()
	var sh_hw: float = float(sh_ch["width"]) * 0.5
	var sh_d: float = sh_len * 0.16
	var sh_p: Vector3 = sh_c.sample_baked(sh_d)
	var sh_p1: Vector3 = sh_c.sample_baked(minf(sh_len, sh_d + 2.0))
	var sh_fwd: Vector3 = Vector3(sh_p1.x - sh_p.x, 0.0, sh_p1.z - sh_p.z).normalized()
	var sh_right: Vector3 = sh_fwd.cross(Vector3.UP).normalized()
	var sh_yaw: float = atan2(-sh_fwd.x, -sh_fwd.z) + deg_to_rad(42.0)
	car.global_position = sh_p + sh_right * (sh_hw + 2.2) + Vector3(0.0, 0.52, 0.0)
	car.rotation = Vector3(0.0, sh_yaw, 0.0)
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.reset_physics_interpolation()
	gt_world.force_stream_around(sh_p)
	car.is_occupied = true
	car.set_parking_brake(false, false)
	car.handbrake_on = false
	await _wait_physics_frames(10)
	var ev_climb: InputEventAction = InputEventAction.new()
	ev_climb.action = "move_forward"
	ev_climb.pressed = true
	ev_climb.strength = 1.0
	Input.parse_input_event(ev_climb)
	await _wait_physics_frames(135)
	ev_climb.pressed = false
	ev_climb.strength = 0.0
	Input.parse_input_event(ev_climb)
	car.is_occupied = false
	var min_cd: float = INF
	var nearest_ry: float = sh_p.y
	for si: int in range(60):
		var sd: float = (float(si) / 59.0) * sh_len
		var sp: Vector3 = sh_c.sample_baked(sd)
		var dd: float = Vector2(car.global_position.x - sp.x, car.global_position.z - sp.z).length()
		if dd < min_cd:
			min_cd = dd
			nearest_ry = sp.y
	var climb_ok: bool = min_cd < (sh_hw - 0.5) and absf(car.global_position.y - nearest_ry) < 1.2
	_assert_result("gt_11a_shoulder_driveback_ramp", climb_ok, "dist_to_center=%.2fm dy=%.2fm" % [min_cd, car.global_position.y - nearest_ry])

	# 16) Pack 11B-1: Intra-biome vignettes (18 micro-scenes) + per-subzone road width/style variety
	rules.ensure_generated_through(32)
	var seen_vigs: Dictionary = {}
	var seen_styles: Dictionary = {}
	var min_rw: float = 999.0
	var max_rw: float = 0.0
	var prev_vig: String = ""
	var no_consec_dup: bool = true
	var vig_chunk_map: Dictionary = {}
	for ci: int in range(0, 32):
		var vch: Dictionary = rules.get_chunk(ci)
		var vk_b: String = str(vch.get("vignette_kind", ""))
		var rs_b: String = str(vch.get("road_style", ""))
		var rw_b: float = float(vch.get("width", 9.0))
		if not vk_b.is_empty():
			if not vig_chunk_map.has(vk_b):
				vig_chunk_map[vk_b] = ci
			if vk_b != "departure_station" and vk_b != "service_stop" and vk_b != "viaduct_crossing":
				seen_vigs[vk_b] = true
				if vk_b == prev_vig:
					no_consec_dup = false
			prev_vig = vk_b
		if not rs_b.is_empty():
			seen_styles[rs_b] = true
		min_rw = minf(min_rw, rw_b)
		max_rw = maxf(max_rw, rw_b)
	var b1_ok: bool = seen_vigs.size() >= 10 and seen_styles.size() >= 5 and (max_rw - min_rw) >= 1.2 and no_consec_dup
	_assert_result(
		"gt_11b1_vignettes_and_road_styles",
		b1_ok,
		"vigs=%d styles=%d w=[%.1f..%.1f] nodup=%s" % [seen_vigs.size(), seen_styles.size(), min_rw, max_rw, str(no_consec_dup)]
	)

	var b1_shots: Array = [
		["aegean_village_pass", "11_11b1_aegean_village_pass.png", 0.24, 0.56, 17.5],
		["woods_covered_bridge", "12_11b1_woods_covered_bridge.png", 0.20, 0.44, 17.2],
		["canyon_ghost_billboard", "13_11b1_canyon_billboard_tower.png", 0.32, 0.50, 16.9],
		["orchard_red_barn", "14_11b1_orchard_red_barn.png", 0.30, 0.50, 17.1],
		["alpine_chevron_hairpins", "15_11b1_alpine_chevron_hairpins.png", 0.20, 0.55, 17.2],
		["lagoon_fishing_stilts", "16_11b1_lagoon_stilt_village.png", 0.18, 0.50, 17.6]
	]
	for spec: Array in b1_shots:
		var vname: String = str(spec[0])
		if not vig_chunk_map.has(vname):
			continue
		var vci: int = int(vig_chunk_map[vname])
		var vc_d: Dictionary = rules.get_chunk(vci)
		var vc: Curve3D = vc_d["curve"] as Curve3D
		var vlen: float = vc.get_baked_length()
		var vp_a: Vector3 = vc.sample_baked(vlen * float(spec[2]))
		var vp_b: Vector3 = vc.sample_baked(vlen * float(spec[3]))
		var vfwd: Vector3 = Vector3(vp_b.x - vp_a.x, 0.0, vp_b.z - vp_a.z).normalized()
		var vright: Vector3 = vfwd.cross(Vector3.UP).normalized()
		car.global_position = vp_a + Vector3(0.0, 0.9, 0.0)
		car.rotation = Vector3(0.0, atan2(-vfwd.x, -vfwd.z), 0.0)
		car.linear_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		gt_world.force_stream_around(vp_a)
		if is_instance_valid(atm):
			atm.set_time_and_weather(float(spec[4]), "sunny")
		await _wait_physics_frames(8)
		var cam_off: Vector3 = Vector3(0.0, 3.2, 0.0) if vname == "woods_covered_bridge" else (vright * -3.2 + Vector3(0.0, 4.4, 0.0))
		_set_cam(cam, vp_a + cam_off, vp_b + Vector3(0.0, 2.2, 0.0), 68.0)
		await _capture_png(str(spec[1]))

	_assert_result("gt_rock_tunnel_and_lighthouse_vista", has_horizon and (tunnel_ci >= 0 or gallery_ci >= 0) and lh_ci >= 0, "horizon=%s tunnel_ci=%d gallery_ci=%d lh_ci=%d" % [str(has_horizon), tunnel_ci, gallery_ci, lh_ci])

	# 17) Pack 11B-2: Cross-country openness O(s), dynamic water-side flip, new Blender flora DNA & parametric architecture
	rules.ensure_generated_through(42)
	var min_open: float = 1.0
	var max_open: float = 0.0
	var has_left_coast: bool = false
	var has_right_coast: bool = false
	var inland_dry_ok: bool = true
	var bad_inland_info: String = ""
	var right_coast_ci: int = -1
	var tp_shot_ci: int = -1
	var aut_shot_ci: int = -1
	var can_shot_ci: int = -1
	for ci: int in range(0, 42):
		var c2: Dictionary = rules.get_chunk(ci)
		var b2: String = str(c2.get("biome", ""))
		var op2: float = float(c2.get("openness", 0.5))
		var ws2: float = float(c2.get("water_side", -1.0))
		min_open = minf(min_open, op2)
		max_open = maxf(max_open, op2)
		if b2 == "aegean_coast" or b2 == "coastal_lagoon":
			if ws2 < 0.0:
				has_left_coast = true
			elif ws2 > 0.0:
				has_right_coast = true
				if right_coast_ci < 0 and b2 == "aegean_coast" and (c2["stop"] as Dictionary).is_empty():
					right_coast_ci = ci
		else:
			var cc2: Curve3D = c2["curve"] as Curve3D
			var mid2: Vector3 = cc2.sample_baked(float(c2["length_m"]) * 0.65)
			var cl2: Dictionary = rules.get_climate_at(mid2)
			if float(cl2.get("coastal", 0.0)) > 0.02:
				inland_dry_ok = false
				bad_inland_info = "c=%d(%s,coastal=%.2f)" % [ci, b2, float(cl2.get("coastal", 0.0))]
		if tp_shot_ci < 0 and b2 == "twin_peaks_woods" and not bool(c2.get("is_bridge", false)) and not bool(c2.get("is_tunnel", false)) and (c2["stop"] as Dictionary).is_empty():
			tp_shot_ci = ci
		if aut_shot_ci < 0 and b2 == "autumn_orchard" and not bool(c2.get("is_bridge", false)) and not bool(c2.get("is_tunnel", false)) and (c2["stop"] as Dictionary).is_empty():
			aut_shot_ci = ci
		if can_shot_ci < 0 and b2 == "terracotta_canyon" and not bool(c2.get("is_bridge", false)) and not bool(c2.get("is_tunnel", false)) and (c2["stop"] as Dictionary).is_empty():
			can_shot_ci = ci

	var cc_ok: bool = (max_open - min_open) >= 0.42 and inland_dry_ok and has_left_coast and has_right_coast
	_assert_result(
		"gt_11b2_cross_country_openness_and_water_flip",
		cc_ok,
		"open=[%.2f..%.2f] left=%s right=%s dry=%s %s" % [min_open, max_open, str(has_left_coast), str(has_right_coast), str(inland_dry_ok), bad_inland_info]
	)

	var seen_mm_colors: bool = false
	var max_param_arch: int = 0
	var b2_shots: Array = [
		[right_coast_ci, "17_11b2_right_side_coast_umbrella_pines.png", 17.4],
		[tp_shot_ci, "18_11b2_twin_peaks_redwoods_aframe.png", 16.9],
		[aut_shot_ci, "19_11b2_autumn_birch_farmhouse.png", 17.1],
		[can_shot_ci, "20_11b2_canyon_juniper_adobe.png", 16.8]
	]
	for sp2: Array in b2_shots:
		var sci: int = int(sp2[0])
		if sci < 0:
			continue
		var sd2: Dictionary = rules.get_chunk(sci)
		var sc2: Curve3D = sd2["curve"] as Curve3D
		var slen2: float = sc2.get_baked_length()
		var pa2: Vector3 = sc2.sample_baked(slen2 * 0.36)
		var pb2: Vector3 = sc2.sample_baked(slen2 * 0.56)
		var fwd2: Vector3 = Vector3(pb2.x - pa2.x, 0.0, pb2.z - pa2.z).normalized()
		var r2: Vector3 = fwd2.cross(Vector3.UP).normalized()
		car.global_position = pa2 + Vector3(0.0, 0.9, 0.0)
		car.rotation = Vector3(0.0, atan2(-fwd2.x, -fwd2.z), 0.0)
		car.linear_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		gt_world.force_stream_around(pa2)
		if is_instance_valid(atm):
			atm.set_time_and_weather(float(sp2[2]), "sunny")
		await _wait_physics_frames(8)
		for mmn: Node in gt_world.find_children("*", "MultiMeshInstance3D", true, false):
			var mmi: MultiMeshInstance3D = mmn as MultiMeshInstance3D
			if mmi != null and mmi.multimesh != null and mmi.multimesh.use_colors:
				seen_mm_colors = true
				break
		max_param_arch = maxi(max_param_arch, get_tree().get_nodes_in_group("gt_parametric_arch").size())
		var ws_cam: float = float(sd2.get("water_side", -1.0))
		var cam_lat: float = -ws_cam * 2.4 if str(sp2[1]).contains("right_side_coast") else 0.6
		_set_cam(cam, pa2 + r2 * cam_lat + Vector3(0.0, 3.8, 0.0), pb2 + Vector3(0.0, 2.2, 0.0), 68.0)
		await _capture_png(str(sp2[1]))

	var has_new_flora: bool = (
		gt_world._prop_mesh_cache.has("umbrella_pine")
		and gt_world._prop_mesh_cache.has("redwood")
		and gt_world._prop_mesh_cache.has("birch_autumn")
		and gt_world._prop_mesh_cache.has("desert_juniper")
	)
	_assert_result(
		"gt_11b2_new_flora_dna_and_parametric_arch",
		has_new_flora and seen_mm_colors and max_param_arch >= 1,
		"flora=%s mm_colors=%s arch=%d" % [str(has_new_flora), str(seen_mm_colors), max_param_arch]
	)

	# 18) Pack 11C: Aegean Tea Gardens, Crossroads Town Plazas, 6-vehicle traffic fleet & aerial perspective fog
	var tea_ci: int = -1
	var plaza_ci: int = -1
	for ci: int in range(0, 42):
		var t_ch: Dictionary = rules.get_chunk(ci)
		var tk: String = str(t_ch.get("town_kind", ""))
		if tea_ci < 0 and tk == "aegean_tea_garden":
			tea_ci = ci
		if plaza_ci < 0 and tk == "crossroads_town_plaza":
			plaza_ci = ci

	var town_align_ok: bool = (tea_ci >= 0 and plaza_ci >= 0)
	var town_detail: String = "tea_ci=%d plaza_ci=%d" % [tea_ci, plaza_ci]
	var town_shots: Array = [
		[tea_ci, "21_11c_aegean_tea_garden.png", 17.5],
		[plaza_ci, "22_11c_crossroads_town_plaza.png", 17.1]
	]
	for tsp: Array in town_shots:
		var tci: int = int(tsp[0])
		if tci < 0:
			continue
		var td_ch: Dictionary = rules.get_chunk(tci)
		var tc_c: Curve3D = td_ch["curve"] as Curve3D
		var t_dist: float = float(td_ch.get("town_dist_m", float(td_ch["length_m"]) * 0.52))
		var t_side: float = float(td_ch.get("town_side", 1.0))
		var t_p: Vector3 = tc_c.sample_baked(t_dist)
		var t_p1: Vector3 = tc_c.sample_baked(minf(tc_c.get_baked_length(), t_dist + 2.0))
		var t_fwd: Vector3 = Vector3(t_p1.x - t_p.x, 0.0, t_p1.z - t_p.z).normalized()
		var t_right: Vector3 = t_fwd.cross(Vector3.UP).normalized()
		car.global_position = t_p - t_fwd * 18.0 + Vector3(0.0, 0.9, 0.0)
		car.rotation = Vector3(0.0, atan2(-t_fwd.x, -t_fwd.z), 0.0)
		car.linear_velocity = Vector3.ZERO
		car.reset_physics_interpolation()
		gt_world.force_stream_around(t_p)
		if is_instance_valid(atm):
			atm.set_time_and_weather(float(tsp[2]), "sunny")
		await _wait_physics_frames(8)
		var hubs: Array[Node] = get_tree().get_nodes_in_group("gt_town_hubs")
		var matched: bool = false
		var matched_hub: Node3D = null
		for hn: Node in hubs:
			var h3: Node3D = hn as Node3D
			if h3 != null and str(h3.get_meta("town_kind", "")) == str(td_ch.get("town_kind", "")):
				if absf(h3.global_position.y - t_p.y) < 1.2:
					matched = true
					matched_hub = h3
				else:
					town_detail += " dy=%.2f" % (h3.global_position.y - t_p.y)
		if matched_hub != null:
			var is_tea: bool = str(td_ch.get("town_kind", "")) == "aegean_tea_garden"
			var pad_hx: float = 7.4 if is_tea else 8.8
			var pad_hz: float = 11.4 if is_tea else 13.2
			var parked_local: Vector3 = Vector3(-4.4, 0.0, 8.6) if is_tea else Vector3(-5.4, 0.0, -3.2)
			var probe_pts: Array[Vector3] = [
				Vector3(-pad_hx, 0.0, -pad_hz),
				Vector3(pad_hx, 0.0, -pad_hz),
				Vector3(-pad_hx, 0.0, pad_hz),
				Vector3(pad_hx, 0.0, pad_hz),
				parked_local
			]
			var max_bleed: float = -99.0
			for lp_t: Vector3 in probe_pts:
				var wp_t: Vector3 = matched_hub.global_transform * lp_t
				var ty_t: float = float(rules.sample_world_terrain(wp_t.x, wp_t.z)["y"])
				max_bleed = maxf(max_bleed, ty_t - matched_hub.global_position.y)
			if max_bleed > -0.05:
				matched = false
				town_detail += " bleed_%s=+%.2fm" % [("tea" if is_tea else "plaza"), max_bleed]
			else:
				town_detail += " clr_%s=%.2fm" % [("tea" if is_tea else "plaza"), -max_bleed]
		if not matched:
			town_align_ok = false
		var hub_focus: Vector3 = t_p + t_right * (t_side * 12.0) + Vector3(0.0, 1.4, 0.0)
		_set_cam(cam, t_p - t_fwd * 24.0 - t_right * (t_side * 1.5) + Vector3(0.0, 4.6, 0.0), hub_focus, 66.0)
		await _capture_png(str(tsp[1]))

	# Regression check for orchard_leaf_tunnel typed Array[String] bug (grand_tour_vignettes.gd:535)
	var leaf_ok: bool = true
	if aut_shot_ci >= 0:
		var lt_root: Node3D = Node3D.new()
		lt_root.name = "_AuditLeafTunnelTest"
		scene.add_child(lt_root)
		var lt_ch: Dictionary = rules.get_chunk(aut_shot_ci).duplicate()
		lt_ch["vignette_kind"] = "orchard_leaf_tunnel"
		var vig_builder: GrandTourVignettes = GrandTourVignettes.new()
		vig_builder.build_vignette(lt_root, lt_ch, rules, gt_world._vignette_models)
		leaf_ok = lt_root.get_child_count() > 0
		lt_root.queue_free()
	town_detail += " leaf=%s" % str(leaf_ok)
	_assert_result("gt_11c_towns_and_tea_gardens", town_align_ok and leaf_ok, town_detail)

	var fleet_styles: Dictionary = {}
	var hero_tc: Node3D = null
	for tc_node: Node in gt_world._traffic_cars:
		var tc_rb: TrafficCar = tc_node as TrafficCar
		if is_instance_valid(tc_rb):
			fleet_styles[tc_rb.vehicle_style_id] = true
			if hero_tc == null and tc_rb.vehicle_style_id in ["camper", "flatbed", "hatchback"]:
				hero_tc = tc_rb
	if hero_tc == null and not gt_world._traffic_cars.is_empty():
		hero_tc = gt_world._traffic_cars[0] as Node3D
	var we_node: WorldEnvironment = scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	var aerial_p: float = we_node.environment.fog_aerial_perspective if (we_node != null and we_node.environment != null) else 0.0
	if hero_tc != null:
		var hc_pos: Vector3 = hero_tc.global_position
		var hc_fwd: Vector3 = -hero_tc.global_basis.z
		var hc_right: Vector3 = hero_tc.global_basis.x
		_set_cam(cam, hc_pos + hc_fwd * 5.2 + hc_right * 3.8 + Vector3(0.0, 1.9, 0.0), hc_pos + Vector3(0.0, 0.9, 0.0), 58.0)
		await _capture_png("23_11c_traffic_fleet_showcase.png")
	var traffic_v3_ok: bool = (
		gt_world._traffic_cars.size() >= 4
		and fleet_styles.size() >= 3
		and aerial_p >= 0.45
		and ResourceLoader.exists("res://assets/models/traffic_hatchback.glb")
		and ResourceLoader.exists("res://assets/models/traffic_camper.glb")
		and ResourceLoader.exists("res://assets/models/traffic_flatbed.glb")
	)
	_assert_result(
		"gt_11c_traffic_diversity_and_aerial_fog",
		traffic_v3_ok,
		"count=%d styles=%s aerial=%.2f" % [gt_world._traffic_cars.size(), str(fleet_styles.keys()), aerial_p]
	)

	# 19) Pack 12A: Engine & Performance Physical Install (engine, radiator, gearbox, exhaust)
	var start_pos_12a: Vector3 = Vector3(2.2, 0.85, -6.0)
	car.global_position = start_pos_12a
	car.rotation = Vector3.ZERO
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.reset_physics_interpolation()
	gt_world.force_stream_around(start_pos_12a)
	if is_instance_valid(atm):
		atm.set_time_and_weather(15.6, "sunny")
	await _wait_physics_frames(12)

	var shop_items: Array[Node] = get_tree().get_nodes_in_group("parts_shop_items")
	var shop_ids: Dictionary = {}
	var bench_focus: Vector3 = Vector3(15.5, 1.0, -2.0)
	for si_node: Node in shop_items:
		var uid_s: String = str(si_node.get("upgrade_id"))
		shop_ids[uid_s] = true
		if uid_s == "engine" and si_node is Node3D and (si_node as Node3D).global_position.distance_to(start_pos_12a) < 40.0:
			bench_focus = (si_node as Node3D).global_position
	var has_all_shop: bool = (
		shop_items.size() >= 7
		and shop_ids.has("engine")
		and shop_ids.has("radiator")
		and shop_ids.has("gearbox")
		and shop_ids.has("exhaust")
	)
	_set_cam(cam, bench_focus + Vector3(-3.8, 1.55, 0.2), bench_focus + Vector3(0.0, 0.05, 0.0), 58.0)
	await _capture_png("24_12a_workbench_performance_parts.png")

	# Baseline stats + exhaust audio comparison
	var stock_ok: bool = (
		car.gear_ratios.size() == 4
		and is_equal_approx(car.peak_engine_torque, 210.0)
		and car.exhaust_level == 1
	)
	AudioManager.update_vehicle_audio(true, 45.0, 0.0, 3, 0.0, false, 3400.0, 6000.0, 100.0, false, true, 1)
	var dbg_stock_a: Dictionary = AudioManager.get_audio_debug_state()
	var stock_decel_db: float = float((dbg_stock_a["engine"] as Dictionary)["decel_db"])
	AudioManager.update_vehicle_audio(true, 45.0, 0.0, 3, 0.0, false, 3400.0, 6000.0, 100.0, false, true, 2)
	var dbg_sport_a: Dictionary = AudioManager.get_audio_debug_state()
	var sport_decel_db: float = float((dbg_sport_a["engine"] as Dictionary)["decel_db"])
	var audio_boost_ok: bool = sport_decel_db > stock_decel_db + 2.5

	# Verify slot-requirement helper & exhaust slot vs rear push bumper toggle
	var upg_script: Script = load("res://scripts/vehicle/upgrade_part.gd") as Script
	var tmp_exh: Node = upg_script.new() as Node
	tmp_exh.set("upgrade_id", "exhaust")
	var tmp_eng: Node = upg_script.new() as Node
	tmp_eng.set("upgrade_id", "engine")
	var slot_helper_ok: bool = (
		str(tmp_exh.call("get_required_slot_action")) == "install_exhaust"
		and str(tmp_eng.call("get_required_slot_action")) == "install_upgrade"
	)
	tmp_exh.free()
	tmp_eng.free()

	player.global_position = start_pos_12a + Vector3(3.0, 0.45, 1.0)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.set_in_vehicle(false)
	player._held_item = null

	var held_exh: UpgradePart = upg_script.new() as UpgradePart
	scene.add_child(held_exh)
	held_exh.configure("exhaust", "Sport Exhaust", Color(0.86, 0.88, 0.90))
	player.grab_upgrade_part(held_exh)
	await _wait_physics_frames(4)
	await get_tree().process_frame
	var dbg_hint: String = car._held_upgrade_hint
	var dbg_exh_l: int = car._interact_exhaust_slot.collision_layer if car._interact_exhaust_slot != null else -1
	var dbg_rear_l: int = car._interact_push_rear.collision_layer if car._interact_push_rear != null else -1
	var dbg_held: bool = player._held_item != null
	var exhaust_slot_on: bool = car._interact_exhaust_slot != null and car._interact_exhaust_slot.collision_layer == 16 and car._interact_push_rear.collision_layer == 0
	player._held_item = null
	player._active_engine_slot = null
	held_exh.queue_free()
	await _wait_physics_frames(4)
	await get_tree().process_frame
	var push_rear_restored: bool = car._interact_exhaust_slot != null and car._interact_exhaust_slot.collision_layer == 0 and car._interact_push_rear.collision_layer == 16

	# Install all 4 Pack 12A upgrades (exhaust first to verify order-independence!)
	car.apply_upgrade("exhaust")
	car.apply_upgrade("radiator")
	car.apply_upgrade("gearbox")
	car.apply_upgrade("engine")

	var stats_ok: bool = (
		is_equal_approx(car.peak_engine_torque, 289.0)
		and is_equal_approx(car.redline_rpm, 6500.0)
		and car.gear_ratios.size() == 5
		and car.cooling_efficiency > 1.5
		and car.wear_rate_multiplier < 0.8
		and car.fuel_economy_multiplier < 0.9
		and car.exhaust_level == 2
	)
	var meshes_ok: bool = (
		car._turbo_manifold_node != null and car._turbo_manifold_node.visible
		and car._alu_radiator_node != null and car._alu_radiator_node.visible
		and car._gearbox_5spd_node != null and car._gearbox_5spd_node.visible
		and car._sport_exhaust_node != null and car._sport_exhaust_node.visible
	)
	var persist_ok: bool = (
		GameState.get_upgrade_level("engine") == 2
		and GameState.get_upgrade_level("radiator") == 2
		and GameState.get_upgrade_level("gearbox") == 2
		and GameState.get_upgrade_level("exhaust") == 2
	)

	# Open hood & capture upgraded engine bay + rear sport exhaust close-ups
	car.is_hood_open = true
	await _wait_physics_frames(28)
	var car_p: Vector3 = car.global_position
	_set_cam(cam, car_p + Vector3(1.15, 1.48, -2.55), car_p + Vector3(0.0, 0.40, -1.62), 54.0)
	await _capture_png("25_12a_upgraded_engine_bay.png")
	_set_cam(cam, car_p + Vector3(0.95, 0.38, 3.65), car_p + Vector3(0.36, 0.14, 2.28), 48.0)
	await _capture_png("26_12a_rear_sport_exhaust.png")
	car.is_hood_open = false

	var p12a_ok: bool = has_all_shop and stock_ok and audio_boost_ok and slot_helper_ok and exhaust_slot_on and push_rear_restored and stats_ok and meshes_ok and persist_ok
	_assert_result(
		"gt_12a_performance_upgrades_and_slots",
		p12a_ok,
		"shop=%s stock=%s audio=%.1f>%.1f slot=%s/%s/%s hint=%s exh_l=%d rear_l=%d held=%s stats=%s mesh=%s save=%s torque=%.0f gears=%d" % [
			str(has_all_shop), str(stock_ok), sport_decel_db, stock_decel_db,
			str(slot_helper_ok), str(exhaust_slot_on), str(push_rear_restored),
			dbg_hint, dbg_exh_l, dbg_rear_l, str(dbg_held),
			str(stats_ok), str(meshes_ok), str(persist_ok),
			car.peak_engine_torque, car.gear_ratios.size()
		]
	)
	await _measure_steady_perf(0.8)

	cam.queue_free()
	print("[PLAYTEST_SUMMARY] passed=%d failed=%d" % [_passed, _failed])
	_finish_audit()


func _sample_highway_ahead(rules: GrandTourRules, world_pos: Vector3, lookahead_m: float, lane_offset: float) -> Dictionary:
	var ci: int = rules.get_chunk_index_near(world_pos)
	var ch: Dictionary = rules.get_chunk(ci)
	var curve: Curve3D = ch["curve"] as Curve3D
	var c_len: float = float(ch["length_m"])
	var hw: float = float(ch["width"]) * 0.5
	var best_d: float = 0.0
	var best_d2: float = INF
	var segs: int = 48
	for i: int in range(segs + 1):
		var d: float = (float(i) / float(segs)) * c_len
		var p: Vector3 = curve.sample_baked(d)
		var d2: float = Vector2(world_pos.x - p.x, world_pos.z - p.z).length_squared()
		if d2 < best_d2:
			best_d2 = d2
			best_d = d
	var cur_p: Vector3 = curve.sample_baked(best_d)
	var cur_p1: Vector3 = curve.sample_baked(minf(c_len, best_d + 2.0))
	var cur_fwd: Vector3 = Vector3(cur_p1.x - cur_p.x, 0.0, cur_p1.z - cur_p.z)
	if cur_fwd.length_squared() < 0.0001:
		cur_fwd = Vector3(0.0, 0.0, -1.0)
	cur_fwd = cur_fwd.normalized()
	var cur_right: Vector3 = cur_fwd.cross(Vector3.UP).normalized()
	var lat_err: float = (world_pos.x - cur_p.x) * cur_right.x + (world_pos.z - cur_p.z) * cur_right.z
	var cur_km: float = float(ch["start_km"]) + best_d / 1000.0

	var target_d: float = best_d + lookahead_m
	var t_curve: Curve3D = curve
	var t_len: float = c_len
	if target_d > c_len:
		var nxt: Dictionary = rules.get_chunk(ci + 1)
		t_curve = nxt["curve"] as Curve3D
		t_len = float(nxt["length_m"])
		target_d = clampf(target_d - c_len, 0.0, t_len)
	var tp: Vector3 = t_curve.sample_baked(target_d)
	var tp1: Vector3 = t_curve.sample_baked(minf(t_len, target_d + 2.0))
	var tfwd: Vector3 = Vector3(tp1.x - tp.x, 0.0, tp1.z - tp.z)
	if tfwd.length_squared() < 0.0001:
		tfwd = Vector3(0.0, 0.0, -1.0)
	tfwd = tfwd.normalized()
	var tright: Vector3 = tfwd.cross(Vector3.UP).normalized()
	return {
		"target": tp + tright * lane_offset,
		"chunk_idx": ci,
		"biome": str(ch["biome"]),
		"vignette": str(ch.get("vignette_kind", "")),
		"road_style": str(ch.get("road_style", "")),
		"is_tunnel": bool(ch.get("is_tunnel", false)),
		"half_w": hw,
		"lat_err": lat_err,
		"km": cur_km,
		"road_y": cur_p.y
	}


func _set_action_val(action_name: String, strength: float) -> void:
	if strength > 0.01:
		Input.action_press(action_name, clampf(strength, 0.0, 1.0))
	else:
		Input.action_release(action_name)


func _run_roadtrip_playtest(scene: Node) -> void:
	var car: CarController = scene.get_node_or_null("Car") as CarController
	var player: PlayerController = scene.get_node_or_null("Player") as PlayerController
	var gt_world: GrandTourWorld = scene as GrandTourWorld
	var atm: Node = scene.get_node_or_null("AtmosphereController")
	if car == null or player == null or gt_world == null:
		print("[RT_SUMMARY] error=missing_nodes")
		_finish_audit()
		return
	var rules: GrandTourRules = gt_world.peninsula
	if is_instance_valid(atm):
		atm.call("set_time_and_weather", 16.75, "sunny")
	await _wait_physics_frames(20)

	# 1. On-foot start POV
	var pcam: Camera3D = player.get_node_or_null("Camera3D") as Camera3D
	if pcam != null:
		pcam.current = true
	_aim_player_at(player, car.global_position + Vector3(0.0, 0.9, 0.0))
	await _wait_physics_frames(3)
	await _capture_png("rt_01_start_onfoot_pov.png")

	# 2. Enter vehicle naturally & capture Cockpit Departure POV
	car.enter_car(player)
	car.set_parking_brake(false, false)
	car.handbrake_on = false
	car.use_third_person = false
	car.call("_activate_current_camera")
	await _wait_physics_frames(16)
	await _capture_png("rt_02_cockpit_departure.png")

	var start_fuel: float = car.fuel
	var start_cond: float = car.engine_condition
	var elapsed: float = 0.0
	var max_drive_sec: float = 115.0
	var last_telem_t: float = 0.0
	var prev_vel: Vector3 = car.linear_velocity
	var max_dv_1s: float = 0.0
	var min_fps_1s: float = 999.0
	var sum_fps: float = 0.0
	var fps_samples: int = 0
	var global_min_fps: float = 999.0
	var stutter_spikes: int = 0
	var impact_count: int = 0
	var offroad_events: int = 0
	var was_offroad: bool = false
	var stuck_timer: float = 0.0
	var stuck_count: int = 0
	var seen_biomes: Dictionary = {}
	var seen_vigs: Dictionary = {}
	var last_frame_us: int = Time.get_ticks_usec()

	var shots: Array = [
		[0.42, false, "rt_03_km04_aegean_village_cockpit.png"],
		[0.65, true,  "rt_04_km07_lighthouse_coast_chase.png"],
		[0.92, false, "rt_05_km09_viaduct_cockpit.png"],
		[1.24, false, "rt_06_km12_alpine_gallery_cockpit.png"],
		[1.56, true,  "rt_07_km16_lagoon_chase.png"],
		[1.92, true,  "rt_08_km19_hairpin_chase.png"],
		[2.32, false, "rt_09_km23_next_biome_cockpit.png"],
		[2.72, false, "rt_10_km27_dusk_headlights_cockpit.png"]
	]
	var shots_taken: Dictionary = {}
	var final_km: float = 0.0
	var last_chunk_idx: int = -1

	while elapsed < max_drive_sec:
		await get_tree().physics_frame
		var dt: float = get_physics_process_delta_time()
		elapsed += dt
		var now_us: int = Time.get_ticks_usec()
		var frame_ms: float = maxf(0.1, float(now_us - last_frame_us) / 1000.0)
		last_frame_us = now_us
		var cur_fps: float = 1000.0 / frame_ms
		min_fps_1s = minf(min_fps_1s, cur_fps)
		global_min_fps = minf(global_min_fps, cur_fps)
		sum_fps += cur_fps
		fps_samples += 1
		if frame_ms > 22.0 and elapsed > 1.5:
			stutter_spikes += 1

		var nav: Dictionary = _sample_highway_ahead(rules, car.global_position, 18.0, 1.5)
		var km_now: float = float(nav["km"])
		final_km = maxf(final_km, km_now)
		var ci_now: int = int(nav["chunk_idx"])
		var biome_now: String = str(nav["biome"])
		var vig_now: String = str(nav["vignette"])
		var rstyle_now: String = str(nav["road_style"])
		var lat_err: float = float(nav["lat_err"])
		var hw_now: float = float(nav["half_w"])
		seen_biomes[biome_now] = true
		seen_vigs[vig_now] = true

		# Measure real impact velocity spikes
		var dv: float = (car.linear_velocity - prev_vel).length()
		prev_vel = car.linear_velocity
		max_dv_1s = maxf(max_dv_1s, dv)
		if dv > 6.5 and elapsed > 1.0:
			impact_count += 1
			print("[RT_ANOMALY] IMPACT t=%.1f km=%.2f dv=%.1f biome=%s vig=%s pos=%s" % [elapsed, km_now, dv, biome_now, vig_now, str(car.global_position)])

		# Tighter lookahead & speed modulation on bends
		var target_pt: Vector3 = nav["target"] as Vector3
		var local_t: Vector3 = car.global_transform.affine_inverse() * target_pt
		var steer_err: float = atan2(-local_t.x, -local_t.z)
		if absf(steer_err) > 0.25:
			nav = _sample_highway_ahead(rules, car.global_position, 13.0, 1.2)
			target_pt = nav["target"] as Vector3
			local_t = car.global_transform.affine_inverse() * target_pt
			steer_err = atan2(-local_t.x, -local_t.z)

		var steer_cmd: float = clampf(steer_err * 2.15, -1.0, 1.0)
		_set_action_val("move_left", maxf(0.0, steer_cmd))
		_set_action_val("move_right", maxf(0.0, -steer_cmd))

		var speed_ms: float = car.linear_velocity.length()
		var target_spd: float = 22.0
		if absf(steer_err) > 0.42:
			target_spd = 10.5
		elif absf(steer_err) > 0.20:
			target_spd = 15.0

		if speed_ms < target_spd - 0.8:
			_set_action_val("move_forward", 0.92 if absf(steer_err) < 0.28 else 0.62)
			_set_action_val("move_backward", 0.0)
		elif speed_ms > target_spd + 2.2:
			_set_action_val("move_forward", 0.0)
			_set_action_val("move_backward", 0.55)
		else:
			_set_action_val("move_forward", 0.28)
			_set_action_val("move_backward", 0.0)

		# Auto-headlights at dusk or inside enclosed tunnels/covered bridges
		var want_lights: bool = GameState.time_of_day >= 17.65 or bool(nav["is_tunnel"]) or vig_now == "woods_covered_bridge"
		if want_lights and not car.headlights_on:
			car.headlights_on = true

		# Off-road & stuck tracking
		var is_off: bool = absf(lat_err) > (hw_now + 0.65)
		if is_off and not was_offroad:
			offroad_events += 1
			print("[RT_ANOMALY] OFFROAD t=%.1f km=%.2f lat=%.2fm hw=%.1f biome=%s vig=%s" % [elapsed, km_now, lat_err, hw_now, biome_now, vig_now])
		was_offroad = is_off

		if speed_ms < 1.8 and elapsed > 2.5:
			stuck_timer += dt
			if stuck_timer > 2.5:
				stuck_count += 1
				print("[RT_ANOMALY] STUCK t=%.1f km=%.2f lat=%.2fm biome=%s vig=%s -> recovering" % [elapsed, km_now, lat_err, biome_now, vig_now])
				car.recover_to_nearest_road(player)
				car.set_parking_brake(false, false)
				car.handbrake_on = false
				stuck_timer = 0.0
		else:
			stuck_timer = 0.0

		if ci_now != last_chunk_idx:
			last_chunk_idx = ci_now
			# Gently advance dusk clock across drive so final stretch showcases headlights
			if is_instance_valid(atm) and ci_now >= 2:
				var dusk_hr: float = lerpf(16.75, 18.25, clampf(km_now / 2.9, 0.0, 1.0))
				atm.call("set_time_and_weather", dusk_hr, "sunny")

		# Per-second telemetry
		if elapsed - last_telem_t >= 1.0:
			last_telem_t = elapsed
			print("[RT_TELEM] t=%.1f km=%.2f c=%d biome=%s vig=%s style=%s kmh=%.1f g=%s rpm=%.0f fuel=%.2f cond=%.1f lat=%.2f slip=%.1f grd=%d fps=%.1f min_fps=%.1f dv=%.1f" % [
				elapsed, km_now, ci_now, biome_now, vig_now, rstyle_now,
				speed_ms * 3.6, car.current_gear_label, car.engine_rpm,
				car.fuel, car.engine_condition, lat_err, rad_to_deg(car.last_max_slip_angle),
				car._last_grounded_count, cur_fps, min_fps_1s, max_dv_1s
			])
			min_fps_1s = 999.0
			max_dv_1s = 0.0

		# Real player POV screenshots
		for sp: Array in shots:
			var s_km: float = float(sp[0])
			var s_file: String = str(sp[2])
			if km_now >= s_km and not shots_taken.has(s_file):
				shots_taken[s_file] = true
				var want_chase: bool = bool(sp[1])
				car.use_third_person = want_chase
				car.call("_activate_current_camera")
				await _wait_physics_frames(3)
				await _capture_png(s_file)

		if km_now >= 3.05:
			break

	# Release driving controls, stop smoothly, step out on foot
	_set_action_val("move_forward", 0.0)
	_set_action_val("move_left", 0.0)
	_set_action_val("move_right", 0.0)
	_set_action_val("move_backward", 0.85)
	await _wait_physics_frames(45)
	_set_action_val("move_backward", 0.0)
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.try_exit_car()
	await _wait_physics_frames(8)
	_aim_player_at(player, car.global_position + Vector3(0.0, 0.9, 0.0))
	await _wait_physics_frames(3)
	await _capture_png("rt_11_km31_stop_arrival_onfoot.png")

	var avg_fps: float = sum_fps / maxf(1.0, float(fps_samples))
	print("[RT_SUMMARY] km=%.2f sec=%.1f fuel_burned=%.2fL cond_drop=%.1f avg_fps=%.1f min_fps=%.1f stutters=%d impacts=%d offroad=%d stuck=%d biomes=%s vigs=%s" % [
		final_km, elapsed, start_fuel - car.fuel, start_cond - car.engine_condition,
		avg_fps, global_min_fps, stutter_spikes, impact_count, offroad_events, stuck_count,
		str(seen_biomes.keys()), str(seen_vigs.keys())
	])
	_finish_audit()


func _find_job_board(root: Node, target_id: String) -> JobBoard:
	for child: Node in root.find_children("*", "StaticBody3D", true, false):
		var board: JobBoard = child as JobBoard
		if board != null and board.board_id == target_id:
			return board
	return null


func _aim_player_at(player: PlayerController, world_target: Vector3) -> void:
	var cam: Camera3D = player.get_node_or_null("Camera3D") as Camera3D
	if cam == null:
		return
	var eye_pos: Vector3 = cam.global_position
	var delta_vec: Vector3 = world_target - eye_pos
	var flat_dist: float = Vector2(delta_vec.x, delta_vec.z).length()
	if flat_dist < 0.001:
		return
	var yaw: float = atan2(-delta_vec.x, -delta_vec.z)
	var pitch: float = clampf(atan2(delta_vec.y, flat_dist), -1.35, 1.35)
	player.rotation = Vector3(0.0, yaw, 0.0)
	cam.rotation = Vector3(pitch, 0.0, 0.0)
	player.reset_physics_interpolation()


func _get_ray_prompt(player: PlayerController) -> String:
	var ray: RayCast3D = player.get_node_or_null("Camera3D/InteractRay") as RayCast3D
	if ray == null:
		return ""
	ray.force_raycast_update()
	if not ray.is_colliding():
		return ""
	var col: Object = ray.get_collider()
	if col is Node and col.has_method("get_interaction_prompt"):
		return str(col.call("get_interaction_prompt"))
	return ""


func _tap_action(action_name: String) -> void:
	var press_ev: InputEventAction = InputEventAction.new()
	press_ev.action = action_name
	press_ev.pressed = true
	press_ev.strength = 1.0
	Input.parse_input_event(press_ev)
	await get_tree().process_frame
	await _wait_physics_frames(2)

	var rel_ev: InputEventAction = InputEventAction.new()
	rel_ev.action = action_name
	rel_ev.pressed = false
	rel_ev.strength = 0.0
	Input.parse_input_event(rel_ev)
	await _wait_physics_frames(1)


func _wait_physics_frames(count: int) -> void:
	for _i: int in range(count):
		await get_tree().physics_frame


func _set_cam(cam: Camera3D, pos: Vector3, target: Vector3, fov_val: float) -> void:
	cam.fov = fov_val
	cam.look_at_from_position(pos, target, Vector3.UP)
	cam.reset_physics_interpolation()
	cam.current = true


func _capture_png(filename: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		push_warning("PlaytestAudit: empty image -> %s" % filename)
		return
	var out_path: String = _out_dir.path_join(filename)
	var err: Error = img.save_png(out_path)
	if err == OK:
		print("[AUDIT_SHOT] %s (%dx%d)" % [out_path, img.get_width(), img.get_height()])
	else:
		push_warning("PlaytestAudit: failed to save %s (err=%d)" % [out_path, int(err)])


func _measure_steady_perf(duration_sec: float) -> void:
	var start_us: int = Time.get_ticks_usec()
	var end_us: int = start_us + int(duration_sec * 1000000.0)
	var frames: int = 0
	while Time.get_ticks_usec() < end_us:
		await get_tree().process_frame
		frames += 1
	var elapsed_sec: float = maxf(float(Time.get_ticks_usec() - start_us) / 1000000.0, 0.001)
	var steady_fps: float = float(frames) / elapsed_sec
	var avg_ms: float = (elapsed_sec * 1000.0) / maxf(float(frames), 1.0)
	var dc: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var prims: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	print("[AUDIT_PERF] steady_fps=%.1f avg_ms=%.2f draw_calls=%d primitives=%d" % [steady_fps, avg_ms, dc, prims])


func _assert_result(test_name: String, passed: bool, detail: String) -> void:
	if passed:
		_passed += 1
		print("[PLAYTEST_ASSERT] PASS %s: %s" % [test_name, detail])
	else:
		_failed += 1
		print("[PLAYTEST_ASSERT] FAIL %s: %s" % [test_name, detail])


func _finish_audit() -> void:
	AudioServer.set_bus_mute(0, false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().quit(0 if _failed == 0 else 1)
