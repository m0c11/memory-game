extends Control
## Reuse the four prints from the map, keeping the final dedication off the title cards.
const PRINTS := [
	preload("res://assets/atlas/chapter0.png"), preload("res://assets/atlas/chapter1.png"),
	preload("res://assets/atlas/chapter2.png"), preload("res://assets/atlas/chapter3.png")
]
var target_progress := 0.0

func _ready() -> void:
	set_process(false)

func present(target: int, journey) -> void:
	var chapter := target if target >= 0 else clampi(journey.map_stop, 0, PRINTS.size()-1)
	$Page/Print/Picture.texture = PRINTS[chapter]
	if target >= 0:
		$Page/Number.text = "ГЛАВА %02d   /   04" % (chapter + 1)
		$Page/Title.text = journey.TITLES[chapter]
		$Page/Quote.text = journey.QUOTES[chapter]
	elif target == -2:
		$Page/Number.text = "АЛЬБОМ ДАШИ"
		$Page/Title.text = "Нить воспоминаний"
		$Page/Quote.text = "Ещё немного — и всё сложится вместе." if journey.can_reveal() else "Клубок покажет дорогу."
	else:
		$Page/Number.text = "ДО НОВОЙ ВСТРЕЧИ"
		$Page/Title.text = "Наши воспоминания"
		$Page/Quote.text = "Некоторые моменты хочется прожить ещё раз."
	target_progress = 0.08
	$Page/Loading.value = 0.0
	modulate.a = 0.0
	show()
	set_process(true)
	$Page/Print.rotation = -0.045
	if journey.motion:
		var turn := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		turn.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		turn.tween_property($Page/Print, "rotation", -0.045, 0.56).from(-0.15)

func _process(delta: float) -> void:
	$Page/Loading.value = move_toward($Page/Loading.value, target_progress, 1.5 * delta)

func fade(alpha: float, duration: float) -> void:
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "modulate:a", alpha, duration)
	await tween.finished

func dismiss() -> void:
	set_process(false)
	hide()
