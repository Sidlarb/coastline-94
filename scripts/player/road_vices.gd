class_name RoadVices
extends Node3D

const MODEL_FLASHLIGHT: PackedScene = preload("res://assets/models/flashlight_90s.glb")
const MODEL_DRINK: PackedScene = preload("res://assets/models/drink_bottle.glb")

var flashlight_on: bool = false
var is_smoking: bool = false

var _smoke_puffs_left: int = 0
var _puff_anim_t: float = 0.0
var _coffee_anim_t: float = 0.0
var _drink_anim_t: float = 0.0
var _sway_time: float = 0.0
var _last_cam: Camera3D = null

var _view_rig: Node3D = null
var _flash_node: Node3D = null
var _flash_spot: SpotLight3D = null
var _cig_root: Node3D = null
var _cig_paper: MeshInstance3D = null
var _cig_ember: MeshInstance3D = null
var _cig_ember_mat: StandardMaterial3D = null
var _cig_smoke: GPUParticles3D = null
var _mug_node: Node3D = null
var _bottle_node: Node3D = null


func _ready() -> void:
	add_to_group("road_vices")
	_build_view_rig()
	_attach_to_active_camera()


func _build_view_rig() -> void:
	_view_rig = Node3D.new()
	_view_rig.name = "ViewRig"
	add_child(_view_rig)

	# 1. Left-hand chunky yellow 90s flashlight + real warm SpotLight3D
	_flash_node = Node3D.new()
	_flash_node.name = "HandheldFlashlight"
	_flash_node.position = Vector3(-0.26, -0.22, -0.44)
	_flash_node.visible = false
	_view_rig.add_child(_flash_node)

	var fl_model: Node3D = MODEL_FLASHLIGHT.instantiate() as Node3D
	fl_model.scale = Vector3.ONE * 0.85
	_disable_shadows_recursive(fl_model)
	_flash_node.add_child(fl_model)

	_flash_spot = SpotLight3D.new()
	_flash_spot.name = "FlashlightSpot"
	_flash_spot.position = Vector3(0.0, 0.0, -0.10)
	_flash_spot.light_color = Color(1.0, 0.68, 0.32)
	_flash_spot.light_energy = 3.2
	_flash_spot.spot_range = 32.0
	_flash_spot.spot_angle = 38.0
	_flash_spot.shadow_enabled = false
	_flash_node.add_child(_flash_spot)

	# 2. Right-hand retro cigarette + glowing ember tip + soft rising smoke
	_cig_root = Node3D.new()
	_cig_root.name = "HandheldCigarette"
	_cig_root.position = Vector3(0.24, -0.20, -0.39)
	_cig_root.rotation_degrees = Vector3(14.0, -28.0, 12.0)
	_cig_root.visible = false
	_view_rig.add_child(_cig_root)

	var filter_mi: MeshInstance3D = MeshInstance3D.new()
	var f_cyl: CylinderMesh = CylinderMesh.new()
	f_cyl.top_radius = 0.0055
	f_cyl.bottom_radius = 0.0055
	f_cyl.height = 0.026
	f_cyl.radial_segments = 7
	filter_mi.mesh = f_cyl
	filter_mi.rotation.x = PI * 0.5
	filter_mi.position = Vector3(0.0, 0.0, 0.013)
	var f_mat: StandardMaterial3D = StandardMaterial3D.new()
	f_mat.albedo_color = Color(0.79, 0.54, 0.26)
	f_mat.roughness = 0.88
	filter_mi.material_override = f_mat
	_cig_root.add_child(filter_mi)

	_cig_paper = MeshInstance3D.new()
	var p_cyl: CylinderMesh = CylinderMesh.new()
	p_cyl.top_radius = 0.0053
	p_cyl.bottom_radius = 0.0053
	p_cyl.height = 0.068
	p_cyl.radial_segments = 7
	_cig_paper.mesh = p_cyl
	_cig_paper.rotation.x = PI * 0.5
	_cig_paper.position = Vector3(0.0, 0.0, -0.034)
	var p_mat: StandardMaterial3D = StandardMaterial3D.new()
	p_mat.albedo_color = Color(0.93, 0.91, 0.86)
	p_mat.roughness = 0.92
	_cig_paper.material_override = p_mat
	_cig_root.add_child(_cig_paper)

	_cig_ember = MeshInstance3D.new()
	var e_cyl: CylinderMesh = CylinderMesh.new()
	e_cyl.top_radius = 0.0054
	e_cyl.bottom_radius = 0.0054
	e_cyl.height = 0.010
	e_cyl.radial_segments = 7
	_cig_ember.mesh = e_cyl
	_cig_ember.rotation.x = PI * 0.5
	_cig_ember.position = Vector3(0.0, 0.0, -0.072)
	_cig_ember_mat = StandardMaterial3D.new()
	_cig_ember_mat.albedo_color = Color(1.0, 0.42, 0.14)
	_cig_ember_mat.emission_enabled = true
	_cig_ember_mat.emission = Color(1.0, 0.36, 0.08)
	_cig_ember_mat.emission_energy_multiplier = 2.6
	_cig_ember.material_override = _cig_ember_mat
	_cig_root.add_child(_cig_ember)

	_cig_smoke = GPUParticles3D.new()
	_cig_smoke.name = "CigaretteSmokeParticles"
	_cig_smoke.amount = 14
	_cig_smoke.lifetime = 1.15
	_cig_smoke.emitting = false
	_cig_smoke.position = Vector3(0.0, 0.008, -0.074)
	_cig_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sproc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	sproc.direction = Vector3(0.0, 1.0, 0.0)
	sproc.spread = 22.0
	sproc.initial_velocity_min = 0.08
	sproc.initial_velocity_max = 0.22
	sproc.gravity = Vector3(0.06, 0.28, 0.0)
	sproc.scale_min = 0.6
	sproc.scale_max = 1.6
	_cig_smoke.process_material = sproc
	var smesh: SphereMesh = SphereMesh.new()
	smesh.radius = 0.014
	smesh.height = 0.028
	smesh.radial_segments = 6
	smesh.rings = 3
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.86, 0.87, 0.90, 0.34)
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.render_priority = 2
	smesh.material = smat
	_cig_smoke.draw_pass_1 = smesh
	_cig_root.add_child(_cig_smoke)

	# 3. Left-hand cozy tin coffee mug (shown briefly when pressing [J])
	_mug_node = Node3D.new()
	_mug_node.name = "HandheldMug"
	_mug_node.position = Vector3(-0.22, -0.34, -0.36)
	_mug_node.visible = false
	_view_rig.add_child(_mug_node)
	var m_body: MeshInstance3D = MeshInstance3D.new()
	var m_cyl: CylinderMesh = CylinderMesh.new()
	m_cyl.top_radius = 0.044
	m_cyl.bottom_radius = 0.040
	m_cyl.height = 0.092
	m_cyl.radial_segments = 10
	m_body.mesh = m_cyl
	var m_mat: StandardMaterial3D = StandardMaterial3D.new()
	m_mat.albedo_color = Color(0.78, 0.77, 0.73)
	m_mat.metallic = 0.52
	m_mat.roughness = 0.42
	m_body.material_override = m_mat
	_mug_node.add_child(m_body)
	var m_coffee: MeshInstance3D = MeshInstance3D.new()
	var mc_cyl: CylinderMesh = CylinderMesh.new()
	mc_cyl.top_radius = 0.036
	mc_cyl.bottom_radius = 0.036
	mc_cyl.height = 0.014
	mc_cyl.radial_segments = 8
	m_coffee.mesh = mc_cyl
	m_coffee.position.y = 0.040
	var mc_mat: StandardMaterial3D = StandardMaterial3D.new()
	mc_mat.albedo_color = Color(0.24, 0.14, 0.08)
	mc_mat.roughness = 0.22
	m_coffee.material_override = mc_mat
	_mug_node.add_child(m_coffee)

	# 4. Right-hand retro amber bottle (shown briefly when pressing [K])
	_bottle_node = Node3D.new()
	_bottle_node.name = "HandheldBottle"
	_bottle_node.position = Vector3(0.22, -0.38, -0.36)
	_bottle_node.visible = false
	_view_rig.add_child(_bottle_node)
	var b_model: Node3D = MODEL_DRINK.instantiate() as Node3D
	b_model.scale = Vector3.ONE * 0.92
	_disable_shadows_recursive(b_model)
	_bottle_node.add_child(b_model)


