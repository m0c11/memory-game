extends SceneTree
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok: failures += 1
 print("PASS " if ok else "FAIL ", label)
func run() -> void:
 var path := "res://scripts/studvesna/rhythm_game.gd"
 check(ResourceLoader.exists(path), "Four-lane scoring engine exists")
 if not ResourceLoader.exists(path): quit(1); return
 var game = load(path).new()
 for row in [[0.075, "Perfect", 300, 1.5], [0.14, "Good", 150, 1.0], [0.24, "OK", 50, 0.3], [0.241, "", 0, 0.0]]:
  game.reset([{"time":1.0,"lane":2}])
  game.energy = 50.0
  var result: String = game.hit(2, 1.0+float(row[0]))
  check(result == row[1] and game.score == row[2], "Java timing and score %s" % row[1])
  check(is_equal_approx(game.energy, 50.0+float(row[3])), "Java energy reward %s" % row[1])
 game.reset([{"time":1.0,"lane":0},{"time":2.0,"lane":1},{"time":3.0,"lane":2},{"time":4.0,"lane":3}])
 check(game.hit(1,1.0).is_empty() and game.misses == 0 and game.energy == 100, "Empty or wrong lane is kind, not penalized")
 check(game.hit(0,1.0) == "Perfect", "Exact note hits")
 check(game.hit(0,1.0).is_empty() and game.score == 300, "Repeated key cannot farm a note")
 game.hit(1,2.0)
 check(game.combo == 2 and game.max_combo == 2, "Consecutive hits build combo")
 game.advance(3.241, false)
 check(game.misses == 1 and game.combo == 0 and game.energy == 94, "Overdue note loses six energy and breaks combo")
 game.advance(3.5, false)
 check(game.misses == 1, "Miss counted only once")
 game.advance(4.5, true)
 check(game.misses == 1 and game.score == 600, "Watch mode retires notes without score or penalty")
 for lane in range(4):
  var arrows := [KEY_LEFT,KEY_DOWN,KEY_UP,KEY_RIGHT]
  var letters := [KEY_A,KEY_S,KEY_W,KEY_D]
  check(game.lane_for_key(arrows[lane]) == lane and game.lane_for_key(letters[lane]) == lane, "Arrow and ASWD lane %d" % lane)
 check(game.lane_for_key(KEY_SPACE) == -1, "Unrelated keys ignored")
 game.reset([{"time":1.0,"lane":0},{"time":1.3,"lane":0}])
 game.hit(0,1.22)
 check(not game.notes[0].judged and game.notes[1].judged, "Nearest same-lane note chosen")
 game.reset([{"time":1.0,"lane":0}])
 game.energy = 5
 game.advance(2,false)
 check(game.failed and game.energy == 0, "Exhaustion has explicit failed state")
 print("RHYTHM: %d checks, %d failures" % [checks, failures])
 quit(1 if failures else 0)
