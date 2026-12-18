extends SceneTree
## Offline low-detail copies. Retain the original shell, physics, portals and lightmap bindings.
var keys = preload("res://art/performance/material_key.gd").new()

func _initialize():
	call_deferred("bake")

func bake():
	var scene = load("res://scenes/levels/auditorium.tscn").instantiate()
	for path in ["Architecture/Stage", "Architecture/Seating/Terraces", "Lighting/Fixtures", "Equipment/SoundDesk"]:
		var branch = scene.get_node(path)
		var groups := {}
		for node in branch.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = node.mesh
			if not mesh: continue
			var xform: Transform3D = node.transform
			var ancestor = node.get_parent()
			while ancestor != branch:
				if ancestor is Node3D: xform = ancestor.transform * xform
				ancestor = ancestor.get_parent()
			for i in mesh.get_surface_count():
				var material = node.get_active_material(i)
				var key = keys.key(material)
				if not groups.has(key):
					var tool := SurfaceTool.new()
					tool.begin(Mesh.PRIMITIVE_TRIANGLES)
					tool.set_material(material)
					groups[key] = tool
				var data := mesh.surface_get_arrays(i)
				# Use the last authored LOD and discard unreferenced vertices.
				if mesh is ArrayMesh:
					var levels: Array = mesh.get("_surfaces")[i].get("lods", [])
					if not levels.is_empty():
						var bytes: PackedByteArray = levels[-1]
						assert(data[Mesh.ARRAY_VERTEX].size() < 65536)
						var indices := PackedInt32Array()
						indices.resize(bytes.size()/2)
						for k in indices.size(): indices[k] = bytes.decode_u16(2*k)
						data[Mesh.ARRAY_INDEX] = indices
				var tool: SurfaceTool = groups[key]
				for k in data[Mesh.ARRAY_INDEX]:
					tool.set_uv(data[Mesh.ARRAY_TEX_UV][k] if data[Mesh.ARRAY_TEX_UV] != null else Vector2.ZERO)
					tool.set_normal((xform.basis.inverse().transposed()*data[Mesh.ARRAY_NORMAL][k]).normalized())
					tool.add_vertex(xform*data[Mesh.ARRAY_VERTEX][k])
		var result := ArrayMesh.new()
		for tool in groups.values():
			tool.index()
			if tool.commit_to_arrays()[Mesh.ARRAY_VERTEX] != null:
				tool.generate_tangents()
				tool.commit(result)
		save(result, branch.name)
	scene.free()
	bake_chair()
	quit()

func save(mesh: ArrayMesh, id: String):
	print(id, " ", mesh.get_surface_count(), " surfaces, ", mesh.get_faces().size()/3," triangles")
	var error = ResourceSaver.save(mesh, "res://assets/optimized/interiors/low_"+id+".res", ResourceSaver.FLAG_COMPRESS)
	assert(error == OK)

func bake_chair():
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cloth := Color("183795")
	# Tapered padded back. The lower edge darkens where it meets the seat.
	var sections = [[.44,.22,.07],[.97,.24,.065],[1.045,.21,.057],[1.064,.16,.045]]
	var rings: Array = []
	for section in sections:
		var y: float = section[0]
		var ring := PackedVector3Array()
		for pt in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			ring.append(Vector3(pt.x*section[1],y,0.16+(y-.79)*.075+pt.y*section[2]))
		rings.append(ring)
	for row in range(3):
		for side in 4:
			var j := (side+1)%4
			var tint := cloth * (1.0 if side%2==0 else .57)
			for index in [side,j,side+4,j,j+4,side+4]:
				var level: int = row + index/4
				tool.set_color(Color(tint * [0.46,0.97,1.14,1.36][level], 1.0))
				tool.add_vertex(rings[level][index%4])
	for i in [0,1,2,0,2,3]:
		tool.set_color(Color("3655ae"))
		tool.add_vertex(rings[3][i])
	box(tool,Vector3(0,.485,-.01),Vector3(.485,.135,.45),cloth)
	for sign in [-1,1]:
		box(tool,Vector3(.285*sign,.365,.042),Vector3(.06,.68,.18),Color("2d3144"))
		box(tool,Vector3(.285*sign,.682,.015),Vector3(.086,.045,.41),Color("84503a"))
	var fabric := StandardMaterial3D.new()
	fabric.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fabric.vertex_color_use_as_albedo = true
	fabric.vertex_color_is_srgb = true
	fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(fabric)
	tool.index()
	save(tool.commit(),"Chair")

func box(tool: SurfaceTool, origin: Vector3, size: Vector3, color: Color):
	var mesh := BoxMesh.new()
	mesh.size = size
	var data := mesh.get_mesh_arrays()
	for i in data[Mesh.ARRAY_INDEX]:
		var normal: Vector3 = data[Mesh.ARRAY_NORMAL][i]
		var light := .78 + normal.dot(Vector3(-.2,.36,.065))
		tool.set_color(Color(color.r*light,color.g*light,color.b*light))
		tool.add_vertex(origin + data[Mesh.ARRAY_VERTEX][i])
