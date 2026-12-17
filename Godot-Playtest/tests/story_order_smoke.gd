extends SceneTree
## Raw handlers must obey the same story order as visible interactions.
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, label: String) -> void:
	checks += 1
	if not value: failures.append(label); push_error(label)
func frames(n := 3) -> void:
	for i in range(n): await process_frame
func run() -> void:
	var flow = root.get_node("Journey")
	flow.test_mode = true
	var level = load("res://scenes/levels/polet.tscn").instantiate()
	level.set_meta("test_mode", true)
	root.add_child(level)
	await frames()
	var story = level.story
	for id in ["mop", "mop_b", "mop_c", "child", "radio", "garland_box", "garland_left", "garland_middle", "garland", "circuit", "music", "ride_shop", "bicycle", "finale", "invented"]:
		story.finish_task(id)
	check(story.stage == story.Stage.CLEAN and story.finished.is_empty(), "Raw task calls cannot skip cleanup or invent completions")
	var routing: Array = story.circuit.rotations.duplicate()
	story.circuit.turn(1)
	story.circuit.hint()
	story.bicycle.begin(true)
	check(story.circuit.rotations == routing and not story.bicycle.running, "Hidden minigame handlers cannot do future preparation or return trip")
	story.arrive_shop()
	story.ride_complete()
	check(not story.busy and story.stage == story.Stage.CLEAN, "Raw ride callbacks cannot start future dialogue")
	story.start_dialogue("finale", "", "", ["Skip"])
	for i in range(3): story.choose(0)
	check(story.stage == story.Stage.CLEAN and not story.finished.has("finale"), "Forged ending dialogue cannot complete chapter")
	story.close_modal()
	var safe := PoletSave.sanitize({"version":2,"finished":["mop","mop_b","mop_c","child","radio","finale"]})
	check(safe.finished.is_empty(), "Restore rejects mopping without room prerequisites")
	safe = PoletSave.sanitize({"version":1,"finished":["child","radio","finale"]})
	check(safe.finished.is_empty(), "Legacy child flag cannot manufacture nine cleaning tasks")
	level.queue_free()
	await frames(5)
	flow.novel_state = {}
	var novel = load("res://scenes/levels/last_december.tscn").instantiate()
	root.add_child(novel)
	await frames()
	for id in ["outfit", "pack", "bus_thought", "film", "done"]:
		novel.goto_beat(id)
	check(novel.beat_id == "start" and not novel.completed and not novel.film_active, "December rejects raw future-node jumps")
	novel.goto_beat("film", true)
	check(novel.beat_id == "start", "Restore parameter is not a runtime chapter-skip switch")
	novel.start_film()
	check(not novel.film_active, "Raw film handler cannot bypass conversation")
	novel.queue_free()
	await frames(5)
	# A bare future checkpoint is not evidence of its prerequisites.
	for saved in [
		{"version": 1, "beat": "film", "flags": {}, "packed": [], "history": []},
		{"version": 1, "beat": "packed", "flags": {"outfit": "cream"}, "packed": ["keys"], "history": []},
		{"version": 1, "beat": "start", "flags": {"outfit": "blue", "popcorn": "sweet"}, "packed": [], "history": []}
	]:
		flow.novel_state = saved
		novel = load("res://scenes/levels/last_december.tscn").instantiate()
		root.add_child(novel)
		await frames()
		check(novel.beat_id == "start" and not novel.film_active and novel.flags == {"outfit": "cream"}, "Invalid future-only December save restarts safely")
		novel.queue_free()
		await frames(5)
	var visited: Dictionary = {}
	for route in range(3):
		flow.novel_state = {}
		novel = load("res://scenes/levels/last_december.tscn").instantiate()
		root.add_child(novel)
		await frames()
		var steps := 0
		while novel.beat_id != "film" and steps < 200:
			visited[novel.beat_id] = true
			check(novel.checkpoint_valid(flow.novel_state), "Every legitimately earned checkpoint validates: " + novel.beat_id)
			if novel.beat_id == "pack":
				novel.goto_beat("packed")
				check(novel.beat_id == "pack", "December cannot skip packing")
				for item in ["keys", "phone", "wallet"]: novel.pack_item(item)
			elif not novel.current.get("choices", []).is_empty():
				var pick := mini(route, novel.current.choices.size() - 1)
				var before: String = novel.beat_id
				novel.goto_beat(novel.current.choices[pick].next)
				check(novel.beat_id == before, "Only choosing a reply can select a branch: " + before)
				novel.choose(pick)
			else:
				novel.dialog.visible_characters = -1
				novel.advance()
			steps += 1
		check(novel.beat_id == "film" and steps > 40 and not novel.completed, "Complete player-chosen December route reaches film: %d" % route)
		check(novel.packed_items.size() == 3 and novel.flags.has("popcorn"), "December route retains required packing and free popcorn choice")
		var earned: Dictionary = flow.novel_state.duplicate(true)
		# An earned completion must retain all choices when loaded again.
		earned.beat = "done"
		check(novel.checkpoint_valid(earned), "Earned completed save validates")
		novel.queue_free()
		await frames(5)
		flow.novel_state = earned.duplicate(true)
		novel = load("res://scenes/levels/last_december.tscn").instantiate()
		root.add_child(novel)
		await frames()
		check(novel.completed and novel.beat_id == "done" and novel.flags == earned.flags and novel.history == earned.history and novel.packed_items == earned.packed, "Completed save preserves choices, bag and conversation")
		novel.queue_free()
		await frames(5)
	check(visited.has("cat_photo") and visited.has("cat_pet") and visited.has("bus_early") and visited.has("bus_late"), "December branches remain player choices with later callbacks")
	flow.get_node("Music").stop()
	OS.delay_msec(100)
	await frames(5)
	print("STORY ORDER: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
