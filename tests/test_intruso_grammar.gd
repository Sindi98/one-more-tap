extends SceneTree
## Headless tests for the grammar of INTRUSO: wagons, the readings of a train
## (which repeating patterns explain it, with at most one wagon out) and the
## check that a train is fair (one intruder, and only one, that a player can
## tell from what they have seen). Run from the project folder:
##   godot --headless --path . --script res://tests/test_intruso_grammar.gd
## Exit code 0 = all passed.

const G := preload("res://scripts/intruso_grammar.gd")
const Ref := preload("res://tests/fairness_reference.gd")
const IntrusoScript := preload("res://scripts/intruso.gd")
const C := G.Shape.CIRCLE
const S := G.Shape.SQUARE
const T := G.Shape.TRIANGLE
const H := G.Shape.HEXAGON
const F := G.Family
## Every (family, block) the 24-train blueprint uses (see Intruso.BLUEPRINT).
const PAIRS := [
	[F.CONSTANT, 0],
	[F.ALTERNATE, 0],
	[F.CYCLE3, 0],
	[F.CYCLE3, 1],
	[F.CYCLE4, 1],
	[F.COUNT, 1],
	[F.ROTATE, 1],
	[F.ROTATE_DUAL, 2],
	[F.DOUBLE_UP, 2],
	[F.MIRROR, 2],
	[F.ROTATE_DUAL, 3],
	[F.DOUBLE_UP, 3],
	[F.MIRROR, 3],
	[F.DUAL, 3],
]
const LENGTHS := [[9, 9], [12, 13], [16, 17], [16, 17]]  ## per block, as Intruso.LENGTHS
const AHEAD := 6  ## wagons fully drawn above one entering the ring (Intruso.ahead)
const AHEAD_MAX := 7  ## above one leaving it (Intruso.ahead_max)

var _fails := 0


func _init() -> void:
	_test_wagons()
	_test_readings()
	_test_is_fair()
	_test_generated_trains_are_fair()
	_test_same_seed_same_train()
	_test_positions_spread()
	_test_card()
	_test_fast_fairness_agrees()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


func _shapes(shapes: Array) -> Array:
	var out := []
	for s in shapes:
		out.append(G.Wagon.new(s))
	return out


## A train of shapes: the intruder (or -1) breaks a pattern of `period` on the
## shape; the wagon expected in its place is the one `period` wagons before
## or after it.
func _t(shapes: Array, intruder: int, period: int, block := 0) -> G.Train:
	var t := G.Train.new()
	t.wagons = _shapes(shapes)
	t.intruder = intruder
	t.period = period
	t.block = block
	if intruder >= 0:
		var mate := intruder - period if intruder >= period else intruder + period
		t.expected = G.Wagon.new(shapes[mate])
		t.attr = G.Attr.SHAPE
	return t


func _test_wagons() -> void:
	var a := G.Wagon.new(S, 0, 2, true)
	var b := G.Wagon.new(S, 0, 3, true)
	_check(not a.equals(b), "two dots against three: not equal")
	_check(a.diff(b) == [G.Attr.DOTS], "they differ only in the dots")
	var c := a.with_attr(G.Attr.DOTS, 3)
	_check(c.equals(b) and a.dots == 2, "with_attr makes a copy")
	_check(a.get_attr(G.Attr.FILL) == 1 and G.Wagon.new(S, 0, 0, false).get_attr(G.Attr.FILL) == 0, "fill as 1/0")
	_check(a.equals(G.Wagon.new(S, 0, 2, true)), "same attributes: equal")


func _test_readings() -> void:
	# ▲▲▲▲■▲▲: constant with the square out; the "4-cycle ■▲▲▲ with the first
	# wagon out" reading has one witness only, so it does not count.
	var r: Array = G.readings(_shapes([T, T, T, T, S, T, T]), 6)
	_check(r.any(func(x): return x.period == 1 and x.exception == 4), "constant with the square out")
	_check(not r.any(func(x): return x.exception == 0), "a one-witness reading does not count")
	_check(not r.any(func(x): return x.period == 4), "no 4-cycle reading in 7 wagons")
	# ●■●■●■●■●: a clean alternation has a reading with nothing out
	var alt: Array = G.readings(_shapes([C, S, C, S, C, S, C, S, C]), 8)
	_check(alt.any(func(x): return x.period == 2 and x.exception == -1), "alternation, nothing out")
	# upto cuts the train: only the first wagons count
	var cut: Array = G.readings(_shapes([T, T, T, T, T, S]), 4)
	_check(cut.any(func(x): return x.period == 1 and x.exception == -1), "the square after upto is not seen")


