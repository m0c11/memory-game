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
	var lightweight = current_scene.get_node("Architecture/Lightweight")
	var seats = current_scene.get_node("Architecture/Seating/Chairs").multimesh
	var detailed_seat = seats.mesh
	var baked = current_scene.get_node("BakedLighting")
	var lamp = current_scene.get_node("Lighting/StageWarmLeft")
	check(baked.light_data == null and not lamp.shadow_enabled, "Balanced hall lighting")
	menu.item_selected.emit(flow.Graphics.DETAIL)
	check(baked.light_data != null and lamp.shadow_enabled, "Detail reattaches the existing lightmap")
	menu.item_selected.emit(flow.Graphics.FAST)
	check(baked.light_data == null and root.scaling_3d_scale == 0.75, "Fast mode scales only 3D")
	check(lightweight.visible and seats.mesh != detailed_seat and seats.instance_count == 107, "Fast hall retains the seat plan")
	menu.item_selected.emit(flow.Graphics.DETAIL)
	check(not lightweight.visible and seats.mesh == detailed_seat, "Full chair meshes restored")
	menu.item_selected.emit(flow.Graphics.FAST)
	change_scene_to_file(flow.CHAPTERS[2])
	await scene_changed
	await process_frame
	await process_frame
	var camera = current_scene.get_node("Player/Head/FirstPersonCamera")
	var flashlight = camera.get_node("Flashlight")
	var cabin = current_scene.get_node("WestCabins/Cabin01")
	var shadow = cabin.get_node("WallShadow")
	var shell = cabin.get_node("DistantCabin")
	var near_mesh = cabin.get_node("StaticBatch0")
	var fast_shell = near_mesh.mesh
	var grass = current_scene.get_node("LushVegetation/Groundcover").get_child(0)
	var full_range: float = grass.visibility_range_end
	var diffuse := true
	for i in fast_shell.get_surface_count():
		var material = fast_shell.surface_get_material(i)
		if material.metallic > 0.0 or material.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL:
			diffuse = false
	check(diffuse, "Simplified walls and furniture still receive diffuse flashlight illumination")
	check(not shadow.visible and near_mesh.get_node(near_mesh.visibility_parent) == shell, "Fast preset skips shadow shells and uses linked building LOD")
	check(camera.far == 43.0 and not flashlight.shadow_enabled, "New chapter inherits fast mode")
	menu.item_selected.emit(flow.Graphics.BALANCED)
	var full_shell = near_mesh.mesh
	check(fast_shell != full_shell and fast_shell.get_faces().size() < full_shell.get_faces().size()/2, "Lightweight cabins halve close geometry")
	check(shadow.visible and shadow.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and near_mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Balanced uses a lightweight shadow shell")
	check(camera.far == 60.0 and flashlight.shadow_enabled and root.scaling_3d_scale == 1.0, "Restores native resolution and shadows")
	for i in 12: flow.sample_3d(0.09)
	check(not flow.reduced_3d, "A single slow window keeps native resolution")
	for i in 12: flow.sample_3d(0.09)
	check(is_equal_approx(root.scaling_3d_scale, 0.8), "Two slow windows scale only the 3D image")
	for i in 24: flow.sample_3d(0.09)
	check(grass.visibility_range_end == 12.0, "Slow mode retains nearby grass")
	check(flow.low_power and is_equal_approx(root.scaling_3d_scale, 0.6) and not flashlight.shadow_enabled and near_mesh.mesh == fast_shell, "Sustained low FPS reduces expensive 3D only")
	menu.item_selected.emit(flow.Graphics.DETAIL)
	check(grass.visibility_range_end == full_range and full_range > 12.0, "Detail restores the original grass range")
	check(near_mesh.mesh == full_shell and not flow.low_power and flashlight.shadow_enabled, "High quality restores the original cabin and light")
	check(not flow.reduced_3d and root.scaling_3d_scale == 1.0, "Switching to Detail resets adaptive scale")
	check(not shadow.visible and near_mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and shell.visibility_range_begin > 20.0, "Detail keeps full cabins and original shadows farther away")
	check(camera.far == 98.0 and current_scene.get_node("MapCamera").far == 500.0, "Map camera keeps the whole camp")
	flow.test_mode = false
	check(flow.persist(), "Save graphics with journey")
	flow.test_mode = true
	menu.item_selected.emit(flow.Graphics.FAST)
	flow.read_progress()
	check(flow.graphics == flow.Graphics.DETAIL and flow.last_chapter == 2, "Read graphics and chapter together")
	print("GRAPHICS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
