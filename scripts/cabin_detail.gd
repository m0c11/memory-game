extends Node3D
## These resources are loaded with the night level, never on a walk toward a porch.
const SIMPLE := {
	"cabin_a": [preload("res://assets/optimized/venevitino/low_cabin_a_batch_0.res"), preload("res://assets/optimized/venevitino/low_cabin_a_batch_2.res")],
	"cabin_b": [preload("res://assets/optimized/venevitino/low_cabin_b_batch_0.res"), preload("res://assets/optimized/venevitino/low_cabin_b_batch_2.res")],
	"cabin_c": [preload("res://assets/optimized/venevitino/low_cabin_c_batch_0.res"), preload("res://assets/optimized/venevitino/low_cabin_c_batch_2.res")]
}
const PARTS := ["StaticBatch0", "StaticBatch2"]
var detailed := {}
var lightweight := false

func _ready() -> void:
	for cabin in get_children():
		for path in PARTS:
			var part: MeshInstance3D = cabin.get_node(path)
			detailed[part] = part.mesh

func set_lightweight(enabled: bool) -> void:
	if lightweight == enabled: return
	lightweight = enabled
	for cabin in get_children():
		var variant := cabin.scene_file_path.get_file().get_basename()
		if not SIMPLE.has(variant): continue
		for i in PARTS.size():
			var part: MeshInstance3D = cabin.get_node(PARTS[i])
			part.mesh = SIMPLE[variant][i] if lightweight else detailed[part]
