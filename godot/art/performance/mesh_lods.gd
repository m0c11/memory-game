extends RefCounted
## Offline only. Keep original near geometry, material surfaces and lightmap UV2.
static func build(source: ArrayMesh) -> ArrayMesh:
	var importer := ImporterMesh.new()
	for i in range(source.get_surface_count()):
		importer.add_surface(source.surface_get_primitive_type(i), source.surface_get_arrays(i), [], {}, source.surface_get_material(i))
	importer.generate_lods(60.0, 60.0, [])
	var result := ArrayMesh.new()
	result.lightmap_size_hint = source.lightmap_size_hint
	result.custom_aabb = source.custom_aabb
	for i in range(source.get_surface_count()):
		var lods := {}
		for j in range(importer.get_surface_lod_count(i)):
			lods[importer.get_surface_lod_size(i,j)] = importer.get_surface_lod_indices(i,j)
		result.add_surface_from_arrays(source.surface_get_primitive_type(i), source.surface_get_arrays(i), [], lods)
		result.surface_set_material(i, source.surface_get_material(i))
		result.surface_set_name(i, source.surface_get_name(i))
	return result
