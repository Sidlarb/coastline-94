class_name PlayerController
extends CharacterBody3D

@export var walk_speed: float = 4.6
@export var sprint_speed: float = 7.0
@export var jump_velocity: float = 4.6
@export var mouse_sensitivity: float = 0.0022
@export var gravity_scale: float = 1.15

var _gravity: float = 9.8
var _in_vehicle: bool = false
var is_in_remote_vehicle: bool = false
var remote_vehicle_owner_id: int = 0
var remote_vehicle_seat_index: int = 0
var _remote_vehicle_proxy: Node3D = null
var _remote_seat_yaw: float = 0.0
var _remote_seat_pitch: float = -0.04
var _remote_seat_cooldown: float = 0.0
const HOLD_DEPTH_DEFAULT: float = 1.35
const HOLD_DEPTH_MIN: float = 0.72
const HOLD_DEPTH_MAX: float = 2.35
const HOLD_COLLISION_MASK: int = 1 | 4 | 8 # World, Vehicle, Cargo/Gear/UpgradePart

var _held_item: RigidBody3D = null
var _held_rot_euler: Vector3 = Vector3.ZERO
var _hold_depth: float = HOLD_DEPTH_DEFAULT
var _is_rotating_item: bool = false
var _held_query_shape: Shape3D = null
var _held_shape_local_offset: Vector3 = Vector3.ZERO
var _held_query_params: PhysicsShapeQueryParameters3D = null
var _held_world_pos: Vector3 = Vector3.ZERO
var _held_world_basis: Basis = Basis.IDENTITY
var _held_local_basis: Basis = Basis.IDENTITY
var _active_target: Node = null
var _active_engine_slot: InteractablePart = null
var _hold_default_local: Vector3 = Vector3(0.0, -0.22, -1.22)
var _hold_probe_shape: SphereShape3D = null
var _highlight_overlay: StandardMaterial3D = null
var _highlighted_meshes: Array[MeshInstance3D] = []
var _highlighted_node: Node = null

var is_pushing_car: bool = false
var _push_car: CarController = null
var _push_mode: String = ""
var _push_look_yaw: float = 0.0
var _push_look_pitch: float = -0.14
var _push_bob_phase: float = 0.0
var _push_step_sfx_timer: float = 0.0
var _push_hands_root: Node3D = null
var _left_arm_pivot: Node3D = null
var _right_arm_pivot: Node3D = null
var _default_cam_y: float = 1.54
var _push_move_in: float = 0.0
var _push_brace: bool = false
var _push_ground_y_offset: float = -0.24

var active_nozzle_kind: String = ""
var _nozzle_source: Node3D = null
var _nozzle_anchor_local: Vector3 = Vector3.ZERO
var _nozzle_max_reach: float = 8.2
var _nozzle_firing_override: bool = false
var _nozzle_sfx_cooldown: float = 0.0
var _nozzle_toast_cooldown: float = 0.0
var _nozzle_sway_time: float = 0.0
var _nozzle_rig: Node3D = null
var _nozzle_base_local: Vector3 = Vector3(0.28, -0.24, -0.44)
var _footstep_dist: float = 0.0
var _was_on_floor: bool = true
var last_footstep_surface: String = ""
var _fuel_nozzle_mesh: Node3D = null
var _wash_wand_mesh: Node3D = null
var _wand_spray_particles: GPUParticles3D = null
var _hose_root: Node3D = null
var _hose_segments: Array[Node3D] = []
var _hose_grip_local: Vector3 = Vector3(0.0, -0.09, 0.08)

@onready var _camera: Camera3D = $Camera3D
@onready var _interact_ray: RayCast3D = $Camera3D/InteractRay
@onready var _hold_point: Marker3D = $Camera3D/HoldPoint
@onready var _collision_shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group("player")
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)) * gravity_scale
	collision_layer = 2 # Layer 2: Player
	collision_mask = 5  # Layer 1: World + Layer 3: Vehicle
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_camera.current = true
	_camera.cull_mask &= ~(1 << 10) # Exclude Layer 11 (local FPP head mesh)
	_default_cam_y = _camera.position.y
	_hold_default_local = _hold_point.position
	_build_push_hands_rig()
	_build_handheld_nozzle_rigs()
	_hold_probe_shape = SphereShape3D.new()
	_hold_probe_shape.radius = 0.22
	_highlight_overlay = StandardMaterial3D.new()
	_highlight_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_highlight_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_highlight_overlay.albedo_color = Color(1.0, 0.88, 0.48, 0.24)
	_highlight_overlay.render_priority = 2


func _process(delta: float) -> void:
	if _nozzle_sfx_cooldown > 0.0:
		_nozzle_sfx_cooldown = maxf(0.0, _nozzle_sfx_cooldown - delta)
	if _nozzle_toast_cooldown > 0.0:
		_nozzle_toast_cooldown = maxf(0.0, _nozzle_toast_cooldown - delta)
	if _remote_seat_cooldown > 0.0:
		_remote_seat_cooldown = maxf(0.0, _remote_seat_cooldown - delta)
	if is_in_remote_vehicle:
		_update_remote_vehicle_seat(delta)
		return
	if is_pushing_car and is_instance_valid(_push_car):
		_sync_push_visuals(delta)
	if active_nozzle_kind != "" and not _in_vehicle:
		_sync_nozzle_visuals(delta)
	if _held_item != null and not _in_vehicle:
		_hold_point.position = _hold_default_local
	else:
		_hold_point.position = _hold_default_local


