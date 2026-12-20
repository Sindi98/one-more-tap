class_name Feel
extends RefCounted
## The shared math of the game's feedback, one place for every mode (see
## specs/2026-12-20-feel-design.md). Three sizes of feedback: small for a tap
## or a landing (a squash, a few sparks), medium for a streak step (a ring, a
## flash, a nudge), large for the death only (a short freeze, a flash, a
## shake). Pure: no nodes, testable headless.

const DEATH_TRAUMA := 0.8  ## a death's shake
const STEP_TRAUMA := 0.12  ## a streak step's nudge: barely visible, the shake goes with trauma²
const DECAY := 1.5  ## trauma lost per second
const AMPLITUDE := Vector2(14.0, 10.0)  ## design units at full trauma
const SPEED := 30.0  ## how fast the shake's sines run
const HOLD := 0.09  ## seconds the death holds still before the fall
const HOLD_SCALE := 1.3  ## the ball's size while it holds
const LAND_SQUASH := Vector2(1.3, 0.75)
const TAKEOFF_STRETCH := Vector2(0.85, 1.15)
const TURN_SQUASH := Vector2(1.2, 0.85)
const SQUASH_TIME := 0.12
const TURN_TIME := 0.08
const ALARM_NEAR := 40.0  ## degrees of theme hue around red where the danger red turns white
const ALARM_WHITE := Color(1.0, 0.95, 0.85)


## A shake that comes from "trauma": an event adds some, it decays, and the
## offset goes with its square along sines, so it moves smoothly and a small
## nudge is barely visible.
class Trauma:
	var value := 0.0
	var _t := 0.0

	func add(amount: float) -> void:
		value = minf(1.0, value + amount)

	func tick(delta: float) -> void:
		value = maxf(0.0, value - DECAY * delta)
		_t += SPEED * delta

	## The camera's offset, in screen pixels (unit: pixels per design unit).
	func offset(unit: float) -> Vector2:
		if value <= 0.0:
			return Vector2.ZERO
		var k := value * value * unit
		return Vector2(AMPLITUDE.x * sin(_t * 1.7), AMPLITUDE.y * sin(_t * 2.3)) * k


## A squash or a stretch that springs back to round, with a small overshoot.
class Squash:
	var _from := Vector2.ONE
	var _time := 0.0
	var _left := 0.0

	func kick(to: Vector2, time: float) -> void:
		_from = to
		_time = time
		_left = time

	func tick(delta: float) -> void:
		_left = maxf(0.0, _left - delta)

	func busy() -> bool:
		return _left > 0.0

	func scale() -> Vector2:
		if _left <= 0.0:
			return Vector2.ONE
		var done := _time - _left
		return Tween.interpolate_value(
			_from, Vector2.ONE - _from, done, _time, Tween.TRANS_BACK, Tween.EASE_OUT
		)


## Sparks of a PERFECT at this combo: they grow up to x10, then hold.
static func streak_particles(combo: int) -> int:
	return 12 + 2 * mini(combo, 10)


static func streak_power(boost: float, combo: int) -> float:
	return boost * (1.0 + 0.05 * mini(combo, 10))


## Every fifth PERFECT in a row: a ring, a flash, a nudge.
static func is_streak_step(combo: int) -> bool:
	return combo >= 5 and combo % 5 == 0


## The colour of danger on this theme: the usual red, or a white-hot when the
## theme itself is red or pink, so a miss never melts into it.
static func alarm(hue: float) -> Color:
	if absf(wrapf(hue - 350.0, -180.0, 180.0)) <= ALARM_NEAR:
		return ALARM_WHITE
	return ModeView.HOT
