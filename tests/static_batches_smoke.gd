extends SceneTree
## Source scenes remain editable; batches must preserve near geometry and collisions.
const PARTS := {
	"Equipment": "res://scenes/architecture/detail_sources/equipment.tscn",
	"Memories": "res://scenes/architecture/detail_sources/memories.tscn",
	"BackstageProps": "res://scenes/architecture/detail_sources/stage_props.tscn",
	"Lighting/Fixtures": "res://scenes/architecture/detail_sources/fixtures.tscn",
	"Backstage/Left": "res://scenes/rooms/backstage_left.tscn",
	"Backstage/Right": "res://scenes/rooms/backstage_right.tscn"
}
var failures := 0
var checks := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	print("PASS " if ok else "FAIL ",message)
	if not ok: failures += 1
func counts(root: Node) -> Vector2i:
	var result := Vector2i.ZERO
	for node in root.find_children("*", "MeshInstance3D", true, false):
		if not node.mesh: continue
		result.x += node.mesh.get_surface_count()
		for i in node.mesh.get_surface_count():
			var arrays = node.mesh.surface_get_arrays(i)
			var indices = arrays[Mesh.ARRAY_INDEX]
			result.y += (indices.size() if indices != null and not indices.is_empty() else arrays[Mesh.ARRAY_VERTEX].size()) / 3
	return result
func _initialize() -> void:
	var hall = load("res://scenes/levels/auditorium.tscn").instantiate()
	for path in PARTS:
		var source = load(PARTS[path]).instantiate()
		var optimized = hall.get_node(path)
		var before := counts(source)
		var after := counts(optimized)
		check(after.x <= before.x * 0.6, "%s surfaces: %d -> %d (at least 40%% fewer)" % [path, before.x, after.x])
		check(before.y == after.y, path + " original near triangle count retained")
		var structure_ok := true
		for original in source.find_children("*", "Node", true, false):
			if original is MeshInstance3D: continue
			var kept = optimized.get_node_or_null(source.get_path_to(original))
			if kept == null or kept.get_class() != original.get_class():
				structure_ok = false
				continue
			if original is Node3D and not original.transform.is_equal_approx(kept.transform): structure_ok = false
			if original.get_groups() != kept.get_groups(): structure_ok = false
			if original is CollisionObject3D:
				if original.collision_layer != kept.collision_layer or original.collision_mask != kept.collision_mask: structure_ok = false
			if original is CollisionShape3D:
				if original.disabled != kept.disabled or original.shape.get_class() != kept.shape.get_class(): structure_ok = false
				for property in original.shape.get_property_list():
					if property.usage & PROPERTY_USAGE_STORAGE and property.name not in ["resource_path", "resource_name", "resource_local_to_scene", "script"]:
						if original.shape.get(property.name) != kept.shape.get(property.name): structure_ok = false
		check(structure_ok, path + " collision, lights, cameras and interaction paths retained")
		if path.begins_with("Backstage/"):
			check(optimized.find_children("Batch*", "MeshInstance3D", true, false).size() >= 15, path + " uses local prop batches")
		source.free()
	var lighting = hall.get_node("BakedLighting")
	var data = lighting.light_data
	var baked_ok := true
	for i in data.get_user_count():
		if not lighting.has_node(data.get_user_path(i)): baked_ok = false
	check(baked_ok, "Every baked lightmap reference resolves")
	for path in ["Backstage/Left/Arrival","Backstage/Left/Exit","Backstage/Right/Arrival","Backstage/Right/Exit","Backstage/Right/PinkGrandPiano/Collision"]:
		check(hall.has_node(path), "Interaction/collision exists: " + path)
	# Story code toggles these parent nodes. Geometry must stay underneath them.
	for path in ["Backstage/Left/SportsBag", "Equipment/Microphone"]:
		check(counts(hall.get_node(path)).x > 0, "Story visibility still controls actual geometry: " + path)
	hall.free()
	print("STATIC BATCHES: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
