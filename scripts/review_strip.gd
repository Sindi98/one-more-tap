class_name ReviewStrip
extends Control
## One train of a finished INTRUSO test, at rest, for the review of its
## mistakes: rows of up to 9 wagons, left to right, on a dark band, with the
## marks the test showed (the red frame where it went wrong, the odd one
## ringed in white, the wagon the pattern wanted in dashes under it). Every
## row has a lane under it for that dashed wagon, and the strip keeps one size
## whatever the train, so the buttons under it never move.

const SLOT := 72.0  ## game units per wagon, as on the share card
const PER_ROW := 9
const PAD := 14.0
const ROW := SLOT * 2.0  ## a line of wagons and the lane under it
const SIZE := Vector2(PER_ROW * SLOT + PAD * 2.0, ROW * 2.0 + PAD * 2.0)

var _train: IntrusoGrammar.Train
var _color := Color.WHITE


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	custom_minimum_size = SIZE


func set_train(t: IntrusoGrammar.Train, color: Color) -> void:
	_train = t
	_color = color
	queue_redraw()


## Where wagon `i` sits, in the strip's own units. A train of one row is
## centred in the strip's height.
func wagon_center(i: int) -> Vector2:
	var rows := ceili(_train.wagons.size() / float(PER_ROW))
	var top := PAD + (2 - rows) * ROW * 0.5
	return Vector2(PAD + SLOT * (i % PER_ROW + 0.5), top + ROW * (i / PER_ROW) + SLOT * 0.5)


## The wagon that gets the red frame: the one tapped, or the odd one when
## nothing was (as during the test).
func frame_index() -> int:
	return _train.tapped if _train.tapped >= 0 else _train.intruder


## A train with an odd one shows the wagon its pattern wanted (a false alarm
## has neither).
func has_ghost() -> bool:
	return _train.intruder >= 0 and _train.expected != null


func ghost_center() -> Vector2:
	return wagon_center(_train.intruder) + Vector2(0.0, SLOT)


func _draw() -> void:
	if _train == null:
		return
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(UiKit.SHADE, 0.88))
	var size := SLOT * 0.72
	var tint := Color.from_hsv(_color.h, 0.35, 1.0)
	var n := _train.wagons.size()
	for i in n:
		var c := wagon_center(i)
		if i % PER_ROW > 0:
			var prev := wagon_center(i - 1)
			draw_line(prev + Vector2(SLOT * 0.36, 0), c - Vector2(SLOT * 0.36, 0), Color(_color, 0.4), 2.0)
		WagonArt.draw(self, c, size, _train.wagons[i], tint)
	var wrong := frame_index()
	if wrong >= 0:
		var r := Rect2(wagon_center(wrong) - Vector2.ONE * size * 0.62, Vector2.ONE * size * 1.24)
		draw_rect(r, Color(ModeView.HOT, 0.85), false, 3.0)
		draw_rect(r.grow(3.0), Color(ModeView.HOT, 0.25), false, 2.0)
	if has_ghost():
		var at := wagon_center(_train.intruder)
		draw_arc(at, size * 0.78, 0.0, TAU, 48, Color(1, 1, 1, 0.85), 2.2, true)
		var ghost := ghost_center()
		draw_dashed_line(at + Vector2(0, size * 0.8), ghost - Vector2(0, size * 0.62), Color(1, 1, 1, 0.5), 1.5, 4.0)
		WagonArt.draw(self, ghost, size, _train.expected, Color(1, 1, 1, 0.9), true)