func _unhandled_input(event: InputEvent) -> void:
	if GameState.is_map_editor_active:
		return
	if GameState.is_admin_panel_open and (event is InputEventMouseMotion or event is InputEventMouseButton):
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and DisplayServer.get_name() != "headless":
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				return
		if _held_item != null and not _in_vehicle and mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_hold_depth = clampf(_hold_depth + 0.14, HOLD_DEPTH_MIN, HOLD_DEPTH_MAX)
				get_viewport().set_input_as_handled()
				return
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_hold_depth = clampf(_hold_depth - 0.14, HOLD_DEPTH_MIN, HOLD_DEPTH_MAX)
				get_viewport().set_input_as_handled()
				return
			elif mb.button_index == MOUSE_BUTTON_MIDDLE:
				_held_rot_euler = Vector3.ZERO
				get_viewport().set_input_as_handled()
				return

	if _in_vehicle:
		return

	if is_in_remote_vehicle:
		if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var mm_rem: InputEventMouseMotion = event as InputEventMouseMotion
			_remote_seat_yaw = clampf(_remote_seat_yaw - mm_rem.relative.x * mouse_sensitivity, -1.55, 1.55)
			_remote_seat_pitch = clampf(_remote_seat_pitch - mm_rem.relative.y * mouse_sensitivity, -0.95, 0.95)
			return
		if event.is_action_pressed("interact") and _remote_seat_cooldown <= 0.0:
			if _active_target != null and _active_target is InteractablePart:
				var rem_act: String = (_active_target as InteractablePart).part_action
				if rem_act in ["toggle_door_l", "toggle_door_r", "driver_window_switch"]:
					_active_target.call("interact", self)
					_remote_seat_cooldown = 0.22
					get_viewport().set_input_as_handled()
					return
			exit_remote_vehicle_seat(false)
			get_viewport().set_input_as_handled()
		return

	if not is_pushing_car and not GameState.is_seated_on_bench:
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_BACKSPACE:
			var rec_car: CarController = GameState.get_active_vehicle(global_position)
			if rec_car != null:
				rec_car.recover_to_nearest_road(self)
				get_viewport().set_input_as_handled()
				return
		if event is InputEventMouseButton:
			var mb_hb: InputEventMouseButton = event as InputEventMouseButton
			if mb_hb.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _held_item == null and active_nozzle_kind == "":
				if mb_hb.button_index == MOUSE_BUTTON_LEFT and _active_target is InteractablePart and (_active_target as InteractablePart).part_action == "toggle_handbrake":
					_trigger_interact(_active_target)
					get_viewport().set_input_as_handled()
					return
				if mb_hb.button_index == MOUSE_BUTTON_RIGHT and _active_target is InteractablePart and (_active_target as InteractablePart).part_action == "cycle_radio":
					_trigger_interact(_active_target)
					get_viewport().set_input_as_handled()
					return
				if mb_hb.button_index == MOUSE_BUTTON_LEFT and _active_target is InteractablePart and (_active_target as InteractablePart).part_action == "cycle_radio":
					var p_node: Node = _active_target
					while p_node != null and not (p_node is CarController):
						p_node = p_node.get_parent()
					if p_node is CarController:
						(p_node as CarController).next_car_radio_track()
					get_viewport().set_input_as_handled()
					return

	if is_pushing_car:
		if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var mm_push: InputEventMouseMotion = event as InputEventMouseMotion
			_push_look_yaw = clampf(_push_look_yaw - mm_push.relative.x * mouse_sensitivity, -1.35, 1.35)
			_push_look_pitch = clampf(_push_look_pitch - mm_push.relative.y * mouse_sensitivity, -0.95, 0.85)
			return
		if event.is_action_pressed("interact"):
			exit_car_push("Let go of the car.")
			get_viewport().set_input_as_handled()
		return

	if GameState.is_seated_on_bench:
		if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var mm_sit: InputEventMouseMotion = event as InputEventMouseMotion
			rotate_y(-mm_sit.relative.x * mouse_sensitivity)
			_camera.rotation.x = clampf(_camera.rotation.x - mm_sit.relative.y * mouse_sensitivity, -0.95, 1.05)
			return
		if event.is_action_pressed("interact") or event.is_action_pressed("jump_handbrake"):
			stand_up_from_bench()
			get_viewport().set_input_as_handled()
		return

	if _held_item != null and Input.is_action_pressed("rotate_item"):
		_is_rotating_item = true
		if event is InputEventMouseMotion:
			var mm_box: InputEventMouseMotion = event as InputEventMouseMotion
			_held_rot_euler.y += mm_box.relative.x * 0.0085
			_held_rot_euler.x = clampf(_held_rot_euler.x + mm_box.relative.y * 0.0085, -1.45, 1.45)
			get_viewport().set_input_as_handled()
			return
	else:
		_is_rotating_item = false

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		rotate_y(-mm.relative.x * mouse_sensitivity)
		_camera.rotation.x = clampf(_camera.rotation.x - mm.relative.y * mouse_sensitivity, -1.38, 1.38)
		return

	if active_nozzle_kind != "":
		if event.is_action_pressed("interact"):
			release_nozzle(true)
			get_viewport().set_input_as_handled()
		return

	if _held_item != null:
		if event is InputEventKey:
			var rke: InputEventKey = event as InputEventKey
			if rke.pressed and not rke.echo:
				var sign_dir: float = -1.0 if rke.shift_pressed else 1.0
				if rke.keycode == KEY_Q:
					_held_rot_euler.y += deg_to_rad(45.0) * sign_dir
					get_viewport().set_input_as_handled()
					return
				elif rke.keycode == KEY_R:
					_held_rot_euler.x += deg_to_rad(45.0) * sign_dir
					get_viewport().set_input_as_handled()
					return
				elif rke.keycode == KEY_T:
					_held_rot_euler.z += deg_to_rad(45.0) * sign_dir
					get_viewport().set_input_as_handled()
					return
				elif rke.keycode == KEY_X:
					_held_rot_euler = Vector3.ZERO
					get_viewport().set_input_as_handled()
					return
		if event.is_action_pressed("interact"):
			if _held_item is UpgradePart and _active_engine_slot != null:
				_install_held_upgrade(_active_engine_slot)
			elif _try_store_held_item_in_glovebox():
				pass
			elif _held_item is RoadGearItem and _try_use_held_gear_on_target():
				pass
			else:
				_drop_held_item(false)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("throw_item"):
			_drop_held_item(true)
			get_viewport().set_input_as_handled()
	else:
		if event.is_action_pressed("interact") and _active_target != null:
			_trigger_interact(_active_target)
			get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if GameState.is_map_editor_active:
		if is_pushing_car:
			exit_car_push()
		if active_nozzle_kind != "":
			release_nozzle(false)
		return
	if _in_vehicle or is_in_remote_vehicle or GameState.is_seated_on_bench:
		if GameState.is_seated_on_bench:
			velocity = Vector3.ZERO
			GameState.set_interaction_prompt("[E / Space] Stand  •  [F] Light • [G] Smoke • [J] Coffee • [K] Drink • [Tab] Map")
		return

	if is_pushing_car:
		_process_car_push_physics(delta)
		return

	# Movement
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump_handbrake"):
		velocity.y = jump_velocity

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var move_dir: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var target_speed: float = sprint_speed if Input.is_action_pressed("sprint") else walk_speed

	if move_dir.length_squared() > 0.01:
		velocity.x = move_dir.x * target_speed
		velocity.z = move_dir.z * target_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, target_speed * 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, target_speed * 10.0 * delta)

	move_and_slide()

	# Lightweight void-fall rescue safety net
	if global_position.y < -18.0:
		var rescue_car: CarController = GameState.get_active_vehicle(global_position)
		if rescue_car != null and rescue_car.global_position.y < -15.0:
			rescue_car.recover_to_nearest_road(self)
		elif rescue_car != null:
			global_position = rescue_car.global_transform * Vector3(-2.4, 0.45, 0.0)
		else:
			global_position = Vector3(6.2, 0.8, -3.5)
		velocity = Vector3.ZERO
		reset_physics_interpolation()
		GameState.show_toast("Returned to roadside.")

	# Surface-aware footsteps & landing thud
	var on_floor_now: bool = is_on_floor()
	if (not _was_on_floor) and on_floor_now:
		var land_surf: String = detect_ground_surface()
		last_footstep_surface = land_surf
		AudioManager.play_sfx("step_" + land_surf, -10.5, randf_range(0.76, 0.88))
		_footstep_dist = 0.0
	elif on_floor_now:
		var horiz_spd: float = Vector2(velocity.x, velocity.z).length()
		if horiz_spd > 0.6:
			_footstep_dist += horiz_spd * delta
			var sprinting: bool = Input.is_action_pressed("sprint")
			var stride: float = 2.45 if sprinting else 1.95
			if _footstep_dist >= stride:
				_footstep_dist = 0.0
				var surf: String = detect_ground_surface()
				last_footstep_surface = surf
				AudioManager.play_sfx("step_" + surf, -10.0 if sprinting else -14.0, randf_range(0.92, 1.08))
		else:
			_footstep_dist = minf(_footstep_dist, 0.8)
	_was_on_floor = on_floor_now

	# Raycast interaction & continuous fuel pumping
	_update_interaction(delta)

	# Collision-aware swept held-item positioning (solid hitbox + surface sliding)
	if _held_item != null and not _in_vehicle:
		_update_held_item_physics(delta)


func detect_ground_surface() -> String:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0.0, 0.5, 0.0),
		global_position + Vector3(0.0, -1.4, 0.0),
		1
	)
	q.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		var col: Object = hit.get("collider")
		if col is Node:
			var n: Node = col as Node
			var path_name: String = (n.name + "/" + (n.get_parent().name if n.get_parent() != null else "")).to_lower()
			if path_name.contains("motelroom") or path_name.contains("diner") or path_name.contains("wood") or path_name.contains("deck") or path_name.contains("dock") or path_name.contains("pier") or path_name.contains("minimart"):
				return "wood"
			if path_name.contains("terrain") or path_name.contains("dirt") or path_name.contains("shoulder") or path_name.contains("rock"):
				return "dirt"
	return "asphalt"


func _update_interaction(delta: float) -> void:
	_active_engine_slot = null
	var held_upg_id: String = ""
	if _held_item is UpgradePart:
		held_upg_id = (_held_item as UpgradePart).upgrade_id
	var player_car: Node = GameState.get_active_vehicle(global_position)
	for veh: Node in get_tree().get_nodes_in_group("player_vehicle"):
		if veh != null and veh.has_method("set_held_upgrade_hint"):
			veh.call("set_held_upgrade_hint", held_upg_id if veh == player_car else "")
	if active_nozzle_kind != "":
		_update_active_nozzle(delta)
		return
	if _held_item != null:
		if _held_item is UpgradePart:
			_interact_ray.force_raycast_update()
			if _interact_ray.is_colliding():
				var col: Object = _interact_ray.get_collider()
				if col is InteractablePart:
					var slot_part: InteractablePart = col as InteractablePart
					if slot_part.part_action in ["install_upgrade", "install_exhaust"]:
						_active_engine_slot = slot_part
						var up_part: UpgradePart = _held_item as UpgradePart
						if up_part.get_required_slot_action() == slot_part.part_action:
							GameState.set_interaction_prompt("[E] Install: %s" % up_part.upgrade_name)
						elif up_part.upgrade_id == "exhaust":
							GameState.set_interaction_prompt("[Wrong Slot] Install %s under the rear bumper" % up_part.upgrade_name)
						else:
							GameState.set_interaction_prompt("[Wrong Slot] Open the hood to install %s" % up_part.upgrade_name)
						_set_highlighted_target(_active_engine_slot)
						_active_target = null
						return
		elif _held_item is RoadGearItem:
			var gear_prompt: String = _get_held_gear_context_prompt(_held_item as RoadGearItem)
			if not gear_prompt.is_empty():
				GameState.set_interaction_prompt(gear_prompt)
				_active_target = null
				return
		var gb_prompt: String = _get_held_glovebox_prompt()
		if not gb_prompt.is_empty():
			GameState.set_interaction_prompt(gb_prompt)
			_active_target = null
			return
		_set_highlighted_target(null)
		if Input.is_action_pressed("rotate_item"):
			GameState.set_interaction_prompt("[Move Mouse] Free Rotate  |  [Wheel] Reach (%.1fm)  |  [X/MMB] Level" % _hold_depth)
		else:
			GameState.set_interaction_prompt("[E] Place  |  [Wheel] Reach (%.1fm)  |  [Q] Yaw • [R] Pitch • [T] Roll  |  [X/MMB] Level  |  [RMB] Toss" % _hold_depth)
		_active_target = null
		return

	_interact_ray.force_raycast_update()
	if _interact_ray.is_colliding():
		var collider: Object = _interact_ray.get_collider()
		if collider is Node and collider.has_method("get_interaction_prompt"):
			# Strict cabin reach & solid occlusion checks so players can't hit cabin controls from trunk/closed panels
			if collider is InteractablePart:
				var ipart: InteractablePart = collider as InteractablePart
				var icar: Node = ipart.get_car()
				if icar != null and icar.has_method("can_player_reach_cabin_control"):
					var act: String = ipart.part_action
					if not bool(icar.call("can_player_reach_cabin_control", act, self, ipart)):
						_active_target = null
						_set_highlighted_target(null)
						GameState.set_interaction_prompt("")
						return
					if act in ["toggle_handbrake", "toggle_glovebox", "cycle_radio", "driver_window_switch", "toggle_door_l_latch", "toggle_door_r_latch"]:
						var c_hit_pt: Vector3 = _interact_ray.get_collision_point()
						var c_hit_dist: float = _camera.global_position.distance_to(c_hit_pt)
						var c_space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
						var c_occ_q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(_camera.global_position, c_hit_pt, 5)
						c_occ_q.exclude = [get_rid()]
						var c_occ_hit: Dictionary = c_space.intersect_ray(c_occ_q)
						if not c_occ_hit.is_empty():
							var c_occ_dist: float = _camera.global_position.distance_to(c_occ_hit["position"] as Vector3)
							if c_occ_dist < c_hit_dist - 0.12:
								_active_target = null
								_set_highlighted_target(null)
								GameState.set_interaction_prompt("")
								return

			# Occlusion check: prevent grabbing cargo crates straight through closed car walls/pillars
			if collider is CargoItem:
				var hit_pt: Vector3 = _interact_ray.get_collision_point()
				var hit_dist: float = _camera.global_position.distance_to(hit_pt)
				var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
				var occ_q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(_camera.global_position, hit_pt, 5)
				occ_q.exclude = [get_rid()]
				var occ_hit: Dictionary = space.intersect_ray(occ_q)
				if not occ_hit.is_empty():
					var occ_dist: float = _camera.global_position.distance_to(occ_hit["position"] as Vector3)
					if occ_dist < hit_dist - 0.14:
						_active_target = null
						_set_highlighted_target(null)
						GameState.set_interaction_prompt("")
						return

			_active_target = collider as Node
			_set_highlighted_target(_active_target)
			GameState.set_interaction_prompt(str(_active_target.call("get_interaction_prompt")))

			# Continuous hold-to-pump fuel support
			if _active_target.has_method("hold_interact") and Input.is_action_pressed("interact"):
				_active_target.call("hold_interact", delta)
			return

	_active_target = null
	_set_highlighted_target(null)
	GameState.set_interaction_prompt("")


