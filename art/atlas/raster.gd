extends SceneTree
# After python3 art/atlas/illustrate.py, run godot --headless --script res://art/atlas/raster.gd.
func _initialize():
	for name in ["chapter0","chapter1","chapter2","chapter3","summer","night"]:
		var art := Image.new()
		var result := art.load_svg_from_string(FileAccess.get_file_as_string("res://art/atlas/"+name+".svg"),2.0)
		if result == OK: result = art.save_png("res://assets/atlas/"+name+".png")
		if result != OK:
			quit(result)
			return
	quit()
