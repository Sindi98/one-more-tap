class_name RiddleStrip
extends Control
## The riddle on INTRUSO's share card: a train in one row, left to right, on a
## dark band so it reads over the game behind. No ghost, no marks: whoever gets
## the picture looks for the intruder.

const SLOT := 72.0  ## game units per wagon (108 px on the 1080 px card)
const PAD := 14.0

var count := 0  ## wagons shown

var _train: IntrusoGrammar.Train
var _color := Color.WHITE


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func set_train(t: IntrusoGrammar.Train, color: Color) -> void:
	_train = t
	_color = color
	count = t.wagons.size()
	custom_minimum_size = Vector2(count * SLOT + PAD * 2.0, SLOT + PAD * 2.0)
	queue_redraw()


func _draw() -> void:
	if _train == null:
		return
	draw_rect(Rect2(Vector2.ZERO, custom_minimum_size), Color(UiKit.SHADE, 0.88))
	var y := PAD + SLOT * 0.5
	var tint := Color.from_hsv(_color.h, 0.35, 1.0)
	for i in count:
		var c := Vector2(PAD + SLOT * (i + 0.5), y)
		if i > 0:
			var prev := c - Vector2(SLOT, 0.0)
			draw_line(prev + Vector2(SLOT * 0.36, 0), c - Vector2(SLOT * 0.36, 0), Color(_color, 0.4), 2.0)
		WagonArt.draw(self, c, SLOT * 0.72, _train.wagons[i], tint)