func _set_highlighted_target(target: Node) -> void:
	if target == _highlighted_node:
		return
	for old_mesh: MeshInstance3D in _highlighted_meshes:
		if is_instance_valid(old_mesh):
			old_mesh.material_overlay = null
	_highlighted_meshes.clear()
	_highlighted_node = target
	if target == null:
		return
	if target is InteractablePart:
		var part: InteractablePart = target as InteractablePart
		for m: MeshInstance3D in part.get_highlight_meshes():
			m.material_overlay = _highlight_overlay
			_highlighted_meshes.append(m)
	elif target is RoadGearItem:
		for m2: MeshInstance3D in (target as RoadGearItem).get_highlight_meshes():
			m2.material_overlay = _highlight_overlay
			_highlighted_meshes.append(m2)
	else:
		for child: Node in target.get_children():
			var mesh: MeshInstance3D = child as MeshInstance3D
			if mesh != null:
				mesh.material_overlay = _highlight_overlay
				_highlighted_meshes.append(mesh)


func _trigger_interact(target: Node) -> void:
	if target is CargoItem:
		var item: CargoItem = target as CargoItem
		var was_in_trunk: bool = item.is_secured_in_trunk
		var orig_xform: Transform3D = item.global_transform
		_held_item = item
		_held_rot_euler = Vector3.ZERO
		_hold_depth = HOLD_DEPTH_DEFAULT
		_is_rotating_item = false
		item.pickup(_hold_point)
		if item.has_meta("pre_glovebox_scale"):
			item.scale = item.get_meta("pre_glovebox_scale") as Vector3
			item.remove_meta("pre_glovebox_scale")
		_begin_held_item_tracking(item, orig_xform)
		AudioManager.play_sfx("box_pickup", -8.0, 1.0)
		var cnm_pick: Node = get_tree().root.get_node_or_null("ConvoyNetManager")
		if cnm_pick != null and cnm_pick.has_method("on_local_cargo_picked_up"):
			cnm_pick.call("on_local_cargo_picked_up", item)
		if was_in_trunk:
			var car: Node = GameState.get_active_vehicle(global_position)
			if car != null and car.has_method("notify_cargo_removed"):
				car.call("notify_cargo_removed")
	elif target is RoadGearItem:
		var gear: RoadGearItem = target as RoadGearItem
		if gear.is_pocket_item():
			var msg: String = GameState.pocket_gear(gear.gear_kind)
			AudioManager.play_sfx("box_pickup", -7.5, 1.18)
			if not msg.is_empty():
				GameState.show_toast(msg)
			_set_highlighted_target(null)
			_active_target = null
			gear.queue_free()
			return
		var was_gear_in_trunk: bool = gear.is_secured_in_trunk
		var orig_gear_xform: Transform3D = gear.global_transform
		_held_item = gear
		_held_rot_euler = Vector3.ZERO
		_hold_depth = HOLD_DEPTH_DEFAULT
		_is_rotating_item = false
		gear.pickup(_hold_point)
		if gear.has_meta("pre_glovebox_scale"):
			gear.scale = gear.get_meta("pre_glovebox_scale") as Vector3
			gear.remove_meta("pre_glovebox_scale")
		_begin_held_item_tracking(gear, orig_gear_xform)
		AudioManager.play_sfx("box_pickup", -8.0, 1.08)
		if was_gear_in_trunk:
			var car_g: Node = GameState.get_active_vehicle(global_position)
			if car_g != null and car_g.has_method("notify_cargo_removed"):
				car_g.call("notify_cargo_removed")
	elif target is UpgradePart:
		grab_upgrade_part(target as UpgradePart)
	elif target.has_method("interact"):
		target.call("interact", self)


func _get_held_gear_context_prompt(gear: RoadGearItem) -> String:
	_interact_ray.force_raycast_update()
	if not _interact_ray.is_colliding():
		return ""
	var col: Object = _interact_ray.get_collider()
	if gear.gear_kind == "jerrycan":
		if col is InteractablePart and (col as InteractablePart).part_action == "refuel_cap":
			return "[E] Pour Fuel From Jerrycan (%.1f L)" % GameState.jerrycan_fuel
		if col is FuelPump:
			return "[E] Refill Jerrycan (%.1f/10 L)" % GameState.jerrycan_fuel
	elif gear.gear_kind == "toolbox":
		if col is InteractablePart and (col as InteractablePart).part_action == "install_upgrade":
			return "[E] Repair Engine With Toolbox"
	return ""


func _try_use_held_gear_on_target() -> bool:
	var gear: RoadGearItem = _held_item as RoadGearItem
	if gear == null:
		return false
	_interact_ray.force_raycast_update()
	if not _interact_ray.is_colliding():
		return false
	var col: Object = _interact_ray.get_collider()
	if gear.gear_kind == "jerrycan":
		if col is InteractablePart and (col as InteractablePart).part_action == "refuel_cap":
			var part_f: InteractablePart = col as InteractablePart
			var car_f: CarController = part_f.get_car() as CarController
			if car_f != null:
				car_f.refuel_from_jerrycan()
				return true
		elif col is FuelPump:
			var room: float = maxf(0.0, 10.0 - GameState.jerrycan_fuel)
			if room <= 0.1:
				GameState.show_toast("Jerrycan is already full (10 L).")
				return true
			var cost: int = maxi(1, int(ceil(room * 1.2)))
			if not GameState.spend_money(cost):
				GameState.show_toast("Not enough cash! ($%d needed)" % cost)
				return true
			GameState.jerrycan_fuel = 10.0
			AudioManager.play_sfx("glug", -5.0, 1.04)
			GameState.show_toast("Jerrycan refilled! (10.0 L • -$%d)" % cost)
			GameState.save_game()
			return true
	elif gear.gear_kind == "toolbox":
		if col is InteractablePart and (col as InteractablePart).part_action == "install_upgrade":
			var part_t: InteractablePart = col as InteractablePart
			var car_t: CarController = part_t.get_car() as CarController
			if car_t != null:
				car_t.repair_with_toolbox()
				return true
	return false


var _pre_bench_pos: Vector3 = Vector3.ZERO


func sit_on_bench(seat_pos: Vector3, look_yaw: float) -> void:
	if _in_vehicle or GameState.is_seated_on_bench:
		return
	if active_nozzle_kind != "":
		release_nozzle(false)
	_pre_bench_pos = global_position
	GameState.is_seated_on_bench = true
	velocity = Vector3.ZERO
	_collision_shape.disabled = true
	global_position = seat_pos
	rotation = Vector3(0.0, look_yaw, 0.0)
	_camera.rotation = Vector3(-0.04, 0.0, 0.0)
	_set_highlighted_target(null)
	AudioManager.play_sfx("box_drop", -12.0, 0.82)
	GameState.show_toast("Taking in the view. [J] Coffee • [G] Smoke • [K] Drink • [E/Space] Stand")


func stand_up_from_bench() -> void:
	if not GameState.is_seated_on_bench:
		return
	GameState.is_seated_on_bench = false
	global_position = _pre_bench_pos
	_collision_shape.disabled = false
	velocity = Vector3.ZERO
	_camera.rotation.z = 0.0
	GameState.set_interaction_prompt("")
	GameState.show_toast("You stand up.")


func is_holding_item() -> bool:
	return _held_item != null


func grab_upgrade_part(part: UpgradePart) -> void:
	if _held_item != null or part == null:
		return
	var orig_part_xform: Transform3D = part.global_transform
	_held_item = part
	_held_rot_euler = Vector3.ZERO
	_is_rotating_item = false
	part.pickup(_hold_point)
	_begin_held_item_tracking(part, orig_part_xform)
	AudioManager.play_sfx("box_pickup", -8.0, 1.12)


