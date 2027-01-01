class_name InteractablePart
extends Area3D

@export var part_action: String = "" # "enter_car", "toggle_trunk", "toggle_hood", "install_upgrade"
@export var car_path: NodePath

var _car: Node = null


func _ready() -> void:
	if part_action != "install_upgrade" and part_action != "install_exhaust":
		collision_layer = 16 # Layer 5: Interactable
	collision_mask = 0
	if not car_path.is_empty():
		_car = get_node_or_null(car_path)
	if _car == null:
		var node: Node = get_parent()
		while node != null:
			if node.has_method("interact_part"):
				_car = node
				break
			node = node.get_parent()


func get_car() -> Node:
	return _car


func get_interaction_prompt() -> String:
	if _car != null and _car.has_method("get_part_prompt"):
		return str(_car.call("get_part_prompt", part_action))
	return "[E] Interact"


func interact(player: Node3D) -> void:
	if _car != null and _car.has_method("interact_part"):
		_car.call("interact_part", part_action, player)


func hold_interact(delta: float) -> void:
	if _car != null and _car.has_method("hold_interact_part"):
		_car.call("hold_interact_part", part_action, delta)


func get_highlight_meshes() -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	if part_action in ["toggle_trunk", "toggle_hood", "toggle_handbrake", "toggle_glovebox"]:
		var pivot: Node = get_parent()
		if pivot != null:
			for child: Node in pivot.find_children("*", "MeshInstance3D", true, false):
				var mesh: MeshInstance3D = child as MeshInstance3D
				if mesh != null:
					result.append(mesh)
	elif part_action in ["refuel_cap", "install_upgrade", "install_exhaust"]:
		for child_f: Node in find_children("*", "MeshInstance3D", true, false):
			var mesh_f: MeshInstance3D = child_f as MeshInstance3D
			if mesh_f != null:
				result.append(mesh_f)
	elif part_action == "toggle_door_l_latch":
		var pl: Node = get_parent()
		if pl != null:
			var latch_node: Node = pl.find_child("InteriorDoorLatchL", true, false)
			if latch_node != null:
				for child_l: Node in latch_node.find_children("*", "MeshInstance3D", true, false):
					var mesh_l: MeshInstance3D = child_l as MeshInstance3D
					if mesh_l != null:
						result.append(mesh_l)
	elif part_action == "toggle_door_r_latch":
		var pr: Node = get_parent()
		if pr != null:
			var latch_node_r: Node = pr.find_child("InteriorDoorLatchR", true, false)
			if latch_node_r != null:
				for child_r: Node in latch_node_r.find_children("*", "MeshInstance3D", true, false):
					var mesh_r: MeshInstance3D = child_r as MeshInstance3D
					if mesh_r != null:
						result.append(mesh_r)
	elif part_action == "driver_window_switch":
		var p: Node = get_parent()
		if p != null:
			var mount: Node = p.find_child("DriverWindowSwitchMount", true, false)
			if mount != null:
				for child_sw: Node in mount.find_children("*", "MeshInstance3D", true, false):
					var mesh_sw: MeshInstance3D = child_sw as MeshInstance3D
					if mesh_sw != null:
						result.append(mesh_sw)
	elif part_action == "passenger_window_switch":
		var pr_sw: Node = get_parent()
		if pr_sw != null:
			var mount_r: Node = pr_sw.find_child("PassengerWindowSwitchMount", true, false)
			if mount_r != null:
				for child_swr: Node in mount_r.find_children("*", "MeshInstance3D", true, false):
					var mesh_swr: MeshInstance3D = child_swr as MeshInstance3D
					if mesh_swr != null:
						result.append(mesh_swr)
	return result
