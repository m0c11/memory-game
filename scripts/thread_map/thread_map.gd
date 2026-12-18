extends Node2D
## Follows an authored Curve2D; geometry, stops, yarn and UI live in the saved scene.
@export var preview_finale := false
@export var roll_speed := 650.0
var rolling := false
var travel_from := 0.0
var travel_time := 0.0
var travel_duration := 0.0
var fast_forward := false
var revealing := false
var target_stop := 0
var reveal_tween: Tween
@onready var journey = get_node("/root/Journey")
@onready var ball: PathFollow2D = $Route/Ball
@onready var camera: Camera2D = $Camera
@onready var ui: Control = $HUD/UI/Page
@onready var stops: Array[Node] = $Stops.get_children()

func _ready() -> void:
	get_viewport().size_changed.connect(fit_ui)
	fit_ui()
	for i in journey.CHAPTERS.size():
		ui.get_node("Album/Chapters").get_child(i).pressed.connect(go_to.bind(i))
	ui.get_node("Menu").pressed.connect(func(): journey.travel(-1))
	ui.get_node("Ending/Continue").pressed.connect(func():
		ui.get_node("Ending/Continue").hide()
		ui.get_node("Ending/Replay").show()
		ui.get_node("Menu").show()
		ui.get_node("Ending/Replay").grab_focus())
	ui.get_node("Ending/Replay").pressed.connect(func(): journey.travel(3))
	ui.get_node("Card/Enter").pressed.connect(enter_chapter)
	ui.get_node("Card/Previous").pressed.connect(func(): go_to(target_stop - 1))
	ui.get_node("Card/Next").pressed.connect(func(): go_to(target_stop + 1))
	ball.progress_ratio = journey.map_progress if not preview_finale else 0.80
	target_stop = journey.map_stop if not preview_finale else 4
	camera.position = ball.position + Vector2(0,90)
	if preview_finale:
		rolling = true
	else:
		# Only advance after a genuine completion. Leaving an unfinished chapter stays here.
		if journey.map_advance:
			target_stop = mini(target_stop + 1, journey.map_unlocked)
			journey.map_stop = target_stop
			journey.map_advance = false
		rolling = absf(ball.progress_ratio - stop_fraction(target_stop)) > 0.0001
	sync_thread()
	if rolling: begin_roll()
	else:
		set_process(false)
		refresh()
		if target_stop < stops.size()-1:
			ui.get_node("Card/Enter").grab_focus()
	if target_stop == 4 and not rolling and journey.can_reveal(): call_deferred("reveal_word")

func fit_ui() -> void:
	var size := get_viewport().get_visible_rect().size
	var factor := minf(size.x/1280.0,size.y/720.0)
	ui.scale = Vector2.ONE * factor
	ui.position = (size - Vector2(1280,720)*factor)*0.5

func stop_fraction(index: int) -> float:
	return float(stops[index].get_meta("fraction"))

func begin_roll() -> void:
	rolling = true
	set_process(true)
	travel_from = ball.progress_ratio
	travel_time = 0.0
	fast_forward = false
	var distance: float = absf(stop_fraction(target_stop) - travel_from) * $Route.curve.get_baked_length()
	travel_duration = clampf(distance / roll_speed, 0.35, 3.8) if journey.motion else 0.0
	refresh()

func _process(delta: float) -> void:
	if journey.transitioning or revealing: return
	if rolling:
		var before := ball.progress
		var target := stop_fraction(target_stop)
		travel_time += delta
		var arrived := travel_time >= travel_duration
		var fraction := 1.0 if arrived else travel_time / travel_duration
		# Ease both ends, keeping the ball and the visible thread on the same curve.
		ball.progress_ratio = lerpf(travel_from, target, smoothstep(0.0, 1.0, fraction))
		if arrived:
			ball.progress_ratio = target
			if fast_forward or not journey.motion: camera.position = ball.position + Vector2(0,90)
		$Route/Ball/Yarn.rotation += (ball.progress-before)/34.0
		if not preview_finale:
			journey.map_progress = target if arrived else ball.progress_ratio
			journey.map_revealed = maxf(journey.map_revealed, journey.map_progress)
		if arrived:
			rolling = false
			if not preview_finale:
				journey.map_stop = target_stop
				if not journey.persist(): journey.show_error("Не удалось сохранить путь. Клубок останется здесь; можно попробовать ещё раз.")
			if target_stop == 4 and (preview_finale or journey.can_reveal()):
				reveal_word()
				return
			else:
				refresh()
				if ui.get_node("Card/Enter").disabled: ui.get_node("Card/Previous").grab_focus()
				else: ui.get_node("Card/Enter").grab_focus()
		sync_thread()
	var follow := 1.0 - exp(-delta * 10.0) if journey.motion else 1.0
	camera.position = camera.position.lerp(ball.position + Vector2(0,90), follow)
	if not rolling and camera.position.distance_squared_to(ball.position + Vector2(0,90)) < 0.01:
		camera.position = ball.position + Vector2(0,90)
		set_process(false)

func sync_thread() -> void:
	var visible_fraction: float = ball.progress_ratio if preview_finale else journey.map_revealed
	$Thread.material.set_shader_parameter("revealed", visible_fraction)
	for i in range(stops.size()):
		stops[i].visible = i == target_stop and stops[i].position.distance_squared_to(ball.position) < 300.0 * 300.0
		stops[i].get_node("Name").visible = not rolling

