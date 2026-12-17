extends RefCounted
## BossScreen.java scoring, but timestamps belong to our actual dance recording.
const PERFECT := 0.075
const GOOD := 0.14
const OK := 0.24
const LEAD := 1.35
const COLORS := [Color("59d9ff"), Color("6bff8c"), Color("ff8cd9"), Color("ffb84d")]
const GLYPHS := ["←", "↓", "↑", "→"]
var notes: Array = []
var first_pending := 0
var score := 0
var combo := 0
var max_combo := 0
var perfects := 0
var goods := 0
var oks := 0
var misses := 0
var energy := 100.0
var failed := false
var feedback := "Приготовься…"
var feedback_time := -1.0
var last_lane := -1
var lane_flash := [-100.0, -100.0, -100.0, -100.0]

func reset(chart: Array) -> void:
 first_pending = 0
 notes = chart.duplicate(true)
 for note in notes:
  note.judged = false
  note.hit = false
  note.hit_time = -100.0
 score = 0
 combo = 0
 max_combo = 0
 perfects = 0
 goods = 0
 oks = 0
 misses = 0
 energy = 100.0
 failed = false
 feedback = "Приготовься…"
 feedback_time = -1.0
 lane_flash = [-100.0, -100.0, -100.0, -100.0]

static func lane_for_key(code: int) -> int:
 match code:
  KEY_LEFT, KEY_A: return 0
  KEY_DOWN, KEY_S: return 1
  KEY_UP, KEY_W: return 2
  KEY_RIGHT, KEY_D: return 3
 return -1

func hit(lane: int, time: float) -> String:
 if lane < 0 or lane > 3 or failed: return ""
 lane_flash[lane] = time
 var best := -1
 var best_delta := INF
 for i in range(first_pending, notes.size()):
  var note: Dictionary = notes[i]
  if float(note.time) > time + OK + 0.000001: break
  if note.judged or int(note.lane) != lane: continue
  var distance := absf(time-float(note.time))
  if distance <= OK+0.000001 and distance < best_delta:
   best = i
   best_delta = distance
 if best == -1: return ""
 notes[best].judged = true
 notes[best].hit = true
 notes[best].hit_time = time
 last_lane = lane
 if best_delta <= PERFECT+0.000001:
  score += 300
  perfects += 1
  energy = minf(100.0, energy+1.5)
  feedback = "Perfect"
 elif best_delta <= GOOD+0.000001:
  score += 150
  goods += 1
  energy = minf(100.0, energy+1.0)
  feedback = "Good"
 else:
  score += 50
  oks += 1
  energy = minf(100.0, energy+0.3)
  feedback = "OK"
 combo += 1
 max_combo = maxi(max_combo, combo)
 feedback_time = time
 return feedback

func advance(time: float, watch: bool) -> void:
 # Chart is chronological. Keep later hits intact until the earlier note expires.
 while first_pending < notes.size():
  var note: Dictionary = notes[first_pending]
  if not note.judged and time - float(note.time) <= OK: break
  first_pending += 1
  if note.judged: continue
  note.judged = true
  if watch or failed: continue
  misses += 1
  combo = 0
  energy = maxf(0.0, energy-6.0)
  feedback = "Мимо"
  feedback_time = time
  last_lane = int(note.lane)
  if energy <= 0.0: failed = true

func retire_until(time: float) -> void:
 ## Returning from accessibility mode never creates a backlog of penalties.
 for note in notes:
  if float(note.time) <= time: note.judged = true
