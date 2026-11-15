extends SceneTree
var failures := 0
var checks := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var flow = root.get_node("Journey")
	flow.test_mode = true
	check(root.msaa_3d == Viewport.MSAA_DISABLED, "Performance default avoids multisample render targets")
	check(root.mesh_lod_threshold >= 2.0, "Distant meshes switch to generated LODs earlier")
	var toggle = flow.get_node_or_null("UI/Modal/Page/SettingsPanel/Antialiasing")
	check(toggle != null, "Player can restore MSAA in settings")
	if toggle:
		toggle.set_pressed(true)
		check(root.msaa_3d == Viewport.MSAA_2X, "Quality toggle enables 2x MSAA")
		toggle.set_pressed(false)
		check(root.msaa_3d == Viewport.MSAA_DISABLED, "Quality toggle restores fast mode")
		flow.save_path = "user://render-settings-test.cfg"
		flow.test_mode = false
		toggle.set_pressed(true)
		check(flow.persist(), "Antialiasing option can be saved")
		toggle.set_pressed(false)
		flow.read_progress()
		check(flow.antialiasing, "Antialiasing option restored without resetting chapter progress")
		flow.test_mode = true
	print("RENDER SETTINGS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
