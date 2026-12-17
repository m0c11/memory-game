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
 check(ui.position.y == 296 and ui.size == Vector2(1280,424), "Expanded field fits the bottom edge")
 check(ui.get_node("Lanes").get_child_count() == 4, "Four colored authored lanes")
 check(ui.get_node("NotePool").get_child_count() >= 16, "Saved pool handles maximum simultaneous notes")
 var chart = JSON.parse_string(FileAccess.get_file_as_string("res://resources/studvesna/rhythm.json"))
 check(chart.notes.size() >= 120, "Recording-specific energetic chart replaces sparse prompts")
 check(story.rhythm_game.LEAD >= 2.0 and ui.get_node("NotePool").size.y >= 360, "Two-second preview across taller lanes")
 var duration: float = story.get_node("DanceAudio").stream.get_length()
 check(absf(duration - chart.duration) < 0.1 and duration < 80 and chart.notes.back().time + 0.4 < duration, "Short recording leaves time for last judgement")
 var density := 0.0
 for i in chart.sections.size():
  var start: float = chart.sections[i].time
  var end: float = chart.sections[i+1].time if i+1 < chart.sections.size() else duration
  var count := 0
  for note in chart.notes:
   if note.time >= start and note.time < end: count += 1
  check(count / (end-start) > density, "Note density rises through section %d" % (i+1))
  density = count / (end-start)
 var lanes := {}
 var previous := -1.0
 var gap_ok := true
 var distinct_windows := true
 for note in chart.notes:
  if note.time - lanes.get(int(note.lane), -1.0) <= story.rhythm_game.OK * 2: distinct_windows = false
  lanes[int(note.lane)] = note.time
  if float(note.time)-previous < 0.24: gap_ok = false
  previous = float(note.time)
 check(lanes.size() == 4 and gap_ok, "Chart uses all lanes without impossible note piles")
 check(distinct_windows, "Timing windows on the same lane never overlap")
 story.restore({"version":1,"stage":3,"rehearsal":3,"costume":true,"makeup":true})
 story.start_dance(true)
 await process_frame
 await process_frame
 story.get_node("DanceAudio").stop()
 var camera: Camera3D = story.get_node("Performance/ShowCamera")
 for time in [0.0,15.0,24.0,45.0,60.0,73.0]:
  story.dance_time = time
  story.update_dance()
  var visible_ensemble := true
  for dancer in story.get_node("Performance/Dancers").get_children():
   for height in [0.0,2.15]:
    var screen: Vector2 = camera.unproject_position(dancer.global_position + Vector3.UP*height)
    screen = (screen-story.ui.position)/story.ui.scale
    if screen.y < 0 or screen.y > ui.position.y or screen.x < 0 or screen.x > 1280: visible_ensemble = false
  check(visible_ensemble, "Entire ensemble stays above rhythm at %.0fs" % time)
 story.restart_dance()
 await process_frame
 story.get_node("DanceAudio").stop()
 story.test_mode = false
 story.set_process(false)
 var first: Dictionary = story.rhythm_game.notes[0]
 story.dance_time = float(first.time) - 1.8
 story.update_dance()
 var tile = ui.get_node("NotePool/Note00")
 check(tile.visible and tile.position.y >= 0, "Entire first tile visible 1.8 seconds early")
 story.dance_time = float(first.time)
 story.update_dance()
 var hit_line = ui.get_node("HitLine")
 check(is_equal_approx(tile.get_global_rect().get_center().y,hit_line.get_global_rect().get_center().y), "Tile center crosses the gold line on the beat")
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
