extends CanvasLayer
## Persistent navigation only. All UI and worlds are authored PackedScenes.
signal fullscreen_changed(enabled: bool)

const DISPLAY_SCHEMA := 2
const MAP := "res://scenes/thread_map/thread_map.tscn"
const MENU := "res://scenes/menu/main_menu.tscn"
const CHAPTERS := ["res://scenes/levels/auditorium.tscn", "res://scenes/levels/polet.tscn", "res://scenes/levels/venevitino.tscn", "res://scenes/levels/last_december.tscn"]
const TITLES := ["Студвесна", "Полёт · Последний день", "Веневитино · После заката", "Последний сеанс декабря"]
const QUOTES := ["Вдохнуть. Улыбнуться. Сделать шаг к свету.", "Лето заканчивается. Забота остаётся.", "За знакомой тропинкой начинается маленькое приключение.", "Обычный вечер. Самое важное — рядом."]
var save_path := "user://journey_v1.cfg"
var run_id := 0
var map_started := false
var map_advance := false
var map_completed: Array[int] = []
var map_unlocked := 0
var map_stop := 0
var map_progress := 0.0
var map_revealed := 0.0
var last_chapter := -1
var chapter := -1
var bottles: Array[String] = []
var hall_state: Dictionary = {}
var novel_state: Dictionary = {}
var volume := 0.7
var motion := true
var fullscreen := true
var antialiasing := false
enum Graphics { FAST, BALANCED, DETAIL }
var graphics := Graphics.BALANCED
var sample_time := 0.0
var sampled_frames := 0
var slow_windows := 0
var reduced_3d := false
var low_power := false
var transitioning := false
var scene_reader := Thread.new()
var test_mode := false
var previous_mouse := Input.MOUSE_MODE_VISIBLE
var transition_mouse := Input.MOUSE_MODE_VISIBLE
var settings_from_menu := false
var previous_focus: Control
var activated_scene: Node
var modal_kind := "pause"
var music_delay := 0.3
@onready var playtest = $UI/Playtest
@onready var modal: Control = $UI/Modal
@onready var card: Control = $UI/Modal/Page/Card
@onready var settings: Control = $UI/Modal/Page/SettingsPanel
@onready var curtain = $UI/Curtain
@onready var briefing: Control = $UI/Modal/Page/Briefing

func _ready() -> void:
	get_window().title = "Наши воспоминания"
	$Music.finished.connect(func(): $Music.play())
	read_progress()
	get_viewport().size_changed.connect(fit_pages)
	fit_pages()
	get_tree().scene_changed.connect(on_scene_changed)
	$UI/Shortcut.pressed.connect(open_pause)
	briefing.confirmed.connect(resume)
	card.get_node("Resume").pressed.connect(resume)
	card.get_node("Next").pressed.connect(finish_and_return)
	card.get_node("Home").pressed.connect(func(): travel(-2) if chapter >= 0 else travel(-1))
	card.get_node("Settings").pressed.connect(open_settings)
	card.get_node("Exit").pressed.connect(request_quit)
	settings.get_node("Back").pressed.connect(close_settings)
	settings.get_node("Volume").value_changed.connect(func(value): volume = value; apply_volume())
	settings.get_node("Motion").toggled.connect(func(value): motion = value)
	settings.get_node("Antialiasing").toggled.connect(func(value):
		antialiasing = value
		get_viewport().msaa_3d = Viewport.MSAA_2X if value else Viewport.MSAA_DISABLED)
	get_viewport().msaa_3d = Viewport.MSAA_2X if antialiasing else Viewport.MSAA_DISABLED
	settings.get_node("Graphics").item_selected.connect(set_graphics)
	set_graphics(graphics)
	settings.get_node("Fullscreen").toggled.connect(set_fullscreen)
	apply_volume()
	# Explicit command-line windowed mode remains useful for previews and tests.
	var args := OS.get_cmdline_args()
	if "--windowed" in args or "-w" in args: fullscreen = false
	elif "--fullscreen" in args or "-f" in args: fullscreen = true
	set_fullscreen(fullscreen)
	call_deferred("on_scene_changed")

func set_graphics(index: int) -> void:
	graphics = clampi(index, Graphics.FAST, Graphics.DETAIL) as Graphics
	settings.get_node("Graphics").select(graphics)
	reset_scale()
	apply_scene_graphics()

