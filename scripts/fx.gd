class_name Fx
extends Node2D
## Sparks and floating labels, in world space, drawn over whichever mode is on
## screen. Pure presentation.

const FLOAT_TIME := 0.8
const RING_RADIUS := 7.5  ## a ring starts at the ball's size (design units) and grows to 3x

var unit := 1.0
var view_rect := Rect2()  ## visible world area, set by Main every frame

var _font: Font
var _particles: Array[Dictionary] = []
var _floaters: Array[Dictionary] = []
var _rings: Array[Dictionary] = []


func _ready() -> void:
	_font = load("res://assets/fonts/Bungee-Regular.ttf")
	if _font == null:
		_font = ThemeDB.fallback_font


func reset(p_unit: float) -> void:
	unit = p_unit
	_particles.clear()
	_floaters.clear()
	_rings.clear()
	queue_redraw()


func burst(at: Vector2, count: int, color: Color, power := 1.0) -> void:
	for _i in count:
		var ang := randf() * TAU
		var spd := randf_range(40.0, 170.0) * power * unit
		var life := randf_range(0.35, 0.7)
		var particle := {
			"p": at,
			"v": Vector2.from_angle(ang) * spd,
			"life": life,
			"max": life,
			"size": randf_range(1.5, 3.2) * unit,
			"color": color,
		}
		_particles.append(particle)


## A ring that grows from `at` and fades: a streak step. rings: 2 draws a
## second one inside it.
func ring(at: Vector2, color: Color, rings := 1, time := 0.25) -> void:
	_rings.append({"p": at, "t": 0.0, "time": time, "color": color, "rings": rings})


## max_width: the label shrinks to fit it (0: the usual size), so a long word
## in some language stays where it was put instead of sliding over the game.
func float_text(text: String, at: Vector2, color: Color, max_width := 0.0) -> void:
	_floaters.append(
		{"text": text, "p": at, "t": 0.0, "color": color, "size": text_size(text, max_width)}
	)


## The font size a floating label gets so that it is at most `max_width` wide.
func text_size(text: String, max_width := 0.0) -> int:
	var size := int(17.0 * unit)
	if max_width <= 0.0 or _font == null:
		return size
	var w := text_width(text, size)
	if w <= max_width:
		return size
	return maxi(8, floori(size * max_width / w))


func text_width(text: String, size: int) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x if _font else 0.0


func tick(delta: float) -> void:
	var drag := pow(0.08, delta)
	for i in range(_particles.size() - 1, -1, -1):
		var q: Dictionary = _particles[i]
		q["life"] -= delta
		if q["life"] <= 0.0:
			_particles.remove_at(i)
			continue
		q["p"] += q["v"] * delta
		q["v"] *= drag

	for i in range(_floaters.size() - 1, -1, -1):
		var f: Dictionary = _floaters[i]
		f["t"] += delta
		if f["t"] >= FLOAT_TIME:
			_floaters.remove_at(i)

	for i in range(_rings.size() - 1, -1, -1):
		var g: Dictionary = _rings[i]
		g["t"] += delta
		if g["t"] >= g["time"]:
			_rings.remove_at(i)

	queue_redraw()


func _draw() -> void:
	_draw_rings()
	_draw_particles()
	_draw_floaters()


func _draw_rings() -> void:
	for g in _rings:
		var k: float = ease(g["t"] / g["time"], 0.4)  # fast out, slow at the end
		var r := RING_RADIUS * unit * (1.0 + 2.0 * k)
		var col: Color = g["color"]
		for j in int(g["rings"]):
			draw_arc(g["p"], r * (1.0 - 0.3 * j), 0.0, TAU, 40, Color(col, 0.8 * (1.0 - k)), 3.0 * unit, true)


func _draw_particles() -> void:
	for q in _particles:
		var k: float = q["life"] / q["max"]
		var col: Color = q["color"]
		var size: float = q["size"]
		draw_circle(q["p"], size * (0.4 + 0.6 * k), Color(col, k))


func _draw_floaters() -> void:
	var margin := 12.0 * unit
	for f in _floaters:
		var size: int = f.get("size", int(17.0 * unit))
		var t: float = f["t"] / FLOAT_TIME
		var col: Color = f["color"]
		var text: String = f["text"]
		var at: Vector2 = f["p"]
		var p := at + Vector2(0.0, -64.0 * unit * ease(t, 0.4))
		# Near a side edge, slide the label inward so it is never cut off.
		var half := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
		var lo := view_rect.position.x + margin + half
		var hi := view_rect.end.x - margin - half
		p.x = clampf(p.x, lo, hi) if lo <= hi else view_rect.get_center().x
		draw_string(
			_font,
			p - Vector2(220.0, 0.0),
			text,
			HORIZONTAL_ALIGNMENT_CENTER,
			440.0,
			size,
			Color(col, 1.0 - t)
		)
