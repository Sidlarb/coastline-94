class_name CarWashBay
extends StaticBody3D

@export var wash_price: int = 5
@export var max_reach: float = 7.4

var _spray_particles: GPUParticles3D = null
var _spray_active_timer: float = 0.0
var _sfx_cooldown: float = 0.0
var _toast_cooldown: float = 0.0
var _session_paid: bool = false
var _in_use_by: Node3D = null
var _idle_hose_mesh: MeshInstance3D = null
var _sign_lbl: Label3D = null


func _ready() -> void:
	collision_layer = 17 # Layer 1 solid + Layer 5 interactable
	collision_mask = 0
	_build_visuals()


func _process(delta: float) -> void:
	if _sfx_cooldown > 0.0:
		_sfx_cooldown = maxf(0.0, _sfx_cooldown - delta)
	if _toast_cooldown > 0.0:
		_toast_cooldown = maxf(0.0, _toast_cooldown - delta)
	if _spray_active_timer > 0.0:
		_spray_active_timer = maxf(0.0, _spray_active_timer - delta)
		if _spray_particles != null:
			_spray_particles.emitting = true
	else:
		if _spray_particles != null:
			_spray_particles.emitting = false
		if _in_use_by == null:
			_session_paid = false


func get_interaction_prompt() -> String:
	if _in_use_by != null:
		return "[E] Return Wash Wand"
	return "[E] Grab Wash Wand ($%d)" % wash_price


func interact(player: Node3D) -> void:
	if _in_use_by != null:
		if player != null and player.has_method("release_nozzle"):
			player.call("release_nozzle", true)
		else:
			on_nozzle_returned()
		return
	if player != null and player.has_method("grab_nozzle"):
		var grabbed: bool = bool(player.call("grab_nozzle", "wash", self, Vector3(0.0, 3.05, 1.32), 8.6))
		if grabbed:
			_in_use_by = player
			_session_paid = false
			if _idle_hose_mesh != null:
				_idle_hose_mesh.visible = false
			if _sign_lbl != null:
				_sign_lbl.text = "CAR WASH\n[E] Return Wand"
			AudioManager.play_sfx("radio_click", -8.0, 1.05)
			GameState.show_toast("Wash wand grabbed — aim at the car and hold [Left Click] to spray.")


func on_nozzle_returned() -> void:
	_in_use_by = null
	_session_paid = false
	if _idle_hose_mesh != null:
		_idle_hose_mesh.visible = true
	if _sign_lbl != null:
		_sign_lbl.text = "CAR WASH\n[E] Grab Wand ($%d)" % wash_price


func apply_handheld_wash(car: CarController, delta: float) -> bool:
	if car == null:
		return false
	if not _session_paid and car.dirt_level >= 0.05:
		if not GameState.spend_money(wash_price):
			if _toast_cooldown <= 0.0:
				GameState.show_toast("Not enough cash! ($%d needed)" % wash_price)
				_toast_cooldown = 2.5
			return false
		_session_paid = true
		AudioManager.play_sfx("cash", -8.0, 1.0)

	if _sfx_cooldown <= 0.0:
		AudioManager.play_sfx("wash_spray", -10.0, randf_range(0.94, 1.06))
		_sfx_cooldown = 0.40

	var before: float = car.dirt_level
	var after: float = car.wash_car_step(delta * 0.65)
	if before >= 0.05 and after <= 0.001:
		GameState.show_toast("Car sparkling clean!")
	return true


func _get_nearby_car() -> CarController:
	var best: CarController = null
	var best_d: float = max_reach
	for node: Node in get_tree().get_nodes_in_group("player_vehicle"):
		if node is CarController:
			var c: CarController = node as CarController
			var d: float = c.global_position.distance_to(global_position)
			if d <= best_d:
				best_d = d
				best = c
	return best


