extends SceneTree
## Revision acceptance: authored pickups, real navigation, fair threat state.
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(label: String, condition: bool) -> void:
	checks += 1
	print("PASS " if condition else "FAIL ", label)
	if not condition: failures.append(label)

func run() -> void:
	var scene = load("res://scenes/levels/venevitino.tscn").instantiate()
	scene.set_meta("test_mode", true)
	root.add_child(scene)
	current_scene = scene
	await physics_frame
	var hunt = scene.get_node("BottleHunt")
	var placements = scene.get_node("Bottles")
	check("exactly fifteen physical authored pickups", hunt.bottles.size() == 15)
	check("exactly fifteen matching inspection spots", placements.get_node("InspectionSpots").get_child_count() == 15)
	for spot in placements.get_node("InspectionSpots").get_children():
		check(str(spot.name) + " points to a real pickup", placements.get_node_or_null(spot.get_meta("bottle_path")) is BottlePickup)
	var environment: Environment = scene.get_node("Environment").environment
	check("cheap night fog without volumetrics", environment.fog_enabled and environment.fog_density > 0.0 and not environment.volumetric_fog_enabled)
	check("readable night ambient", environment.ambient_light_energy >= 0.26)
	var watch = scene.get_node("Organizers")
	watch.set_physics_process(false)
	check("seven authored organizers (four additions)", watch.guards.size() == 7)
	var map = watch.guards[0].agent.get_navigation_map()
	var deadline = Time.get_ticks_msec() + 10000
	while NavigationServer3D.map_get_path(map, Vector3(12.1, 0, 140.8), Vector3(51, 0, 140.8), true).size() < 2 and Time.get_ticks_msec() < deadline:
		OS.delay_msec(1)
		await physics_frame
	var routes: Array[NodePath] = []
	var patrol_segments: Array = []
	for guard in watch.guards:
		guard.can_detect = false
		check(str(guard.name) + " owns a distinct route", not routes.has(guard.route_path))
		routes.append(guard.route_path)
		var length := 0.0
		var nearby := INF
		for i in range(guard.route.get_child_count()):
			var a: Vector3 = guard.route.get_child(i).global_position
			var b: Vector3 = guard.route.get_child((i + 1) % guard.route.get_child_count()).global_position
			var path = NavigationServer3D.map_get_path(map, a, b, true)
			check(str(guard.name) + " nav segment " + str(i), path.size() > 1 and path[-1].distance_to(b) < 0.8)
			for k in range(1, path.size()):
				length += path[k - 1].distance_to(path[k])
				patrol_segments.append([path[k - 1], path[k]])
			for bottle in hunt.bottles: nearby = minf(nearby, a.distance_to(bottle.global_position))
		print("ROUTE ", guard.name, " length=", length, " pickup_distance=", nearby)
		check(str(guard.name) + " short useful route", length > 20.0 and length < 110.0 and nearby < 24.0)
	for bottle in hunt.bottles:
		var distance := INF
		for segment in patrol_segments:
			distance = minf(distance, bottle.global_position.distance_to(Geometry3D.get_closest_point_to_segment(bottle.global_position, segment[0], segment[1])))
		var is_entrance: bool = bottle.name == "Entrance"
		check(str(bottle.name) + " covered approach or safe entrance", distance > 20.0 if is_entrance else distance < 16.0)
		print("COVERAGE ", scene.get_path_to(bottle), " distance=", distance)
	for i in range(3600): await physics_frame
	for guard in watch.guards:
		check(str(guard.name) + " physically visits route corners", guard.visited_waypoints >= 3 and guard.is_on_floor())
	scene.queue_free()
	await process_frame
	await process_frame
	await save_roundtrip()
	print("VENEVITINO REVISION RESULT ", checks, " checks; failures=", failures)
	quit(0 if failures.is_empty() else 1)

func restored_scene(flow: Node) -> Node:
	var scene = load("res://scenes/levels/venevitino.tscn").instantiate()
	scene.set_meta("test_mode", true)
	root.add_child(scene)
	current_scene = scene
	await process_frame
	scene.remove_meta("test_mode")
	flow.test_mode = true # Skip modal presentation, not disk I/O under test.
	flow.on_scene_changed()
	flow.test_mode = false
	return scene

func save_roundtrip() -> void:
	var isolated_data := OS.get_environment("XDG_DATA_HOME")
	var disposable := isolated_data.contains("checks-venevitino") or isolated_data.begins_with("/home/w0rn/.hermes/cache/scratch/venevitino_revision_smoke-")
	if not disposable or not ProjectSettings.globalize_path("user://").begins_with(isolated_data):
		check("save test refuses real player storage", false)
		return
	var flow = root.get_node("Journey")
	flow.test_mode = false
	flow.save_path = "user://venevitino_revision.cfg"
	flow.bottles.assign(["Bottles/Open/Entrance", "Bottles/Rooms/West01"])
	flow.map_completed.clear()
	check("partial legacy save writes", flow.persist())
	flow.bottles.clear()
	flow.read_progress()
	var scene = await restored_scene(flow)
	var hunt = scene.get_node("BottleHunt")
	var watch = scene.get_node("Organizers")
	check("retained ID restores once, retired ID does not inflate count", hunt.collected_count == 1 and hunt.bottles[0].is_collected and not hunt.completed)
	hunt.bottles[1].collect()
	var cfg := ConfigFile.new()
	check("pickup writes actual isolated save", cfg.load(flow.save_path) == OK and cfg.get_value("journey", "bottles", []).has("Bottles/Open/CanopyTable"))
	var saved_ids: Array = flow.bottles.duplicate()
	watch.grace_time = 0.0
	watch._on_player_caught(watch.guards[0])
	check("capture leaves saved and live collected progress intact", flow.bottles == saved_ids and hunt.collected_count == 2 and watch.encounters == 1)
	var all_ids: Array[String] = []
	for bottle in hunt.bottles: all_ids.append(str(scene.get_path_to(bottle)))
	all_ids.append_array(["Bottles/Bushes/Canopy", "Bottles/Backpacks/Cabin/Bottle", "Bottles/Rooms/West01", "Bottles/Rooms/West16", "Bottles/Rooms/East01"])
	scene.queue_free()
	await process_frame
	await process_frame
	flow.bottles.clear()
	flow.read_progress()
	scene = await restored_scene(flow)
	hunt = scene.get_node("BottleHunt")
	check("partial progress survives scene and disk reload", hunt.collected_count == 2 and hunt.bottles[0].is_collected and hunt.bottles[1].is_collected)
	scene.queue_free()
	await process_frame
	await process_frame
	flow.bottles.assign(all_ids)
	flow.map_completed.assign([2])
	check("old twenty-item completed save writes", flow.persist())
	flow.bottles.clear()
	flow.read_progress()
	scene = await restored_scene(flow)
	hunt = scene.get_node("BottleHunt")
	watch = scene.get_node("Organizers")
	await physics_frame
	check("legacy completed save restores exactly fifteen", hunt.completed and hunt.collected_count == 15 and hunt.bottles.all(func(b): return b.is_collected and not b.visible))
	check("restored completion is peaceful for all seven", not watch.enabled and watch.guards.all(func(g): return not g.can_detect))
	watch.grace_time = 0.0
	watch._on_player_caught(watch.guards[0])
	check("restored completed hunt cannot capture", watch.encounters == 0)
	scene.queue_free()
	await process_frame
	await process_frame