func refresh() -> void:
	var album := ui.get_node("Album")
	album.visible = target_stop < journey.CHAPTERS.size()
	ui.get_node("Card").visible = album.visible
	ui.get_node("Heading").visible = album.visible
	ui.get_node("Hint").visible = album.visible
	if not album.visible: return
	ui.get_node("Hint").text = "Глава %02d   /   04" % (target_stop+1)
	album.get_node("Print/Caption").text = ["День выступления","Последний день смены","После заката","Вечер вдвоём"][target_stop]
	for i in journey.CHAPTERS.size():
		album.get_node("Print/Print%d" % i).visible = i == target_stop
		var button: Button = album.get_node("Chapters").get_child(i)
		button.disabled = rolling or i > journey.map_unlocked or i == target_stop
		var symbol := "✓" if i in journey.map_completed else "%02d" % (i+1)
		button.text = "%s     %s" % [symbol, stops[i].get_meta("title")]
		button.add_theme_color_override("font_disabled_color", Color("ffd086") if i == target_stop else Color("94a6aa"))

	ui.get_node("Card/Title").text = str(stops[target_stop].get_meta("title"))
	ui.get_node("Card/Description").text = "Пробел — перемотать путь до выбранной главы" if rolling else "Клубок на месте. Можно войти и прожить этот момент."
	var enter: Button = ui.get_node("Card/Enter")
	enter.disabled = rolling or target_stop > journey.map_unlocked or target_stop >= journey.CHAPTERS.size()
	enter.text = "Клубок катится…" if rolling else "Войти в воспоминание"
	if not rolling and target_stop < journey.CHAPTERS.size():
		var descriptions := ["Утро, репетиция, волнение — и ваш общий выход.", "Последний день смены. Забота, прощания и вечер вместе.", "Ночная база, фонарик и маленькие тайники на знакомых тропах.", "Сборы, сообщения и обычный вечер, которого хочется ждать."]
		ui.get_node("Card/Description").text = descriptions[target_stop]
		if target_stop in journey.map_completed:
			enter.text = "Вернуться в воспоминание"
			ui.get_node("Card/Description").text += "\nУже пройдено. Можно ещё побыть здесь."
		elif has_checkpoint():
			enter.text = "Продолжить воспоминание"
	ui.get_node("Card/Previous").disabled = rolling or target_stop == 0
	ui.get_node("Card/Next").disabled = rolling or target_stop >= journey.map_unlocked

func has_checkpoint() -> bool:
	if target_stop == 3: return not journey.novel_state.is_empty()
	if target_stop == 0: return int(journey.hall_state.get("stage", 0)) > 0
	if target_stop == 2: return not journey.bottles.is_empty()
	if target_stop == 1:
		var data := PoletSave.read_data()
		return not data.is_empty() and data.get("run_id", 0) == journey.run_id and not data.finished.is_empty()
	return false

func go_to(index: int) -> void:
	if rolling or revealing or index < 0 or index > journey.map_unlocked or index >= stops.size(): return
	target_stop = index
	journey.map_stop = index
	begin_roll()

func enter_chapter() -> void:
	if rolling or revealing or target_stop > journey.map_unlocked or target_stop >= journey.CHAPTERS.size(): return
	journey.travel(target_stop)

func reveal_word() -> void:
	revealing = true
	set_process(false)
	for stop in stops: stop.hide()
	ui.get_node("Album").hide()
	ui.get_node("Card").hide()
	ui.get_node("Heading").hide()
	ui.get_node("Hint").hide()
	ui.get_node("Menu").hide()
	$Route/Ball.hide()
	$Underline.show()
	$Underline/Ball.show()
	# Same ball continues along an authored underline; no geometry is built at runtime.
	reveal_tween = create_tween().set_parallel(true)
	if not journey.motion: reveal_tween.set_speed_scale(60.0)
	reveal_tween.tween_property($Underline/Ball, "progress_ratio", 1.0, 3.0)
	reveal_tween.tween_property($Underline/Line.material, "shader_parameter/revealed", 1.0, 3.0)
	reveal_tween.tween_property($Underline/Ball/Yarn, "rotation", -24.0, 3.0)
	reveal_tween.tween_property(camera, "position", Vector2(2265,1200), 3.0).set_trans(Tween.TRANS_CUBIC)
	reveal_tween.tween_property(camera, "zoom", Vector2.ONE * 0.36, 3.0)
	$Thread.material.set_shader_parameter("revealed",1.0)
	var final_zoom := minf(get_viewport_rect().size.x/5600.0,get_viewport_rect().size.y/3200.0)
	reveal_tween.chain().tween_property($Thread,"width",18.0,5.0)
	reveal_tween.tween_property($Glow,"width",70.0,5.0)
	reveal_tween.tween_property(camera,"position",Vector2(2450,1420),5.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	reveal_tween.tween_property(camera,"zoom",Vector2.ONE*final_zoom,5.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	reveal_tween.tween_property($Atmosphere/Mist.material,"shader_parameter/reveal",1.0,4.0)
	reveal_tween.chain().tween_callback(func():
		ui.get_node("Ending").modulate.a = 0.0
		ui.get_node("Ending").show())
	reveal_tween.chain().tween_property(ui.get_node("Ending"),"modulate:a",1.0,1.5)
	reveal_tween.chain().tween_interval(1.5)
	reveal_tween.chain().tween_callback(func():
		ui.get_node("Ending/Look").show()
		# Hold indefinitely for the physical gift. Only an explicit press shows navigation.
		ui.get_node("Ending/Continue").show()
		ui.get_node("Ending/Continue").grab_focus())

func _input(event: InputEvent) -> void:
	if not rolling or journey.transitioning or journey.modal.visible or journey.playtest.visible: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		fast_forward = true
		travel_time = travel_duration
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if revealing and not ui.get_node("Menu").visible: return
		journey.travel(-1)
		get_viewport().set_input_as_handled()
