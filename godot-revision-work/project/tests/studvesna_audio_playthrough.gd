extends SceneTree
## Real recording clock + actual Input dispatch; no timestamp injection.
## Native pitch verifies the actual player timing windows, not a sped-up stress test.
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok: failures += 1
 print("PASS " if ok else "FAIL ",label)
func run() -> void:
 var flow = root.get_node("Journey")
 flow.test_mode = true
 var level = load("res://scenes/levels/auditorium.tscn").instantiate()
 level.set_meta("test_mode",true)
 root.add_child(level)
 for i in range(3): await process_frame
 var story = level.get_node("Story")
 story.restore({"version":1,"stage":3,"rehearsal":3,"costume":true,"makeup":true})
 story.test_mode = false
 story.set_process(true)
 var audio: AudioStreamPlayer = story.get_node("DanceAudio")
 audio.pitch_scale = 1.0
 story.start_dance(false)
 var start := Time.get_ticks_msec()
 var sent := 0
 while not story.dance_result and Time.get_ticks_msec()-start < 160000:
  await process_frame
  if sent < story.chart_notes.size() and story.dance_time >= float(story.chart_notes[sent].time):
   var event := InputEventKey.new()
   event.physical_keycode = [KEY_LEFT,KEY_S,KEY_UP,KEY_D][int(story.chart_notes[sent].lane)]
   event.keycode = event.physical_keycode
   event.pressed = true
   Input.parse_input_event(event)
   event = event.duplicate()
   event.pressed = false
   Input.parse_input_event(event)
   sent += 1
 check(sent == story.chart_notes.size(),"Actual audio clock dispatches every chart note")
 check(story.dance_result and story.dance_completed,"Audio finished signal reaches successful result without manual finish")
 check(story.rhythm_game.misses == 0,"Real-time full recording has no missed inputs")
 check(story.rhythm_game.max_combo == sent,"Continuous full-song combo")
 check(story.stage == 4 and not flow.map_completed.has(0),"Successful recording still requires story finale")
 print("AUDIO PLAY: notes=%d score=%d perfect=%d good=%d ok=%d misses=%d time=%.3f elapsed_ms=%d" % [sent,story.rhythm_game.score,story.rhythm_game.perfects,story.rhythm_game.goods,story.rhythm_game.oks,story.rhythm_game.misses,story.dance_time,Time.get_ticks_msec()-start])
 level.queue_free()
 for i in range(8): await process_frame
 print("AUDIO PLAYTHROUGH: %d checks, %d failures"%[checks,failures])
 quit(1 if failures else 0)
