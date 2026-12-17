extends SceneTree
## Use an isolated XDG_DATA_HOME; never loads or resets the real player's saves.
var failures: Array[String] = []
var checks := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	print("PASS " if ok else "FAIL ", message)
	if not ok: failures.append(message)
func frames(n := 3) -> void:
	for i in range(n): await process_frame
func run() -> void:
	root.get_node("Journey").test_mode = true
	var hall = load("res://scenes/levels/auditorium.tscn").instantiate()
	hall.set_meta("test_mode", true)
	root.add_child(hall); current_scene = hall
	await frames()
	var player = hall.get_node("Player")
	var left = hall.get_node("Backstage/Left")
	var right = hall.get_node("Backstage/Right")
	check(hall.get_node("Architecture").is_visible_in_tree(), "Hall visible on arrival")
	check(not left.is_visible_in_tree() and not right.is_visible_in_tree(), "Closed backstage rooms excluded from hall rendering")
	player._toggle_camera()
	player.enter_location(left.get_node("Arrival"), left.get_node("OverviewCamera"), "Левая")
	await frames()
	check(left.is_visible_in_tree() and not right.is_visible_in_tree(), "Only occupied backstage room rendered")
	check(not hall.get_node("Architecture").is_visible_in_tree(), "Hall not rendered through backstage walls")
	check(player.first_person_camera.far <= 10.0, "Backstage camera excludes distant cast and props")
	check(left.get_node("Lighting/CeilingKey").is_visible_in_tree(), "Local room lighting retained")
	check(hall.get_node("Lighting/RoomFill").is_visible_in_tree(), "Shared ambient directional fill retained")
	check(not hall.get_node("Lighting/StageWarmLeft").is_visible_in_tree(), "Unseen stage shadow lights excluded")
	player._toggle_camera(); await frames()
	check(left.is_visible_in_tree() and not hall.get_node("Architecture").is_visible_in_tree(), "Room overview retains isolation")
	player._toggle_camera()
	player.enter_location(right.get_node("Arrival"), right.get_node("OverviewCamera"), "Правая")
	await frames()
	check(right.is_visible_in_tree() and not left.is_visible_in_tree(), "Direct room switch updates visibility")
	player.enter_location(hall.get_node("ReturnPoints/Right"), hall.get_node("Cameras/ReferenceCamera"), "Зал")
	await frames()
	check(hall.get_node("Architecture").is_visible_in_tree() and not right.is_visible_in_tree(), "Return restores hall without rebuilding geometry")
	check(player.first_person_camera.far >= 35.0, "Return restores hall camera distance")
	# A cinematic camera can change without a portal/location signal.
	player.enter_location(left.get_node("Arrival"), left.get_node("OverviewCamera"), "Левая")
	await frames()
	hall.get_node("Story/Performance/ShowCamera").make_current(); await frames()
	check(hall.get_node("Architecture").is_visible_in_tree(), "Performance camera restores hall even from room")
	check(not left.is_visible_in_tree(), "Performance does not expose backstage")
	hall.queue_free(); await frames()
	print("INTERIOR VISIBILITY: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
