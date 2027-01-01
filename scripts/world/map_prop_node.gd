@tool
class_name MapPropNode
extends Node3D

const MODEL_PATHS: Dictionary = {
	"tree_pine": "res://assets/models/tree_pine.glb",
	"tree_autumn_gold": "res://assets/models/tree_autumn_gold.glb",
	"tree_autumn_rust": "res://assets/models/tree_autumn_rust.glb",
	"tree_olive": "res://assets/models/tree_olive.glb",
	"tree_cypress": "res://assets/models/tree_cypress.glb",
	"bush_autumn": "res://assets/models/bush_autumn.glb",
	"bush_med": "res://assets/models/bush_mediterranean.glb",
	"boulder": "res://assets/models/roadside_boulder.glb",
	"stone_wall": "res://assets/models/stone_wall_low.glb",
	"guardrail": "res://assets/models/wood_guardrail.glb",
	"stone_cottage": "res://assets/models/stone_cottage.glb",
	"log_stack": "res://assets/models/log_stack.glb",
	"coffee_kiosk": "res://assets/models/coffee_kiosk.glb"
}

@export_enum(
	"tree_pine",
	"tree_autumn_gold",
	"tree_autumn_rust",
	"tree_olive",
	"tree_cypress",
	"bush_autumn",
	"bush_med",
	"boulder",
	"stone_wall",
	"guardrail",
	"stone_cottage",
	"street_lamp",
	"log_stack",
	"coffee_kiosk"
) var prop_kind: String = "tree_pine":
	set(value):
		prop_kind = value
		if Engine.is_editor_hint() and is_inside_tree():
			_rebuild_editor_preview()


func _ready() -> void:
	if Engine.is_editor_hint():
		_rebuild_editor_preview()


func _rebuild_editor_preview() -> void:
	for ch: Node in get_children():
		if ch.name == "PreviewVisual":
			remove_child(ch)
			ch.queue_free()
	if prop_kind == "street_lamp":
		var lamp_root: Node3D = Node3D.new()
		lamp_root.name = "PreviewVisual"
		add_child(lamp_root)
		lamp_root.owner = null
		var post: MeshInstance3D = MeshInstance3D.new()
		var pm: CylinderMesh = CylinderMesh.new()
		pm.top_radius = 0.06
		pm.bottom_radius = 0.09
		pm.height = 4.6
		pm.radial_segments = 6
		post.mesh = pm
		post.position.y = 2.3
		lamp_root.add_child(post)
		post.owner = null
		var globe: MeshInstance3D = MeshInstance3D.new()
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = 0.22
		sm.height = 0.44
		globe.mesh = sm
		globe.position.y = 4.72
		var gm: StandardMaterial3D = StandardMaterial3D.new()
		gm.albedo_color = Color(1.0, 0.72, 0.28)
		gm.emission_enabled = true
		gm.emission = Color(1.0, 0.62, 0.24)
		globe.material_override = gm
		lamp_root.add_child(globe)
		globe.owner = null
		return
	if not MODEL_PATHS.has(prop_kind):
		return
	var packed: PackedScene = load(str(MODEL_PATHS[prop_kind])) as PackedScene
	if packed == null:
		return
	var inst: Node3D = packed.instantiate() as Node3D
	inst.name = "PreviewVisual"
	add_child(inst)
	inst.owner = null


func to_prop_dict() -> Dictionary:
	return {
		"kind": prop_kind,
		"pos": global_position,
		"yaw": global_rotation.y,
		"scale": maxf(0.35, global_transform.basis.get_scale().x)
	}
