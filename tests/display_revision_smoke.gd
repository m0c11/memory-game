extends SceneTree
var checks := 0
var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool, label: String):
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func run():
	var flow = root.get_node("Journey")
	flow.test_mode = true
	flow.save_path = "user://display-revision-test.cfg"
	check(ProjectSettings.get_setting("display/window/size/mode", 0) == 3, "Project starts fullscreen rather than a small window")
	check(flow.fullscreen, "New profile defaults to fullscreen")
	check(ProjectSettings.get_setting("display/window/size/borderless", false), "Game launches without decorations")
	check(ProjectSettings.get_setting("display/window/stretch/aspect") == "expand", "Viewport covers non-16:9 desktops")
	check(is_equal_approx(root.scaling_3d_scale, 1.0), "3D uses native rendering scale, no blurry upscaling")
	check(ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level", 2) == 3, "Oblique floor textures use 8x anisotropic filtering")
	var env = load("res://materials/hall_environment.tres")
	check(env.adjustment_contrast >= 1.08 and env.adjustment_saturation >= 1.0 and env.glow_intensity <= 0.1, "Hall has clearer contrast and less bloom haze")
	var old := ConfigFile.new()
	old.set_value("journey", "version", 1)
	old.set_value("journey", "hall", {"stage": 1})
	old.set_value("settings", "display_schema", 1)
	old.set_value("settings", "fullscreen", false)
	old.save(flow.save_path)
	flow.read_progress()
	check(flow.fullscreen, "Old pre-revision window default migrates once to fullscreen")
	check(flow.hall_state.get("stage", -1) == 1, "Display migration leaves story progress intact")
	if flow.has_method("set_fullscreen"):
		flow.set_fullscreen(false)
		flow.test_mode = false
		check(flow.persist(), "Window preference can be persisted")
		flow.fullscreen = true
		flow.read_progress()
		check(not flow.fullscreen, "Explicit new window preference is respected on next load")
		flow.test_mode = true
		var event := InputEventKey.new()
		event.physical_keycode = KEY_F11; event.keycode = KEY_F11; event.pressed = true
		flow._input(event)
		check(flow.fullscreen, "F11 toggles fullscreen without resetting gameplay")
		event.echo = true
		flow._input(event)
		check(flow.fullscreen, "Held F11 does not repeatedly toggle")
	else:
		check(false, "Fullscreen has a tested shared settings/hotkey handler")
	flow.get_node("Music").stop()
	print("DISPLAY REVISION: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
