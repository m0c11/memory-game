extends Panel
## Layout lives in chapter_briefing.tscn; only authored text is selected here.
signal confirmed
var briefings: Array = []
func _ready() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://resources/menu/chapter_briefings.json"))
	assert(data is Array and data.size() == 4, "Four chapter briefings are required")
	briefings = data
	$Continue.pressed.connect(func(): confirmed.emit())
func present(index: int, title: String) -> void:
	assert(index >= 0 and index < briefings.size())
	var data: Dictionary = briefings[index]
	$Eyebrow.text = "ГЛАВА %02d  /  ПЕРЕД НАЧАЛОМ" % (index + 1)
	$Title.text = title
	$Setting.text = data.setting
	$Steps.text = data.steps
	$Controls.text = data.controls
	$Caution.text = data.caution
	# Labels may have expanded for a previous chapter; shrink to their new text.
	$Steps.size.y = 0
	$Controls.size.y = 0
	var accent := Color.from_string(data.color, Color.WHITE)
	$Accent.color = accent
	$Eyebrow.modulate = accent
	$StepsHeading.modulate = accent
	$ControlsHeading.modulate = accent
	show()
	$Continue.grab_focus()