func reset_scale() -> void:
	sample_time = 0.0
	sampled_frames = 0
	slow_windows = 0
	reduced_3d = false
	low_power = false
	get_viewport().mesh_lod_threshold = [6.0, 4.0, 2.0][graphics]
	get_viewport().scaling_3d_scale = 0.75 if graphics == Graphics.FAST else 1.0

# Two sustained slow windows per step. Never oscillate between render sizes.
# Keep the interface, 2D chapters and high-detail preset at their original resolution.
func sample_3d(delta: float) -> void:
	sample_time += minf(delta,0.12)
	sampled_frames += 1
	if sample_time < 1.0: return
	var threshold := 28.0 if reduced_3d else 46.0
	slow_windows = slow_windows + 1 if sampled_frames/sample_time < threshold else 0
	sample_time = 0.0
	sampled_frames = 0
	if slow_windows < 2: return
	slow_windows = 0
	if not reduced_3d:
		reduced_3d = true
		get_viewport().scaling_3d_scale = 0.60 if graphics == Graphics.FAST else 0.80
	else:
		low_power = true
		get_viewport().scaling_3d_scale = 0.50 if graphics == Graphics.FAST else 0.60
		get_viewport().mesh_lod_threshold = 8.0
	apply_scene_graphics()

func apply_scene_graphics() -> void:
	var scene := get_tree().current_scene
	if not is_instance_valid(scene): return
	if scene.scene_file_path == CHAPTERS[0]:
		scene.get_node("Architecture/Lightweight").set_lightweight(reduced_3d or graphics == Graphics.FAST)
		var baked: LightmapGI = scene.get_node("BakedLighting")
		# Keep the atlas on this scene only. Hiding the node still leaves meshes
		# sampling all four directional lightmap layers in Compatibility.
		if not baked.has_meta("original_data"):
			baked.set_meta("original_data", baked.light_data)
		var detailed := graphics == Graphics.DETAIL and baked.visible
		baked.light_data = baked.get_meta("original_data") if detailed else null
		for lamp in ["StageWarmLeft", "StageWarmRight"]:
			scene.get_node("Lighting/" + lamp).shadow_enabled = detailed
		scene.get_node("RoomReflections").visible = detailed
	elif scene.scene_file_path == CHAPTERS[2]:
		# Only clip the walking camera, never the full-site plan.
		var camera: Camera3D = scene.get_node("Player/Head/FirstPersonCamera")
		camera.far = 43.0 if low_power else [43.0, 60.0, 98.0][graphics]
		scene.get_node("Environment").environment.fog_depth_end = camera.far - 4.0
		camera.get_node("Flashlight").shadow_enabled = graphics != Graphics.FAST and not low_power
		# Keep grass around the path. On very slow machines skip distant patches,
		# especially those behind the walls of the occupied cabins.
		for layer in ["Groundcover", "Shrubs"]:
			var limit := 12.0 if layer == "Groundcover" else 26.0
			for patch in scene.get_node("LushVegetation/" + layer).get_children():
				var distance := float(patch.get_meta("render_distance", patch.visibility_range_end))
				patch.visibility_range_end = minf(limit, distance) if low_power else distance
		for wing in ["WestCabins","EastCabins"]:
			scene.get_node(wing).set_lightweight(reduced_3d or graphics == Graphics.FAST)
			for cabin in scene.get_node(wing).get_children():
				cabin.get_node("DistantCabin").visibility_range_begin = 9.0 if low_power else [9.0,10.5,22.0][graphics]
				cabin.get_node("DistantCabin").visibility_range_begin_margin = 0.6 if low_power else 1.5
				cabin.get_node("WallShadow").visible = graphics == Graphics.BALANCED and not low_power
				cabin.get_node("StaticBatch0").cast_shadow = (
					GeometryInstance3D.SHADOW_CASTING_SETTING_ON if graphics == Graphics.DETAIL
					else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	settings.get_node("Fullscreen").set_pressed_no_signal(enabled)
	if DisplayServer.get_name() != "headless":
		# Use desktop fullscreen. Restore standard decorations only after leaving it.
		var window := get_window()
		if enabled:
			window.borderless = true
			window.mode = Window.MODE_FULLSCREEN
		else:
			var was_fullscreen := window.mode == Window.MODE_FULLSCREEN
			window.mode = Window.MODE_WINDOWED
			window.borderless = false
			if was_fullscreen: restore_window_rect.call_deferred()
	fullscreen_changed.emit(enabled)

func restore_window_rect() -> void:
	var window := get_window()
	if window.mode != Window.MODE_WINDOWED: return
	var area := DisplayServer.screen_get_usable_rect(window.current_screen)
	if window.size.x < area.size.x and window.size.y < area.size.y: return
	# Some window managers restore the entire desktop as the client area.
	var base := Vector2(1280, 720)
	var ratio := minf(area.size.x / base.x, area.size.y / base.y)
	window.size = Vector2i(base * minf(1.0, ratio * 0.9))
	window.position = area.position + (area.size - window.size) / 2

func _process(delta: float) -> void:
	if not low_power and graphics != Graphics.DETAIL and chapter in [0,2] and not transitioning and not get_tree().paused and not get_viewport().disable_3d:
		sample_3d(delta)
	music_delay = maxf(0.0, music_delay - delta)
	var scene := get_tree().current_scene
	var in_menu_or_map := is_instance_valid(scene) and scene.scene_file_path in [MENU,MAP] and not transitioning
	if in_menu_or_map and music_delay <= 0.0 and not $Music.playing: $Music.play()
	$Music.volume_db = move_toward($Music.volume_db, -24.0 if in_menu_or_map else -60.0, delta * 60.0)
	if not in_menu_or_map and $Music.volume_db <= -59.0: $Music.stop()

func _exit_tree() -> void:
	if scene_reader.is_started(): scene_reader.wait_to_finish()
	$Music.stop()

func fit_pages() -> void:
	var size := get_viewport().get_visible_rect().size
	var factor := minf(size.x / 1280.0, size.y / 720.0)
	for page in [$UI/Modal/Page, $UI/Curtain/Page, $UI/Playtest/Page]:
		page.scale = Vector2.ONE * factor
		page.position = (size - Vector2(1280,720) * factor) * 0.5

func read_progress() -> void:
	for path in [save_path, save_path + ".bak"]:
		var cfg := ConfigFile.new()
		if cfg.load(path) != OK or cfg.get_value("journey", "version", 0) != 1: continue
		var last = cfg.get_value("journey", "last", -1)
		if last is int: last_chapter = clampi(last, -1, CHAPTERS.size() - 1)
		var saved_hall = cfg.get_value("journey", "hall", {})
		hall_state = saved_hall if saved_hall is Dictionary else {}
		var saved_novel = cfg.get_value("journey", "novel", {})
		novel_state = saved_novel if saved_novel is Dictionary else {}
		bottles.clear()
		var found = cfg.get_value("journey", "bottles", [])
		if found is Array:
			for id in found:
				if id is String and id not in bottles: bottles.append(id)
		var loudness = cfg.get_value("settings", "volume", 0.7)
		if loudness is float or loudness is int: volume = clampf(loudness,0.0,1.0)
		motion = cfg.get_value("settings", "motion", true) == true
		# Start the borderless release fullscreen once, then honor F11 and settings.
		var current_display := int(cfg.get_value("settings", "display_schema", 0)) >= DISPLAY_SCHEMA
		fullscreen = not current_display or cfg.get_value("settings", "fullscreen", true) == true
		var saved_graphics = cfg.get_value("settings", "graphics", Graphics.BALANCED)
		if saved_graphics is int: graphics = clampi(saved_graphics, 0, 2) as Graphics
		antialiasing = cfg.get_value("settings", "antialiasing", false) == true
		run_id = maxi(0,int(cfg.get_value("journey","run_id",0)))
		map_advance = cfg.get_value("map","advance",false) == true
		map_started = cfg.get_value("map","started",last_chapter>=0) == true
		map_unlocked = clampi(int(cfg.get_value("map","unlocked",maxi(0,last_chapter))),0,CHAPTERS.size())
		map_stop = clampi(int(cfg.get_value("map","stop",maxi(0,last_chapter))),0,map_unlocked)
		map_progress = clampf(float(cfg.get_value("map","progress",0.0)),0.0,1.0)
		map_revealed = clampf(float(cfg.get_value("map","revealed",map_progress)),map_progress,1.0)
		map_completed.clear()
		var done = cfg.get_value("map","completed",[])
		if done is Array:
			for id in done:
				if id is int and id >= 0 and id < CHAPTERS.size() and id not in map_completed:
					# Old corporate/birthday slots were never playable chapters.
					if id < 3 or cfg.get_value("map", "route_schema", 1) >= 2: map_completed.append(id)
		if not cfg.has_section("map"): migrate_completion()
		# A partial/edited config must not expose the final word ahead of the story.
		if not can_reveal():
			map_unlocked = mini(map_unlocked,CHAPTERS.size()-1)
			map_stop = mini(map_stop,map_unlocked)
			map_progress = minf(map_progress,0.80)
			map_revealed = minf(map_revealed,0.80)
		return
	# Existing Polet saves remain in place when upgrading an older project.
	var polet := PoletSave.read_data()
	if not polet.is_empty():
		last_chapter = 1
		volume = polet.volume
		map_started = true
		map_stop = 1
		map_unlocked = 1
		migrate_completion()

func persist() -> bool:
	if test_mode or playtest.active(): return true
	var cfg := ConfigFile.new()
	cfg.set_value("journey", "version", 1)
	cfg.set_value("journey","run_id",run_id)
	cfg.set_value("map","route_schema",2)
	cfg.set_value("map","started",map_started)
	cfg.set_value("map","advance",map_advance)
	cfg.set_value("map","completed",map_completed)
	cfg.set_value("map","unlocked",map_unlocked)
	cfg.set_value("map","stop",map_stop)
	cfg.set_value("map","progress",map_progress)
	cfg.set_value("map","revealed",map_revealed)
	cfg.set_value("journey", "last", last_chapter)
	cfg.set_value("journey", "bottles", bottles)
	cfg.set_value("journey", "hall", hall_state)
	cfg.set_value("journey", "novel", novel_state)
	cfg.set_value("settings", "volume", volume)
	cfg.set_value("settings", "motion", motion)
	cfg.set_value("settings", "fullscreen", fullscreen)
	cfg.set_value("settings", "display_schema", DISPLAY_SCHEMA)
	cfg.set_value("settings", "graphics", graphics)
	cfg.set_value("settings", "antialiasing", antialiasing)
	if cfg.save(save_path + ".tmp") != OK: return false
	var previous := ConfigFile.new()
	if previous.load(save_path) == OK and previous.get_value("journey","version",0) == 1:
		if DirAccess.copy_absolute(save_path, save_path + ".bak") != OK: return false
	return DirAccess.rename_absolute(save_path + ".tmp", save_path) == OK

func apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume,0.0001)))
	var scene := get_tree().current_scene
	if is_instance_valid(scene) and scene.has_node("Presentation") and chapter == 1:
		scene.get_node("Presentation").volume = volume
		scene.get_node("Story/Interface/Pause/Card/Volume").set_value_no_signal(volume)

