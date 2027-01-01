@tool
class_name MapAuthoringRoot
extends Node3D

const PENINSULA_SCRIPT: Script = preload("res://scripts/world/peninsula_data.gd")
const ROAD_PATH_SCRIPT: Script = preload("res://scripts/world/road_path_3d.gd")
const MAP_PROP_SCRIPT: Script = preload("res://scripts/world/map_prop_node.gd")

@export var map_json_path: String = "res://resources/maps/peninsula_map.json"
@export var last_synced_json_stamp: int = 0
@export var show_editor_preview: bool = true:
	set(value):
		show_editor_preview = value
		if Engine.is_editor_hint() and is_inside_tree():
			if show_editor_preview:
				_editor_rebuild_preview()
			else:
				_clear_preview()

@export_tool_button("Reload From Map JSON") var btn_reload_json: Callable = _editor_reload_from_json
@export_tool_button("Rebuild 3D Preview") var btn_rebuild_preview: Callable = _editor_rebuild_preview
@export_tool_button("Save Scene Edits To JSON") var btn_save_json: Callable = _editor_save_to_json
@export_tool_button("Snap Props To Terrain") var btn_snap_props: Callable = _editor_snap_props_to_terrain


func _ready() -> void:
	if not Engine.is_editor_hint():
		# At runtime test_road.gd builds the live optimized world — hide authoring nodes cleanly.
		var er: Node3D = get_node_or_null("EditableRoads") as Node3D
		if er != null:
			er.visible = false
		var ep: Node3D = get_node_or_null("EditableProps") as Node3D
		if ep != null:
			ep.visible = false
		_clear_preview()
		return

	_ensure_containers()
	var json_exists: bool = FileAccess.file_exists(map_json_path)
	var json_mtime: int = FileAccess.get_modified_time(map_json_path) if json_exists else 0
	if json_exists and (not has_editable_roads() or json_mtime > last_synced_json_stamp):
		_editor_reload_from_json()
	elif show_editor_preview:
		_editor_rebuild_preview()


func _ensure_containers() -> void:
	var scene_root: Node = get_tree().edited_scene_root if Engine.is_editor_hint() else null
	if get_node_or_null("EditableRoads") == null:
		var er: Node3D = Node3D.new()
		er.name = "EditableRoads"
		add_child(er)
		if scene_root != null:
			er.owner = scene_root
	if get_node_or_null("EditableProps") == null:
		var ep: Node3D = Node3D.new()
		ep.name = "EditableProps"
		add_child(ep)
		if scene_root != null:
			ep.owner = scene_root


func has_editable_roads() -> bool:
	var er: Node = get_node_or_null("EditableRoads")
	if er == null:
		return false
	for ch: Node in er.get_children():
		if ch is Path3D and (ch as Path3D).curve != null and (ch as Path3D).curve.get_point_count() >= 2:
			return true
	return false


func extract_into_peninsula(p: PeninsulaData) -> bool:
	var er: Node = get_node_or_null("EditableRoads")
	if er == null:
		return false
	var loaded_roads: int = 0
	p.roads.clear()
	for ch: Node in er.get_children():
		if not (ch is Path3D):
			continue
		var path_node: Path3D = ch as Path3D
		if path_node.curve == null or path_node.curve.get_point_count() < 2:
			continue
		var rid: String = str(ch.get("road_id")) if "road_id" in ch else ch.name.to_lower()
		var rlbl: String = str(ch.get("road_label")) if "road_label" in ch else ch.name
		var rsurf: String = str(ch.get("surface")) if "surface" in ch else "asphalt"
		var rw: float = float(ch.get("road_width")) if "road_width" in ch else 9.0
		var rkeep: bool = bool(ch.get("keep_start_straight")) if "keep_start_straight" in ch else false
		var pts: Array[Vector3] = []
		if ch.has_method("get_world_points"):
			pts = ch.call("get_world_points") as Array[Vector3]
		else:
			for i: int in range(path_node.curve.get_point_count()):
				pts.append(path_node.global_transform * path_node.curve.get_point_position(i))
		if pts.size() >= 2:
			p.add_road(rid, rsurf, rw, rlbl, pts, rkeep)
			loaded_roads += 1

	p.custom_props.clear()
	var ep: Node = get_node_or_null("EditableProps")
	if ep != null:
		for pch: Node in ep.get_children():
			if pch is Node3D:
				var kind: String = str(pch.get("prop_kind")) if "prop_kind" in pch else "tree_pine"
				var sc: float = maxf(0.35, (pch as Node3D).global_transform.basis.get_scale().x)
				p.add_custom_prop(kind, (pch as Node3D).global_position, (pch as Node3D).global_rotation.y, sc)
	return loaded_roads > 0


