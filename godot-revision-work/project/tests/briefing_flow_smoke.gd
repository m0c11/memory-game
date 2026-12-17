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
	var flow = root.get_node("Journey")
	flow.test_mode = false
	flow.save_path = "user://automatic-briefing-test.cfg"
	change_scene_to_file(flow.MENU); await scene_changed; await frames()
	flow.map_unlocked = 3
	flow.travel(0)
	var deadline := Time.get_ticks_msec() + 40000
	while flow.transitioning and Time.get_ticks_msec() < deadline: await process_frame
	await frames()
	var panel = flow.get_node("UI/Modal/Page/Briefing")
	check(not flow.transitioning and panel.visible and paused, "Actual menu-to-chapter transition automatically pauses for briefing")
	var stage = current_scene.get_node("Story").stage
	var player = current_scene.get_node("Player")
	var start: Vector3 = player.position
	Input.action_press("move_forward"); await frames(20); Input.action_release("move_forward")
	check(player.position.is_equal_approx(start), "Briefing blocks gameplay movement")
	flow.travel(1); await frames()
	check(flow.chapter == 0 and not flow.transitioning, "Briefing blocks chapter skipping")
	var event := InputEventKey.new(); event.physical_keycode = KEY_ENTER; event.keycode = KEY_ENTER; event.pressed = true
	Input.parse_input_event(event); await frames()
	check(not panel.visible and not paused, "Enter explicitly dismisses automatic briefing")
	check(current_scene.get_node("Story").stage == stage, "Dismissal does not advance story or complete a task")
	event.pressed = false; Input.parse_input_event(event); await frames()
	for index in [1, 2, 3]:
		flow.travel(index)
		deadline = Time.get_ticks_msec() + 40000
		while flow.transitioning and Time.get_ticks_msec() < deadline: await process_frame
		await frames()
		check(flow.chapter == index and panel.visible and paused, "Chapter %d automatically shows its briefing" % index)
		var before = current_scene.beat_id if index == 3 else current_scene.get_node("Story").stage if index == 1 else current_scene.get_node("BottleHunt").collected_count
		var actor = current_scene.get_node("World/Player") if index == 1 else current_scene.get_node("Player") if index == 2 else null
		var position_before = actor.position if actor else Vector2.ZERO
		Input.action_press("move_forward"); await frames(20); Input.action_release("move_forward")
		check(actor == null or actor.position.is_equal_approx(position_before), "Chapter %d stays frozen behind briefing" % index)
		event.pressed = true; Input.parse_input_event(event); await frames()
		event.pressed = false; Input.parse_input_event(event); await frames()
		var after = current_scene.beat_id if index == 3 else current_scene.get_node("Story").stage if index == 1 else current_scene.get_node("BottleHunt").collected_count
		check(not panel.visible and not paused and before == after, "Chapter %d Enter resumes without completing a task or advancing text" % index)
	flow.test_mode = true
	current_scene.queue_free(); flow.get_node("Music").stop(); await frames(10); OS.delay_msec(100)
	print("AUTOMATIC BRIEFING: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