func on_scene_changed() -> void:
	var scene := get_tree().current_scene
	if not is_instance_valid(scene) or scene == activated_scene or scene.get_meta("test_mode", false): return
	activated_scene = scene
	chapter = CHAPTERS.find(scene.scene_file_path)
	reset_scale()
	apply_scene_graphics()
	$UI/Shortcut.visible = chapter in [0,2] and not transitioning
	get_tree().auto_accept_quit = false
	if chapter < 0: return
	last_chapter = chapter
	map_started = true
	map_stop = chapter
	map_unlocked = maxi(map_unlocked,chapter)
	if chapter == 2:
		playtest.prepare_hunt(scene)
		var hunt = scene.get_node("BottleHunt")
		for bottle in hunt.bottles:
			var id := str(scene.get_path_to(bottle))
			if id in bottles:
				bottle.is_collected = true
				bottle.hide()
				hunt.collected_count += 1
			bottle.collected.connect(on_bottle_collected)
		hunt.completed = hunt.collected_count == hunt.bottles.size()
		hunt._update_counter()
		if hunt.completed:
			hunt.get_node("HUD/Objective/Task").text = "Все бутылки найдены · можно гулять дальше."
			scene.get_node("Organizers")._on_hunt_completed()
		hunt.hunt_completed.connect(func(): call_deferred("open_ending"))
	if not persist(): show_error("Не удалось сохранить выбор главы. Проверь свободное место и доступ к папке сохранений.")
	if not test_mode: call_deferred("show_chapter_briefing")

