extends SceneTree
var checks := 0
var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool, label: String):
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func frames(n := 4):
	for i in n: await process_frame
func run():
	var journey = root.get_node("Journey")
	journey.test_mode = true
	var briefing = journey.get_node_or_null("UI/Modal/Page/Briefing")
	check(briefing != null, "Authored chapter briefing is part of persistent UI")
	if briefing == null: quit(1); return
	for index in range(4):
		change_scene_to_file(journey.CHAPTERS[index]); await scene_changed; await frames()
		journey.show_chapter_briefing(true)
		check(briefing.visible and paused, "Chapter %d explains itself before gameplay" % index)
		check(briefing.get_node("Title").text == journey.TITLES[index], "Correct chapter title %d" % index)
		check(briefing.get_node("Steps").text.length() > 70 and briefing.get_node("Controls").text.length() > 70, "Goal, sequence and controls supplied %d" % index)
		await frames()
		print("BRIEFING LAYOUT ", index, " controls=", briefing.get_node("Controls").get_rect(), " lines=",briefing.get_node("Controls").get_line_count(), " line_height=",briefing.get_node("Controls").get_line_height(), " caution=",briefing.get_node("Caution").position)
		check(briefing.get_node("Controls").get_rect().end.y + 8 <= briefing.get_node("Caution").position.y, "Controls do not overlap caution %d" % index)
		check(briefing.get_node("Steps").get_rect().end.y + 8 <= briefing.get_node("Caution").position.y, "Objectives do not overlap caution %d" % index)
		check(briefing.get_node("Caution").get_rect().end.y + 8 <= briefing.get_node("Continue").position.y, "Briefing text does not overlap continue %d" % index)
		if index == 2:
			check("15" in briefing.get_node("Steps").text and "7" in briefing.get_node("Controls").text, "Venevitino briefing explains revised numbers")
		var escape := InputEventKey.new(); escape.keycode = KEY_ESCAPE; escape.pressed = true
		Input.parse_input_event(escape); await frames()
		check(briefing.visible and paused, "Escape cannot expose running world behind briefing %d" % index)
		briefing.get_node("Continue").pressed.emit(); await frames()
		check(not briefing.visible and not paused, "Explicit continue restores scene %d" % index)
		if index == 2 and DisplayServer.get_name() != "headless": check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Night chapter recaptures cursor")
		journey.resume()
	if current_scene: current_scene.queue_free()
	journey.get_node("Music").stop(); await frames(10); OS.delay_msec(100)
	print("CHAPTER BRIEFINGS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
