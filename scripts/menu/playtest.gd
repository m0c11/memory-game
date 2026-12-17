extends ColorRect
## F4 is independent of the story gates. Only the temporary session sees these checkpoints.
const DESTINATIONS := {
	"Hall": 0, "Dance": 0, "Celebration": 0,
	"Camp": 1, "Circuit": 1, "Bike": 1, "ReturnBike": 1,
	"Night": 2, "Chase": 2, "Bottle": 2,
	"December": 3, "Bag": 3, "Film": 3,
	"Map": -2, "Love": -2, "Home": -1,
}
const PROGRESS := [
	"map_started", "map_advance", "map_completed", "map_unlocked", "map_stop",
	"map_progress", "map_revealed", "last_chapter", "bottles", "hall_state", "novel_state",
]
@onready var flow = get_node("/root/Journey")
var original: Dictionary = {}
var polet_data: Dictionary = {}
var last_bottle := false
var was_paused := false
var mouse_mode := Input.MOUSE_MODE_VISIBLE
var focus_before: Control

func _ready() -> void:
	for id in DESTINATIONS:
		$Page.get_node(id).pressed.connect(jump.bind(id))
	$Page/Back.pressed.connect(close)

func open() -> void:
	if visible or flow.transitioning: return
	was_paused = get_tree().paused
	mouse_mode = Input.mouse_mode
	focus_before = get_viewport().gui_get_focus_owner()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	$Page/Hall.grab_focus()

func close() -> void:
	hide()
	get_tree().paused = was_paused
	Input.mouse_mode = mouse_mode
	if is_instance_valid(focus_before) and focus_before.is_visible_in_tree():
		focus_before.grab_focus()

func jump(id: String) -> void:
	if not visible or flow.transitioning: return
	close()
	flow.travel(DESTINATIONS[id], id)

func active() -> bool:
	return not original.is_empty()

# Called only after change_scene_to_packed succeeds, before the next scene's _ready.
func prepare(target: int, id: String) -> void:
	if target == -1:
		for key in original: flow.set(key, original[key])
		original.clear()
		polet_data = {}
		return
	if id.is_empty(): return
	last_bottle = id == "Bottle"
	if not active():
		for key in PROGRESS: original[key] = flow.get(key)
	flow.map_started = true
	flow.map_advance = false
	flow.map_completed = [] as Array[int]
	flow.map_unlocked = flow.CHAPTERS.size() - 1
	flow.map_stop = maxi(0, target)
	flow.map_progress = 0.0
	flow.map_revealed = 0.80
	flow.last_chapter = target
	flow.bottles = [] as Array[String]
	flow.hall_state = {}
	flow.novel_state = {}
	polet_data = {}
	match id:
		"Love":
			for i in flow.CHAPTERS.size(): flow.mark_finished(i)
			flow.map_stop = flow.CHAPTERS.size()
			flow.map_advance = false
			flow.map_progress = 0.80
		"Dance", "Celebration":
			flow.hall_state = {"version":1, "stage":3 if id == "Dance" else 5,
				"rehearsal":3, "costume":true, "makeup":true, "marina":true, "gleb":true}
		"Circuit", "Bike", "ReturnBike":
			var until := {"Circuit":"circuit", "Bike":"ride_shop", "ReturnBike":"bicycle"}
			polet_data = {"version":2, "run_id":flow.run_id, "volume":flow.volume,
				"finished":PoletSave.TASKS.slice(0, PoletSave.TASKS.find(until[id]))}

func prepare_hunt(level: Node) -> void:
	if not last_bottle: return
	last_bottle = false
	for bottle in level.get_node("BottleHunt").bottles:
		if bottle != level.get_node("Bottles/Open/Entrance"):
			flow.bottles.append(str(level.get_path_to(bottle)))

# The rhythm clock and bicycle controls must start after the transition has unpaused.
func launch(id: String) -> void:
	var level = get_tree().current_scene
	match id:
		"Dance":
			level.get_node("Story").start_dance(false)
		"Circuit":
			level.enter_location("glass", "Entrance")
			level.get_node("Story").open_circuit()
		"Bike", "ReturnBike":
			var story = level.get_node("Story")
			story.open_modal("bicycle")
			story.bicycle.begin(id == "ReturnBike")
		"Chase":
			var watch = level.get_node("Organizers")
			var guard = watch.guards[0]
			watch.player.global_position = Vector3(69.3, 0.03, 184)
			watch.player.rotation.y = PI
			guard.global_position = Vector3(69.3, 0.03, 190)
			guard.rotation.y = 0.0
			guard.suspicion = 1.0
			guard.can_detect = true
			watch.grace_time = 0.0
		"Bottle":
			var hunt = level.get_node("BottleHunt")
			var spot = level.get_node("Bottles/InspectionSpots/Open_Entrance")
			var last = level.get_node("Bottles").get_node(spot.get_meta("bottle_path"))
			hunt.player.global_position = spot.global_position
			hunt.player.look_at(Vector3(last.global_position.x, spot.global_position.y, last.global_position.z))
			hunt.player.head.look_at(last.aim_point.global_position)
		"Bag", "Film":
			level._show_beat("pack" if id == "Bag" else "film")
