extends SceneTree
## Headless tests for the INTRUSO rules: the 24 trains of a test, answering
## them, the IQ. Run from the project folder:
##   godot --headless --path . --script res://tests/test_intruso.gd
## Exit code 0 = all passed.

const IntrusoScript := preload("res://scripts/intruso.gd")
const G := preload("res://scripts/intruso_grammar.gd")

var _fails := 0


func _init() -> void:
	_test_structure()
	_test_same_trains_any_width()
	_test_difficulty_never_drops()
	_test_time_to_read()
	_test_card_is_not_a_test_train()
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
		_check(r.ahead == floori(IntrusoScript.FOG / IntrusoScript.PITCH), "wagons seen above the ring")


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
