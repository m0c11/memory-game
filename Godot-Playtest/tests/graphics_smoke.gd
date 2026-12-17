extends SceneTree

var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print("PASS " if ok else "FAIL ", label)
	if not ok: failures += 1

func run() -> void:
	var flow = root.get_node("Journey")
	flow.test_mode = true
	flow.save_path = "user://graphics-smoke.cfg"
	var menu: OptionButton = flow.settings.get_node("Graphics")
	check(menu.item_count == 3 and menu.selected == flow.graphics, "Preset selector follows saved settings")
	menu.item_selected.emit(flow.Graphics.BALANCED)
	change_scene_to_file(flow.CHAPTERS[0])
	await scene_changed
	await process_frame
	await process_frame
	var baked = current_scene.get_node("BakedLighting")
	var lamp = current_scene.get_node("Lighting/StageWarmLeft")
	check(baked.light_data == null and not lamp.shadow_enabled, "Balanced hall lighting")
	menu.item_selected.emit(flow.Graphics.DETAIL)
	check(baked.light_data != null and lamp.shadow_enabled, "Detail reattaches the existing lightmap")
	menu.item_selected.emit(flow.Graphics.FAST)
	check(baked.light_data == null and root.scaling_3d_scale == 0.75, "Fast mode scales only 3D")
	change_scene_to_file(flow.CHAPTERS[2])
	await scene_changed
	await process_frame
	await process_frame
	var camera = current_scene.get_node("Player/Head/FirstPersonCamera")
	var flashlight = camera.get_node("Flashlight")
	check(camera.far == 43.0 and not flashlight.shadow_enabled, "New chapter inherits fast mode")
	menu.item_selected.emit(flow.Graphics.BALANCED)
	check(camera.far == 60.0 and flashlight.shadow_enabled and root.scaling_3d_scale == 1.0, "Restores native resolution and shadows")
	menu.item_selected.emit(flow.Graphics.DETAIL)
	check(camera.far == 98.0 and current_scene.get_node("MapCamera").far == 500.0, "Map camera keeps the whole camp")
	flow.test_mode = false
	check(flow.persist(), "Save graphics with journey")
	flow.test_mode = true
	menu.item_selected.emit(flow.Graphics.FAST)
	flow.read_progress()
	check(flow.graphics == flow.Graphics.DETAIL and flow.last_chapter == 2, "Read graphics and chapter together")
	print("GRAPHICS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
