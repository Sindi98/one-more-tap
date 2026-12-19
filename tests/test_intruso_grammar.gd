extends SceneTree
## Headless tests for the grammar of INTRUSO: wagons, the readings of a train
## (which repeating patterns explain it, with at most one wagon out) and the
## check that a train is fair (one intruder, and only one, that a player can
## tell from what they have seen). Run from the project folder:
##   godot --headless --path . --script res://tests/test_intruso_grammar.gd
## Exit code 0 = all passed.

const G := preload("res://scripts/intruso_grammar.gd")
const C := G.Shape.CIRCLE
const S := G.Shape.SQUARE
const T := G.Shape.TRIANGLE
const H := G.Shape.HEXAGON

var _fails := 0


func _init() -> void:
	_test_wagons()
	_test_readings()
	_test_is_fair()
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
