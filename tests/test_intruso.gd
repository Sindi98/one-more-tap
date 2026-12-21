extends SceneTree
## Headless tests for the INTRUSO rules: the 24 trains of a test, answering
## them, the IQ. Run from the project folder:
##   godot --headless --path . --script res://tests/test_intruso.gd
## Exit code 0 = all passed.

const IntrusoScript := preload("res://scripts/intruso.gd")
const G := preload("res://scripts/intruso_grammar.gd")
const DT := 1.0 / 120.0
const MAX_TIME := 600.0  ## game seconds: a test that has not ended by then is stuck

var _fails := 0


func _init() -> void:
	_test_structure()
	_test_same_trains_any_width()
	_test_difficulty_never_drops()
	_test_time_to_read()
	_test_card_is_not_a_test_train()
	_test_fair_at_ring_entry()
	_test_oracle_gets_145()
	_test_never_tap()
	_test_random_is_below_average()
	_test_each_result()
	_test_one_answer_per_train()
	_test_grace_on_the_last_wagon()
	_test_never_revives()
	_test_iq_curve()
	_test_bands()
	_test_one_more_right_never_lowers()
	_test_mistakes()
	_test_same_trains_as_before()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


func _block(i: int) -> int:
	return floori(i / float(IntrusoScript.BLOCK))


func _same_train(a, b) -> bool:
	if a.intruder != b.intruder or a.attr != b.attr or a.wagons.size() != b.wagons.size():
		return false
	for i in a.wagons.size():
		if not (a.wagons[i] as G.Wagon).equals(b.wagons[i]):
			return false
	return true


func _test_structure() -> void:
	for s in range(1, 41):
		var r = IntrusoScript.new(720.0, s)
		_check(r.trains.size() == 24, "24 trains")
		var empty := []
		for i in r.trains.size():
			var t = r.trains[i]
			_check(t.family == IntrusoScript.BLUEPRINT[i], "seed %d train %d: the blueprint" % [s, i])
			_check(t.weight == IntrusoScript.WEIGHTS[_block(i)], "weight by block")
			_check(t.speed == IntrusoScript.SPEEDS[_block(i)], "speed by block")
			_check(t.block == _block(i), "block of the train")
			if t.intruder < 0:
				empty.append(i)
		_check(empty.size() == 4 and empty.all(func(i): return i >= 4), "4 empty trains, never 1-4 (%s)" % [empty])
		_check(
			range(4).all(func(b): return empty.filter(func(i): return _block(i) == b).size() == 1),
			"one empty train per block"
		)
		var free := 0
		for i in empty:
			free += r.trains[i].weight
		_check(free == 10, "never tapping is always worth 10 of 60")
		_check(r.ahead == 6 and r.ahead_max == 7, "6 wagons fully drawn above one entering the ring, 7 above one leaving")


func _test_same_trains_any_width() -> void:
	for s in range(1, 21):
		var a = IntrusoScript.new(720.0, s)
		for w in [320.0, 390.0]:
			var b = IntrusoScript.new(w, s)
			var same := _same_train(a.card, b.card)
			for i in 24:
				same = same and _same_train(a.trains[i], b.trains[i])
			_check(same, "seed %d: the same trains on a %d wide screen" % [s, w])
		_check(not _same_train(a.trains[20], IntrusoScript.new(720.0, s + 1000).trains[20]), "another seed, other trains")


func _test_difficulty_never_drops() -> void:
	for s in range(1, 41):
		var r = IntrusoScript.new(720.0, s)
		for i in range(1, 24):
			var a = r.trains[i - 1]
			var b = r.trains[i]
			_check(b.speed >= a.speed, "speed never drops")
			_check(b.wagons.size() >= a.wagons.size(), "seed %d: length never drops at %d" % [s, i])
			var da: int = a.block * 10 + G.LEVEL[a.family]
			var db: int = b.block * 10 + G.LEVEL[b.family]
			_check(db >= da, "the difficulty of the slot never drops at %d" % i)
		for i in 24:
			var n: int = r.trains[i].wagons.size()
			var lengths: Array = IntrusoScript.LENGTHS[_block(i)]
			_check(n >= lengths[0] and n <= lengths[1], "length inside its block's range")


