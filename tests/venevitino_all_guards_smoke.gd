extends "res://tests/venevitino_organizer_revision_smoke.gd"
## Exercise recognition, warning, chase and capture on EVERY authored instance.

func run():
	scene = load("res://scenes/levels/venevitino.tscn").instantiate()
	scene.set_meta("test_mode", true)
	root.add_child(scene)
	current_scene = scene
	watch = scene.get_node("Organizers")
	player = scene.get_node("Player")
	hunt = scene.get_node("BottleHunt")
	var map = watch.guards[0].agent.get_navigation_map()
	var deadline = Time.get_ticks_msec() + 10000
	while NavigationServer3D.map_get_iteration_id(map) == 0 and Time.get_ticks_msec() < deadline:
		await physics_frame
	while NavigationServer3D.map_get_path(map, Vector3(69.3, 0, 190), Vector3(69.3, 0, 184), true).size() < 2 and Time.get_ticks_msec() < deadline:
		OS.delay_msec(1)
		await physics_frame
	check("seven independent live patrol instances", watch.guards.size() == 7)
	for guard in watch.guards:
		guard.set_physics_process(false)
		guard.collision_layer = 0
	hunt.bottles[0].collect()
	var expected_encounters := 0
	for guard in watch.guards:
		place_guard(guard, Vector3(69.3, 0.03, 190))
		await place_player(Vector3(69.3, 0.03, 184))
		watch.grace_time = 0.0
		watch.warning_time = 0.0
		guard.collision_layer = 2
		guard.set_physics_process(true)
		await frames(35)
		check(str(guard.name) + " readable suspicion warning before capture", guard.suspicion > 0.1 and guard.suspicion < 1.0 and watch.panel.visible and watch.message.text == "Кажется, тебя заметили…" and watch.encounters == expected_encounters)
		await frames(45)
		check(str(guard.name) + " transitions to real chase", guard.state == OrganizerPatrol.State.CHASE and watch.message.text == "Тебя заметили! Уйди из поля зрения.")
		await frames(110)
		expected_encounters += 1
		check(str(guard.name) + " physically captures and resets player", watch.encounters == expected_encounters and player.global_position.distance_to(player.spawn_transform.origin) < 0.15)
		check(str(guard.name) + " keeps pickup and explains capture", hunt.collected_count == 1 and hunt.bottles[0].is_collected and watch.warning.visible and watch.warning_time > 0.0)
		check(str(guard.name) + " grants safe escape grace", watch.grace_time > 8.0 and watch.guards.all(func(g): return not g.can_detect))
		guard.set_physics_process(false)
		guard.collision_layer = 0
	for i in range(1, 14): hunt.bottles[i].collect()
	check("fourteen never completes the hunt", hunt.collected_count == 14 and not hunt.completed and watch.enabled)
	hunt.bottles[14].collect()
	check("fifteenth completes and disables all seven", hunt.collected_count == 15 and hunt.completed and not watch.enabled and watch.guards.all(func(g): return not g.can_detect))
	check("fifteenth cannot count twice", not hunt.bottles[14].collect() and hunt.collected_count == 15)
	print("ALL GUARDS RESULT ", checks, " checks; failures=", failures)
	hunt.pickup_sound.stop()
	scene.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures.is_empty() else 1)
