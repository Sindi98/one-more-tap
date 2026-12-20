class_name PadButton
extends Button
## A button that takes touches a little beyond what it draws: a thumb that
## just misses it, or lands in the gap between two buttons, presses the
## nearest one instead of starting a run behind the menu. It looks the same.
## Hud sets the margins from the layout: half of each gap goes to each side,
## and toward the screen's edge as far as needed for 48 dp.

var margins := Vector4.ZERO  ## extra touch area: left, top, right, bottom


func _has_point(point: Vector2) -> bool:
	return _pad_rect().has_point(point)


## The area that takes touches, on screen.
func hit_rect() -> Rect2:
	var r := _pad_rect()
	r.position += global_position
	return r


func _pad_rect() -> Rect2:
	return Rect2(
		-margins.x, -margins.y, size.x + margins.x + margins.z, size.y + margins.y + margins.w
	)
