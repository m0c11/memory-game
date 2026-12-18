extends Control
signal chosen(index: int)
const PORTRAITS = {
	"heroine": preload("res://assets/polet/characters/heroine_portrait.png"),
	"child": preload("res://assets/polet/characters/child_portrait.png"),
	"director": preload("res://assets/polet/characters/director_portrait.png"),
	"counselor": preload("res://assets/polet/characters/counselor_portrait.png")
}

func _ready() -> void:
	$Card/Choice1.pressed.connect(func(): chosen.emit(0))
	$Card/Choice2.pressed.connect(func(): chosen.emit(1))
	$Card/Choice3.pressed.connect(func(): chosen.emit(2))

func show_page(speaker: String, message: String, choices: Array) -> void:
	var role := "heroine"
	if speaker in ["Ребёнок", "Последний отъезд"]: role = "child"
	elif speaker == "Директриса": role = "director"
	elif speaker in ["Вожатая", "Вожатые"]: role = "counselor"
	$Card/Portrait.texture = PORTRAITS[role]
	$Card/Speaker.text = speaker
	$Card/Message.text = message
	# Keep short exchanges compact and reserve space for the actual reply count.
	$Card/Message.size.y = 0
	var top := maxf(246.0, $Card/Message.position.y + $Card/Message.get_combined_minimum_size().y + 20.0)
	for i in range(3):
		var button: Button = get_node("Card/Choice" + str(i + 1))
		button.visible = i < choices.size()
		if button.visible:
			button.text = str(choices[i])
			button.position.y = top
			top += button.size.y + 10.0
	$Card/Keys.position.y = top
	$Card.size.y = top + 38.0
	$Card.position.y = (size.y - $Card.size.y) * 0.5
	show()
	$Card/Choice1.grab_focus()
