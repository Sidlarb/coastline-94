class_name LocalDriverVisual
extends Node3D

## Lightweight seated driver avatar for the local player's own active vehicle.
## Shows full seated body in 3rd-person view, and ONLY arms/hands gripping the
## steering wheel in 1st-person cockpit view (head/torso/legs stay hidden so they
## never obstruct the windshield or dashboard). Zero edits to car_controller.gd.

const DRIVER_MODEL_PATHS: Dictionary = {
	"leather": "res://assets/models/driver_leather.glb",
	"denim": "res://assets/models/driver_denim.glb",
	"flannel": "res://assets/models/driver_flannel.glb",
	"windbreaker": "res://assets/models/driver_windbreaker.glb"
}
const PREFS_PATH: String = "user://coastline94_net.json"

var driver_style: String = "leather"
var _attached_car: Node3D = null
var _attached_spec_id: String = ""
var _driver_root: Node3D = null
var _drv_head: Node3D = null
var _drv_torso: Node3D = null
var _drv_arm_l: Node3D = null
var _drv_arm_r: Node3D = null
var _drv_leg_l: Node3D = null
var _drv_leg_r: Node3D = null
var _arm_l_rest_pos: Vector3 = Vector3.ZERO
var _arm_r_rest_pos: Vector3 = Vector3.ZERO
var _smoothed_steer: float = 0.0


func _ready() -> void:
	add_to_group("local_driver_visual")
	driver_style = _load_initial_style()


func _exit_tree() -> void:
	_clear_driver_node()


func _load_initial_style() -> String:
	var cm: Node = get_tree().root.get_node_or_null("ConvoyNetManager")
	if cm != null and cm.has_method("get_local_driver_style"):
		return _sanitize_style(str(cm.call("get_local_driver_style")))
	if FileAccess.file_exists(PREFS_PATH):
		var raw_txt: String = FileAccess.get_file_as_string(PREFS_PATH)
		var parsed: Variant = JSON.parse_string(raw_txt)
		if parsed is Dictionary:
			return _sanitize_style(str((parsed as Dictionary).get("driver_style", "leather")))
	return "leather"


func _sanitize_style(raw_style: String) -> String:
	var clean: String = raw_style.strip_edges().to_lower()
	return clean if DRIVER_MODEL_PATHS.has(clean) else "leather"


func set_driver_style(style_id: String) -> void:
	var clean: String = _sanitize_style(style_id)
	if clean == driver_style and is_instance_valid(_driver_root):
		return
	driver_style = clean
	if is_instance_valid(_attached_car):
		_rebuild_on_car(_attached_car, _attached_spec_id)


func _process(delta: float) -> void:
	var car: Node3D = GameState.get_active_vehicle() as Node3D
	var should_show: bool = (
		is_instance_valid(car)
		and GameState.is_driving
		and not GameState.is_map_editor_active
	)
	if not should_show:
		if is_instance_valid(_driver_root):
			_driver_root.visible = false
		return

	var spec_id: String = str(car.get("car_spec_id"))
	if spec_id.is_empty():
		spec_id = "wagon"
	if car != _attached_car or spec_id != _attached_spec_id or not is_instance_valid(_driver_root):
		_rebuild_on_car(car, spec_id)
	if not is_instance_valid(_driver_root):
		return

	_driver_root.visible = true
	var steer_raw: Variant = car.get("_steer_angle")
	var target_steer: float = float(steer_raw) if (steer_raw is float or steer_raw is int) else 0.0
	_smoothed_steer = lerpf(_smoothed_steer, target_steer, clampf(delta * 10.0, 0.0, 1.0))

	var is_first_person: bool = not GameState.is_third_person_camera
	if is_first_person:
		if is_instance_valid(_drv_head):
			_drv_head.visible = false
		if is_instance_valid(_drv_torso):
			_drv_torso.visible = false
		if is_instance_valid(_drv_leg_l):
			_drv_leg_l.visible = false
		if is_instance_valid(_drv_leg_r):
			_drv_leg_r.visible = false
		if is_instance_valid(_drv_arm_l):
			_drv_arm_l.visible = true
		if is_instance_valid(_drv_arm_r):
			_drv_arm_r.visible = true
		_update_first_person_arms(car)
	else:
		if is_instance_valid(_drv_head):
			_drv_head.visible = true
			_drv_head.rotation.y = lerpf(_drv_head.rotation.y, clampf(_smoothed_steer * 0.55, -0.32, 0.32), clampf(delta * 7.0, 0.0, 1.0))
		if is_instance_valid(_drv_torso):
			_drv_torso.visible = true
		if is_instance_valid(_drv_leg_l):
			_drv_leg_l.visible = true
		if is_instance_valid(_drv_leg_r):
			_drv_leg_r.visible = true
		if is_instance_valid(_drv_arm_l):
			_drv_arm_l.visible = true
			_drv_arm_l.position = _arm_l_rest_pos
			_drv_arm_l.scale = Vector3.ONE
			_drv_arm_l.rotation = Vector3(1.18 + clampf(_smoothed_steer * 0.18, -0.16, 0.16), 0.0, 0.14)
		if is_instance_valid(_drv_arm_r):
			_drv_arm_r.visible = true
			_drv_arm_r.position = _arm_r_rest_pos
			_drv_arm_r.scale = Vector3.ONE
			_drv_arm_r.rotation = Vector3(1.18 - clampf(_smoothed_steer * 0.18, -0.16, 0.16), 0.0, -0.14)


