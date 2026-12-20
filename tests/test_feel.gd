extends SceneTree
## Headless tests for Feel, the shared math of the game's feedback: the shake
## (trauma), the squash spring, how a streak grows, the alarm colour. Run from
## the project folder:
##   godot --headless --path . --script res://tests/test_feel.gd
## Exit code 0 = all passed.

const DT := 1.0 / 60.0

var _fails := 0


func _init() -> void:
	_test_trauma_decays()
	_test_trauma_is_smooth()
	_test_squash_springs_back()
	_test_streak_sizes()
	_test_alarm()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


func _test_trauma_decays() -> void:
	var t := Feel.Trauma.new()
	t.add(0.8)
	t.tick(0.1)
	_check(absf(t.value - (0.8 - Feel.DECAY * 0.1)) < 0.0001, "decays at DECAY per second (got %f)" % t.value)
	t.tick(2.0)
	_check(t.value == 0.0 and t.offset(1.0) == Vector2.ZERO, "gone after 2 s, no offset")
	t.add(0.7)
	t.add(0.7)
	_check(t.value == 1.0, "capped at 1")


## The old shake jumped to a new random spot every frame. This one moves along
## sines: from one frame to the next it never moves more than its own speed
## allows.
func _test_trauma_is_smooth() -> void:
	var t := Feel.Trauma.new()
	t.add(Feel.DEATH_TRAUMA)
	var unit := 1.85
	var speed := Vector2(Feel.AMPLITUDE.x * 1.7, Feel.AMPLITUDE.y * 2.3) * Feel.SPEED
	var bound := speed.length() * unit * DT * 1.01
	var last := t.offset(unit)
	var moved := false
	for i in 30:
		var v := t.value
		t.tick(DT)
		var now := t.offset(unit)
		_check(now.distance_to(last) <= bound * v * v + 0.001, "frame %d: moved %.2f, at most %.2f" % [i, now.distance_to(last), bound * v * v])
		moved = moved or now.distance_to(last) > 0.5
		last = now
	_check(moved, "it does shake")
	_check(t.offset(unit).length() <= Feel.AMPLITUDE.length() * unit, "never further than its amplitude")


func _test_squash_springs_back() -> void:
	var s := Feel.Squash.new()
	_check(not s.busy() and s.scale() == Vector2.ONE, "at rest: round")
	s.kick(Feel.LAND_SQUASH, Feel.SQUASH_TIME)
	_check(s.busy() and s.scale().is_equal_approx(Feel.LAND_SQUASH), "kicked: squashed at once")
	s.tick(0.06)
	_check(s.scale().y > Feel.LAND_SQUASH.y, "springs back")
	s.tick(0.07)
	_check(not s.busy() and s.scale() == Vector2.ONE, "round again after its time")


func _test_streak_sizes() -> void:
	_check(Feel.streak_particles(2) == 16, "x2: 16 sparks")
	_check(Feel.streak_particles(10) == 32, "x10: 32 sparks")
	_check(Feel.streak_particles(30) == 32, "no bigger after x10")
	_check(is_equal_approx(Feel.streak_power(1.0, 10), 1.5), "power grows to 1.5 at x10")
	for c in [5, 10, 15]:
		_check(Feel.is_streak_step(c), "x%d is a step" % c)
	for c in [0, 4, 6]:
		_check(not Feel.is_streak_step(c), "x%d is not a step" % c)


## The danger red melts into a red theme: there it turns white-hot.
func _test_alarm() -> void:
	_check(Feel.alarm(188.0) == ModeView.HOT, "cyan theme: the usual red")
	_check(Feel.alarm(300.0) == ModeView.HOT, "purple theme: the usual red")
	for hue in [8.0, 345.0, 318.0, 350.0, 25.0]:
		_check(Feel.alarm(hue) != ModeView.HOT, "theme hue %d: not red on red" % hue)