func show_chapter_briefing(force := false) -> void:
	if (test_mode and not force) or transitioning or chapter < 0 or modal.visible: return
	if not is_instance_valid(get_tree().current_scene): return
	present_briefing()

func present_briefing() -> void:
	begin_modal()
	modal_kind = "briefing"
	card.hide()
	briefing.present(chapter, TITLES[chapter])

func on_bottle_collected(bottle: Node) -> void:
	var id := str(get_tree().current_scene.get_path_to(bottle))
	if id not in bottles: bottles.append(id)
	if not persist(): show_error("Бутылка найдена, но сохранение недоступно. Попробуй вернуться в меню позже.")

func migrate_completion() -> void:
	var polet := PoletSave.read_data()
	if not polet.is_empty() and polet.get("run_id",0) == run_id and "finale" in polet.finished:
		mark_finished(1)
	if bottles.size() >= 20: mark_finished(2)

func can_reveal() -> bool:
	for i in range(CHAPTERS.size()):
		if i not in map_completed: return false
	return true

func mark_finished(index: int) -> void:
	if index < 0 or index >= CHAPTERS.size(): return
	if index not in map_completed: map_completed.append(index)
	if index == map_stop: map_advance = true
	map_unlocked = maxi(map_unlocked,mini(index+1,CHAPTERS.size()-1))
	if can_reveal(): map_unlocked = CHAPTERS.size()

