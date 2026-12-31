class_name GraphicsSettings
extends RefCounted

const PREFS_PATH: String = "user://coastline94_graphics.json"
const DEFAULT_PRESET_ID: String = "high"
const DEFAULT_MIRROR_MODE: String = "normal"
const VALID_PRESETS: Array[String] = ["low", "medium", "high"]
const VALID_MIRROR_MODES: Array[String] = ["off", "low", "normal"]

static var _active_preset: String = ""
static var _active_mirror_mode: String = ""


static func _is_audit_mode() -> bool:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var gs: Node = (ml as SceneTree).root.get_node_or_null("GameState")
		if gs != null and gs.has_method("_is_audit_mode"):
			return bool(gs.call("_is_audit_mode"))
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--audit="):
			return true
	return false


static func _normalize_preset_id(preset_id: String) -> String:
	var norm: String = preset_id.strip_edges().to_lower()
	if VALID_PRESETS.has(norm):
		return norm
	return DEFAULT_PRESET_ID


static func get_preset_config(preset_id: String) -> Dictionary:
	var norm: String = _normalize_preset_id(preset_id)
	match norm:
		"low":
			return {
				"id": "low",
				"label": "Low (Max FPS)",
				"shadow_mode": DirectionalLight3D.SHADOW_ORTHOGONAL,
				"shadow_dist": 75.0,
				"tree_shadows": false,
				"ssao": false,
				"ssao_scale": 0.0,
				"ssil": false,
				"volumetric_fog": false,
				"valley_mist": false,
				"vis_scale": 0.55,
				"particle_ratio": 0.25,
				"bird_scale": 0.45,
				"road_light_cull": 80.0,
				"dusk_light_cull": 85.0
			}
		"medium":
			return {
				"id": "medium",
				"label": "Medium (Balanced)",
				"shadow_mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
				"shadow_dist": 110.0,
				"tree_shadows": true,
				"ssao": true,
				"ssao_scale": 0.65,
				"ssil": false,
				"volumetric_fog": true,
				"valley_mist": true,
				"vis_scale": 0.78,
				"particle_ratio": 0.60,
				"bird_scale": 0.75,
				"road_light_cull": 100.0,
				"dusk_light_cull": 110.0
			}
		_:
			return {
				"id": "high",
				"label": "High (Cinematic)",
				"shadow_mode": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
				"shadow_dist": 145.0,
				"tree_shadows": true,
				"ssao": true,
				"ssao_scale": 1.0,
				"ssil": false,
				"volumetric_fog": true,
				"valley_mist": true,
				"vis_scale": 1.0,
				"particle_ratio": 1.0,
				"bird_scale": 1.0,
				"road_light_cull": 125.0,
				"dusk_light_cull": 135.0
			}


static func load_preset_id() -> String:
	if _is_audit_mode():
		_active_preset = DEFAULT_PRESET_ID
		return _active_preset
	if not FileAccess.file_exists(PREFS_PATH):
		_active_preset = DEFAULT_PRESET_ID
		return _active_preset
	var file: FileAccess = FileAccess.open(PREFS_PATH, FileAccess.READ)
	if file == null:
		_active_preset = DEFAULT_PRESET_ID
		return _active_preset
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		_active_preset = DEFAULT_PRESET_ID
		return _active_preset
	var data: Dictionary = parsed as Dictionary
	var raw_id: String = str(data.get("preset", DEFAULT_PRESET_ID)).strip_edges().to_lower()
	if not VALID_PRESETS.has(raw_id):
		_active_preset = DEFAULT_PRESET_ID
		return _active_preset
	_active_preset = raw_id
	var raw_mirror: String = str(data.get("mirror_mode", DEFAULT_MIRROR_MODE)).strip_edges().to_lower()
	_active_mirror_mode = raw_mirror if VALID_MIRROR_MODES.has(raw_mirror) else DEFAULT_MIRROR_MODE
	return _active_preset


static func get_active_preset_id() -> String:
	if _active_preset.is_empty():
		return load_preset_id()
	return _active_preset


static func get_mirror_mode() -> String:
	if _is_audit_mode():
		_active_mirror_mode = DEFAULT_MIRROR_MODE
		return _active_mirror_mode
	if _active_mirror_mode.is_empty():
		load_preset_id()
	if _active_mirror_mode.is_empty():
		_active_mirror_mode = DEFAULT_MIRROR_MODE
	return _active_mirror_mode


static func _save_prefs() -> void:
	if _is_audit_mode():
		return
	var file: FileAccess = FileAccess.open(PREFS_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({
			"preset": get_active_preset_id(),
			"mirror_mode": get_mirror_mode()
		}, "\t"))
		file.close()


static func set_mirror_mode(mode: String, tree: SceneTree, save_to_disk: bool = true) -> void:
	var norm: String = mode.strip_edges().to_lower()
	if not VALID_MIRROR_MODES.has(norm):
		norm = DEFAULT_MIRROR_MODE
	_active_mirror_mode = norm
	if save_to_disk:
		_save_prefs()
	if tree != null:
		for veh: Node in tree.get_nodes_in_group("player_vehicle"):
			if is_instance_valid(veh) and veh.has_method("apply_mirror_quality"):
				veh.call("apply_mirror_quality", norm)


static func cycle_mirror_mode(tree: SceneTree) -> String:
	var cur: String = get_mirror_mode()
	var idx: int = VALID_MIRROR_MODES.find(cur)
	var next_mode: String = VALID_MIRROR_MODES[(idx + 1) % VALID_MIRROR_MODES.size()]
	set_mirror_mode(next_mode, tree, true)
	return next_mode


static func get_active_config() -> Dictionary:
	return get_preset_config(get_active_preset_id())


static func set_preset(preset_id: String, tree: SceneTree, save_to_disk: bool = true) -> void:
	var norm: String = _normalize_preset_id(preset_id)
	_active_preset = norm
	if save_to_disk:
		_save_prefs()
	apply_to_tree(tree)


static func apply_to_tree(tree: SceneTree) -> void:
	if tree == null:
		return
	var cfg: Dictionary = get_active_config()
	var mirror_mode: String = get_mirror_mode()
	for veh: Node in tree.get_nodes_in_group("player_vehicle"):
		if is_instance_valid(veh) and veh.has_method("apply_mirror_quality"):
			veh.call("apply_mirror_quality", mirror_mode)
	for atm: Node in tree.get_nodes_in_group("atmosphere_controller"):
		if is_instance_valid(atm) and atm.has_method("apply_graphics_preset"):
			atm.call("apply_graphics_preset", cfg)
	var cur_scene: Node = tree.current_scene
	if is_instance_valid(cur_scene) and cur_scene.has_method("apply_graphics_preset"):
		cur_scene.call("apply_graphics_preset", cfg)
	var tree_shadows_mode: GeometryInstance3D.ShadowCastingSetting = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if bool(cfg["tree_shadows"])
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	for node: Node in tree.get_nodes_in_group("gt_tree_shadows"):
		if is_instance_valid(node) and node is MultiMeshInstance3D:
			(node as MultiMeshInstance3D).cast_shadow = tree_shadows_mode
	var vis_scale: float = float(cfg["vis_scale"])
	for decor: Node in tree.get_nodes_in_group("gt_decor_lod"):
		if is_instance_valid(decor) and decor is GeometryInstance3D:
			var geo: GeometryInstance3D = decor as GeometryInstance3D
			var base_vis: float = float(geo.get_meta("base_vis_range", 200.0))
			geo.visibility_range_end = base_vis * vis_scale