func _test_is_fair() -> void:
	_check(G.is_fair(_t([T, T, T, T, S, T, T, T, T], 4, 1), 5), "▲▲▲▲■▲▲▲▲ is fair")
	_check(not G.is_fair(_t([T, S, T, T, T, T, T, T, T], 1, 1), 5), "intruder in the first 3 wagons")
	# ▲▲▲■ repeated is a 4-cycle with nothing out: calling the first ■ an intruder is ambiguous
	_check(
		not G.is_fair(_t([T, T, T, S, T, T, T, S, T, T, T, S], 3, 1), 5),
		"another reading explains the whole train: rejected"
	)
	_check(G.is_fair(_t([C, S, C, S, C, C, C, S, C], 5, 2), 5), "a single reading points at the intruder")
	# no pop-out from block 1: a hexagon in a ●■▲ cycle is rejected, a ■ in the wrong place is accepted
	_check(
		not G.is_fair(_t([C, S, T, C, S, T, H, S, T, C, S, T], 6, 3, 1), 5),
		"pop-out rejected in block 1"
	)
	_check(
		G.is_fair(_t([C, S, T, C, S, T, H, S, T, C, S, T], 6, 3, 0), 5), "pop-out allowed in block 0"
	)
	_check(
		G.is_fair(_t([C, S, T, C, S, T, S, S, T, C, S, T], 6, 3, 1), 5),
		"a value seen elsewhere is accepted"
	)
	# witnesses: the intruder's phase needs two regular wagons
	_check(not G.is_fair(_t([C, S, T, C, S, S, C, S], 5, 3, 0), 5), "one witness only: rejected")
	# empty trains
	_check(G.is_fair(_t([T, T, T, T, T, T, T, T, T], -1, 1), 5), "empty constant train is fair")
	_check(
		not G.is_fair(_t([T, T, T, T, S, T, T, T, T], -1, 1), 5),
		"an odd wagon in an 'empty' train is not"
	)
	# the expected wagon must differ from the intruder in exactly train.attr
	var two := _t([T, T, T, T, S, T, T, T, T], 4, 1)
	two.wagons[4] = G.Wagon.new(S, 0, 2, true)
	_check(not G.is_fair(two, 5), "an intruder off in two attributes is rejected")



## Many seeds for the first family, fewer for the rest: the runner allows
## 300 s per file, and the fairness check is brute force.
func _test_generated_trains_are_fair() -> void:
	var bad := 0
	for pair in PAIRS:
		var f: int = pair[0]
		var block: int = pair[1]
		var seeds := 2000 if pair == PAIRS[0] else 200
		for s in seeds:
			var rng := RandomNumberGenerator.new()
			rng.seed = s + 1
			var n: int = LENGTHS[block][s % 2]
			for intruder in [true, false]:
				var t: G.Train = G.make_train(rng, f, block, n, intruder, AHEAD, AHEAD_MAX)
				var ok := G.is_fair(t, AHEAD, AHEAD_MAX) and t.wagons.size() == n and t.family == f
				ok = ok and t.block == block and (t.intruder >= 0) == intruder
				if intruder:
					var d: Array = (t.wagons[t.intruder] as G.Wagon).diff(t.expected)
					ok = ok and d.size() == 1 and d[0] == t.attr
				if not ok:
					bad += 1
					if bad <= 5:
						print("  unfair: family %d block %d seed %d intruder %s" % [f, block, s + 1, intruder])
	_check(bad == 0, "every generated train is fair, of the right length, one attribute off (%d bad)" % bad)


func _test_same_seed_same_train() -> void:
	for pair in PAIRS:
		var a := RandomNumberGenerator.new()
		var b := RandomNumberGenerator.new()
		a.seed = 77
		b.seed = 77
		var block: int = pair[1]
		var x: G.Train = G.make_train(a, pair[0], block, LENGTHS[block][1], true, AHEAD, AHEAD_MAX)
		var y: G.Train = G.make_train(b, pair[0], block, LENGTHS[block][1], true, AHEAD, AHEAD_MAX)
		var same := x.intruder == y.intruder and x.attr == y.attr and x.wagons.size() == y.wagons.size()
		for i in mini(x.wagons.size(), y.wagons.size()):
			same = same and (x.wagons[i] as G.Wagon).equals(y.wagons[i])
		_check(same, "same seed, same train (family %d)" % pair[0])