func finish_and_return() -> void:
	if chapter == 0:
		if get_tree().current_scene.get_node("Story").stage != 6: return
		mark_finished(0)
	elif chapter == 1 and get_tree().current_scene.get_node("Story").stage == 6:
		mark_finished(1)
	elif chapter == 2 and get_tree().current_scene.get_node("BottleHunt").completed:
		mark_finished(2)
	elif chapter == 3:
		if not get_tree().current_scene.completed: return
		mark_finished(3)
	travel(-2)

func start_new_game() -> void:
	if transitioning or get_tree().current_scene.scene_file_path != MENU: return
	var previous := [run_id,map_started,map_completed.duplicate(),map_unlocked,map_stop,map_progress,map_revealed,last_chapter,bottles.duplicate(),map_advance,hall_state.duplicate(true),novel_state.duplicate(true)]
	hall_state = {}
	novel_state = {}
	run_id += 1
	map_started = true
	map_completed.clear()
	map_advance = false
	map_unlocked = 0
	map_stop = 0
	map_progress = 0.0
	map_revealed = 0.0
	last_chapter = -1
	bottles.clear()
	if not persist():
		run_id=previous[0];map_started=previous[1];map_completed.assign(previous[2]);map_unlocked=previous[3];map_stop=previous[4];map_progress=previous[5];map_revealed=previous[6];last_chapter=previous[7];bottles.assign(previous[8]);map_advance=previous[9];hall_state=previous[10];novel_state=previous[11]
		show_error("Не удалось начать новую историю. Прежнее прохождение сохранено.")
		return
	travel(-2)

func save_current() -> bool:
	var scene := get_tree().current_scene
	if is_instance_valid(scene) and chapter == 0 and scene.has_node("Story"):
		if not scene.get_node("Story").save_progress(): return false
		if scene.get_node("Story").stage == 6: mark_finished(0)
	if is_instance_valid(scene) and chapter == 1:
		volume = scene.get_node("Presentation").volume
		if not scene.get_node("Story").save_progress(): return false
		if scene.get_node("Story").stage == 6: mark_finished(1)
	if is_instance_valid(scene) and chapter == 2 and scene.get_node("BottleHunt").completed:
		mark_finished(2)
	if is_instance_valid(scene) and chapter == 3:
		if not scene.save_progress(): return false
		if scene.completed: mark_finished(3)
	return persist()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and KEY_F4 in [event.keycode, event.physical_keycode] and not event.alt_pressed:
		get_viewport().set_input_as_handled()
		if playtest.visible: playtest.close()
		else: playtest.open()
		return
	if playtest.visible:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			playtest.close()
		return
	if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_F11 or event.keycode == KEY_F11):
		set_fullscreen(not fullscreen)
		persist()
		get_viewport().set_input_as_handled()
		return
	if transitioning:
		get_viewport().set_input_as_handled()
		return
	if briefing.visible:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_accept") and not event.is_echo():
			get_viewport().set_input_as_handled()
			resume()
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if modal.visible:
			if settings.visible: close_settings()
			else: resume()
		elif chapter == 3 and get_tree().current_scene.journal.visible:
			get_tree().current_scene.close_journal()
		elif chapter in [0,2,3]: open_pause()
		else: return # Polet keeps its own puzzle/dialogue/pause semantics.
		get_viewport().set_input_as_handled()

