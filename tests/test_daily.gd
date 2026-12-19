extends SceneTree
## Headless tests for the daily challenge: numbers, seeds, the same track on
## every phone, the best of the day and saving. Run from the project folder:
##   godot --headless --path . --script res://tests/test_daily.gd
## Exit code 0 = all passed.

const DailyScript := preload("res://scripts/daily.gd")
const TrackScript := preload("res://scripts/track.gd")
const TowerScript := preload("res://scripts/tower.gd")
const RunnerScript := preload("res://scripts/runner.gd")
const IntrusoScript := preload("res://scripts/intruso.gd")

const MODES := ["zigzag", "tower", "runner", "intruso"]
const DINO_POINTS := 2400.0  ## how far down the DINO road the daily test walks

var _fails := 0


func _init() -> void:
	_test_numbers()
	_test_seeds()
	_test_same_zigzag_on_every_phone()
	_test_same_tower_and_dino()
	_test_best_of_the_day()
	_test_save_roundtrip()
	_test_same_intruso_test_today()
	_test_first_attempt_only()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


func _test_numbers() -> void:
	var first: int = DailyScript.FIRST_DAY
	_check(DailyScript.number(first) == 1, "the first challenge is #1")
	_check(DailyScript.number(first + 9) == 10, "one more every day")
	_check(DailyScript.number(first - 5) == 1, "never below #1, even with the clock back")


func _test_seeds() -> void:
	var seen := {}
	var day: int = DailyScript.FIRST_DAY
	for d in range(day, day + 400):
		for mode in MODES:
			var s: int = DailyScript.seed_for(mode, d)
			_check(s > 0, "seed %s day %d is never 0 (0 would be a random track)" % [mode, d])
			_check(s == DailyScript.seed_for(mode, d), "seed %s day %d is stable" % [mode, d])
			seen[s] = true
	_check(seen.size() == 400 * MODES.size(), "every mode and day has a track of its own")
	_check(DailyScript.seed_for("zigzag", -3) > 0, "a clock before 1970 still gives a seed")


## Two phones with different screens, same day: the same platforms.
func _test_same_zigzag_on_every_phone() -> void:
	var s: int = DailyScript.seed_for("zigzag", DailyScript.FIRST_DAY)
	var short = TrackScript.new(720.0, 1280.0, s)
	var tall = TrackScript.new(720.0, 1560.0, s)
	var n := mini(short.segs.size(), tall.segs.size())
	_check(n >= 5, "platforms are ready ahead (%d)" % n)
	var same := true
	for i in n:
		var a = short.segs[i]
		var b = tall.segs[i]
		same = same and a.dir == b.dir and a.a.is_equal_approx(b.a)
		same = same and is_equal_approx(a.length, b.length) and is_equal_approx(a.w, b.w)
	_check(same, "the same platforms on a short and a tall screen")
	var next_day: int = DailyScript.FIRST_DAY + 1
	var tomorrow = TrackScript.new(720.0, 1280.0, DailyScript.seed_for("zigzag", next_day))
	var differ := false
	for i in mini(n, tomorrow.segs.size()):
		differ = differ or not is_equal_approx(short.segs[i].length, tomorrow.segs[i].length)
	_check(differ, "another day, another track")


func _test_same_tower_and_dino() -> void:
	var day: int = DailyScript.FIRST_DAY + 3
	var t1 = TowerScript.new(720.0, DailyScript.seed_for("tower", day))
	var t2 = TowerScript.new(720.0, DailyScript.seed_for("tower", day))
	var same: bool = t1.holes.size() == t2.holes.size() and t1.holes.size() > 3
	for i in mini(t1.holes.size(), t2.holes.size()):
		var a = t1.holes[i]
		var b = t2.holes[i]
		same = same and a.start == b.start and a.end == b.end and a.chained == b.chained
	_check(same, "TORRE: the same holes for everyone")

	# DINO prepares only a screen or so ahead (one or two obstacles at the
	# start): walk both down the road to 2400 points, where birds, groups of
	# four cacti and chains have all come in, and compare the whole stretch.
	var r1 = RunnerScript.new(720.0, DailyScript.seed_for("runner", day))
	var r2 = RunnerScript.new(720.0, DailyScript.seed_for("runner", day))
	for r in [r1, r2]:
		_walk_to(r, DINO_POINTS)
	same = r1.obstacles.size() == r2.obstacles.size()
	var birds := 0
	var fours := 0
	var chained := 0
	for i in mini(r1.obstacles.size(), r2.obstacles.size()):
		var a = r1.obstacles[i]
		var b = r2.obstacles[i]
		same = same and a.x == b.x and a.kind == b.kind and a.count == b.count
		same = same and a.chained == b.chained
		if a.kind == RunnerScript.Kind.BIRD_LOW or a.kind == RunnerScript.Kind.BIRD_HIGH:
			birds += 1
		elif a.count == 4:
			fours += 1
		if a.chained:
			chained += 1
	_check(same, "DINO: the same obstacles for everyone")
	_check(birds > 0 and fours > 0 and chained >= 3,
		"DINO: the stretch compared has birds (%d), groups of four (%d) and chains (%d)" % [birds, fours, chained])
	var r3 = RunnerScript.new(720.0, DailyScript.seed_for("runner", day + 1))
	_walk_to(r3, DINO_POINTS)
	var differ := false
	for i in mini(r1.obstacles.size(), r3.obstacles.size()):
		differ = differ or r1.obstacles[i].x != r3.obstacles[i].x
	_check(differ, "DINO: another day, another road")


