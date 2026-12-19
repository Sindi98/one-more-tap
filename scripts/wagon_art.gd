class_name WagonArt
extends RefCounted
## Draws one INTRUSO wagon on any CanvasItem: the neon box, its shape (or
## arrow) filled or outlined, and its dots along the bottom. Used by the game
## (IntrusoView) and by the riddle on the share card, so both look the same.
## Shapes only, never colours: everything is drawn in the one colour given.

const SHAPE_SCALE := 0.34  ## half-size of the shape, as a share of the box
const SHAPE_LIFT := 0.1  ## the shape sits this much above the centre, the dots below
const DOT_RADIUS := 0.085  ## big enough to count 3 against 4 on a moving wagon
const DOT_STEP := 2.6  ## from one dot to the next, in dot radii
const DOT_Y := 0.36  ## the row of dots, below the centre
const LINE := 0.06  ## outline width, as a share of the box


## What a wagon is made of, around `center` with a box of side `size`: the
## shape's outline, the box, the dots (centres) and their radius, whether it
## is filled. ghost: the wagon that should have been there, shown whole
## (shape, fill and dots) but dashed and see-through.
static func parts(w: IntrusoGrammar.Wagon, center: Vector2, size: float, ghost := false) -> Dictionary:
	var half := size * 0.5
	var box := PackedVector2Array()
	if not ghost:
		box = PackedVector2Array(
			[
				center + Vector2(-half, -half),
				center + Vector2(half, -half),
				center + Vector2(half, half),
				center + Vector2(-half, half),
				center + Vector2(-half, -half),
			]
		)
	var r := size * DOT_RADIUS
	var dots: Array[Vector2] = []
	for i in w.dots:
		dots.append(center + Vector2((i - (w.dots - 1) * 0.5) * r * DOT_STEP, size * DOT_Y))
	return {
		"shape": _shape_points(w, center + Vector2(0.0, -size * SHAPE_LIFT), size * SHAPE_SCALE),
		"box": box,
		"dots": dots,
		"dot_radius": r,
		"filled": w.filled,
		"ghost": ghost,
		"width": maxf(1.5, size * LINE),
	}


## `center` and `size` (the side of the box) in the canvas' own units.
static func draw(
	ci: CanvasItem, center: Vector2, size: float, w: IntrusoGrammar.Wagon, color: Color, ghost := false
) -> void:
	var p := parts(w, center, size, ghost)
	var shape: PackedVector2Array = p["shape"]
	var width: float = p["width"]
	var r: float = p["dot_radius"]
	if ghost:
		if p["filled"]:
			ci.draw_colored_polygon(shape, Color(color, color.a * 0.28))
		_dashed(ci, shape, color, width)
		for d in p["dots"]:
			ci.draw_arc(d, r, 0.0, TAU, 16, color, maxf(1.2, width * 0.6), true)
		return
	var box: PackedVector2Array = p["box"]
	_glow(ci, box, color, width * 0.6)
	ci.draw_polyline(box, Color(color, color.a * 0.55), width * 0.6, true)
	if p["filled"]:
		ci.draw_colored_polygon(shape, Color(color, color.a * 0.85))
	_glow(ci, _closed(shape), color, width)
	ci.draw_polyline(_closed(shape), color, width, true)
	for d in p["dots"]:
		ci.draw_circle(d, r, color)


## The outline of the wagon's shape around `c`, `s` from the centre to the edge.
static func _shape_points(w: IntrusoGrammar.Wagon, c: Vector2, s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match w.shape:
		IntrusoGrammar.Shape.CIRCLE:
			for i in 24:
				pts.append(c + Vector2.from_angle(TAU * i / 24.0) * s * 0.95)
		IntrusoGrammar.Shape.SQUARE:
			var q := s * 0.82
			pts = PackedVector2Array([c + Vector2(-q, -q), c + Vector2(q, -q), c + Vector2(q, q), c + Vector2(-q, q)])
		IntrusoGrammar.Shape.TRIANGLE:
			pts = PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.95, s * 0.75), c + Vector2(-s * 0.95, s * 0.75)])
		IntrusoGrammar.Shape.DIAMOND:
			pts = PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.8, 0), c + Vector2(0, s), c + Vector2(-s * 0.8, 0)])
		IntrusoGrammar.Shape.HEXAGON:
			for i in 6:
				pts.append(c + Vector2.from_angle(TAU * i / 6.0) * s)
		IntrusoGrammar.Shape.ARROW:
			# An arrow pointing up, turned by dir quarter turns clockwise.
			var up := [
				Vector2(0, -1),
				Vector2(0.85, -0.05),
				Vector2(0.32, -0.05),
				Vector2(0.32, 0.95),
				Vector2(-0.32, 0.95),
				Vector2(-0.32, -0.05),
				Vector2(-0.85, -0.05),
			]
			for p in up:
				pts.append(c + (p as Vector2).rotated(w.dir * PI * 0.5) * s)
	return pts


static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	if out.size() > 0:
		out.append(out[0])
	return out


static func _glow(ci: CanvasItem, line: PackedVector2Array, color: Color, width: float) -> void:
	ci.draw_polyline(line, Color(color, color.a * 0.07), width * 5.0, true)
	ci.draw_polyline(line, Color(color, color.a * 0.14), width * 2.6, true)


static func _dashed(ci: CanvasItem, pts: PackedVector2Array, color: Color, width: float) -> void:
	var line := _closed(pts)
	for i in line.size() - 1:
		ci.draw_dashed_line(line[i], line[i + 1], color, width, maxf(3.0, width * 2.2), true)
