extends CanvasLayer
## Fixed map art. Only positions, task text and optional hints change during play.
@export var night := false
@export var map_art: Texture2D
@export var postcard: Texture2D
@onready var page := $Page
@onready var level = get_parent()

func _ready() -> void:
	page.get_node("Art").texture = map_art
	page.get_node("Postcard").texture = postcard
	if night:
		$Page/Art.position.y = 16
		$Page/Night.position = $Page/Art.position
	$Page/Night.visible = night
	$Page/Summer.visible = not night
	$Page/Kicker.text = "03    /    ПЛАН БАЗЫ" if night else "02    /    КАРТА ЛАГЕРЯ"
	$Page/Title.text = "Веневитино" if night else "Полёт"
	$Page/Here/Direction.visible = night
	get_viewport().size_changed.connect(fit_page)
	fit_page()

func fit_page() -> void:
	var size := get_viewport().get_visible_rect().size
	var scale_factor := minf(size.x/1280.0,size.y/720.0)
	page.scale = Vector2.ONE*scale_factor
	page.position = (size-page.size*scale_factor)*0.5

func night_point(point:Vector3) -> Vector2:
	return $Page/Art.position+Vector2(184,20)+Vector2(point.x,point.z)*2.52

func show_night(hunt:Node) -> void:
	show()
	$Page/Here.position = night_point(hunt.player.global_position)
	# CapsulePlayer transfers yaw to Visual when the overview camera takes over.
	$Page/Here.rotation = -hunt.player.visual.global_rotation.y
	$Page/Task.text = "Бутылки   %d / %d" % [hunt.collected_count,hunt.bottles.size()]
	var hint:bool = hunt.hint_enabled and not hunt.completed and is_instance_valid(hunt.hint_spot)
	$Page/Goal.visible = hint
	$Page/LegendGoal.visible = not hunt.completed
	$Page/Target.visible = not hunt.completed
	$Page/Target.text = "Место поиска" if hint else "Показать цель · H"
	$Page/Controls.text = "Tab    Вернуться на базу\nПатрули на паузе"
	$Page/Info.text = "Проверь домики, кусты и рюкзаки. Нажми H, чтобы увидеть ближайший тайник."
	if hunt.completed: $Page/Info.text = "Все бутылки собраны!"
	if hint:
		var spot:Marker3D = hunt.hint_spot
		$Page/Goal.position = night_point(spot.global_position)
		var metres := ceili((spot.global_position-hunt.player.global_position).length())
		$Page/Info.text = "%s\n%d м   ·   H скрыть подсказку" % [spot.get_meta("hint_text",hunt.hint_target.discovery_text),metres]
	place_markers()

func show_summer(markers:Node2D) -> void:
	show()
	var goal:Node2D = markers.get_node("Goal")
	$Page/Goal.visible = goal.visible
	$Page/LegendGoal.visible = goal.visible
	$Page/Target.visible = goal.visible
	$Page/Here.position = $Page/Art.position+markers.get_node("You").position*0.36
	$Page/Goal.position = $Page/Art.position+goal.position*0.36
	var quest:String = level.story.get_node("Interface/Quest/Text").text
	var parts := quest.split("   ",true,1)
	$Page/Task.text = "Задание   ·   "+parts[0] if parts.size()>1 else "Смена завершена"
	$Page/Info.text = parts[-1]
	$Page/Target.text = "Цель задания"
	$Page/Controls.text = "Tab   /   Esc    Вернуться"
	place_markers()

func place_markers() -> void:
	# Leave the tip at the exact location even when both markers share a doorway.
	var pin := $Page/Goal
	var here := $Page/Here
	var nearby:bool = here.position.distance_to(pin.position)<45
	pin.rotation = PI if pin.position.y<76 else 0.0
	if nearby:
		pin.rotation = PI*0.5 if pin.position.x>=here.position.x else -PI*0.5
	# Lengthen the pointer without moving its tip off the actual coordinates.
	var extension := 17.0 if nearby else 0.0
	$Page/Goal/Point.scale.y = 1.0+extension/16.0
	for diamond in [$Page/Goal/Diamond0,$Page/Goal/Diamond1,$Page/Goal/Diamond2]:
		diamond.position.y = -extension
	for tag in ($Page/Night if night else $Page/Summer).get_children():
		var rect:Rect2 = tag.get_rect().grow(12)
		var base:Vector2 = tag.get_parent().position
		tag.visible = not rect.has_point(here.position-base) and not (pin.visible and rect.has_point(pin.position-base+Vector2(0,-23-extension).rotated(pin.rotation)))
