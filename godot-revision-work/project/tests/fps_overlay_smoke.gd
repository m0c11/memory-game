extends SceneTree
## Isolate XDG_DATA_HOME when running; this test must not read player saves.
var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", message)
func frames(count := 3) -> void:
	for i in range(count): await process_frame
func run() -> void:
	var journey = root.get_node("Journey")
	journey.test_mode = true
	var overlay = journey.get_node_or_null("FpsOverlay")
	check(overlay != null, "Persistent FPS overlay exists in Journey")
	if overlay == null:
		quit(1)
		return
	var label: Label = overlay.get_node("HUD/Panel/FPS")
	var timer: Timer = overlay.get_node("Refresh")
	check(overlay.layer > journey.layer, "Counter is above pause and transition curtains")
	check(not timer.is_stopped() and timer.wait_time >= 0.5, "Counter refresh is throttled")
	for path in [journey.MENU, journey.MAP]:
		change_scene_to_file(path)
		await scene_changed
		await frames()
		check(is_instance_valid(overlay) and label.is_visible_in_tree(), "Counter survives scene change: " + path)
	paused = true
	label.text = "waiting"
	await create_timer(0.65, true).timeout
	check(label.text.begins_with("FPS: ") and label.text.substr(5).is_valid_int(), "Actual engine FPS updates even while paused")
	paused = false
	for node in overlay.find_children("*", "Control", true, false):
		check(node.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Overlay does not block input: " + node.name)
	var hud: Control = overlay.get_node("HUD")
	check(hud.anchor_right == 1.0 and overlay.get_node("HUD/Panel").anchor_right == 1.0, "Counter follows the right edge when resized")
	current_scene.queue_free()
	journey.get_node("Music").stop()
	await frames(8)
	OS.delay_msec(100)
	print("FPS OVERLAY: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
