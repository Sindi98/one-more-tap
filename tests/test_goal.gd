extends SceneTree
## Headless tests for the game over's next goal (Goal): how many points beat a
## best that is close, and the look still to earn in a mode. Run from the
## project folder:
##   godot --headless --path . --script res://tests/test_goal.gd
## Exit code 0 = all passed.

var _fails := 0


func _init() -> void:
	_test_gap()
	_test_next_look()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


## The points that make a new best (a tie is not one), shown only when they are
## at most a fifth of the best, rounded up.
func _test_gap() -> void:
	_check(Goal.gap(26, 30) == 5, "26 of 30: 5 to beat it (got %d)" % Goal.gap(26, 30))
	_check(Goal.gap(25, 30) == 6, "25 of 30: 6, just close enough")
	_check(Goal.gap(24, 30) == 0, "24 of 30: 7 is too far (got %d)" % Goal.gap(24, 30))
	_check(Goal.gap(30, 30) == 1, "a tie: 1 more beats it")
	_check(Goal.gap(31, 30) == 0, "a record: no gap")
	_check(Goal.gap(3, 0) == 0, "no best yet: nothing to beat")
	_check(Goal.gap(5, 5) == 1, "a small best still shows 1 to go")
	_check(Goal.gap(4, 5) == 0, "2 of a best of 5 is too far")


## The look of a mode that a score still unlocks, from today's catalogue.
func _test_next_look() -> void:
	_check(Goal.next_look("zigzag", 0) == "ghiaccio", "ZIGZAG: ICE to earn")
	_check(Goal.next_look("zigzag", 25) == "", "ICE earned: nothing left in ZIGZAG")
	_check(Goal.next_look("tower", 3) == "anello", "TORRE: RING to earn")
	_check(Goal.next_look("runner", 499) == "deserto", "DINO: DESERT to earn")
	_check(Goal.next_look("runner", 500) == "", "DESERT earned")
	_check(Goal.next_look("intruso", 0) == "", "INTRUSO unlocks nothing")
