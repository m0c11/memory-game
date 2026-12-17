extends SceneTree
var failures := 0
var checks := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok: failures += 1
 print("PASS " if ok else "FAIL ", label)
func run() -> void:
 var flow = root.get_node("Journey")
 flow.test_mode = true
 var level = load("res://scenes/levels/auditorium.tscn").instantiate()
 level.set_meta("test_mode", true)
 root.add_child(level)
 await process_frame
 await process_frame
 var story = level.get_node("Story")
 story.restore({"version":1,"stage":2,"rehearsal":3})
 check(not story.point_active("Makeup"), "Makeup unavailable before costume")
 story.complete_action("makeup")
 check(not story.makeup_ready, "Raw makeup handler enforces costume prerequisite")
 story.restore({"version":1,"stage":6,"rehearsal":3,"makeup":true})
 check(story.stage == 2 and not story.makeup_ready, "Invalid saved makeup cannot precede costume")
 story.complete_action("costume")
 check(story.stage == 2 and not story.makeup_ready, "Costume cannot revive invalid saved makeup")
 story.complete_action("makeup")
 check(story.stage == 3, "Valid preparation unlocks ready")
 var valid: Dictionary = story.snapshot()
 story.restore({})
 story.begin_celebration()
 story.celebrate()
 story.ending_dialog()
 check(story.stage == 0 and not story.dialog.visible and not story.busy, "Raw finale handlers cannot skip arrival")
 story.perform_action("bad","bad","makeup")
 check(not story.busy and not story.ui.get_node("Curtain").visible, "Invalid action presentation has no side effects")
 story.choose(-1)
 story.choose(99)
 story.show_final_group()
 story.return_to_thread()
 check(story.player.visible and not story.get_node("Celebration").visible, "Raw final presentation and return reject arrival")
 for action in ["rehearsal","costume","makeup","unknown"]: story.complete_action(action)
 check(story.stage == 0 and story.rehearsal == 0, "All future action handlers reject arrival")
 story.restore(valid)
 story.start_dance(false)
 await process_frame
 await process_frame
 story.show_dance_result(true)
 check(not story.dance_result and not story.dance_completed, "Raw success result cannot fake completed recording")
 story.finish_dance()
 check(story.stage == 4, "Raw finish cannot skip unplayed recording")
 story.get_node("DanceAudio").stop()
 story.restore({"version":1,"stage":6,"rehearsal":3,"costume":true,"makeup":true,"marina":true})
 check(story.stage == 6 and story.spoke_marina, "Valid version-one completion remains compatible")
 story.restore({"version":1,"stage":1,"rehearsal":1,"costume":true,"makeup":true})
 check(not story.costume_ready and not story.makeup_ready, "Earlier checkpoint discards future preparation flags")
 level.queue_free()
 await process_frame
 flow.get_node("Music").stop()
 # Fixed-FPS headless frames outrun the audio mixer; allow its release queue to drain.
 OS.delay_msec(150)
 await process_frame
 print("PREREQUISITES: %d checks, %d failures" % [checks, failures])
 quit(1 if failures else 0)