func _editor_reload_from_json() -> void:
	if not Engine.is_editor_hint():
		return
	_ensure_containers()
	var p: PeninsulaData = PENINSULA_SCRIPT.new() as PeninsulaData
	if FileAccess.file_exists(map_json_path):
		p.load_from_json(map_json_path)
		last_synced_json_stamp = FileAccess.get_modified_time(map_json_path)

	var er: Node3D = get_node_or_null("EditableRoads") as Node3D
	var ep: Node3D = get_node_or_null("EditableProps") as Node3D
	for ch: Node in er.get_children():
		er.remove_child(ch)
		ch.queue_free()
	for ch: Node in ep.get_children():
		ep.remove_child(ch)
		ch.queue_free()

	var scene_root: Node = get_tree().edited_scene_root
	for key: Variant in p.roads.keys():
		var rid: String = str(key)
		var rd: Dictionary = p.roads[rid] as Dictionary
		var rnode: RoadPath3D = ROAD_PATH_SCRIPT.new() as RoadPath3D
		rnode.name = "Road_%s" % rid
		rnode.road_id = rid
		rnode.road_label = str(rd.get("label", rid))
		rnode.surface = str(rd.get("surface", "asphalt"))
		rnode.road_width = float(rd.get("width", 9.0))
		rnode.load_from_points(p.get_road_points(rid), bool(rd.get("keep_start_straight", false)))
		er.add_child(rnode)
		if scene_root != null:
			rnode.owner = scene_root

	for i: int in range(p.custom_props.size()):
		var pr: Dictionary = p.custom_props[i]
		var pnode: MapPropNode = MAP_PROP_SCRIPT.new() as MapPropNode
		pnode.name = "Prop_%s_%d" % [str(pr.get("kind", "tree_pine")), i]
		pnode.prop_kind = str(pr.get("kind", "tree_pine"))
		pnode.position = pr.get("pos", Vector3.ZERO) as Vector3
		pnode.rotation.y = float(pr.get("yaw", 0.0))
		var sc: float = float(pr.get("scale", 1.0))
		pnode.scale = Vector3.ONE * sc
		ep.add_child(pnode)
		if scene_root != null:
			pnode.owner = scene_root

	if show_editor_preview:
		_editor_rebuild_preview()


func _editor_save_to_json() -> void:
	if not Engine.is_editor_hint():
		return
	var p: PeninsulaData = PENINSULA_SCRIPT.new() as PeninsulaData
	if not extract_into_peninsula(p):
		push_warning("MapAuthoringRoot: no valid RoadPath3D nodes found to save.")
		return
	if p.save_to_json(map_json_path):
		last_synced_json_stamp = FileAccess.get_modified_time(map_json_path)
		print("[MapAuthoringRoot] Saved %d roads and %d props -> %s" % [p.roads.size(), p.custom_props.size(), map_json_path])


func _editor_snap_props_to_terrain() -> void:
	if not Engine.is_editor_hint():
		return
	var p: PeninsulaData = PENINSULA_SCRIPT.new() as PeninsulaData
	extract_into_peninsula(p)
	var ep: Node = get_node_or_null("EditableProps")
	if ep == null:
		return
	for ch: Node in ep.get_children():
		if ch is Node3D:
			var n: Node3D = ch as Node3D
			var gy: float = p.sample_terrain_height(n.global_position.x, n.global_position.z)
			n.global_position.y = maxf(gy, PeninsulaData.OCEAN_Y + 0.1)


func _clear_preview() -> void:
	var old_p: Node = get_node_or_null("EditorPreview")
	if old_p != null:
		remove_child(old_p)
		old_p.queue_free()


