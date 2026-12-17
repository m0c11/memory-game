extends "res://scripts/capsule_player.gd"
## Only player controls. All terrain, furniture, lights and cameras are saved scenes.

@onready var flashlight: SpotLight3D = $Head/FirstPersonCamera/Flashlight
@onready var beam_probe: RayCast3D = $Head/FirstPersonCamera/BeamProbe
@onready var normal_energy := flashlight.light_energy
# Logical input state also works without a window in physics tests.
var interaction_enabled: bool = true

func _ready() -> void:
	super._ready()
	beam_probe.add_exception(self)
	first_person = true
	visual.hide()
	first_person_camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	# The plan is a safe inspection mode, not remote control of an unseen character.
	if not first_person:
		velocity = Vector3.ZERO
		return
	super._physics_process(delta)
	if flashlight.visible:
		# Protect highlights on nearby walls without reducing the outdoor beam.
		var strength := 1.0
		if beam_probe.is_colliding():
			var distance := beam_probe.global_position.distance_to(beam_probe.get_collision_point())
			strength = lerpf(0.07, 1.0, smoothstep(0.4, 5.0, distance))
		flashlight.light_energy = lerpf(flashlight.light_energy, normal_energy * strength, 1.0-exp(-14.0*delta))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_flashlight") and not event.is_echo():
		flashlight.visible = not flashlight.visible
		get_viewport().set_input_as_handled()
	else:
		if event.is_action_pressed("ui_cancel"):
			interaction_enabled = false
		elif first_person and event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				interaction_enabled = true
		super._unhandled_input(event)

func _reset_position() -> void:
	super._reset_position()
	if not first_person and is_node_ready():
		get_parent().get_node("BottleHunt").refresh_view()

func _toggle_camera() -> void:
	super._toggle_camera()
	interaction_enabled = first_person
	$PlanMarker.visible = not first_person
	var site := get_parent()
	site.get_node("Interface").visible = first_person
	site.get_node("BottleHunt/HUD").visible = first_person
	site.get_node("CampMap").visible = not first_person
	# The flat atlas replaces the entire 3D view. Preserve each batch's LOD settings.
	get_viewport().disable_3d = not first_person
	for branch in ["Vegetation", "LushVegetation"]:
		site.get_node(branch).visible = first_person
	site.get_node("BottleHunt").refresh_view()

func _exit_tree() -> void:
	if not first_person:
		get_viewport().disable_3d = false