func _update_first_person_arms(car: Node3D) -> void:
	var wheel: Node3D = car.get_node_or_null("SteeringWheelPivot") as Node3D
	if wheel == null:
		return
	var cockpit_cam: Camera3D = car.get_node_or_null("CockpitCamera") as Camera3D
	var wheel_pos: Vector3 = wheel.position
	var clamped_z: float = clampf(wheel.rotation.z, -0.45, 0.45)
	var wheel_basis: Basis = Basis.from_euler(Vector3(wheel.rotation.x, wheel.rotation.y, clamped_z))
	var grip_l_car: Vector3 = wheel_pos + wheel_basis * Vector3(-0.158, 0.022, 0.014)
	var grip_r_car: Vector3 = wheel_pos + wheel_basis * Vector3(0.158, 0.022, 0.014)
	var cam_pos: Vector3 = cockpit_cam.position if cockpit_cam != null else Vector3(wheel_pos.x, wheel_pos.y + 0.285, wheel_pos.z + 0.33)
	var sh_l_car: Vector3 = Vector3(wheel_pos.x - 0.25, cam_pos.y - 0.25, cam_pos.z + 0.08)
	var sh_r_car: Vector3 = Vector3(wheel_pos.x + 0.25, cam_pos.y - 0.25, cam_pos.z + 0.08)

	if is_instance_valid(_drv_arm_l):
		_orient_first_person_arm(_drv_arm_l, car, sh_l_car, grip_l_car)
	if is_instance_valid(_drv_arm_r):
		_orient_first_person_arm(_drv_arm_r, car, sh_r_car, grip_r_car)


func _orient_first_person_arm(arm: Node3D, car: Node3D, sh_car: Vector3, grip_car: Vector3) -> void:
	var arm_parent: Node3D = arm.get_parent() as Node3D
	if arm_parent == null:
		return
	var sh_p: Vector3 = arm_parent.to_local(car.to_global(sh_car))
	var grip_p: Vector3 = arm_parent.to_local(car.to_global(grip_car))
	var dir: Vector3 = (grip_p - sh_p).normalized()
	var y_ax: Vector3 = -dir
	var x_ax: Vector3 = Vector3.UP.cross(y_ax)
	if x_ax.length_squared() < 0.0001:
		x_ax = Vector3.RIGHT
	x_ax = x_ax.normalized()
	var z_ax: Vector3 = x_ax.cross(y_ax).normalized()
	arm.basis = Basis(x_ax, y_ax, z_ax)
	arm.scale = Vector3(0.92, 1.0, 0.92)
	arm.position = grip_p - dir * 0.515


func _clear_driver_node() -> void:
	if is_instance_valid(_driver_root):
		_driver_root.queue_free()
	_driver_root = null
	_drv_head = null
	_drv_torso = null
	_drv_arm_l = null
	_drv_arm_r = null
	_drv_leg_l = null
	_drv_leg_r = null
	_arm_l_rest_pos = Vector3.ZERO
	_arm_r_rest_pos = Vector3.ZERO
	_attached_car = null
	_attached_spec_id = ""


func _rebuild_on_car(car: Node3D, spec_id: String) -> void:
	_clear_driver_node()
	if not is_instance_valid(car):
		return
	var model_path: String = str(DRIVER_MODEL_PATHS.get(driver_style, DRIVER_MODEL_PATHS["leather"]))
	if not ResourceLoader.exists(model_path):
		return
	var packed: PackedScene = load(model_path) as PackedScene
	if packed == null:
		return
	var inst: Node3D = packed.instantiate() as Node3D
	if inst == null:
		return

	var hip_pos: Vector3 = Vector3(-0.36, 0.21, 0.04)
	var sc: float = 0.85
	if spec_id == "touring_sedan":
		hip_pos = Vector3(-0.35, 0.14, 0.04)
		sc = 0.79
	elif spec_id == "compact_4x4":
		hip_pos = Vector3(-0.33, 0.30, 0.12)
		sc = 0.83

	_driver_root = Node3D.new()
	_driver_root.name = "LocalSeatedDriver"
	_driver_root.position = hip_pos
	_driver_root.visible = false
	car.add_child(_driver_root)

	inst.scale = Vector3.ONE * sc
	inst.position = Vector3(0.0, -0.82 * sc, 0.0)
	_driver_root.add_child(inst)
	_prepare_meshes_and_limbs(inst)
	_attached_car = car
	_attached_spec_id = spec_id


func _prepare_meshes_and_limbs(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			for si: int in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.get_surface_override_material(si)
				if mat == null:
					mat = mi.mesh.surface_get_material(si)
				if mat is StandardMaterial3D and mat.resource_name.begins_with("Mat_Driver"):
					var dup: StandardMaterial3D = mat.duplicate() as StandardMaterial3D
					dup.vertex_color_use_as_albedo = true
					dup.roughness = maxf(dup.roughness, 0.84)
					mi.set_surface_override_material(si, dup)
	if node is Node3D:
		var nm: String = node.name
		var n3: Node3D = node as Node3D
		if nm.begins_with("Head"):
			_drv_head = n3
		elif nm.begins_with("Torso"):
			_drv_torso = n3
		elif nm.begins_with("ArmL"):
			_drv_arm_l = n3
			_arm_l_rest_pos = n3.position
			n3.rotation = Vector3(1.18, 0.0, 0.14)
		elif nm.begins_with("ArmR"):
			_drv_arm_r = n3
			_arm_r_rest_pos = n3.position
			n3.rotation = Vector3(1.18, 0.0, -0.14)
		elif nm.begins_with("LegL"):
			_drv_leg_l = n3
			n3.rotation = Vector3(1.48, 0.0, 0.0)
			n3.scale = Vector3(1.0, 0.72, 1.0)
		elif nm.begins_with("LegR"):
			_drv_leg_r = n3
			n3.rotation = Vector3(1.48, 0.0, 0.0)
			n3.scale = Vector3(1.0, 0.72, 1.0)
	for child: Node in node.get_children():
		_prepare_meshes_and_limbs(child)