func _test_time_to_read() -> void:
	for s in range(1, 201):
		var r = IntrusoScript.new(720.0, s)
		_check(r.read_time_for(0) >= 5.0, "seed %d: at least 5 s to read the first train" % s)
		for i in 24:
			_check(r.read_time_for(i) >= 3.0, "seed %d train %d: at least 3 s to read" % [s, i])
			_check(r.window_for(i) >= 0.4, "train %d: at least 0.4 s in the ring" % i)


func _test_card_is_not_a_test_train() -> void:
	for s in range(1, 41):
		var r = IntrusoScript.new(720.0, s)
		_check(r.card.wagons.size() <= 9 and r.card.intruder >= 0, "the card is a short riddle")
		_check(_same_train(r.card, IntrusoScript.new(720.0, s).card), "the same card for the same seed")
		for t in r.trains:
			_check(not _same_train(r.card, t), "seed %d: the card is none of the 24 trains" % s)


## What the screen shows when each wagon enters the ring (everything already
## passed, and the wagons above the ring drawn at 80% or more) points at the
## intruder and at nothing else: the fairness check and the drawing agree.
func _test_fair_at_ring_entry() -> void:
	var bad := 0
	var checked := 0
	for s in range(1, 101):
		var r = IntrusoScript.new(720.0, s)
		for t in r.trains:
			var n: int = t.wagons.size()
			var k: int = t.intruder
			var last: int = mini(n - 1, k + 1) if k >= 0 else n - 1
			for j in last + 1:
				var seen := j
				while seen + 1 < n and _entry_offset(j, seen + 1) >= -IntrusoScript.FOG + 0.2 * IntrusoScript.FADE:
					seen += 1
				var found: Array = G.readings(t.wagons, seen)
				var ok := true
				if j == k:
					ok = not found.is_empty() and found.all(func(x): return x["exception"] == k)
				else:
					ok = not found.any(func(x): return x["exception"] == j)
				checked += 1
				if not ok:
					bad += 1
	_check(bad == 0, "at ring entry the intruder, and only it, can be told (%d of %d wagons wrong)" % [bad, checked])


## Where wagon `i` is, from the ring, when wagon `j` enters it.
func _entry_offset(j: int, i: int) -> float:
	return -IntrusoScript.PITCH / 2.0 - (i - j) * IntrusoScript.PITCH


# --- playing -----------------------------------------------------------------


## Plays a whole test with `bot`, called every frame before the update.
func _play(r, bot: Callable) -> void:
	r.start()
	var t := 0.0
	while r.phase != IntrusoScript.Phase.DONE and t < MAX_TIME:
		bot.call(r)
		r.update(DT)
		t += DT


func _arriving(r) -> bool:
	return r.phase == IntrusoScript.Phase.ARRIVE


func _oracle(r) -> void:
	if _arriving(r) and r.train().intruder >= 0 and r.in_ring() == r.train().intruder:
		r.tap()


## Taps when wagon intruder + `shift` is in the ring (trains with an intruder).
func _shifted(shift: int) -> Callable:
	return func(r) -> void:
		var k: int = r.train().intruder
		if _arriving(r) and k >= 0 and r.in_ring() == k + shift:
			r.tap()


func _one_late(r) -> void:
	var t = r.train()
	var k: int = t.intruder
	var past: float = IntrusoScript.PITCH / 2.0 + IntrusoScript.GRACE * t.speed
	if _arriving(r) and k >= 0 and r.in_ring() == k + 1 and r.offset(k) > past:
		r.tap()


func _first_wagon(r) -> void:
	if _arriving(r) and r.in_ring() == 0:
		r.tap()


func _results(r) -> Array:
	var out := []
	for t in r.trains:
		out.append(t.result)
	return out


func _test_oracle_gets_145() -> void:
	for s in range(1, 21):
		var r = IntrusoScript.new(720.0, s)
		var ends := []
		var deaths := []
		r.finished.connect(func(iq: int) -> void: ends.append(iq))
		r.died.connect(func(why: String) -> void: deaths.append(why))
		_play(r, _oracle)
		_check(r.phase == IntrusoScript.Phase.DONE, "seed %d: the test ends" % s)
		_check(r.correct == 24 and r.iq == 145, "seed %d: oracle 24/24, IQ 145 (got %d, %d)" % [s, r.correct, r.iq])
		_check(ends == [145], "finished once, with the IQ")
		_check(deaths.is_empty() and not r.alive and r.reason == "done", "no death: the test is done")
		_check(r.score == 24, "every train judged")