func _build_visuals() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cs: BoxShape3D = BoxShape3D.new()
	cs.size = Vector3(0.55, 2.2, 0.55)
	col.shape = cs
	col.position = Vector3(0.0, 1.1, 0.0)
	add_child(col)

	var metal_mat: StandardMaterial3D = StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.28, 0.42, 0.46)
	metal_mat.roughness = 0.55
	metal_mat.metallic = 0.35

	var trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.84, 0.80, 0.72)
	trim_mat.roughness = 0.65

	var hose_mat: StandardMaterial3D = StandardMaterial3D.new()
	hose_mat.albedo_color = Color(0.14, 0.14, 0.16)
	hose_mat.roughness = 0.88

	# Retro coin-op pedestal
	var post: MeshInstance3D = MeshInstance3D.new()
	var pm: BoxMesh = BoxMesh.new()
	pm.size = Vector3(0.42, 1.55, 0.32)
	post.mesh = pm
	post.position = Vector3(0.0, 0.775, 0.0)
	post.material_override = metal_mat
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(post)

	var coin_face: MeshInstance3D = MeshInstance3D.new()
	var cfm: BoxMesh = BoxMesh.new()
	cfm.size = Vector3(0.26, 0.42, 0.04)
	coin_face.mesh = cfm
	coin_face.position = Vector3(0.0, 1.15, 0.165)
	coin_face.material_override = trim_mat
	coin_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(coin_face)

	# Tall boom arm & overhead warm amber light
	var pole: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.055
	cyl.bottom_radius = 0.065
	cyl.height = 3.2
	cyl.radial_segments = 8
	pole.mesh = cyl
	pole.position = Vector3(0.0, 1.6, -0.18)
	pole.material_override = metal_mat
	pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pole)

	var boom: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.08, 0.08, 1.6)
	boom.mesh = bm
	boom.position = Vector3(0.0, 3.16, 0.62)
	boom.material_override = metal_mat
	boom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(boom)

	var hose: MeshInstance3D = MeshInstance3D.new()
	var hm: CylinderMesh = CylinderMesh.new()
	hm.top_radius = 0.022
	hm.bottom_radius = 0.022
	hm.height = 1.65
	hm.radial_segments = 6
	hose.mesh = hm
	hose.position = Vector3(0.0, 2.35, 1.32)
	hose.material_override = hose_mat
	hose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_idle_hose_mesh = hose
	add_child(hose)

	var sign_lbl: Label3D = Label3D.new()
	sign_lbl.text = "CAR WASH\n[E] Grab Wand ($%d)" % wash_price
	sign_lbl.font_size = 42
	sign_lbl.position = Vector3(0.0, 2.08, 0.20)
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_lbl.modulate = Color(1.0, 0.90, 0.62)
	_sign_lbl = sign_lbl
	add_child(sign_lbl)

	var wash_lamp: OmniLight3D = OmniLight3D.new()
	wash_lamp.position = Vector3(0.0, 3.0, 0.7)
	wash_lamp.light_color = Color(1.0, 0.66, 0.28)
	wash_lamp.light_energy = 1.8
	wash_lamp.omni_range = 10.0
	wash_lamp.shadow_enabled = false
	wash_lamp.set_meta("base_energy", 1.8)
	wash_lamp.add_to_group("dusk_lights")
	add_child(wash_lamp)

	# Pressurized water/foam spray particles (render_priority = 2)
	_spray_particles = GPUParticles3D.new()
	_spray_particles.name = "WashSprayParticles"
	_spray_particles.amount = 140
	_spray_particles.lifetime = 0.52
	_spray_particles.emitting = false
	_spray_particles.position = Vector3(0.0, 1.50, 1.30)
	_spray_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spray_particles.visibility_aabb = AABB(Vector3(-4.0, -3.0, -6.0), Vector3(8.0, 6.0, 8.0))

	var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc.direction = Vector3(0.0, 0.0, -1.0)
	proc.spread = 11.0
	proc.initial_velocity_min = 7.2
	proc.initial_velocity_max = 10.2
	proc.gravity = Vector3(0.0, -3.8, 0.0)
	proc.scale_min = 0.7
	proc.scale_max = 1.8
	_spray_particles.process_material = proc

	var drop_mesh: SphereMesh = SphereMesh.new()
	drop_mesh.radius = 0.075
	drop_mesh.height = 0.15
	drop_mesh.radial_segments = 6
	drop_mesh.rings = 3
	var drop_mat: StandardMaterial3D = StandardMaterial3D.new()
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mat.albedo_color = Color(0.84, 0.94, 1.0, 0.58)
	drop_mat.render_priority = 2
	drop_mesh.material = drop_mat
	_spray_particles.draw_pass_1 = drop_mesh
	add_child(_spray_particles)
