extends SceneTree
## Run after older offline batching tools, not from the game.
func _initialize() -> void:
	var names := ["auditorium_chair"]
	for i in range(17): names.append("hall_batch_%d" % i)
	for name in names:
		var path: String = "res://assets/optimized/"+name+".res"
		var source: ArrayMesh = load(path)
		var mesh := preload("res://art/performance/mesh_lods.gd").build(source)
		var error := ResourceSaver.save(mesh, path)
		if error != OK:
			push_error("Cannot save LOD mesh: "+path)
			quit(1); return
		print("Authored LODs: ",name)
	quit()
