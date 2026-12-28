class_name DinerPiePlate
extends StaticBody3D

@export var meal_price: int = 7


func _ready() -> void:
	collision_layer = 16 # Layer 5: Interactable
	collision_mask = 0
	_build_visuals()


func get_interaction_prompt() -> String:
	return "[E] Hot Coffee & Cherry Pie ($%d • Clears Fatigue & Buzz)" % meal_price


func interact(_player: Node3D) -> void:
	if not GameState.spend_money(meal_price):
		GameState.show_toast("Not enough cash! ($%d needed)" % meal_price)
		return
	GameState.reduce_fatigue(0.55)
	GameState.reduce_buzz(0.60)
	GameState.has_thermos = true
	GameState.thermos_sips = 5
	GameState.pocket_updated.emit()
	AudioManager.play_sfx("sip", -5.5, 1.04)
	AudioManager.play_sfx("cash", -7.5, 1.08)
	GameState.save_game()
	GameState.show_toast("Damn fine coffee & cherry pie! Fatigue cleared and thermos topped off.")


func _make_mat(col: Color, rough: float = 0.65) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


func _build_visuals() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cs: BoxShape3D = BoxShape3D.new()
	cs.size = Vector3(0.42, 0.24, 0.42)
	col.shape = cs
	col.position = Vector3(0.0, 0.12, 0.0)
	add_child(col)

	# White retro ceramic plate
	var plate: MeshInstance3D = MeshInstance3D.new()
	var pm: CylinderMesh = CylinderMesh.new()
	pm.top_radius = 0.16
	pm.bottom_radius = 0.11
	pm.height = 0.025
	pm.radial_segments = 12
	plate.mesh = pm
	plate.position = Vector3(0.0, 0.015, -0.05)
	plate.material_override = _make_mat(Color(0.94, 0.92, 0.86), 0.35)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plate)

	# Golden crust wedge + cherry red filling
	var crust: MeshInstance3D = MeshInstance3D.new()
	var cm: BoxMesh = BoxMesh.new()
	cm.size = Vector3(0.14, 0.052, 0.15)
	crust.mesh = cm
	crust.position = Vector3(0.0, 0.052, -0.05)
	crust.rotation.y = 0.28
	crust.material_override = _make_mat(Color(0.84, 0.62, 0.30), 0.72)
	crust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crust)

	var cherry: MeshInstance3D = MeshInstance3D.new()
	var chm: BoxMesh = BoxMesh.new()
	chm.size = Vector3(0.125, 0.028, 0.132)
	cherry.mesh = chm
	cherry.position = Vector3(0.0, 0.068, -0.05)
	cherry.rotation.y = 0.28
	cherry.material_override = _make_mat(Color(0.68, 0.12, 0.16), 0.32)
	cherry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cherry)

	# Lattice crust top strip
	var lattice: MeshInstance3D = MeshInstance3D.new()
	var lm: BoxMesh = BoxMesh.new()
	lm.size = Vector3(0.13, 0.014, 0.032)
	lattice.mesh = lm
	lattice.position = Vector3(0.0, 0.086, -0.05)
	lattice.rotation.y = -0.35
	lattice.material_override = _make_mat(Color(0.88, 0.68, 0.36), 0.70)
	lattice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lattice)

	# Ceramic coffee mug beside plate
	var mug: MeshInstance3D = MeshInstance3D.new()
	var mm: CylinderMesh = CylinderMesh.new()
	mm.top_radius = 0.052
	mm.bottom_radius = 0.044
	mm.height = 0.105
	mm.radial_segments = 10
	mug.mesh = mm
	mug.position = Vector3(0.16, 0.055, 0.13)
	mug.material_override = _make_mat(Color(0.92, 0.88, 0.80), 0.32)
	mug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mug)

	var coffee: MeshInstance3D = MeshInstance3D.new()
	var cfm: CylinderMesh = CylinderMesh.new()
	cfm.top_radius = 0.046
	cfm.bottom_radius = 0.046
	cfm.height = 0.01
	cfm.radial_segments = 10
	coffee.mesh = cfm
	coffee.position = Vector3(0.16, 0.105, 0.13)
	coffee.material_override = _make_mat(Color(0.14, 0.07, 0.04), 0.18)
	coffee.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(coffee)

	# Gentle rising steam particles (render_priority = 2)
	var steam: GPUParticles3D = GPUParticles3D.new()
	steam.name = "CoffeeSteam"
	steam.amount = 14
	steam.lifetime = 1.6
	steam.emitting = true
	steam.position = Vector3(0.16, 0.13, 0.13)
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	steam.visibility_aabb = AABB(Vector3(-0.5, -0.2, -0.5), Vector3(1.0, 1.4, 1.0))

	var proc: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 16.0
	proc.initial_velocity_min = 0.22
	proc.initial_velocity_max = 0.38
	proc.gravity = Vector3(0.04, 0.10, 0.0)
	proc.scale_min = 0.65
	proc.scale_max = 1.35
	steam.process_material = proc

	var puff_mesh: SphereMesh = SphereMesh.new()
	puff_mesh.radius = 0.020
	puff_mesh.height = 0.040
	puff_mesh.radial_segments = 6
	puff_mesh.rings = 3
	var puff_mat: StandardMaterial3D = StandardMaterial3D.new()
	puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff_mat.albedo_color = Color(0.95, 0.94, 0.90, 0.22)
	puff_mat.render_priority = 2
	puff_mesh.material = puff_mat
	steam.draw_pass_1 = puff_mesh
	add_child(steam)
