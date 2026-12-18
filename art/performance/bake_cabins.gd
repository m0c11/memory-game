extends SceneTree
## Offline close-range meshes for slow hardware. Keep all cabin openings and UVs.
const BASE := "res://assets/optimized/venevitino/"

func _initialize():
	for suffix in ["a","b","c"]:
		for group in [0,2]:
			var id := "cabin_%s_batch_%d.res" % [suffix,group]
			var source: ArrayMesh = load(BASE+id)
			var result := ArrayMesh.new()
			var records := source.get("_surfaces") as Array
			for i in source.get_surface_count():
				var material := source.surface_get_material(i)
				var name := material.resource_name
				var tool := SurfaceTool.new()
				tool.begin(Mesh.PRIMITIVE_TRIANGLES)
				# Keep per-pixel lighting for the flashlight, but sample just the painted texture.
				var simple := material.duplicate() as StandardMaterial3D
				simple.normal_enabled = false
				simple.normal_texture = null
				simple.ao_enabled = false
				simple.ao_texture = null
				simple.metallic_texture = null
				simple.metallic = 0.0
				simple.roughness_texture = null
				simple.roughness = 0.82
				simple.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
				tool.set_material(simple)
				if name == "roof":
					roof(tool)
				else:
					var data := source.surface_get_arrays(i)
					var lods: Array = records[i].get("lods",[])
					if name in ["linen","bulb","blanket_green","blanket_blue"] and not lods.is_empty():
						# Select the last authored cloth level below 20cm error.
						for j in range(0,lods.size(),2):
							if lods[j] > 0.20: break
							var buffer: PackedByteArray = lods[j+1]
							assert(data[Mesh.ARRAY_VERTEX].size() < 65536)
							var ids := PackedInt32Array()
							ids.resize(buffer.size()/2)
							for k in ids.size(): ids[k] = buffer.decode_u16(k*2)
							data[Mesh.ARRAY_INDEX] = ids
					var step := 0.0
					if name in ["trim","interior","floor","siding","timber","concrete","metal","darkwood"] and data[Mesh.ARRAY_INDEX].size() > 900:
						step = 0.01 if name in ["trim","interior"] else 0.02
					simplify(tool, data, step)
				if tool.commit_to_arrays()[Mesh.ARRAY_VERTEX] == null:
					print("Retained ", id, " ", name)
					simplify(tool,source.surface_get_arrays(i),0.0)
				tool.index()
				tool.generate_tangents()
				tool.commit(result)
			result.custom_aabb = source.get_aabb()
			print(id, " ",source.get_faces().size()/3," -> ",result.get_faces().size()/3)
			var error = ResourceSaver.save(result, BASE+"low_"+id,ResourceSaver.FLAG_COMPRESS)
			assert(error == OK)
	quit()

func simplify(tool: SurfaceTool, data: Array, step: float) -> void:
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	if step > 0.0:
		# Collapse tiny bevels onto existing points. Don't move large flat faces to a grid.
		var representatives := {}
		for i in vertices.size():
			var key := vertices[i].snapped(Vector3.ONE*step)
			if not representatives.has(key): representatives[key] = vertices[i]
			vertices[i] = representatives[key]
	for i in range(0,indices.size(),3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i+1]]
		var c := vertices[indices[i+2]]
		if (b-a).cross(c-a).length_squared() < 1e-14: continue
		for j in range(i,i+3):
			var k := indices[j]
			tool.set_normal(data[Mesh.ARRAY_NORMAL][k])
			tool.set_uv(data[Mesh.ARRAY_TEX_UV][k])
			tool.add_vertex(vertices[k])

func roof(tool: SurfaceTool) -> void:
	# Two sloped sheets match the original ridge and eaves. Timber gables stay in place.
	var slope := BoxMesh.new()
	slope.size = Vector3(3.14,0.10,9.0)
	var arr := slope.get_mesh_arrays()
	for side in [-1,1]:
		var tilt := Basis(Vector3.BACK, -side*0.441)
		var center := Vector3(1.38*side,3.85,0.68)
		for index in arr[Mesh.ARRAY_INDEX]:
			tool.set_normal(tilt*arr[Mesh.ARRAY_NORMAL][index])
			tool.set_uv(arr[Mesh.ARRAY_TEX_UV][index]*Vector2(2,5))
			tool.add_vertex(center + tilt*arr[Mesh.ARRAY_VERTEX][index])