func _begin_held_item_tracking(item: RigidBody3D, orig_xform: Transform3D) -> void:
	_held_query_shape = null
	_held_shape_local_offset = Vector3.ZERO
	var cs_node: CollisionShape3D = null
	for ch: Node in item.get_children():
		if ch is CollisionShape3D:
			cs_node = ch as CollisionShape3D
			break
	if cs_node == null:
		cs_node = item.find_child("*", true, false) as CollisionShape3D
	if cs_node != null and cs_node.shape != null:
		_held_query_shape = cs_node.shape.duplicate() as Shape3D
		_held_shape_local_offset = cs_node.position
	if _held_query_shape == null:
		var fb: BoxShape3D = BoxShape3D.new()
		if item is CargoItem:
			fb.size = (item as CargoItem).box_size
		else:
			fb.size = Vector3(0.32, 0.24, 0.32)
		_held_query_shape = fb
	_held_query_params = PhysicsShapeQueryParameters3D.new()
	_held_query_params.shape = _held_query_shape
	_held_query_params.collision_mask = HOLD_COLLISION_MASK
	_held_query_params.exclude = [get_rid(), item.get_rid()]
	_held_query_params.margin = 0.002

	item.top_level = true
	_held_world_basis = orig_xform.basis.orthonormalized()
	_held_world_pos = orig_xform.origin + Vector3(0.0, 0.015, 0.0)
	_held_local_basis = (_camera.global_basis.inverse() * _held_world_basis).orthonormalized()
	item.global_transform = Transform3D(_held_world_basis, _held_world_pos)
	item.reset_physics_interpolation()


func _clear_held_item_tracking(item: RigidBody3D) -> void:
	if is_instance_valid(item):
		item.top_level = false
	_held_query_shape = null
	_held_query_params = null
	_held_shape_local_offset = Vector3.ZERO


func _depenetrate_held_pose(
	space: PhysicsDirectSpaceState3D,
	start_pos: Vector3,
	basis_val: Basis,
	max_iters: int,
	max_shift: float
) -> Dictionary:
	var p: Vector3 = start_pos
	var shifted: Vector3 = Vector3.ZERO
	_held_query_params.motion = Vector3.ZERO
	for _i: int in range(max_iters):
		_held_query_params.transform = Transform3D(basis_val, p + basis_val * _held_shape_local_offset)
		var rest: Dictionary = space.get_rest_info(_held_query_params)
		if rest.is_empty():
			return {"pos": p, "clear": true}
		var n: Vector3 = rest.get("normal", Vector3.ZERO) as Vector3
		if n.length_squared() < 0.0001:
			break
		n = n.normalized()
		var depth_est: float = 0.018
		var rest_pt: Variant = rest.get("point")
		if rest_pt is Vector3:
			depth_est = clampf((rest_pt as Vector3).distance_to(p + basis_val * _held_shape_local_offset) * 0.08, 0.008, 0.045)
		var step_v: Vector3 = n * (depth_est + 0.002)
		if (shifted + step_v).length() > max_shift:
			return {"pos": p, "clear": false}
		p += step_v
		shifted += step_v
	_held_query_params.transform = Transform3D(basis_val, p + basis_val * _held_shape_local_offset)
	return {"pos": p, "clear": space.intersect_shape(_held_query_params, 1).is_empty()}


func _update_held_item_physics(delta: float) -> void:
	if _held_item == null or _held_query_params == null:
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	_held_query_params.shape = _held_query_shape
	_held_query_params.collision_mask = HOLD_COLLISION_MASK
	_held_query_params.exclude = [get_rid(), _held_item.get_rid()]

	var cur_pos: Vector3 = _held_world_pos
	var cur_basis: Basis = _held_world_basis

	# Step A: depenetrate starting pose if a moving vehicle/door touched the item
	var start_res: Dictionary = _depenetrate_held_pose(space, cur_pos, cur_basis, 4, 0.22)
	cur_pos = start_res["pos"] as Vector3

	# Step B: collision-safe multi-axis rotation
	var target_local_basis: Basis = Basis.from_euler(_held_rot_euler).orthonormalized()
	var rot_alpha: float = clampf(delta * 14.0, 0.0, 1.0)
	var next_local: Basis = _held_local_basis.slerp(target_local_basis, rot_alpha).orthonormalized()
	var desired_basis: Basis = (_camera.global_basis * next_local).orthonormalized()
	if not desired_basis.is_equal_approx(cur_basis):
		var rot_res: Dictionary = _depenetrate_held_pose(space, cur_pos, desired_basis, 4, 0.14)
		if bool(rot_res["clear"]):
			cur_pos = rot_res["pos"] as Vector3
			cur_basis = desired_basis
			_held_local_basis = next_local
		else:
			var half_local: Basis = _held_local_basis.slerp(target_local_basis, rot_alpha * 0.35).orthonormalized()
			var half_basis: Basis = (_camera.global_basis * half_local).orthonormalized()
			var half_res: Dictionary = _depenetrate_held_pose(space, cur_pos, half_basis, 3, 0.10)
			if bool(half_res["clear"]):
				cur_pos = half_res["pos"] as Vector3
				cur_basis = half_basis
				_held_local_basis = half_local
			else:
				var cur_eul: Vector3 = _held_local_basis.get_euler()
				_held_rot_euler = _held_rot_euler.lerp(cur_eul, clampf(delta * 10.0, 0.0, 1.0))

	# Step C: 3-iteration swept shape-cast with tangent surface sliding
	var cam_pos: Vector3 = _camera.global_position
	var desired_pos: Vector3 = _camera.global_transform * Vector3(_hold_default_local.x, _hold_default_local.y, -_hold_depth)
	var remaining: Vector3 = (desired_pos - cur_pos) * clampf(delta * 18.0, 0.0, 1.0)
	var offset_world: Vector3 = cur_basis * _held_shape_local_offset

	for _iter: int in range(3):
		if remaining.length_squared() < 0.000001:
			break
		_held_query_params.transform = Transform3D(cur_basis, cur_pos + offset_world)
		_held_query_params.motion = remaining
		var fracs: PackedFloat32Array = space.cast_motion(_held_query_params)
		if fracs.size() >= 1 and fracs[0] < 0.999:
			var safe_f: float = maxf(0.0, fracs[0] - 0.002)
			cur_pos += remaining * safe_f
			var hit_f: float = clampf(fracs[1] if fracs.size() >= 2 else fracs[0], fracs[0], 1.0)
			_held_query_params.transform = Transform3D(cur_basis, cur_pos + offset_world + remaining * maxf(0.0, hit_f - safe_f))
			_held_query_params.motion = Vector3.ZERO
			var rest: Dictionary = space.get_rest_info(_held_query_params)
			var n: Vector3 = rest.get("normal", Vector3.ZERO) as Vector3
			if n.length_squared() < 0.0001:
				break
			n = n.normalized()
			cur_pos += n * 0.002
			var leftover: Vector3 = remaining * (1.0 - safe_f)
			var into_n: float = leftover.dot(n)
			if into_n < 0.0:
				leftover -= n * into_n
			remaining = leftover
		else:
			cur_pos += remaining
			break

	# Step D: final light depenetration & tether safety
	var end_res: Dictionary = _depenetrate_held_pose(space, cur_pos, cur_basis, 2, 0.08)
	cur_pos = end_res["pos"] as Vector3
	if cur_pos.distance_to(cam_pos) > HOLD_DEPTH_MAX + 0.65:
		var pull_dir: Vector3 = (cam_pos - cur_pos).normalized()
		cur_pos = cam_pos - pull_dir * (HOLD_DEPTH_MAX + 0.55)

	_held_world_pos = cur_pos
	_held_world_basis = cur_basis
	_held_item.global_transform = Transform3D(cur_basis, cur_pos)


func _install_held_upgrade(slot: InteractablePart) -> void:
	var part: UpgradePart = _held_item as UpgradePart
	if part == null or slot == null:
		return
	if part.get_required_slot_action() != slot.part_action:
		if part.upgrade_id == "exhaust":
			GameState.show_toast("Wrong slot — install %s under the rear bumper." % part.upgrade_name)
		else:
			GameState.show_toast("Wrong slot — open the hood to install %s in the engine bay." % part.upgrade_name)
		return
	var car: CarController = slot.get_car() as CarController if slot.has_method("get_car") else (slot.get_parent() as CarController)
	if car == null:
		return
	if car.apply_upgrade(part.upgrade_id):
		_clear_held_item_tracking(part)
		_held_item = null
		_active_engine_slot = null
		if car.has_method("set_held_upgrade_hint"):
			car.set_held_upgrade_hint("")
		part.queue_free()


func _get_held_glovebox_prompt() -> String:
	if _held_item == null:
		return ""
	_interact_ray.force_raycast_update()
	if not _interact_ray.is_colliding():
		return ""
	var col: Object = _interact_ray.get_collider()
	if col is InteractablePart and (col as InteractablePart).part_action == "toggle_glovebox":
		var car_gb: CarController = (col as InteractablePart).get_car() as CarController
		if car_gb != null and car_gb.is_glovebox_open and car_gb.can_fit_in_glovebox(_held_item) and car_gb.can_player_reach_cabin_control("toggle_glovebox", self, col as Node3D):
			return "[E] Put in Glovebox"
	return ""


func _try_store_held_item_in_glovebox() -> bool:
	if _held_item == null:
		return false
	_interact_ray.force_raycast_update()
	if not _interact_ray.is_colliding():
		return false
	var col: Object = _interact_ray.get_collider()
	if col is InteractablePart and (col as InteractablePart).part_action == "toggle_glovebox":
		var car_gb: CarController = (col as InteractablePart).get_car() as CarController
		if car_gb != null and car_gb.is_glovebox_open and car_gb.can_fit_in_glovebox(_held_item) and car_gb.can_player_reach_cabin_control("toggle_glovebox", self, col as Node3D):
			var stored_item: RigidBody3D = _held_item
			if car_gb.store_item_in_glovebox(stored_item):
				_clear_held_item_tracking(stored_item)
				_held_item = null
				_hold_depth = HOLD_DEPTH_DEFAULT
				_hold_point.position = _hold_default_local
				return true
	return false


