extends Node
## Visibility only: rooms, lights, collision and furniture stay authored in scenes.
## Portal rooms are disconnected spaces; their walls must not reveal other rooms.
@export var player_path: NodePath
@export var left_room_path: NodePath
@export var right_room_path: NodePath
@export var hall_visual_paths: Array[NodePath] = []
@export_range(8.5, 20.0) var room_camera_distance := 9.0
var active_zone := -1
var hall_visibility: Array[bool] = []
var hall_visuals: Array[Node3D] = []
var hall_camera_distance := 80.0
@onready var player = get_node(player_path)
@onready var left: Node3D = get_node(left_room_path)
@onready var right: Node3D = get_node(right_room_path)

func _ready() -> void:
	set_process(false)
	call_deferred("initialize_visibility")

func initialize_visibility() -> void:
	hall_camera_distance = player.first_person_camera.far
	for path in hall_visual_paths:
		var visual := get_node(path) as Node3D
		hall_visuals.append(visual)
		hall_visibility.append(visual.visible)
	set_process(true)
	update_visibility()

func _process(_delta: float) -> void:
	# Also handles story cameras, which do not emit the portal location signal.
	update_visibility()

func update_visibility() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == player.first_person_camera:
		camera = player.overview_camera
	var zone := 0
	if camera == left.get_node("OverviewCamera"): zone = 1
	elif camera == right.get_node("OverviewCamera"): zone = 2
	if zone == active_zone: return
	if active_zone == 0:
		for i in range(hall_visuals.size()): hall_visibility[i] = hall_visuals[i].visible
	active_zone = zone
	left.visible = zone == 1
	right.visible = zone == 2
	for i in range(hall_visuals.size()):
		hall_visuals[i].visible = hall_visibility[i] if zone == 0 else false
	player.first_person_camera.far = hall_camera_distance if zone == 0 else room_camera_distance