func _editor_rebuild_preview() -> void:
	if not Engine.is_editor_hint():
		return
	_clear_preview()
	if not show_editor_preview:
		return
	var p: PeninsulaData = PENINSULA_SCRIPT.new() as PeninsulaData
	if not extract_into_peninsula(p):
		if FileAccess.file_exists(map_json_path):
			p.load_from_json(map_json_path)

	var preview: Node3D = Node3D.new()
	preview.name = "EditorPreview"
	add_child(preview)
	preview.owner = null

	# Lightweight peninsula terrain preview (22m grid for instant editor responsiveness)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var min_x: float = PeninsulaData.WORLD_MIN.x
	var max_x: float = PeninsulaData.WORLD_MAX.x
	var min_z: float = PeninsulaData.WORLD_MIN.y
	var max_z: float = PeninsulaData.WORLD_MAX.y
	var nx: int = 64
	var nz: int = 68
	var dx: float = (max_x - min_x) / float(nx)
	var dz: float = (max_z - min_z) / float(nz)
	var grid_h: Array[PackedFloat32Array] = []
	for ix: int in range(nx + 1):
		var col: PackedFloat32Array = PackedFloat32Array()
		col.resize(nz + 1)
		var wx: float = min_x + float(ix) * dx
		for iz: int in range(nz + 1):
			col[iz] = p.sample_terrain_height(wx, min_z + float(iz) * dz)
		grid_h.append(col)
	for ix: int in range(nx):
		var wx0: float = min_x + float(ix) * dx
		var wx1: float = wx0 + dx
		for iz: int in range(nz):
			var wz0: float = min_z + float(iz) * dz
			var wz1: float = wz0 + dz
			var a: Vector3 = Vector3(wx0, grid_h[ix][iz], wz0)
			var b: Vector3 = Vector3(wx1, grid_h[ix + 1][iz], wz0)
			var c: Vector3 = Vector3(wx1, grid_h[ix + 1][iz + 1], wz1)
			var d: Vector3 = Vector3(wx0, grid_h[ix][iz + 1], wz1)
			var n1: Vector3 = (d - a).cross(c - a).normalized()
			var col1: Color = p.sample_biome_color((a + d + c) / 3.0, absf(n1.y))
			st.set_color(col1)
			st.add_vertex(a)
			st.set_color(col1)
			st.add_vertex(b)
			st.set_color(col1)
			st.add_vertex(c)
			st.set_color(col1)
			st.add_vertex(a)
			st.set_color(col1)
			st.add_vertex(c)
			st.set_color(col1)
			st.add_vertex(d)
	st.generate_normals()
	var t_mi: MeshInstance3D = MeshInstance3D.new()
	t_mi.mesh = st.commit()
	var t_mat: StandardMaterial3D = StandardMaterial3D.new()
	t_mat.vertex_color_use_as_albedo = true
	t_mat.roughness = 0.94
	t_mi.material_override = t_mat
	preview.add_child(t_mi)
	t_mi.owner = null

	# Ocean preview plane
	var o_mi: MeshInstance3D = MeshInstance3D.new()
	var o_pm: PlaneMesh = PlaneMesh.new()
	o_pm.size = Vector2(2200.0, 2200.0)
	o_mi.mesh = o_pm
	o_mi.position = Vector3(0.0, PeninsulaData.OCEAN_Y, -560.0)
	var o_mat: StandardMaterial3D = StandardMaterial3D.new()
	o_mat.albedo_color = Color(0.14, 0.44, 0.56, 0.90)
	o_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	o_mat.roughness = 0.25
	o_mi.material_override = o_mat
	preview.add_child(o_mi)
	o_mi.owner = null

	# Road ribbon previews
	var asphalt_mat: StandardMaterial3D = StandardMaterial3D.new()
	asphalt_mat.albedo_color = Color(0.22, 0.23, 0.25)
	asphalt_mat.roughness = 0.88
	var dirt_mat: StandardMaterial3D = StandardMaterial3D.new()
	dirt_mat.albedo_color = Color(0.56, 0.42, 0.27)
	dirt_mat.roughness = 0.96

	for key: Variant in p.roads.keys():
		var rd: Dictionary = p.roads[key] as Dictionary
		var curve: Curve3D = rd.get("curve", null) as Curve3D
		if curve == null or curve.get_point_count() < 2:
			continue
		var total: float = curve.get_baked_length()
		if total < 1.0:
			continue
		var hw: float = float(rd.get("width", 9.0)) * 0.5
		var is_dirt: bool = str(rd.get("surface", "asphalt")) == "dirt"
		var rst: SurfaceTool = SurfaceTool.new()
		rst.begin(Mesh.PRIMITIVE_TRIANGLES)
		var samples: int = maxi(24, int(ceil(total / 10.0)))
		var prev_l: Vector3 = Vector3.ZERO
		var prev_r: Vector3 = Vector3.ZERO
		for i: int in range(samples + 1):
			var dist: float = (float(i) / float(samples)) * total
			var pos: Vector3 = curve.sample_baked(dist)
			var next_p: Vector3 = curve.sample_baked(minf(total, dist + 2.0))
			var back_p: Vector3 = curve.sample_baked(maxf(0.0, dist - 2.0))
			var fwd: Vector3 = next_p - back_p
			fwd.y = 0.0
			if fwd.length_squared() < 0.001:
				fwd = Vector3(0.0, 0.0, -1.0)
			fwd = fwd.normalized()
			var right: Vector3 = fwd.cross(Vector3.UP).normalized()
			var cur_l: Vector3 = pos - right * hw + Vector3(0.0, 0.14, 0.0)
			var cur_r: Vector3 = pos + right * hw + Vector3(0.0, 0.14, 0.0)
			if i > 0:
				rst.add_vertex(prev_l)
				rst.add_vertex(cur_l)
				rst.add_vertex(cur_r)
				rst.add_vertex(prev_l)
				rst.add_vertex(cur_r)
				rst.add_vertex(prev_r)
			prev_l = cur_l
			prev_r = cur_r
		rst.generate_normals()
		var r_mi: MeshInstance3D = MeshInstance3D.new()
		r_mi.mesh = rst.commit()
		r_mi.material_override = dirt_mat if is_dirt else asphalt_mat
		preview.add_child(r_mi)
		r_mi.owner = null
