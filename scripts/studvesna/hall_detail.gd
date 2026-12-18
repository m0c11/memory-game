extends Node3D
## The stage colliders, interactive props and the 107 original seat transforms stay in place.
const LIGHT_CHAIR = preload("res://assets/optimized/interiors/low_Chair.res")
@onready var chairs: MultiMeshInstance3D = $"../Seating/Chairs"
var full_chair: Mesh
var originals: Array[Node] = []

func _ready() -> void:
	# Avoid changing a resource shared with another scene instance.
	chairs.multimesh = chairs.multimesh.duplicate()
	full_chair = chairs.multimesh.mesh
	for path in ["../Stage", "../Seating/Terraces", "../../Lighting/Fixtures", "../../Equipment/SoundDesk"]:
		var branch := get_node(path)
		get_node(str(branch.name)).global_transform = branch.global_transform
		for node in branch.find_children("*","MeshInstance3D",true,false):
			if node.visible: originals.append(node)

func set_lightweight(enabled: bool) -> void:
	if visible == enabled: return
	for mesh in originals: mesh.visible = not enabled
	chairs.multimesh.mesh = LIGHT_CHAIR if enabled else full_chair
	visible = enabled