func _drop_held_item(throw_forward: bool) -> void:
	if _held_item == null:
		return

	var world_parent: Node3D = get_tree().current_scene as Node3D
	if world_parent == null:
		world_parent = get_parent() as Node3D

	var cam_pos: Vector3 = _camera.global_position
	var cam_fwd: Vector3 = -_camera.global_basis.z
	var desired_pos: Vector3 = _held_world_pos if _held_query_params != null else _hold_point.global_position
	var drop_basis: Basis = _held_world_basis if _held_query_params != null else _held_item.global_transform.basis

	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if not throw_forward and _held_query_params != null:
		# Already collision-resolved while held; run one light final check
		_held_query_params.shape = _held_query_shape
		_held_query_params.collision_mask = HOLD_COLLISION_MASK
		_held_query_params.exclude = [get_rid(), _held_item.get_rid()]
		_held_query_params.motion = Vector3.ZERO
		var final_res: Dictionary = _depenetrate_held_pose(space, desired_pos, drop_basis, 3, 0.14)
		desired_pos = final_res["pos"] as Vector3
	elif throw_forward:
		var shape_query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		shape_query.shape = _hold_probe_shape
		shape_query.transform = Transform3D(Basis.IDENTITY, cam_pos)
		shape_query.motion = desired_pos - cam_pos
		shape_query.collision_mask = 1
		shape_query.exclude = [get_rid()]
		var fractions: PackedFloat32Array = space.cast_motion(shape_query)
		if fractions.size() >= 1 and fractions[0] < 0.99:
			desired_pos = cam_pos + (desired_pos - cam_pos) * clampf(fractions[0] * 0.92, 0.30, 1.0)

	var drop_transform: Transform3D = Transform3D(drop_basis, desired_pos)

	var drop_vel: Vector3 = Vector3.ZERO
	if throw_forward:
		drop_vel = velocity * 0.35 + cam_fwd * 3.8 + Vector3.UP * 1.25
	else:
		var near_car: CarController = GameState.get_active_vehicle(desired_pos)
		if near_car != null and near_car.global_position.distance_to(desired_pos) < 3.6:
			drop_vel = near_car.linear_velocity

	var item: RigidBody3D = _held_item
	_clear_held_item_tracking(item)
	_held_item = null
	_hold_depth = HOLD_DEPTH_DEFAULT
	_hold_point.position = _hold_default_local
	if item.has_method("drop"):
		item.call("drop", world_parent, drop_transform, drop_vel)
	if not throw_forward and item.has_method("begin_soft_settle"):
		item.call("begin_soft_settle", 0.55)
	if item is CargoItem:
		var cnm_drop: Node = get_tree().root.get_node_or_null("ConvoyNetManager")
		if cnm_drop != null and cnm_drop.has_method("on_local_cargo_dropped"):
			cnm_drop.call("on_local_cargo_dropped", item, drop_transform, drop_vel)
	AudioManager.play_sfx("box_drop", -8.0, 1.0)


func grab_nozzle(kind: String, source: Node3D, anchor_local: Vector3, max_reach: float) -> bool:
	if active_nozzle_kind != "" or _held_item != null or is_pushing_car or _in_vehicle or GameState.is_seated_on_bench:
		return false
	if source == null:
		return false
	active_nozzle_kind = kind
	_nozzle_source = source
	_nozzle_anchor_local = anchor_local
	_nozzle_max_reach = max_reach
	_nozzle_firing_override = false
	_nozzle_sway_time = 0.0
	_active_target = null
	_set_highlighted_target(null)
	if _nozzle_rig != null:
		_nozzle_rig.visible = true
		_nozzle_rig.position = _nozzle_base_local
		_nozzle_rig.rotation = Vector3.ZERO
	if _fuel_nozzle_mesh != null:
		_fuel_nozzle_mesh.visible = (kind == "fuel")
	if _wash_wand_mesh != null:
		_wash_wand_mesh.visible = (kind == "wash")
	if _wand_spray_particles != null:
		_wand_spray_particles.emitting = false
	if _hose_root != null:
		_hose_root.visible = true
	_update_hose_curve()
	return true


func release_nozzle(show_msg: bool = false) -> void:
	if active_nozzle_kind == "":
		return
	var prev_kind: String = active_nozzle_kind
	var prev_src: Node3D = _nozzle_source
	active_nozzle_kind = ""
	_nozzle_source = null
	_nozzle_firing_override = false
	if _wand_spray_particles != null:
		_wand_spray_particles.emitting = false
	if _nozzle_rig != null:
		_nozzle_rig.visible = false
	if _hose_root != null:
		_hose_root.visible = false
	if is_instance_valid(prev_src) and prev_src.has_method("on_nozzle_returned"):
		prev_src.call("on_nozzle_returned")
	_set_highlighted_target(null)
	GameState.set_interaction_prompt("")
	if show_msg:
		AudioManager.play_sfx("radio_click", -8.0, 0.85)
		GameState.show_toast("Fuel nozzle returned." if prev_kind == "fuel" else "Wash wand returned.")


func set_nozzle_firing_override(active: bool) -> void:
	_nozzle_firing_override = active


func _build_handheld_nozzle_rigs() -> void:
	_nozzle_rig = Node3D.new()
	_nozzle_rig.name = "HandheldNozzleRig"
	_nozzle_rig.position = _nozzle_base_local
	_nozzle_rig.visible = false
	_camera.add_child(_nozzle_rig)

	var chrome_mat: StandardMaterial3D = StandardMaterial3D.new()
	chrome_mat.albedo_color = Color(0.74, 0.77, 0.80)
	chrome_mat.metallic = 0.35
	chrome_mat.roughness = 0.34

	var red_mat: StandardMaterial3D = StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.82, 0.20, 0.16)
	red_mat.roughness = 0.52

	var rubber_mat: StandardMaterial3D = StandardMaterial3D.new()
	rubber_mat.albedo_color = Color(0.22, 0.24, 0.27)
	rubber_mat.roughness = 0.82

	var brass_mat: StandardMaterial3D = StandardMaterial3D.new()
	brass_mat.albedo_color = Color(0.86, 0.70, 0.30)
	brass_mat.metallic = 0.45
	brass_mat.roughness = 0.34

	# Vintage metal fuel nozzle
	_fuel_nozzle_mesh = Node3D.new()
	_fuel_nozzle_mesh.name = "FuelNozzleMesh"
	_fuel_nozzle_mesh.visible = false
	_nozzle_rig.add_child(_fuel_nozzle_mesh)

	var f_body: MeshInstance3D = MeshInstance3D.new()
	var fbm: BoxMesh = BoxMesh.new()
	fbm.size = Vector3(0.068, 0.085, 0.18)
	f_body.mesh = fbm
	f_body.position = Vector3(0.0, 0.02, -0.02)
	f_body.material_override = chrome_mat
	f_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fuel_nozzle_mesh.add_child(f_body)

	var f_grip: MeshInstance3D = MeshInstance3D.new()
	var fgm: BoxMesh = BoxMesh.new()
	fgm.size = Vector3(0.048, 0.15, 0.058)
	f_grip.mesh = fgm
	f_grip.position = Vector3(0.0, -0.06, 0.06)
	f_grip.rotation.x = 0.26
	f_grip.material_override = red_mat
	f_grip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fuel_nozzle_mesh.add_child(f_grip)

	var f_guard: MeshInstance3D = MeshInstance3D.new()
	var fguardm: BoxMesh = BoxMesh.new()
	fguardm.size = Vector3(0.056, 0.018, 0.13)
	f_guard.mesh = fguardm
	f_guard.position = Vector3(0.0, -0.10, -0.005)
	f_guard.rotation.x = -0.12
	f_guard.material_override = red_mat
	f_guard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fuel_nozzle_mesh.add_child(f_guard)

	var f_boot: MeshInstance3D = MeshInstance3D.new()
	var fbootm: CylinderMesh = CylinderMesh.new()
	fbootm.top_radius = 0.024
	fbootm.bottom_radius = 0.020
	fbootm.height = 0.09
	fbootm.radial_segments = 6
	f_boot.mesh = fbootm
	f_boot.position = Vector3(0.0, -0.145, 0.09)
	f_boot.rotation.x = 0.26
	f_boot.material_override = rubber_mat
	f_boot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fuel_nozzle_mesh.add_child(f_boot)

	var f_spout: MeshInstance3D = MeshInstance3D.new()
	var fsm: CylinderMesh = CylinderMesh.new()
	fsm.top_radius = 0.014
	fsm.bottom_radius = 0.019
	fsm.height = 0.26
	fsm.radial_segments = 8
	f_spout.mesh = fsm
	f_spout.position = Vector3(0.0, 0.005, -0.22)
	f_spout.rotation.x = PI * 0.5 + 0.18
	f_spout.material_override = chrome_mat
	f_spout.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fuel_nozzle_mesh.add_child(f_spout)

	# Chrome pressure wash wand
	_wash_wand_mesh = Node3D.new()
	_wash_wand_mesh.name = "WashWandMesh"
	_wash_wand_mesh.visible = false
	_nozzle_rig.add_child(_wash_wand_mesh)

	var w_gun: MeshInstance3D = MeshInstance3D.new()
	var wgm: BoxMesh = BoxMesh.new()
	wgm.size = Vector3(0.044, 0.068, 0.16)
	w_gun.mesh = wgm
	w_gun.position = Vector3(0.0, 0.01, 0.0)
	w_gun.material_override = rubber_mat
	w_gun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wash_wand_mesh.add_child(w_gun)

	var w_grip: MeshInstance3D = MeshInstance3D.new()
	var wgripm: BoxMesh = BoxMesh.new()
	wgripm.size = Vector3(0.042, 0.145, 0.052)
	w_grip.mesh = wgripm
	w_grip.position = Vector3(0.0, -0.065, 0.06)
	w_grip.rotation.x = 0.28
	w_grip.material_override = rubber_mat
	w_grip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wash_wand_mesh.add_child(w_grip)

	var w_trig: MeshInstance3D = MeshInstance3D.new()
	var wtm: BoxMesh = BoxMesh.new()
	wtm.size = Vector3(0.018, 0.075, 0.018)
	w_trig.mesh = wtm
	w_trig.position = Vector3(0.0, -0.045, 0.005)
	w_trig.rotation.x = 0.22
	w_trig.material_override = red_mat
	w_trig.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wash_wand_mesh.add_child(w_trig)

	var w_lance: MeshInstance3D = MeshInstance3D.new()
	var wlm: CylinderMesh = CylinderMesh.new()
	wlm.top_radius = 0.011
	wlm.bottom_radius = 0.013
	wlm.height = 0.52
	wlm.radial_segments = 8
	w_lance.mesh = wlm
	w_lance.position = Vector3(0.0, 0.015, -0.32)
	w_lance.rotation.x = PI * 0.5
	w_lance.material_override = chrome_mat
	w_lance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wash_wand_mesh.add_child(w_lance)

	var w_tip: MeshInstance3D = MeshInstance3D.new()
	var wtipm: CylinderMesh = CylinderMesh.new()
	wtipm.top_radius = 0.016
	wtipm.bottom_radius = 0.012
	wtipm.height = 0.055
	wtipm.radial_segments = 8
	w_tip.mesh = wtipm
	w_tip.position = Vector3(0.0, 0.015, -0.58)
	w_tip.rotation.x = PI * 0.5
	w_tip.material_override = brass_mat
	w_tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wash_wand_mesh.add_child(w_tip)

	# Pressurized water/foam spray cone emitted directly from brass wand tip (render_priority = 2)
	_wand_spray_particles = GPUParticles3D.new()
	_wand_spray_particles.name = "WandSprayParticles"
	_wand_spray_particles.amount = 210
	_wand_spray_particles.lifetime = 0.38
	_wand_spray_particles.emitting = false
	_wand_spray_particles.local_coords = false
	_wand_spray_particles.position = Vector3(0.0, 0.015, -0.61)
	_wand_spray_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wand_spray_particles.visibility_aabb = AABB(Vector3(-4.0, -3.0, -6.0), Vector3(8.0, 6.0, 8.0))

	var wproc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	wproc.direction = Vector3(0.0, 0.0, -1.0)
	wproc.spread = 7.0
	wproc.initial_velocity_min = 8.4
	wproc.initial_velocity_max = 11.8
	wproc.gravity = Vector3(0.0, -3.2, 0.0)
	wproc.scale_min = 0.60
	wproc.scale_max = 1.45
	_wand_spray_particles.process_material = wproc

	var drop_mesh: SphereMesh = SphereMesh.new()
	drop_mesh.radius = 0.040
	drop_mesh.height = 0.080
	drop_mesh.radial_segments = 6
	drop_mesh.rings = 3
	var drop_mat: StandardMaterial3D = StandardMaterial3D.new()
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mat.albedo_color = Color(0.84, 0.94, 1.0, 0.48)
	drop_mat.render_priority = 2
	drop_mesh.material = drop_mat
	_wand_spray_particles.draw_pass_1 = drop_mesh
	_wash_wand_mesh.add_child(_wand_spray_particles)

	# Sagging 3D rubber hose (10 world-space cylinder segments, render-rate updated)
	_hose_root = Node3D.new()
	_hose_root.name = "HandheldHoseRoot"
	_hose_root.top_level = true
	_hose_root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_hose_root.visible = false
	add_child(_hose_root)

	var seg_mesh: CylinderMesh = CylinderMesh.new()
	seg_mesh.top_radius = 0.017
	seg_mesh.bottom_radius = 0.017
	seg_mesh.height = 1.0
	seg_mesh.radial_segments = 6

	_hose_segments.clear()
	for i: int in range(10):
		var seg: Node3D = Node3D.new()
		seg.name = "HoseSeg_%d" % i
		var sm: MeshInstance3D = MeshInstance3D.new()
		sm.mesh = seg_mesh
		sm.rotation.x = PI * 0.5
		sm.material_override = rubber_mat
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seg.add_child(sm)
		_hose_root.add_child(seg)
		_hose_segments.append(seg)


