extends SceneTree
## Rendered review entrypoint. Writes user://studvesna-rhythm-{play,result}.png.
func _initialize() -> void: call_deferred("run")
func run() -> void:
 root.size = Vector2i(1280,720)
 var flow = root.get_node("Journey")
 flow.test_mode = true
 var level = load("res://scenes/levels/auditorium.tscn").instantiate()
 level.set_meta("test_mode",true)
 root.add_child(level)
 for i in range(3): await process_frame
 var story = level.get_node("Story")
 story.get_node("HUD").show()
 level.get_node("Interface").hide()
 story.restore({"version":1,"stage":3,"rehearsal":3,"costume":true,"makeup":true})
 story.start_dance(false)
 for i in range(5): await process_frame
 story.get_node("DanceAudio").stop()
 for note in story.chart_notes:
  if float(note.time) > 24.0: break
  story.dance_time = float(note.time)
  story.hit_cue(int(note.lane))
 story.dance_time = 24.0
 story.update_dance()
 for i in range(5): await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("user://studvesna-rhythm-play.png")
 print("CAPTURE ",ProjectSettings.globalize_path("user://studvesna-rhythm-play.png"))
 story.watch_only = true
 story.dance_time = story.get_node("DanceAudio").stream.get_length()
 story.update_dance()
 story.finish_dance()
 for i in range(3): await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("user://studvesna-rhythm-result.png")
 print("CAPTURE ",ProjectSettings.globalize_path("user://studvesna-rhythm-result.png"))
 level.queue_free()
 for i in range(8): await process_frame
 quit()