## Walks a DINO run forward, without playing it, until obstacles are ready
## up to `points` (passed ones are let go only while it is played).
func _walk_to(r, points: float) -> void:
	r._ensure_ahead()
	while r._points(r.obstacles[-1].x) < points:
		r.x += 400.0 * r.unit
		r._ensure_ahead()


func _test_best_of_the_day() -> void:
	var d = DailyScript.new()
	_check(d.visit(100), "the first visit starts a day")
	_check(not d.visit(100), "opening again the same day changes nothing")
	_check(d.best_of("zigzag") == 0, "no score yet")
	_check(not d.record("zigzag", 100, 0), "a zero is no record")
	_check(d.record("zigzag", 100, 12), "the first score is the best of the day")
	_check(not d.record("zigzag", 100, 9), "a lower one is not")
	_check(not d.record("zigzag", 100, 12), "nor the same one")
	_check(d.record("zigzag", 100, 15), "a higher one is")
	_check(d.best_of("zigzag") == 15 and d.best_of("tower") == 0, "each mode has its own")
	_check(not d.record("tower", 99, 50), "a run started yesterday counts for nothing")
	_check(d.best_of("tower") == 0, "and changes nothing")
	_check(d.visit(101), "a new day")
	_check(d.best_of("zigzag") == 0, "starts with no scores")


func _test_save_roundtrip() -> void:
	var d = DailyScript.new()
	d.visit(200)
	d.record("tower", 200, 31)
	d.record("runner", 200, 640)
	var cfg := ConfigFile.new()
	d.save_to(cfg)
	var back = DailyScript.new()
	back.load_from(cfg, MODES)
	_check(back.day == 200, "the day is saved")
	_check(back.best_of("tower") == 31 and back.best_of("runner") == 640, "the scores are saved")
	_check(back.best_of("zigzag") == 0, "a mode not played stays empty")
	_check(not back.visit(200), "back on the same day, the scores stay")

	cfg.set_value("daily", "best_zigzag", -7)
	back.load_from(cfg, MODES)
	_check(back.best_of("zigzag") == 0, "a negative score is ignored")
	var fresh = DailyScript.new()
	fresh.load_from(ConfigFile.new(), MODES)
	_check(fresh.day == -1 and fresh.best.is_empty(), "nothing saved yet")


## INTRUSO: the same 24 trains for everyone today, others tomorrow.
func _test_same_intruso_test_today() -> void:
	var day: int = DailyScript.FIRST_DAY + 5
	var a = IntrusoScript.new(720.0, DailyScript.seed_for("intruso", day))
	var b = IntrusoScript.new(390.0, DailyScript.seed_for("intruso", day))
	var c = IntrusoScript.new(720.0, DailyScript.seed_for("intruso", day + 1))
	var same := true
	var differ := false
	for i in 24:
		same = same and a.trains[i].intruder == b.trains[i].intruder
		differ = differ or a.trains[i].intruder != c.trains[i].intruder
		for w in a.trains[i].wagons.size():
			same = same and a.trains[i].wagons[w].equals(b.trains[i].wagons[w])
	_check(same, "INTRUSO: the same 24 trains on every phone today")
	_check(differ, "INTRUSO: another day, another test")


## INTRUSO counts only the first attempt of the day: the answers show after
## each mistake, so a retry would know them.
func _test_first_attempt_only() -> void:
	var d = DailyScript.new()
	d.visit(20900)
	_check(d.start_attempt("intruso", 20900), "first attempt of the day")
	_check(not d.start_attempt("intruso", 20900), "a second one is practice")
	_check(not d.start_attempt("intruso", 20899), "a test started yesterday is no attempt today")
	_check(d.record_first("intruso", 20900, 118), "the first IQ is today's")
	_check(not d.record_first("intruso", 20900, 130), "a better retry does not replace it")
	_check(d.best_of("intruso") == 118, "today's IQ")
	var cfg := ConfigFile.new()
	d.save_to(cfg)
	var e = DailyScript.new()
	e.load_from(cfg, ["intruso"])
	_check(e.attempted_today("intruso") and e.best_of("intruso") == 118, "attempt and IQ survive a restart")
	var f = DailyScript.new()
	f.visit(20900)
	f.start_attempt("intruso", 20900)  # the app closed in the middle of the test: no IQ
	var cfg2 := ConfigFile.new()
	f.save_to(cfg2)
	var g = DailyScript.new()
	g.load_from(cfg2, ["intruso"])
	_check(g.attempted_today("intruso") and g.best_of("intruso") == 0, "an attempt with no IQ survives too")
	g.visit(20901)
	_check(not g.attempted_today("intruso"), "a new day frees it")
	g.visit(20900)
	_check(g.attempted_today("intruso"), "the date moved back does not free it again")
	_check(d.record("zigzag", 20900, 10) and d.record("zigzag", 20900, 12), "other modes: the best of the day, as before")