func _is_nozzle_trigger_held() -> bool:
	if _nozzle_firing_override:
		return true
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _sync_nozzle_visuals(delta: float) -> void:
	if not is_instance_valid(_nozzle_source) or _nozzle_rig == null:
		return
	var firing: bool = _is_nozzle_trigger_held()
	var walking: bool = Vector2(velocity.x, velocity.z).length() > 0.25
	_nozzle_sway_time += delta * (7.2 if walking else 2.0)
	var sway_x: float = cos(_nozzle_sway_time * 0.5) * (0.012 if walking else 0.003)
	var sway_y: float = sin(_nozzle_sway_time) * (0.012 if walking else 0.004)
	var recoil_z: float = (0.022 + sin(_nozzle_sway_time * 18.0) * 0.004) if (firing and active_nozzle_kind == "wash") else (0.008 if firing else 0.0)
	var target_pos: Vector3 = _nozzle_base_local + Vector3(sway_x, sway_y, recoil_z)
	_nozzle_rig.position = _nozzle_rig.position.lerp(target_pos, clampf(delta * 16.0, 0.0, 1.0))
	var target_rot: Vector3 = Vector3(0.03 if firing else 0.0, 0.04, 0.0)
	_nozzle_rig.rotation = _nozzle_rig.rotation.lerp(target_rot, clampf(delta * 14.0, 0.0, 1.0))
	_update_hose_curve()


func _update_hose_curve() -> void:
	if _hose_root == null or _nozzle_rig == null or not is_instance_valid(_nozzle_source):
		return
	var p_start: Vector3 = _nozzle_source.global_transform * _nozzle_anchor_local
	var p_end: Vector3 = _nozzle_rig.global_transform * _hose_grip_local
	var span: float = p_start.distance_to(p_end)
	var sag_depth: float = clampf(0.42 + span * 0.14, 0.42, 1.35)
	var hose_floor_y: float = maxf(_nozzle_source.global_position.y + 0.08, minf(p_start.y, p_end.y) - 0.78)
	var count: int = _hose_segments.size()
	var prev_pt: Vector3 = p_start
	for i: int in range(count):
		var t: float = float(i + 1) / float(count)
		var pt: Vector3 = p_start.lerp(p_end, t)
		pt.y = maxf(pt.y - sin(t * PI) * sag_depth, hose_floor_y)
		var seg_vec: Vector3 = pt - prev_pt
		var seg_len: float = seg_vec.length()
		var seg: Node3D = _hose_segments[i]
		if seg_len > 0.004:
			var dir: Vector3 = seg_vec / seg_len
			var up_hint: Vector3 = Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.96 else Vector3.UP
			var mid: Vector3 = (prev_pt + pt) * 0.5
			seg.look_at_from_position(mid, pt, up_hint)
			seg.scale = Vector3(1.0, 1.0, seg_len * 1.04)
		prev_pt = pt


func _update_active_nozzle(delta: float) -> void:
	if not is_instance_valid(_nozzle_source):
		release_nozzle(false)
		return
	var anchor_world: Vector3 = _nozzle_source.global_transform * _nozzle_anchor_local
	if _camera.global_position.distance_to(anchor_world) > _nozzle_max_reach:
		release_nozzle(false)
		AudioManager.play_sfx("radio_click", -8.0, 0.85)
		GameState.show_toast("Hose reached its limit — returned.")
		return

	var trigger_held: bool = _is_nozzle_trigger_held()
	if active_nozzle_kind == "wash":
		if _wand_spray_particles != null:
			_wand_spray_particles.emitting = trigger_held
		var hit_car: CarController = _raycast_for_car(4.4)
		if hit_car != null:
			_set_highlighted_target(null)
			GameState.set_interaction_prompt("[Hold LMB] Spray Car (Dirt: %d%%)  •  [E] Return Wand" % int(round(hit_car.dirt_level * 100.0)))
			if trigger_held and _nozzle_source.has_method("apply_handheld_wash"):
				_nozzle_source.call("apply_handheld_wash", hit_car, delta)
		else:
			_set_highlighted_target(null)
			GameState.set_interaction_prompt("Aim at your car  •  [Hold LMB] Spray  •  [E] Return Wand")
			if trigger_held and _nozzle_sfx_cooldown <= 0.0:
				AudioManager.play_sfx("wash_spray", -13.0, randf_range(0.95, 1.07))
				_nozzle_sfx_cooldown = 0.42
		return

	if active_nozzle_kind == "fuel":
		_interact_ray.force_raycast_update()
		var col: Object = _interact_ray.get_collider() if _interact_ray.is_colliding() else null
		if col is InteractablePart and (col as InteractablePart).part_action == "refuel_cap":
			var cap_part: InteractablePart = col as InteractablePart
			var car_f: CarController = cap_part.get_car() as CarController
			_set_highlighted_target(cap_part)
			if car_f != null:
				GameState.set_interaction_prompt("[Hold LMB] Pump Fuel (%.1f/%.0f L)  •  [E] Return Nozzle" % [car_f.fuel, car_f.max_fuel])
				if trigger_held and _nozzle_source.has_method("apply_handheld_fuel"):
					_nozzle_source.call("apply_handheld_fuel", car_f, delta)
			return
		elif col is RoadGearItem and (col as RoadGearItem).gear_kind == "jerrycan":
			_set_highlighted_target(col as Node)
			GameState.set_interaction_prompt("[Hold LMB] Refill Jerrycan (%.1f/10 L)  •  [E] Return Nozzle" % GameState.jerrycan_fuel)
			if trigger_held and _nozzle_source.has_method("apply_handheld_jerrycan"):
				_nozzle_source.call("apply_handheld_jerrycan", delta)
			return
		elif col is FuelPump:
			_set_highlighted_target(col as Node)
			GameState.set_interaction_prompt("[E] Return Fuel Nozzle")
			return
		_set_highlighted_target(null)
		GameState.set_interaction_prompt("Aim at fuel cap (right rear)  •  [Hold LMB] Pump  •  [E] Return Nozzle")
		if trigger_held and _nozzle_toast_cooldown <= 0.0:
			GameState.show_toast("Aim the nozzle at the fuel cap (right rear quarter) first.")
			_nozzle_toast_cooldown = 2.0


