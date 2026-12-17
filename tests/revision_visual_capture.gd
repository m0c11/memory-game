extends SceneTree
## Bounded real-renderer captures, not a performance benchmark.
var view: SubViewport
var flow
var directory := ""
func _initialize(): call_deferred("run")
func layers(node: Node, target: Viewport):
	if node is CanvasLayer: node.custom_viewport = target
	for child in node.get_children(): layers(child, target)
func settle(count := 8):
	for i in count:
		await process_frame
		RenderingServer.force_draw(false)
func shot(name: String):
	RenderingServer.force_draw(false)
	var image := view.get_texture().get_image()
	var result := image.save_png(directory.path_join(name + ".png"))
	print("CAPTURE ", name, " ", image.get_size(), " result=", result)
func run():
	root.mode = Window.MODE_MINIMIZED
	root.size = Vector2i(1280, 720)
	flow = root.get_node("Journey")
	flow.test_mode = true
	directory = OS.get_environment("GAME_CAPTURE_DIR")
	if directory.is_empty(): quit(2); return
	DirAccess.make_dir_recursive_absolute(directory)
	view = SubViewport.new()
	view.size = Vector2i(1280, 720)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	flow.custom_viewport = view
	for index in 4:
		var scene = load(flow.CHAPTERS[index]).instantiate()
		scene.set_meta("test_mode", true)
		view.add_child(scene)
		# startup() is deferred and hides test-mode HUDs; let it finish first.
		await settle(3)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if index == 0:
			scene.get_node("Story/HUD").show()
			scene.get_node("Interface").hide()
		elif index == 3:
			scene.get_node("Page/SceneFade").hide()
			scene.dialog.visible_characters = -1
		await settle(12)
		shot("chapter-%d" % index)
		if flow.has_node("UI/Modal/Page/Briefing"):
			flow.modal.show()
			flow.card.hide()
			flow.briefing.present(index, flow.TITLES[index])
			await settle()
			shot("briefing-%d" % index)
			flow.briefing.hide()
			flow.modal.hide()
		if index == 0 and scene.get_node("Story").has_method("render_rhythm"):
			var story = scene.get_node("Story")
			story.restore({"version":1,"stage":3,"rehearsal":3,"costume":true,"makeup":true})
			story.start_dance(false)
			story.get_node("DanceAudio").stop()
			story.set_process(false)
			for note in story.chart_notes:
				if float(note.time) > 24.0: break
				story.dance_time = float(note.time)
				story.hit_cue(int(note.lane))
			story.dance_time = 24.0
			story.update_dance()
			await settle()
			if not story.rhythm.is_visible_in_tree():
				push_error("Rhythm capture requires a visible HUD and four lanes")
				quit(1)
				return
			shot("rhythm-play")
		scene.queue_free()
		await settle(3)
	flow.custom_viewport = root
	view.queue_free()
	flow.get_node("Music").stop()
	await process_frame
	quit()
