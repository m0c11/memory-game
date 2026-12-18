extends SceneTree
var flow
var panel
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print("PASS " if ok else "FAIL ", label)
	if not ok: failures += 1

func key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame

func jump(id: String) -> void:
	await key(KEY_F4)
	check(panel.visible and paused, "F4 · " + id)
	panel.get_node("Page/" + id).pressed.emit()
	var deadline := Time.get_ticks_msec() + 30000
	while flow.transitioning and Time.get_ticks_msec() < deadline: await process_frame
	await process_frame
	check(not flow.transitioning and not panel.visible and flow.chapter == maxi(-1, panel.DESTINATIONS[id]), "Scene · " + id)

func run() -> void:
	if not OS.get_environment("XDG_DATA_HOME").contains("playtest-smoke"):
		push_error("Use isolated XDG_DATA_HOME containing playtest-smoke")
		quit(2)
		return
	flow = root.get_node("Journey")
	panel = flow.playtest
	change_scene_to_file(flow.MENU)
	await scene_changed
	await process_frame
	flow.map_unlocked = 0
	flow.bottles.assign(["sentinel"])
	check(flow.persist(), "Normal checkpoint")
	var digest := FileAccess.get_sha256(flow.save_path)
	current_scene.get_node("Page/Playtest").pressed.emit()
	check(panel.visible and paused, "Menu shortcut")
	await key(KEY_ESCAPE)
	check(not panel.visible and not paused, "Esc restores menu")
	await jump("Hall")
	check(flow.briefing.visible and paused, "Hall briefing")
	await key(KEY_F4)
	await key(KEY_ESCAPE)
	check(flow.briefing.visible and paused, "Esc restores briefing")
	await jump("Dance")
	var story = current_scene.get_node("Story")
	await process_frame
	check(not paused and story.rhythm.visible and story.get_node("DanceAudio").playing and not story.watch_only, "Playable rhythm boss")
	await jump("Celebration")
	check(current_scene.get_node("Story").celebration_started, "FKN")
	await jump("Camp")
	check(current_scene.get_node("Story").finished.is_empty(), "Fresh camp")
	await jump("Circuit")
	story = current_scene.get_node("Story")
	check(story.circuit.visible and story.circuit.can_edit(), "Circuit playable")
	for id in ["Bike", "ReturnBike"]:
		await jump(id)
		story = current_scene.get_node("Story")
		check(story.bicycle.running and story.bicycle.returning == (id == "ReturnBike"), "Ride direction")
		check(story.save_progress() and not FileAccess.file_exists(PoletSave.PATH), "No camp file")
	await jump("Night")
	check(current_scene.get_node("BottleHunt").collected_count == 0, "Fresh hunt")
	await jump("Chase")
	for i in 12: await physics_frame
	check(current_scene.get_node("Organizers").guards[0].state == OrganizerPatrol.State.CHASE, "Pursuit")
	await jump("Bottle")
	for i in 15: await physics_frame
	var hunt = current_scene.get_node("BottleHunt")
	check(hunt.collected_count == 14 and hunt.find_target() != null, "Last bottle in reach")
	await key(KEY_E)
	check(hunt.completed, "Hunt ending")
	await jump("December")
	check(current_scene.beat_id == "start", "Novel start")
	await jump("Bag")
	check(current_scene.beat_id == "pack" and current_scene.can_act(), "Packing")
	await jump("Film")
	check(current_scene.film_active, "Film")
	await jump("Map")
	check(flow.map_unlocked == 3 and not flow.can_reveal(), "Chapter map")
	await jump("Love")
	await create_timer(4.0).timeout
	check(current_scene.revealing and flow.can_reveal(), "LOVE")
	await jump("Home")
	check(not panel.active() and flow.map_unlocked == 0 and flow.bottles == ["sentinel"], "Original progress restored")
	check(digest == FileAccess.get_sha256(flow.save_path) and not FileAccess.file_exists(PoletSave.PATH), "Saves unchanged")
	flow.travel(3)
	check(not flow.transitioning, "Normal gate remains locked")
	flow.set_process(false)
	flow.get_node("Music").stop()
	current_scene.queue_free()
	# The audio mixer runs on real time even when --fixed-fps advances the game faster.
	var drain_until := Time.get_ticks_msec() + 300
	while Time.get_ticks_msec() < drain_until:
		OS.delay_msec(5)
		await process_frame
	print("PLAYTEST: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