func _test_never_tap() -> void:
	for s in range(1, 21):
		var r = IntrusoScript.new(720.0, s)
		_play(r, func(_r) -> void: pass)
		var results := _results(r)
		_check(results.all(func(x): return x == "pass" or x == "missed"), "never tapping: pass or missed")
		_check(r.correct == 4 and r.iq == 70, "never tapping: 4 right, IQ 70 (got %d, %d)" % [r.correct, r.iq])


func _test_random_is_below_average() -> void:
	var total := 0
	for s in range(1, 51):
		var r = IntrusoScript.new(720.0, s)
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		_play(r, func(x) -> void:
			if _arriving(x) and rng.randf() < 0.02:
				x.tap()
		)
		total += r.iq
	var mean := total / 50.0
	_check(mean < 85.0, "tapping at random stays below 85 (mean %.1f)" % mean)


func _test_each_result() -> void:
	var seen := {}
	var bots := {
		"hit": _oracle,
		"early": _shifted(-1),
		"wrong": _shifted(-2),
		"late": _one_late,
		"false_alarm": _first_wagon,
		"missed": func(_r) -> void: pass,
		"pass": func(_r) -> void: pass,
	}
	for want in bots:
		var r = IntrusoScript.new(720.0, 5)
		_play(r, bots[want])
		for x in _results(r):
			seen[x] = true
		_check(want in _results(r), "a bot gets '%s'" % want)
	_check(seen.size() == 7, "all seven results happen")
	# a tap on the next wagon, right after the intruder left the ring, still takes it
	# (only where a wagon follows the intruder: when it is the last one there is none to tap)
	var grace = IntrusoScript.new(720.0, 5)
	_play(grace, _shifted(1))
	var want := 0
	var hits := 0
	for t in grace.trains:
		if t.intruder >= 0 and t.intruder < t.wagons.size() - 1:
			want += 1
			hits += 1 if t.result == "hit" else 0
	_check(want > 10 and hits == want, "within the tolerance a late tap is right (%d of %d)" % [hits, want])


func _test_one_answer_per_train() -> void:
	var r = IntrusoScript.new(720.0, 9)
	_check(r.tap().is_empty(), "no answer before the start")
	var judged := []
	r.judged.connect(func(i: int, res: String, right: bool) -> void: judged.append([i, res, right]))
	r.start()
	var guard := 0
	while r.in_ring() != r.train().intruder and guard < 10000:
		r.update(DT)
		guard += 1
	var first: Dictionary = r.tap()
	var second: Dictionary = r.tap()  # a second finger, same frame
	_check(first.get("result") == "hit" and second.is_empty(), "two taps, one answer")
	_check(judged == [[0, "hit", true]], "judged once")
	_check(r.phase == IntrusoScript.Phase.FEEDBACK and r.tap().is_empty(), "no answer while the ghost shows")
	var travel: float = r.travel
	r.update(0.2)
	_check(r.travel == travel, "the train stands still during the feedback")
	while r.phase != IntrusoScript.Phase.GAP and guard < 20000:
		r.update(DT)
		guard += 1
	_check(r.tap().is_empty() and r.current == 0, "no answer in the gap before the next train")


## An intruder in last place has the same tolerance: a tap just after it
## left the ring still takes it, though no wagon is in the ring any more.
func _test_grace_on_the_last_wagon() -> void:
	var cases := 0
	for s in range(1, 30):
		var r = IntrusoScript.new(720.0, s)
		for i in 24:
			var t = r.trains[i]
			var k: int = t.intruder
			if k < 0 or k != t.wagons.size() - 1:
				continue
			r.start()
			r.current = i
			r.phase = IntrusoScript.Phase.ARRIVE
			r.travel = IntrusoScript.FOG + k * IntrusoScript.PITCH + IntrusoScript.PITCH / 2.0 + 0.05 * t.speed
			_check(r.in_ring() == -1, "the last wagon has just left the ring")
			var got: Dictionary = r.tap()
			_check(got.get("result") == "hit", "seed %d train %d: a tap 0.05 s late on the last wagon is right (got %s)" % [s, i, got])
			cases += 1
			break
		if cases >= 5:
			break
	_check(cases >= 5, "enough trains with the intruder last (%d)" % cases)


