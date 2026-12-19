class_name IqBar
extends Control
## The INTRUSO result on a scale: 70 to 145, the bands marked at 85, 115 and
## 130, a marker on the IQ and a small tick on the record it had before. Drawn
## in code, in the theme colour (Hud recolours it).

const LOW := 70
const HIGH := 145
const BANDS := [85, 115, 130]
const MARGIN := 28.0  ## room for the end labels
const LINE_Y := 22.0

var color := Color.WHITE
var muted := Color(0.54, 0.56, 0.72)
var font: Font
var font_size := 20

var _value := 0
var _previous := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	custom_minimum_size = Vector2(520, 70)


func set_iq(value: int, previous_best: int) -> void:
	_value = value
	_previous = previous_best
	queue_redraw()


func _x(iq: float) -> float:
	var t := clampf((iq - LOW) / float(HIGH - LOW), 0.0, 1.0)
	return lerpf(MARGIN, size.x - MARGIN, t)


func _draw() -> void:
	var y := LINE_Y
	draw_line(Vector2(_x(LOW), y), Vector2(_x(HIGH), y), Color(muted, 0.6), 3.0, true)
	for b in BANDS:
		draw_line(Vector2(_x(b), y - 9.0), Vector2(_x(b), y + 9.0), Color(muted, 0.8), 2.0, true)
	if _value > 0:
		draw_line(Vector2(_x(LOW), y), Vector2(_x(_value), y), color, 5.0, true)
		var m := _x(_value)
		var tip := PackedVector2Array([Vector2(m, y + 8.0), Vector2(m - 10.0, y + 24.0), Vector2(m + 10.0, y + 24.0)])
		draw_colored_polygon(tip, color)
		draw_circle(Vector2(m, y), 7.0, color)
	if _previous > 0 and _previous != _value:
		var p := _x(_previous)
		draw_line(Vector2(p, y - 14.0), Vector2(p, y + 2.0), Color(muted, 0.95), 2.5, true)
	if font:
		var below := y + 24.0 + font.get_ascent(font_size)
		draw_string(font, Vector2(0.0, below), str(LOW), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, muted)
		var w := font.get_string_size(str(HIGH), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(font, Vector2(size.x - w, below), str(HIGH), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, muted)
