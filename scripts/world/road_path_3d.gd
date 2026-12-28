@tool
class_name RoadPath3D
extends Path3D

@export var road_id: String = "custom_road"
@export var road_label: String = "Custom Road"
@export_enum("asphalt", "dirt") var surface: String = "asphalt"
@export_range(4.5, 14.0, 0.2) var road_width: float = 9.0
@export var keep_start_straight: bool = false


func get_world_points() -> Array[Vector3]:
	var pts: Array[Vector3] = []
	if curve == null:
		return pts
	for i: int in range(curve.get_point_count()):
		pts.append(global_transform * curve.get_point_position(i))
	return pts


func load_from_points(pts: Array[Vector3], keep_straight: bool) -> void:
	keep_start_straight = keep_straight
	var c: Curve3D = Curve3D.new()
	c.bake_interval = 4.0
	var t_scale: float = 0.21 if surface == "dirt" else 0.19
	for i: int in range(pts.size()):
		var p: Vector3 = pts[i]
		var tangent: Vector3 = Vector3.ZERO
		if pts.size() >= 2:
			if keep_straight and i == 0:
				tangent = Vector3(0.0, 0.0, -28.0)
			elif keep_straight and i == 1:
				tangent = Vector3(0.0, 0.0, -24.0)
			elif i == 0:
				tangent = (pts[1] - pts[0]) * t_scale * 1.4
			elif i == pts.size() - 1:
				tangent = (pts[i] - pts[i - 1]) * t_scale * 1.4
			else:
				tangent = (pts[i + 1] - pts[i - 1]) * t_scale
		c.add_point(p, -tangent, tangent)
	curve = c