## The intruder must not be guessable from its position.
func _test_positions_spread() -> void:
	for pair in PAIRS:
		var block: int = pair[1]
		for n in LENGTHS[block]:
			var seen := {}
			for s in 300:
				var rng := RandomNumberGenerator.new()
				rng.seed = 1000 + s
				seen[G.make_train(rng, pair[0], block, n, true, AHEAD, AHEAD_MAX).intruder] = true
			_check(seen.size() >= 6, "family %d, %d wagons: %d intruder positions" % [pair[0], n, seen.size()])


func _test_card() -> void:
	for s in range(1, 301):
		var c: G.Train = G.make_card(s)
		var ok := c.wagons.size() <= 9 and c.intruder >= 0 and c.period <= 3 and G.is_fair(c, 9)
		_check(ok, "card %d: at most 9 wagons, an intruder, period at most 3, fair" % s)
		var again: G.Train = G.make_card(s)
		var same := again.intruder == c.intruder and again.wagons.size() == c.wagons.size()
		for i in mini(c.wagons.size(), again.wagons.size()):
			same = same and (c.wagons[i] as G.Wagon).equals(again.wagons[i])
		_check(same, "card %d: same seed, same card" % s)


func _random_wagon(rng: RandomNumberGenerator) -> G.Wagon:
	return G.Wagon.new(rng.randi_range(0, 5), rng.randi_range(0, 3), rng.randi_range(0, G.MAX_DOTS), rng.randf() < 0.5)


## A wagon one attribute away from `w`, in `attr`.
func _one_off(rng: RandomNumberGenerator, w: G.Wagon, attr: int) -> G.Wagon:
	var limits := {G.Attr.SHAPE: 5, G.Attr.DIR: 3, G.Attr.DOTS: G.MAX_DOTS, G.Attr.FILL: 1}
	var v := w.get_attr(attr)
	var other := v
	while other == v:
		other = rng.randi_range(0, limits[attr])
	return w.with_attr(attr, other)


## The faster fairness check answers exactly as the old one (kept in
## tests/fairness_reference.gd) on random trains, unfair ones included, and on
## the game's own trains with a wagon changed.
func _test_fast_fairness_agrees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261221
	var trains := []
	for i in 3000:
		var t := G.Train.new()
		var n := rng.randi_range(6, 17)
		for j in n:
			t.wagons.append(_random_wagon(rng))
		t.intruder = rng.randi_range(-1, n - 1)
		t.period = rng.randi_range(1, G.MAX_PERIOD)
		t.attr = rng.randi_range(0, 3)
		t.block = rng.randi_range(0, 3)
		match rng.randi_range(0, 2):
			0:
				t.expected = null
			1:
				t.expected = _random_wagon(rng)
			_:
				var at := t.intruder if t.intruder >= 0 else 0
				t.expected = _one_off(rng, t.wagons[at], t.attr)
		trains.append(t)
	for s in range(1, 21):
		for real in IntrusoScript.new(720.0, s).trains:
			trains.append(real)
			var t := G.Train.new()
			t.wagons = real.wagons.duplicate()
			t.intruder = real.intruder
			t.expected = real.expected
			t.family = real.family
			t.period = real.period
			t.attr = real.attr
			t.block = real.block
			var at := rng.randi_range(0, t.wagons.size() - 1)
			t.wagons[at] = _one_off(rng, t.wagons[at], rng.randi_range(0, 3))
			trains.append(t)
	var fair := 0
	var unfair := 0
	var wrong := 0
	for t in trains:
		var want: bool = Ref.is_fair(t, AHEAD, AHEAD_MAX)
		if want:
			fair += 1
		else:
			unfair += 1
		if G.is_fair(t, AHEAD, AHEAD_MAX) != want or G.is_fair(t, AHEAD) != Ref.is_fair(t, AHEAD):
			wrong += 1
		var u := rng.randi_range(0, t.wagons.size() - 1)
		if G.readings(t.wagons, u) != Ref.readings(t.wagons, u):
			wrong += 1
	_check(wrong == 0, "the fairness check and the readings answer as before (%d of %d differ)" % [wrong, trains.size()])
	_check(fair > 0 and unfair > 0, "both fair and unfair trains were compared (%d fair, %d unfair)" % [fair, unfair])