func open_pause() -> void:
	if transitioning or briefing.visible: return
	begin_modal()
	modal_kind = "pause"
	card.get_node("Title").text = TITLES[chapter] if chapter >= 0 else "Наши воспоминания"
	card.get_node("Text").text = "Можно ещё побыть здесь или вернуться к нити воспоминаний." if chapter < 2 else "Можно остаться на ночную прогулку или вернуться к другим воспоминаниям."
	card.get_node("Status").text = "WASD — ходить · Shift — бег · Tab — камера\nE — действие · Esc — вернуться" if chapter != 1 else "Прогресс последнего дня сохранится при переходе."
	card.get_node("Next").visible = (chapter == 0 and get_tree().current_scene.get_node("Story").stage == 6) or (chapter == 2 and get_tree().current_scene.get_node("BottleHunt").completed)
	card.get_node("Next").text = "Дальше по нити"
	card.get_node("Home").text = "Вернуться на карту" if chapter >= 0 else "Главное меню"
	if chapter == 2:
		card.get_node("Status").text = "E — подобрать · F — фонарик · Shift — бег\nTab — план · H — подсказка · R — ко въезду"
	elif chapter == 3:
		card.get_node("Text").text = "Разговор подождёт. Реплика, вещи в сумке и выбранные ответы сохранятся."
		card.get_node("Status").text = "Мышь / Enter / Пробел — дальше · Tab — выбрать ответ"
		card.get_node("Next").visible = get_tree().current_scene.completed
	card.get_node("Resume").grab_focus()

func open_ending() -> void:
	if chapter != 2 or transitioning: return
	mark_finished(2)
	if not persist():
		show_error("Не удалось сохранить завершение поиска. Можно остаться здесь и попробовать позже.")
		return
	open_pause()
	modal_kind = "ending"
	card.get_node("Title").text = "Ночь, которую запомним"
	card.get_node("Text").text = "Все бутылки найдены. В окнах ещё горит свет — можно остаться у реки или вернуться к другим воспоминаниям."
	card.get_node("Status").text = "Три места. Столько историй.\nИ ещё столько всего впереди."

func begin_modal() -> void:
	if not modal.visible:
		previous_mouse = Input.mouse_mode
		previous_focus = get_viewport().gui_get_focus_owner()
	if chapter == 3 and is_instance_valid(get_tree().current_scene):
		get_tree().current_scene.set_story_paused(true)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	modal.show()
	card.show()
	settings.hide()
	$UI/Shortcut.hide()

func resume() -> void:
	briefing.hide()
	if chapter == 3 and is_instance_valid(get_tree().current_scene):
		get_tree().current_scene.set_story_paused(false)
	modal.hide()
	get_tree().paused = false
	Input.mouse_mode = previous_mouse
	$UI/Shortcut.visible = chapter in [0,2]
	if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree(): previous_focus.grab_focus()

func open_settings() -> void:
	if briefing.visible: return
	settings_from_menu = not modal.visible
	begin_modal()
	card.hide()
	settings.show()
	settings.get_node("Volume").set_value_no_signal(volume)
	settings.get_node("Motion").set_pressed_no_signal(motion)
	settings.get_node("Antialiasing").set_pressed_no_signal(antialiasing)
	settings.get_node("Fullscreen").set_pressed_no_signal(fullscreen)
	settings.get_node("Back").grab_focus()

