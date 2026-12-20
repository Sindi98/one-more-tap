class_name ModeView
extends Node2D
## What the drawing of every game mode shares: theme colour, visible area, the
## effects layer and where the camera should look. Each mode (WorldView,
## TowerView, RunnerView) reads its rules and never changes them.

const HOT := Color(1.0, 0.3, 0.42)

var hue := 188.0
var ball_look := "classica"  ## the look the player wears (ZIGZAG and TORRE)
var view_rect := Rect2()  ## visible world area, set by Main every frame
var fx: Fx  ## sparks and labels, set by Main

var _hold := 0.0  ## seconds left of the death's freeze (see Feel.HOLD)
## The ball's (or the dino's) squash and stretch: drawing only, the hitbox
## never changes.
var squash := Feel.Squash.new()


func reset(_rules: RunRules) -> void:
	pass


func tick(_delta: float) -> void:
	pass


## Camera centre for a screen of size `view`. After a fall it frames the spot
## where the run was lost.
func camera_target(_view: Vector2, _after_fall: bool) -> Vector2:
	return Vector2.ZERO


## Where the player is, in world space: feedback (sparks, labels) goes there.
func ball_position() -> Vector2:
	return Vector2.ZERO


func start_fall() -> void:
	pass


## Continue after the video: the player is back, alive.
func revive() -> void:
	pass


## Back down: a squash that springs back.
func on_landed() -> void:
	squash.kick(Feel.LAND_SQUASH, Feel.SQUASH_TIME)


## Off the ground: a small stretch.
func on_jumped() -> void:
	squash.kick(Feel.TAKEOFF_STRETCH, Feel.SQUASH_TIME)


## The death holds still for a moment before the fall: a hit, not a jitter.
## Drawing only: the rules stopped at the death.
func holding() -> bool:
	return _hold > 0.0


func _start_hold() -> void:
	_hold = Feel.HOLD


## True while the death holds: the fall waits.
func _tick_hold(delta: float) -> bool:
	if _hold <= 0.0:
		return false
	_hold = maxf(0.0, _hold - delta)
	return true
