extends SceneTree
## The authored batches must retain automatic mesh LODs after offline merging.
func _initialize() -> void:
	var failures := 0
	var names := ["auditorium_chair"]
	for i in range(17): names.append("hall_batch_%d" % i)
	for name in names:
		var mesh: ArrayMesh = load("res://assets/optimized/"+name+".res")
		var lod_surfaces := 0
		for surface in mesh.get("_surfaces"):
			if surface.has("lods") and not surface.lods.is_empty(): lod_surfaces += 1
		# The smallest batches need no reduction; complex batches must have LODs.
		var triangles := 0
		for i in range(mesh.get_surface_count()): triangles += mesh.surface_get_array_index_len(i)/3
		var valid := triangles < 1000 or lod_surfaces > 0
		print("PASS " if valid else "FAIL ", name, " base_triangles=",triangles," lod_surfaces=",lod_surfaces)
		if not valid: failures += 1
	print("MESH LODS: %d resources, %d failures" % [names.size(), failures])
	quit(0 if failures == 0 else 1)