func close_settings() -> void:
	if not save_current():
		show_error("Не удалось записать настройки. Попробуй ещё раз после проверки папки сохранений.")
		return
	var scene := get_tree().current_scene
	if is_instance_valid(scene) and scene.scene_file_path == MENU:
		scene.get_node("Background").material.set_shader_parameter("motion", motion)
	if settings_from_menu: resume()
	else: open_pause()

func show_error(message: String) -> void:
	briefing.hide()
	begin_modal()
	card.get_node("Title").text = "Не получилось открыть страницу"
	card.get_node("Text").text = message
	card.get_node("Next").hide()
	card.get_node("Status").text = "Текущий уровень остаётся доступен."
	card.get_node("Resume").grab_focus()

func request_quit() -> void:
	if transitioning: return
	if not save_current():
		show_error("Не удалось сохранить прогресс. Игра остаётся открытой, чтобы можно было попробовать ещё раз.")
		return
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and chapter != 1: request_quit()

func travel(target: int, checkpoint := "") -> void:
	var jumping := not checkpoint.is_empty()
	if jumping and playtest.DESTINATIONS.get(checkpoint) != target: return
	if transitioning or (briefing.visible and not jumping) or target < -2 or target >= CHAPTERS.size(): return
	if not jumping and target >= 0 and target > map_unlocked: return
	if not jumping and not save_current():
		show_error("Не удалось сохранить прогресс. Переход отменён; можно продолжить игру и попробовать позже.")
		return
	transition_mouse = previous_mouse if modal.visible else Input.mouse_mode
	transitioning = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$UI/Shortcut.hide()
	curtain.present(target, self)
	var path: String = (MAP if target == -2 else MENU) if target < 0 else CHAPTERS[target]
	# One joinable reader for the whole chapter. Only the main thread touches nodes.
	# In 4.7.2 load_threaded_request leaves RefCounteds behind for these packed scenes.
	var error := scene_reader.start(ResourceLoader.load.bind(path, "PackedScene"))
	await curtain.fade(1.0, 0.34 if motion else 0.16)
	modal.hide()
	if error != OK:
		transition_failed("Не удалось начать загрузку главы.")
		return
	var started := Time.get_ticks_msec()
	var view := get_viewport()
	var was_disabled := view.disable_3d
	view.disable_3d = true
	curtain.target_progress = 0.35
	while scene_reader.is_alive():
		await get_tree().process_frame
	var packed := scene_reader.wait_to_finish() as PackedScene
	curtain.target_progress = 0.9
	var hold := 0.76 if target >= 0 else 0.44
	if not motion or jumping: hold = 0.18
	var remaining := hold - float(Time.get_ticks_msec() - started) / 1000.0
	if remaining > 0.0: await get_tree().create_timer(remaining, true).timeout
	view.disable_3d = was_disabled
	if packed == null:
		transition_failed("Не удалось прочитать сцену главы.")
		return
	error = get_tree().change_scene_to_packed(packed)
	if error != OK:
		transition_failed("Не удалось открыть сцену главы.")
		return
	briefing.hide()
	playtest.prepare(target, checkpoint)
	await get_tree().scene_changed
	apply_volume()
	# Lay out the briefing under the opaque curtain. Never expose a live frame
	# between the incoming fade and the instructions.
	curtain.target_progress = 1.0
	var jump_inside := jumping and checkpoint not in ["Hall", "Camp", "Night", "December"]
	var replaying: bool = chapter == 3 and get_tree().current_scene.completed
	if not jump_inside and not replaying and not test_mode and chapter >= 0 and not modal.visible:
		present_briefing()
		previous_mouse = Input.MOUSE_MODE_CAPTURED if chapter == 2 else Input.MOUSE_MODE_VISIBLE
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await get_tree().process_frame
	await curtain.fade(0.0, 0.46 if motion else 0.18)
	curtain.dismiss()
	transitioning = false
	apply_volume()
	if not modal.visible: get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if chapter == 2 and not modal.visible else Input.MOUSE_MODE_VISIBLE
	$UI/Shortcut.visible = chapter in [0,2] and not modal.visible
	if jump_inside: playtest.launch(checkpoint)

func transition_failed(message: String) -> void:
	curtain.dismiss()
	transitioning = false
	show_error(message)
	previous_mouse = transition_mouse
