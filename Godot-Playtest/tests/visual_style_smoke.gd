extends SceneTree
var checks := 0
var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool, label: String):
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func run():
	root.get_node("Journey").test_mode = true
	var presentation = load("res://scenes/polet/presentation.tscn").instantiate()
	var grade: ShaderMaterial = presentation.get_node("Grade").material
	var contrast = grade.get_shader_parameter("contrast")
	var saturation = grade.get_shader_parameter("saturation")
	check(contrast is float and contrast >= 1.05, "Polet increases tonal separation without blurring pixels")
	check(saturation is float and saturation > 1.0, "Polet retains distinct warm and green colors")
	presentation.free()
	var night: Environment = load("res://materials/venevitino/night_environment.tres")
	# Depth fog reaches full opacity near the camera's far plane. The clear
	# foreground is controlled by its start distance, not exponential density.
	if night.fog_mode == Environment.FOG_MODE_DEPTH:
		check(night.fog_enabled and night.fog_depth_begin >= 9.0 and night.fog_depth_curve >= 1.0, "Night keeps the foreground clear")
		check(night.fog_density == 1.0 and night.fog_depth_end > night.fog_depth_begin and night.fog_depth_end < 60.0, "Distant geometry fades before the balanced cutoff")
	else:
		check(night.fog_enabled and night.fog_density < 0.0071, "Night keeps atmosphere without washing out nearby detail")
	var novel = load("res://scenes/levels/last_december.tscn").instantiate()
	check(novel.get_node("Page/Shade").color.a <= 0.08, "December background loses excessive dark overlay")
	novel.free()
	print("VISUAL STYLE: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
