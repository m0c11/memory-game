extends SceneTree
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok: failures += 1
 print("PASS " if ok else "FAIL ", label)
func run() -> void:
 root.get_node("Journey").test_mode = true
 var level = load("res://scenes/levels/auditorium.tscn").instantiate()
 level.set_meta("test_mode", true)
 root.add_child(level)
 await process_frame
 await process_frame
 var story = level.get_node("Story")
 var ui = story.rhythm
 check(ui.has_node("Lanes") and ui.has_node("NotePool"), "Saved four-lane UI and fixed note pool")
 if not ui.has_node("NotePool"):
  level.queue_free(); await process_frame; quit(1); return
 check(ui.position.y == 360 and ui.size == Vector2(1280,360), "Rhythm occupies exactly lower half")
 check(ui.get_node("Lanes").get_child_count() == 4, "Four colored authored lanes")
 check(ui.get_node("NotePool").get_child_count() >= 16, "Saved pool handles maximum simultaneous notes")
 var chart = JSON.parse_string(FileAccess.get_file_as_string("res://resources/studvesna/rhythm.json"))
 check(chart.notes.size() >= 120, "Recording-specific energetic chart replaces sparse prompts")
 var lanes := {}
 var previous := -1.0
 var gap_ok := true
 for note in chart.notes:
  lanes[int(note.lane)] = true
  if float(note.time)-previous < 0.24: gap_ok = false
  previous = float(note.time)
 check(lanes.size() == 4 and gap_ok, "Chart uses all lanes without impossible note piles")
 story.restore({"version":1,"stage":3,"rehearsal":3,"costume":true,"makeup":true})
 story.start_dance(true)
 await process_frame
 await process_frame
 story.get_node("DanceAudio").stop()
 var camera: Camera3D = story.get_node("Performance/ShowCamera")
 for time in [0.0,21.0,45.0,70.0,94.0,123.0]:
  story.dance_time = time
  story.update_dance()
  var visible_ensemble := true
  for dancer in story.get_node("Performance/Dancers").get_children():
   for height in [0.0,2.15]:
    var screen: Vector2 = camera.unproject_position(dancer.global_position + Vector3.UP*height)
    screen = (screen-story.ui.position)/story.ui.scale
    if screen.y < 0 or screen.y > 355 or screen.x < 0 or screen.x > 1280: visible_ensemble = false
  check(visible_ensemble, "Entire ensemble stays above rhythm at %.0fs" % time)
 story.restart_dance()
 await process_frame
 story.get_node("DanceAudio").stop()
 story.test_mode = false
 story.set_process(false)
 var first: Dictionary = story.rhythm_game.notes[0]
 story.dance_time = float(first.time)
 var event := InputEventKey.new()
 event.physical_keycode = [KEY_A,KEY_S,KEY_W,KEY_D][int(first.lane)]
 event.pressed = true
 story._input(event)
 check(story.rhythm_game.score == 300, "Real input handler scores ASWD")
 event.echo = true
 story._input(event)
 check(story.rhythm_game.score == 300, "Key echo cannot farm notes")
 story.rhythm_game.energy = 5
 story.dance_time = float(story.rhythm_game.notes[1].time)+0.3
 story.update_dance()
 check(story.dance_result and story.rhythm.get_node("Result").visible, "Exhaustion shows retry/watch choice")
 check(story.stage == 4, "Failure cannot finish story")
 story.continue_after_dance()
 check(story.stage == 4, "Raw result continuation rejects incomplete dance")
 story.restart_dance()
 await process_frame
 story.get_node("DanceAudio").stop()
 check(not story.dance_result and story.rhythm_game.score == 0 and story.rhythm_game.energy == 100, "Retry resets notes score energy and audio clock")
 story.dance_time = 20
 story.toggle_watch()
 story.update_dance()
 check(story.watch_only and story.rhythm_game.misses == 0, "Accessibility watch mode skips penalties")
 story.toggle_watch()
 check(not story.watch_only, "Can return to playing without backlog")
 for note in story.rhythm_game.notes:
  if note.judged: continue
  story.dance_time = float(note.time)
  event.echo = false
  event.physical_keycode = [KEY_LEFT,KEY_DOWN,KEY_UP,KEY_RIGHT][int(note.lane)]
  story._input(event)
  story.update_dance()
 check(story.rhythm_game.misses == 0 and story.rhythm_game.score > 30000, "Entire remaining chart plays through real four-arrow input")
 story.dance_time = story.get_node("DanceAudio").stream.get_length()
 story.finish_dance()
 check(story.dance_result and story.dance_completed and story.stage == 4, "Completed play shows summary before story continuation")
 level.queue_free()
 await process_frame
 print("RHYTHM SCENE: %d checks, %d failures" % [checks, failures])
 quit(1 if failures else 0)
