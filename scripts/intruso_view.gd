class_name IntrusoView
extends ModeView
## INTRUSO on screen: the train coming down through the fog to the ring, and
## after a wrong answer the red frame, the real intruder ringed and the ghost
## of the wagon that should have been there. Pure presentation: it reads the
## Intruso rules, never changes them. The camera stands still with the ring at
## 72% of the screen; the wagons appear the same distance above it on every
## screen (Intruso.FOG), so a taller phone sees more background, not more train.

const RING_SCREEN_Y := 0.72
const GHOST_SHIFT := 1.35  ## the ghost sits this many wagons to the right of the intruder

var rules: Intruso
var paused := false  ## set by Main: the game is paused, the train must not be studied

var _t := 0.0


func reset(r: RunRules) -> void:
	rules = r as Intruso
	_t = 0.0
	queue_redraw()


func ring_world() -> Vector2:
	return Vector2(rules.unit * Intruso.BASE_WIDTH * 0.5, 0.0)


func wagon_world(i: int) -> Vector2:
	return ring_world() + Vector2(0.0, rules.offset(i) * rules.unit)


## No wagons on the start screen (the daily train would be studied for free),
## in a pause or once the test is done.
func shows_wagons() -> bool:
	return rules != null and rules.started and not paused and rules.phase != Intruso.Phase.DONE


## The ring and its rails only while the test runs: on the start screen and
## the result they would sit under the hearts and the buttons.
func shows_ring() -> bool:
	return rules != null and rules.started and rules.phase != Intruso.Phase.DONE


## Where the word of a feedback goes: beside the train, so it never covers
## the intruder and its ghost.
func word_position() -> Vector2:
	return ring_world() + Vector2(-Intruso.WAGON * 2.8 * rules.unit, -Intruso.PITCH * 0.5 * rules.unit)


## How wide that word may be: what lies between the screen's left edge and
## the train, twice the distance from its centre to the nearer side.
func word_room() -> float:
	var word := word_position()
	var left := word.x - view_rect.position.x - 12.0 * rules.unit
	var right := (ring_world().x - Intruso.WAGON * 0.9 * rules.unit) - word.x
	return 2.0 * minf(left, right)


func camera_target(view: Vector2, _after_fall: bool) -> Vector2:
	return ring_world() - Vector2(0.0, view.y * (RING_SCREEN_Y - 0.5))


## Where the feedback of the answer goes: the wagon tapped, the intruder that
## went by, or the ring.
func ball_position() -> Vector2:
	if rules == null or not shows_wagons():
		return Vector2.ZERO if rules == null else ring_world()
	var t := rules.train()
	if t.result == "":
		return ring_world()
	if t.tapped >= 0:
		return wagon_world(t.tapped)
	if t.intruder >= 0:
		return wagon_world(t.intruder)
	return ring_world()


## How much of wagon `i` shows: it fades in at the fog line and out at
## Intruso.BELOW, the same on every screen.
func wagon_alpha(i: int) -> float:
	var y := rules.offset(i)
	var top := clampf((y + Intruso.FOG) / Intruso.FADE, 0.0, 1.0)
	var bottom := clampf((Intruso.BELOW - y) / Intruso.FADE, 0.0, 1.0)
	return minf(top, bottom)


func tick(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if rules == null:
		return
	var h := hue / 360.0
	var neon := Color.from_hsv(h, 0.78, 1.0)
	draw_rect(view_rect.grow(64.0), Color.from_hsv(h, 0.6, 0.04))
	if not shows_ring():
		return
	_draw_lines(neon)
	_draw_ring(neon)
	if not shows_wagons():
		return
	_draw_train(neon)
	if rules.phase == Intruso.Phase.FEEDBACK:
		_draw_feedback(neon)


## Faint rails that run down with the train: they show the way it comes.
func _draw_lines(neon: Color) -> void:
	var u := rules.unit
	var ring := ring_world()
	var x := Intruso.WAGON * 0.75 * u
	var top := ring.y - Intruso.FOG * u
	var bottom := view_rect.end.y + 64.0
	for side in [-1.0, 1.0]:
		draw_line(Vector2(ring.x + side * x, top), Vector2(ring.x + side * x, bottom), Color(neon, 0.08), 1.5 * u)
	# The fog line: wagons appear here.
	draw_line(Vector2(ring.x - x * 2.0, top), Vector2(ring.x + x * 2.0, top), Color(neon, 0.05), 1.0 * u)


func _draw_ring(neon: Color) -> void:
	var u := rules.unit
	var c := ring_world()
	var r := Intruso.WAGON * 0.82 * u
	var hit := (
		rules.phase == Intruso.Phase.FEEDBACK and rules.train().result in Intruso.RIGHT
	)
	var width := (4.0 if hit else 2.6) * u
	draw_arc(c, r + 3.0 * u, 0.0, TAU, 64, Color(neon, 0.08), 9.0 * u, true)
	draw_arc(c, r, 0.0, TAU, 64, Color(neon, 0.95), width, true)


func _draw_train(neon: Color) -> void:
	var u := rules.unit
	var t := rules.train()
	var size := Intruso.WAGON * u
	var last := Vector2.INF
	for i in t.wagons.size():
		if rules.offset(i) < -Intruso.FOG:
			break  # the rest of the train is still in the fog
		var alpha := wagon_alpha(i)
		var at := wagon_world(i)
		if alpha <= 0.0:
			last = Vector2.INF
			continue
		var color := Color(neon, alpha)
		if last != Vector2.INF:
			draw_line(last + Vector2(0, -size * 0.5), at + Vector2(0, size * 0.5), Color(color, color.a * 0.4), 2.0 * u)
		WagonArt.draw(self, at, size, t.wagons[i], Color.from_hsv(hue / 360.0, 0.35, 1.0, color.a))
		last = at


## A wrong answer: the red frame where it went wrong, the intruder ringed in
## white and the ghost of what it should have been beside it.
func _draw_feedback(_neon: Color) -> void:
	var t := rules.train()
	if t.result in Intruso.RIGHT:
		return
	var u := rules.unit
	var size := Intruso.WAGON * u
	var pulse := 0.5 + 0.5 * sin(_t * 9.0)
	var wrong := t.tapped if t.tapped >= 0 else t.intruder
	if wrong >= 0:
		var c := wagon_world(wrong)
		var r := Rect2(c - Vector2.ONE * size * 0.62, Vector2.ONE * size * 1.24)
		draw_rect(r, Color(HOT, 0.6 + 0.3 * pulse), false, 3.0 * u)
		draw_rect(r.grow(3.0 * u), Color(HOT, 0.25), false, 2.0 * u)
	if t.intruder >= 0 and t.expected != null:
		var at := wagon_world(t.intruder)
		draw_arc(at, size * 0.78, 0.0, TAU, 48, Color(1, 1, 1, 0.85), 2.2 * u, true)
		var ghost := at + Vector2(size * GHOST_SHIFT, 0.0)
		draw_dashed_line(at + Vector2(size * 0.8, 0), ghost - Vector2(size * 0.62, 0), Color(1, 1, 1, 0.5), 1.5 * u, 4.0 * u)
		WagonArt.draw(self, ghost, size, t.expected, Color(1, 1, 1, 0.9), true)
