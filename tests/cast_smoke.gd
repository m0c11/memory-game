extends SceneTree
## Check the imported character assets, including the vertex-color override on the GLB.

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func run() -> void:
	var patrol = load("res://scenes/venevitino/organizers/organizer.tscn").instantiate()
	var model: MeshInstance3D = patrol.get_node("Model/Patrol")
	var mesh := model.mesh
	check(mesh.get_surface_count() == 1, "Patrol uniform and torch share a surface")
	check(mesh.surface_get_array_index_len(0) <= 5000 * 3, "Patrol triangle budget")
	check(mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR != 0, "Patrol vertex colors")
	check(model.get_active_material(0).vertex_color_use_as_albedo, "Patrol colors enabled")
	check(absf(mesh.get_aabb().size.y - 1.75) < 0.05, "Patrol fits its body capsule")
	patrol.free()

	for role in ["dasha", "gleb", "marina", "ensemble_a", "ensemble_b", "ensemble_c"]:
		var actor = load("res://scenes/studvesna/%s.tscn" % role).instantiate()
		root.add_child(actor)
		var rig = actor.get_node("Facing/Rig")
		var sleeve = rig.get_node("LeftArm/Sprite")
		var initial = sleeve.texture
		var head = rig.get_node("Head").texture
		actor.set_costume(true)
		check((head != rig.get_node("Head").texture) == (role == "dasha"), role + " hairstyle")
		check(sleeve.texture != initial and sleeve.texture.get_size() == initial.get_size(), role + " sleeve")
		check(sleeve.modulate == Color.WHITE, role + " hand tint")
		check(rig.get_node("Scarf").visible == (role == "dasha"), role + " scarf")
		actor.set_costume(false)
		check(sleeve.texture == initial and not rig.get_node("Scarf").visible, role + " restore")
		actor.free()

	for role in ["heroine", "child", "counselor", "counselor_male", "director"]:
		var frames: SpriteFrames = load("res://assets/polet/characters/%s.tres" % role)
		var count := 0
		for anim in frames.get_animation_names():
			for i in frames.get_frame_count(anim):
				var frame: AtlasTexture = frames.get_frame_texture(anim, i)
				check(frame.region.size == Vector2(64, 64), role + " frame dimensions")
				check(Rect2(Vector2.ZERO, frame.atlas.get_size()).encloses(frame.region), role + " atlas bounds")
				count += 1
		check(count == (88 if role == "heroine" else 48), role + " animation frames")

	for role in ["dasha_cream", "dasha_blue", "gleb_default", "mother_default"]:
		for mood in ["smile", "soft", "worried"]:
			var tex: Texture2D = load("res://assets/last_december/%s_%s.svg" % [role, mood])
			check(tex.get_size() == Vector2(400, 650), role + " " + mood)
	print("Cast checks complete. Failures = ", failures)
	quit(1 if failures else 0)