func _disable_shadows_recursive(root: Node) -> void:
	if root is GeometryInstance3D:
		(root as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in root.get_children():
		_disable_shadows_recursive(child)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("headlights") and not GameState.is_driving:
		toggle_flashlight()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("use_smoke"):
		trigger_smoke()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("use_coffee"):
		trigger_coffee()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("use_drink"):
		trigger_drink()
		get_viewport().set_input_as_handled()


func _attach_to_active_camera() -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or _view_rig == null:
		return
	var is_3rd_person: bool = GameState.is_driving and GameState.is_third_person_camera
	_view_rig.visible = not is_3rd_person
	if is_3rd_person:
		return
	if cam != _last_cam:
		if _last_cam != null and is_instance_valid(_last_cam) and GameState.buzz_level <= 0.0:
			_last_cam.rotation.z = 0.0
		_last_cam = cam
		_view_rig.reparent(cam, false)
		_view_rig.position = Vector3.ZERO
		_view_rig.rotation = Vector3.ZERO


func _process(delta: float) -> void:
	if GameState.is_map_editor_active:
		if _view_rig != null:
			_view_rig.visible = false
		return
	if _view_rig != null:
		_view_rig.visible = true
	_attach_to_active_camera()

	# Smooth buzz decay & mild camera sway (strictly 0.0 when sober!)
	if GameState.buzz_level > 0.0:
		GameState.buzz_level = maxf(0.0, GameState.buzz_level - delta * 0.030)
		_sway_time += delta
		if _last_cam != null and is_instance_valid(_last_cam) and not (GameState.is_driving and GameState.is_third_person_camera):
			_last_cam.rotation.z = sin(_sway_time * 1.9) * 0.055 * GameState.buzz_level
	elif _last_cam != null and is_instance_valid(_last_cam) and absf(_last_cam.rotation.z) > 0.0005:
		_last_cam.rotation.z = lerpf(_last_cam.rotation.z, 0.0, clampf(delta * 8.0, 0.0, 1.0))

	# Keep flashlight off while driving (car has headlights)
	if GameState.is_driving and flashlight_on:
		flashlight_on = false
		_flash_node.visible = false

	# Puff animation & ember pulse
	if _cig_root != null and _cig_root.visible:
		if _puff_anim_t > 0.0:
			_puff_anim_t = maxf(0.0, _puff_anim_t - delta)
			var k: float = sin(clampf(_puff_anim_t / 0.55, 0.0, 1.0) * PI)
			_cig_root.position = Vector3(0.24, -0.20, -0.39).lerp(Vector3(0.08, -0.10, -0.23), k)
			_cig_ember_mat.emission_energy_multiplier = lerpf(2.4, 6.2, k)
		else:
			_cig_root.position = _cig_root.position.lerp(Vector3(0.24, -0.20, -0.39), clampf(delta * 10.0, 0.0, 1.0))
			_cig_ember_mat.emission_energy_multiplier = lerpf(_cig_ember_mat.emission_energy_multiplier, 2.2, clampf(delta * 6.0, 0.0, 1.0))

	# Cozy coffee mug lift animation
	if _mug_node != null:
		if _coffee_anim_t > 0.0:
			_coffee_anim_t = maxf(0.0, _coffee_anim_t - delta)
			var mk: float = sin(clampf(_coffee_anim_t / 0.95, 0.0, 1.0) * PI)
			_mug_node.visible = true
			_mug_node.position = Vector3(-0.22, -0.34, -0.36).lerp(Vector3(-0.07, -0.12, -0.24), mk)
			_mug_node.rotation_degrees = Vector3(-38.0 * mk, 0.0, -14.0 * mk)
		else:
			_mug_node.visible = false

	# Retro amber bottle swig animation
	if _bottle_node != null:
		if _drink_anim_t > 0.0:
			_drink_anim_t = maxf(0.0, _drink_anim_t - delta)
			var dk: float = sin(clampf(_drink_anim_t / 0.95, 0.0, 1.0) * PI)
			_bottle_node.visible = true
			_bottle_node.position = Vector3(0.22, -0.38, -0.36).lerp(Vector3(0.06, -0.11, -0.22), dk)
			_bottle_node.rotation_degrees = Vector3(-48.0 * dk, 0.0, 16.0 * dk)
		else:
			_bottle_node.visible = false


func toggle_flashlight() -> void:
	if not GameState.has_flashlight:
		GameState.show_toast("No flashlight in pocket! Grab one from the Cove table ([E]).")
		return
	flashlight_on = not flashlight_on
	if _flash_node != null:
		_flash_node.visible = flashlight_on
	AudioManager.play_sfx("radio_click", -7.5, 1.15 if flashlight_on else 0.85)
	GameState.show_toast("Flashlight On" if flashlight_on else "Flashlight Off")


func trigger_smoke() -> void:
	if not is_smoking:
		if GameState.cigarette_count <= 0:
			GameState.show_toast("Out of smokes! Buy a pack from Artie at Cove Gas.")
			return
		GameState.cigarette_count = maxi(0, GameState.cigarette_count - 1)
		GameState.pocket_updated.emit()
		is_smoking = true
		_smoke_puffs_left = 5
		_puff_anim_t = 0.55
		_update_cigarette_length()
		if _cig_root != null:
			_cig_root.visible = true
		if _cig_smoke != null:
			_cig_smoke.emitting = true
		AudioManager.play_sfx("lighter", -5.5, 1.0)
		GameState.reduce_fatigue(0.06)
		GameState.show_toast("Lit one up... ([G] Puff • Left: %d)" % GameState.cigarette_count)
	else:
		_smoke_puffs_left -= 1
		_puff_anim_t = 0.55
		AudioManager.play_sfx("puff", -7.0, randf_range(0.92, 1.08))
		if _smoke_puffs_left <= 0:
			is_smoking = false
			if _cig_root != null:
				_cig_root.visible = false
			if _cig_smoke != null:
				_cig_smoke.emitting = false
			GameState.show_toast("Flicked the stub away.")
		else:
			_update_cigarette_length()


func _update_cigarette_length() -> void:
	var frac: float = clampf(float(_smoke_puffs_left) / 5.0, 0.25, 1.0)
	var paper_len: float = 0.068 * frac
	if _cig_paper != null:
		_cig_paper.scale.y = frac
		_cig_paper.position.z = -paper_len * 0.5
	if _cig_ember != null:
		_cig_ember.position.z = -paper_len - 0.004


func trigger_coffee() -> void:
	if not GameState.has_thermos:
		GameState.show_toast("No thermos in pocket! Grab one from the Cove table ([E]).")
		return
	if GameState.thermos_sips <= 0:
		GameState.show_toast("Thermos is empty! Refill at a diner or coffee stand.")
		return
	GameState.thermos_sips = maxi(0, GameState.thermos_sips - 1)
	GameState.pocket_updated.emit()
	_drink_anim_t = 0.0
	_coffee_anim_t = 0.95
	var was_tired: bool = GameState.fatigue_level >= 0.40
	GameState.reduce_buzz(0.35)
	GameState.reduce_fatigue(0.28)
	AudioManager.play_sfx("sip", -5.5, 1.0)
	if was_tired:
		GameState.show_toast("Hot coffee cuts through the drowsiness! (%d/5)" % GameState.thermos_sips)
	else:
		GameState.show_toast("Hot coffee hits right — no rush, enjoy the coast. (%d/5)" % GameState.thermos_sips)


func trigger_drink() -> void:
	if GameState.drink_count <= 0:
		GameState.show_toast("Out of drinks! Buy more at Cove Gas or Pinecrest Diner.")
		return
	GameState.drink_count = maxi(0, GameState.drink_count - 1)
	GameState.pocket_updated.emit()
	_coffee_anim_t = 0.0
	_drink_anim_t = 0.95
	GameState.add_buzz(0.25)
	AudioManager.play_sfx("glug", -5.5, randf_range(0.94, 1.06))
	var msg: String = "Cold sip goes down easy..."
	if GameState.buzz_level >= 0.72:
		msg = "The road feels kinda wavy! Maybe drink some coffee ([J])."
	elif GameState.buzz_level >= 0.45:
		msg = "Feeling a light buzz, keep both hands on the wheel..."
	GameState.show_toast(msg)