func _raycast_for_car(max_dist: float) -> CarController:
	var origin: Vector3 = _camera.global_position
	var end_pt: Vector3 = origin - _camera.global_basis.z * max_dist
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, end_pt, 21) # World + Vehicle + Interactable
	q.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return null
	var col: Object = hit.get("collider")
	if col is CarController:
		return col as CarController
	if col is InteractablePart:
		return (col as InteractablePart).get_car() as CarController
	return null


func _build_push_hands_rig() -> void:
	_push_hands_root = Node3D.new()
	_push_hands_root.name = "PushHandsRoot"
	_push_hands_root.top_level = true
	_push_hands_root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_push_hands_root.visible = false
	add_child(_push_hands_root)

	_left_arm_pivot = _make_lowpoly_arm("LeftPushArm")
	_right_arm_pivot = _make_lowpoly_arm("RightPushArm")
	_push_hands_root.add_child(_left_arm_pivot)
	_push_hands_root.add_child(_right_arm_pivot)


func _make_lowpoly_arm(arm_name: String) -> Node3D:
	var arm: Node3D = Node3D.new()
	arm.name = arm_name

	var sleeve_mat: StandardMaterial3D = StandardMaterial3D.new()
	sleeve_mat.albedo_color = Color(0.24, 0.30, 0.35)
	sleeve_mat.roughness = 0.88

	var cuff_mat: StandardMaterial3D = StandardMaterial3D.new()
	cuff_mat.albedo_color = Color(0.78, 0.74, 0.66)
	cuff_mat.roughness = 0.86

	var skin_mat: StandardMaterial3D = StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.84, 0.66, 0.52)
	skin_mat.roughness = 0.78

	# Sleeve runs along -Z from 0.0 to -0.82 so scaling Z matches exact shoulder->grip reach
	var sleeve: MeshInstance3D = MeshInstance3D.new()
	var sm: BoxMesh = BoxMesh.new()
	sm.size = Vector3(0.068, 0.068, 0.74)
	sleeve.mesh = sm
	sleeve.position = Vector3(0.0, 0.0, -0.37)
	sleeve.material_override = sleeve_mat
	sleeve.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arm.add_child(sleeve)

	var cuff: MeshInstance3D = MeshInstance3D.new()
	var cm: BoxMesh = BoxMesh.new()
	cm.size = Vector3(0.066, 0.064, 0.07)
	cuff.mesh = cm
	cuff.position = Vector3(0.0, 0.0, -0.78)
	cuff.material_override = cuff_mat
	cuff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arm.add_child(cuff)

	var palm: MeshInstance3D = MeshInstance3D.new()
	var pm: BoxMesh = BoxMesh.new()
	pm.size = Vector3(0.072, 0.042, 0.11)
	palm.mesh = pm
	palm.position = Vector3(0.0, 0.0, -0.90)
	palm.material_override = skin_mat
	palm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arm.add_child(palm)

	var fingers: MeshInstance3D = MeshInstance3D.new()
	var fm: BoxMesh = BoxMesh.new()
	fm.size = Vector3(0.068, 0.052, 0.048)
	fingers.mesh = fm
	fingers.position = Vector3(0.0, -0.025, -0.97)
	fingers.material_override = skin_mat
	fingers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arm.add_child(fingers)
	return arm


func enter_car_push(car: CarController, mode: String) -> void:
	if _in_vehicle or GameState.is_seated_on_bench or is_pushing_car or _held_item != null:
		return
	if active_nozzle_kind != "":
		release_nozzle(false)
	if car == null or car.is_occupied:
		return
	if mode == "door_l" and not car.is_door_l_open:
		return
	is_pushing_car = true
	_push_car = car
	_push_mode = mode
	_push_look_yaw = -0.24 if mode == "door_l" else 0.0
	_push_look_pitch = -0.22 if mode == "door_l" else -0.12
	_push_bob_phase = 0.0
	_push_step_sfx_timer = 0.0
	_push_move_in = 0.0
	_push_brace = false
	_push_ground_y_offset = -0.24
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_collision_shape.disabled = true
	velocity = Vector3.ZERO
	_set_highlighted_target(null)
	_active_target = null
	car.set_push_stance_active(true)
	if _push_hands_root != null:
		_push_hands_root.visible = true
	_sync_push_visuals(0.016)
	AudioManager.play_sfx("box_pickup", -12.0, 0.85)
	if mode == "door_l":
		GameState.show_toast("Pushing car — [W/S] Walk • [A/D] Steer Wheel • [Space] Brake • [E] Let Go")
	else:
		GameState.show_toast("Pushing car — [W/S] Walk • [Space] Brake • [E] Let Go")


func exit_car_push(reason_toast: String = "") -> void:
	if not is_pushing_car:
		return
	var exit_pos: Vector3 = global_position
	if is_instance_valid(_push_car):
		match _push_mode:
			"door_l":
				exit_pos = _push_car.global_transform * Vector3(-1.48, 0.05, 0.14)
			"rear":
				exit_pos = _push_car.global_transform * Vector3(0.0, 0.05, 3.25)
			"front":
				exit_pos = _push_car.global_transform * Vector3(0.0, 0.05, -3.30)
		exit_pos.y = _sample_ground_y(exit_pos, exit_pos.y)
		_push_car.set_push_stance_active(false)
	is_pushing_car = false
	_push_car = null
	_push_mode = ""
	if _push_hands_root != null:
		_push_hands_root.visible = false
	_camera.position.y = _default_cam_y
	_camera.rotation.z = 0.0
	_collision_shape.disabled = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	global_position = exit_pos
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	GameState.set_interaction_prompt("")
	if not reason_toast.is_empty():
		GameState.show_toast(reason_toast)


func _sample_ground_y(pos: Vector3, fallback_y: float) -> float:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		pos + Vector3(0.0, 1.2, 0.0),
		pos + Vector3(0.0, -2.0, 0.0),
		1
	)
	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		return (hit["position"] as Vector3).y + 0.04
	return fallback_y


func _process_car_push_physics(delta: float) -> void:
	if not is_instance_valid(_push_car) or _push_car.is_occupied or _push_car.global_basis.y.y < 0.65:
		exit_car_push("Let go of the car.")
		return
	if _push_mode == "door_l" and not _push_car.is_door_l_open:
		exit_car_push("Door closed — let go.")
		return
	if _push_car.linear_velocity.length() > 5.8:
		exit_car_push("Too fast to hold on — let go!")
		return

	var move_in: float = Input.get_action_strength("move_forward") - Input.get_action_strength("move_backward")
	var steer_in: float = Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
	var brace: bool = Input.is_action_pressed("jump_handbrake")
	_push_move_in = move_in
	_push_brace = brace
	_push_car.apply_push_stance_input(move_in, steer_in, brace, _push_mode)

	var local_xz: Vector3 = Vector3(-1.02, -0.24, 0.16)
	if _push_mode == "rear":
		local_xz = Vector3(0.0, -0.24, 2.88)
	elif _push_mode == "front":
		local_xz = Vector3(0.0, -0.24, -2.92)
	var sample_pos: Vector3 = _push_car.global_transform * local_xz
	var ground_y: float = _sample_ground_y(sample_pos, sample_pos.y)
	var desired_off_y: float = clampf(ground_y - _push_car.global_position.y, -0.45, 0.25)
	_push_ground_y_offset = lerpf(_push_ground_y_offset, desired_off_y, clampf(delta * 10.0, 0.0, 1.0))

	if _push_mode == "door_l":
		GameState.set_interaction_prompt("[W/S] Push/Pull  •  [A/D] Steer Wheel  •  [Space] Brake  •  [E] Let Go")
	else:
		GameState.set_interaction_prompt("[W/S] Push/Pull  •  [Space] Brake  •  [E] Let Go")


func _sync_push_visuals(delta: float) -> void:
	var car_xform: Transform3D = _push_car.get_global_transform_interpolated()
	var fwd_vec: Vector3 = -car_xform.basis.z
	var car_yaw: float = atan2(-fwd_vec.x, -fwd_vec.z)
	var local_off: Vector3 = Vector3(-1.02, _push_ground_y_offset, 0.16)
	var base_yaw: float = car_yaw
	if _push_mode == "rear":
		local_off = Vector3(0.0, _push_ground_y_offset, 2.88)
	elif _push_mode == "front":
		local_off = Vector3(0.0, _push_ground_y_offset, -2.92)
		base_yaw = atan2(fwd_vec.x, fwd_vec.z)

	global_position = car_xform * local_off
	rotation = Vector3(0.0, base_yaw + _push_look_yaw, 0.0)

	var walking: bool = absf(_push_move_in) > 0.05 and not _push_brace
	if walking:
		_push_bob_phase += delta * (6.2 + _push_car.linear_velocity.length() * 1.4)
		_push_step_sfx_timer -= delta
		if _push_step_sfx_timer <= 0.0:
			AudioManager.play_sfx("box_drop", -19.0, randf_range(0.76, 0.92))
			_push_step_sfx_timer = 0.42
	else:
		_push_step_sfx_timer = 0.10

	var base_eye_y: float = 1.38 if _push_mode == "door_l" else 1.34
	var bob_y: float = sin(_push_bob_phase) * 0.038 if walking else 0.0
	_camera.position.y = lerpf(_camera.position.y, base_eye_y + bob_y, clampf(delta * 12.0, 0.0, 1.0))
	var tilt_z: float = cos(_push_bob_phase * 0.5) * 0.014 if walking else 0.0
	_camera.rotation = Vector3(_push_look_pitch, 0.0, tilt_z)

	_update_push_hands(car_xform, _push_move_in)


