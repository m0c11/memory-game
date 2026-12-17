extends SceneTree
func _initialize() -> void:
	var hall = load("res://scenes/levels/auditorium.tscn").instantiate()
	var failures := 0
	for path in ["Equipment", "Lighting/Fixtures", "Backstage/Left", "Backstage/Right"]:
		var surfaces := 0
		for node in hall.get_node(path).find_children("*", "MeshInstance3D", true, false):
			if node.mesh: surfaces += node.mesh.get_surface_count()
		var ok := surfaces <= 80
		print("PASS " if ok else "FAIL ",path," surfaces=",surfaces," budget=80")
		if not ok: failures += 1
	var lighting = hall.get_node("BakedLighting")
	var data = lighting.light_data
	for i in range(data.get_user_count()):
		if not lighting.has_node(data.get_user_path(i)):
			print("FAIL missing baked mesh ",data.get_user_path(i));failures += 1
	for path in ["Backstage/Left/Arrival","Backstage/Left/Exit","Backstage/Right/Arrival","Backstage/Right/Exit","Backstage/Right/PinkGrandPiano/Collision"]:
		if not hall.has_node(path):print("FAIL missing interaction/collision ",path);failures += 1
	hall.free()
	print("STATIC BATCHES: ",failures," failures")
	quit(0 if failures == 0 else 1)