func _test_never_revives() -> void:
	var r = IntrusoScript.new(720.0, 3)
	_check(not r.can_revive() and not r.revive(), "no continue before the test")
	r.start()
	for i in 600:
		r.update(DT)
	_check(not r.can_revive() and not r.revive(), "no continue during it")
	_play(r, _oracle)
	_check(not r.can_revive() and not r.revive(), "no continue after it")


func _test_iq_curve() -> void:
	_check(IntrusoScript.iq_for(0.0) == 70, "70 at nothing right")
	for point in IntrusoScript.IQ_CURVE:
		_check(IntrusoScript.iq_for(point[0]) == roundi(point[1]), "%d at %.2f" % [point[1], point[0]])
	_check(IntrusoScript.iq_for(1.0) == 145, "145 at all right")
	_check(IntrusoScript.iq_for(10.0 / 60.0) == 70, "never tapping (10 of 60) is 70")
	var last := 0
	for i in 101:
		var iq: int = IntrusoScript.iq_for(i / 100.0)
		_check(iq >= last and iq >= 70 and iq <= 145, "monotonic and within 70-145 at %d%%" % i)
		last = iq


func _test_bands() -> void:
	var want := {84: "below", 85: "average", 114: "average", 115: "above", 129: "above", 130: "high", 70: "below", 145: "high"}
	for v in want:
		_check(IntrusoScript.band_for(v) == want[v], "band of %d" % v)


func _test_one_more_right_never_lowers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for case in 500:
		var right := []
		for i in 24:
			right.append(rng.randi() % 2 == 0)
		var before: int = IntrusoScript.iq_for(_raw(right))
		for i in 24:
			if not right[i]:
				var more := right.duplicate()
				more[i] = true
				_check(IntrusoScript.iq_for(_raw(more)) >= before, "one more right answer never lowers the IQ")


func _raw(right: Array) -> float:
	var points := 0
	for i in 24:
		if right[i]:
			points += IntrusoScript.WEIGHTS[_block(i)]
	return points / 60.0


## The review lists the wrong answers of a test, in test order; a train not yet
## judged is no mistake.
func _test_mistakes() -> void:
	var r = IntrusoScript.new(720.0, 7)
	for t in r.trains:
		t.result = "hit" if t.intruder >= 0 else "pass"
	_check(r.mistakes().is_empty(), "all right: no mistakes")
	r.trains[3].result = "missed"
	r.trains[10].result = "false_alarm"
	r.trains[20].result = "late"
	_check(r.mistakes() == PackedInt32Array([3, 10, 20]), "three mistakes in test order (got %s)" % r.mistakes())
	r.trains[23].result = ""
	_check(r.mistakes() == PackedInt32Array([3, 10, 20]), "a train not judged is no mistake (got %s)" % r.mistakes())


## The exact trains (and the card) of a few seeds, today's daily among them,
## as the game built them on 2026-12-21: every phone, whatever version it runs,
## must get the same daily. A change to the generator or the fairness check
## that moves one of these is a change to the dailies.
const FINGERPRINTS := {
	1799806858: "af1b3e2532dddbe803b2c68bd968e2c3",  # Daily.seed_for("intruso", 20808)
	1: "ff0d2f3027c96dfec588b8650885c67a",
	7: "7a816f99e9a7efe0256c99098b1ba349",
	42: "09bb3eec9f5815ad3ac7a8e65109cdb7",
	1234567: "042a01c10ecdaf43a00c969b8558dab1",
}


static func _code(x) -> String:
	return "-" if x == null else "%d%d%d%d" % [x.shape, x.dir, x.dots, 1 if x.filled else 0]


static func _fingerprint(test) -> String:
	var lines := PackedStringArray()
	for t in test.trains + [test.card]:
		var w := PackedStringArray()
		for x in t.wagons:
			w.append(_code(x))
		lines.append("%d|%d|%d|%d|%d|%s|%s" % [t.intruder, t.family, t.period, t.attr, t.block, _code(t.expected), ",".join(w)])
	return "\n".join(lines).md5_text()


func _test_same_trains_as_before() -> void:
	_check(Daily.seed_for("intruso", 20808) == 1799806858, "the daily seed of 2026-12-21")
	for seed in FINGERPRINTS:
		for width in [720.0, 390.0]:
			var got := _fingerprint(IntrusoScript.new(width, seed))
			_check(got == FINGERPRINTS[seed], "seed %d at %d: the same trains as before (%s)" % [seed, width, got])