func _update_push_hands(car_xform: Transform3D, move_in: float) -> void:
	if _push_hands_root == null or _left_arm_pivot == null or _right_arm_pivot == null or not is_instance_valid(_push_car):
		return
	var push_nudge: Vector3 = (-_camera.global_basis.z) * (clampf(move_in, -1.0, 1.0) * 0.025)
	var shoulder_l: Vector3 = _camera.global_transform * Vector3(-0.20, -0.36, 0.18)
	var shoulder_r: Vector3 = _camera.global_transform * Vector3(0.24, -0.34, 0.14)
	var grip_l: Vector3 = Vector3.ZERO
	var grip_r: Vector3 = Vector3.ZERO
	if _push_mode == "door_l":
		grip_l = car_xform * Vector3(-0.74, 0.78, -0.58) + push_nudge
		var wheel_node: Node3D = _push_car.get_steering_wheel_node()
		if is_instance_valid(wheel_node):
			grip_r = wheel_node.get_global_transform_interpolated() * Vector3(-0.08, 0.145, 0.02)
		else:
			grip_r = car_xform * Vector3(-0.46, 0.68, -0.34)
	elif _push_mode == "rear":
		grip_l = car_xform * Vector3(-0.34, 0.72, 2.22) + push_nudge
		grip_r = car_xform * Vector3(0.34, 0.72, 2.22) + push_nudge
	else:
		grip_l = car_xform * Vector3(0.36, 0.60, -2.26) + push_nudge
		grip_r = car_xform * Vector3(-0.36, 0.60, -2.26) + push_nudge

	_orient_arm_to_grip(_left_arm_pivot, shoulder_l, grip_l)
	_orient_arm_to_grip(_right_arm_pivot, shoulder_r, grip_r)


func _orient_arm_to_grip(arm: Node3D, shoulder: Vector3, grip: Vector3) -> void:
	var dist: float = shoulder.distance_to(grip)
	if dist < 0.05:
		return
	arm.look_at_from_position(shoulder, grip, Vector3.UP)
	arm.scale = Vector3(1.0, 1.0, clampf(dist / 0.96, 0.45, 1.35))


func set_in_vehicle(in_vehicle: bool) -> void:
	if in_vehicle and is_pushing_car:
		exit_car_push()
	if in_vehicle and active_nozzle_kind != "":
		release_nozzle(false)
	if in_vehicle and _held_item != null:
		_drop_held_item(false)
	if in_vehicle:
		_set_highlighted_target(null)

	_in_vehicle = in_vehicle
	visible = not in_vehicle
	_collision_shape.disabled = in_vehicle
	velocity = Vector3.ZERO
	if not in_vehicle:
		_camera.current = true
		_camera.rotation = Vector3.ZERO
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func enter_remote_vehicle_seat(proxy: Node3D, owner_peer_id: int, seat_index: int) -> void:
	if proxy == null or _in_vehicle or is_in_remote_vehicle:
		return
	if is_pushing_car:
		exit_car_push()
	if active_nozzle_kind != "":
		release_nozzle(false)
	if _held_item != null:
		_drop_held_item(false)
	if GameState.is_seated_on_bench:
		stand_up_from_bench()

	_set_highlighted_target(null)
	_active_target = null
	is_in_remote_vehicle = true
	remote_vehicle_owner_id = owner_peer_id
	remote_vehicle_seat_index = seat_index
	_remote_vehicle_proxy = proxy
	_remote_seat_yaw = 0.0
	_remote_seat_pitch = -0.04
	_remote_seat_cooldown = 0.30
	_collision_shape.disabled = true
	visible = false
	velocity = Vector3.ZERO
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.top_level = true
	_camera.current = true
	_update_remote_vehicle_seat(0.0)
	_camera.reset_physics_interpolation()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var owner_name: String = str(proxy.get("display_name"))
	if seat_index == 1:
		GameState.show_toast("Driving %s's car — [W/A/S/D] Drive • [E] Open Door / Exit" % owner_name)
	else:
		GameState.show_toast("Riding shotgun with %s — [E] Open Door / Exit" % owner_name)


func exit_remote_vehicle_seat(force_exit: bool = false) -> void:
	if not is_in_remote_vehicle:
		return
	if not force_exit and is_instance_valid(_remote_vehicle_proxy):
		if _remote_vehicle_proxy.has_method("is_door_open_for_seat") and not bool(_remote_vehicle_proxy.call("is_door_open_for_seat", remote_vehicle_seat_index)):
			AudioManager.play_sfx("radio_click", -8.0, 0.78)
			GameState.show_toast("Open the door first ([E] on door) to exit.")
			return

	var old_owner_id: int = remote_vehicle_owner_id
	var old_seat: int = remote_vehicle_seat_index
	var exit_pos: Vector3 = global_position
	var exit_yaw: float = rotation.y
	if is_instance_valid(_remote_vehicle_proxy):
		var exit_local: Vector3 = Vector3(-1.82, 0.25, 0.16) if old_seat == 1 else Vector3(1.68, 0.25, -0.08)
		if _remote_vehicle_proxy.has_method("get_exit_local"):
			exit_local = _remote_vehicle_proxy.call("get_exit_local", old_seat) as Vector3
		exit_pos = _remote_vehicle_proxy.global_transform * exit_local
		exit_pos.y = _sample_ground_y(exit_pos, exit_pos.y)
		exit_yaw = _remote_vehicle_proxy.global_rotation.y

	is_in_remote_vehicle = false
	remote_vehicle_owner_id = 0
	remote_vehicle_seat_index = 0
	_remote_vehicle_proxy = null
	_remote_seat_cooldown = 0.30
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_camera.top_level = false
	_camera.position = Vector3(0.0, _default_cam_y, 0.0)
	_camera.rotation = Vector3.ZERO
	_camera.current = true
	_camera.reset_physics_interpolation()
	global_position = exit_pos
	rotation = Vector3(0.0, exit_yaw, 0.0)
	velocity = Vector3.ZERO
	_collision_shape.disabled = false
	visible = true
	reset_physics_interpolation()
	GameState.set_interaction_prompt("")
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	var cnm: Node = get_tree().root.get_node_or_null("ConvoyNetManager")
	if cnm != null and cnm.has_method("notify_local_left_remote_seat"):
		cnm.call("notify_local_left_remote_seat", old_owner_id, old_seat)


func _update_remote_vehicle_seat(_delta: float) -> void:
	if not is_instance_valid(_remote_vehicle_proxy):
		exit_remote_vehicle_seat(true)
		return
	var eye_local: Vector3 = Vector3(-0.36, 0.84, -0.02) if remote_vehicle_seat_index == 1 else Vector3(0.36, 0.84, -0.02)
	if _remote_vehicle_proxy.has_method("get_seat_eye_local"):
		eye_local = _remote_vehicle_proxy.call("get_seat_eye_local", remote_vehicle_seat_index) as Vector3
	var cam_xform: Transform3D = _remote_vehicle_proxy.global_transform * Transform3D(
		Basis.from_euler(Vector3(_remote_seat_pitch, _remote_seat_yaw, 0.0)),
		eye_local
	)
	_camera.global_transform = cam_xform
	global_position = cam_xform.origin - Vector3(0.0, _default_cam_y, 0.0)
	reset_physics_interpolation()

	_interact_ray.force_raycast_update()
	if _interact_ray.is_colliding():
		var col: Object = _interact_ray.get_collider()
		if col is InteractablePart and (col as InteractablePart).part_action in ["toggle_door_l", "toggle_door_r", "driver_window_switch"]:
			_active_target = col as Node
			_set_highlighted_target(_active_target)
			GameState.set_interaction_prompt(str(_active_target.call("get_interaction_prompt")))
			return
	_active_target = null
	_set_highlighted_target(null)
	if remote_vehicle_seat_index == 1:
		GameState.set_interaction_prompt("[W/A/S/D] Drive  •  [Space] Brake  •  [E] Door / Exit")
	else:
		GameState.set_interaction_prompt("Riding Shotgun  •  Aim at Door [E] Open / Exit")


func get_remote_seat_look_yaw() -> float:
	return _remote_seat_yaw


func get_remote_drive_inputs() -> Dictionary:
	if not is_in_remote_vehicle or remote_vehicle_seat_index != 1 or GameState.is_map_editor_active:
		return {"throttle": 0.0, "brake": 0.0, "steer": 0.0, "handbrake": false, "horn": false}
	var fwd: float = Input.get_action_strength("move_forward")
	var back: float = Input.get_action_strength("move_backward")
	var steer: float = Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
	var hb: bool = Input.is_action_pressed("jump_handbrake")
	var horn: bool = DisplayServer.get_name() != "headless" and get_viewport().gui_get_focus_owner() == null and Input.is_physical_key_pressed(KEY_X)
	return {
		"throttle": fwd - back,
		"brake": 0.0,
		"steer": steer,
		"handbrake": hb,
		"horn": horn
	}
