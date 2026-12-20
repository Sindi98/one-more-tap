extends SceneTree
## Headless tests of the game feel in the whole game (scenes/main.tscn): the
## fall, streaks, landings, the pause button and the countdown, the end of a
## run (specs/2026-12-20-feel-design.md). The game is driven by calling its own
## handlers, frame by frame. The save files are put aside and restored, so a
## developer's save survives. Run from the project folder:
##   godot --headless --path . --script res://tests/test_feel_flow.gd
## Exit code 0 = all passed.

const SAVE_FILES := ["user://save.cfg", "user://save.cfg.bak", "user://save.cfg.tmp", "user://save.cfg.bak.tmp", "user://save.broken.cfg"]
const DT := 1.0 / 60.0
const MAX_FRAMES := 60 * 120
const ARCADE := ["zigzag", "tower", "runner"]

var _fails := 0
var _aside := {}  ## path -> bytes of the developer's files


func _initialize() -> void:
	await process_frame
	_put_saves_aside()
	for m in ARCADE:
		await _test_death_holds_then_falls(m)
		await _test_death_shake_is_smooth(m)
		await _test_taps_during_the_hold_do_nothing(m)
	await _test_intruso_never_shakes()
	for m in ["zigzag", "tower"]:
		await _test_streak_grows(m)
		await _test_words_show_once(m)
	await _test_landing_squashes("tower")
	await _test_landing_squashes("runner")
	await _test_turn_squashes()
	_restore_saves()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


func _remove_saves() -> void:
	for path in SAVE_FILES:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _put_saves_aside() -> void:
	for path in SAVE_FILES:
		if FileAccess.file_exists(path):
			_aside[path] = FileAccess.get_file_as_bytes(path)
	_remove_saves()


func _restore_saves() -> void:
	_remove_saves()
	for path in _aside:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_buffer(_aside[path])
		f.close()


## The game on `mode`'s start screen. DINO is opened as if it had been played.
func _game(mode := "zigzag") -> Node:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.streak.unlocked = true
	if game.mode != mode:
		game._on_mode_pressed(mode)
	return game


func _drop(game) -> void:
	game.queue_free()
	await process_frame


## Runs the game until `done` says so, calling `bot` before every frame.
func _run(game, bot: Callable, done: Callable) -> int:
	var frames := 0
	while not done.call() and frames < MAX_FRAMES:
		bot.call(game)
		game._process(DT)
		frames += 1
	return frames


func _never(_game) -> void:
	pass


## A run without taps, up to its death.
func _to_death(game) -> void:
	game._press()
	_run(game, _never, func() -> bool: return game.state == game.State.DYING)


# --- the fall ------------------------------------------------------------------


func _test_death_holds_then_falls(mode: String) -> void:
	var game = await _game(mode)
	_to_death(game)
	var view = game.views[mode]
	_check(game.state == game.State.DYING, "%s: a run without taps dies" % mode)
	_check(view.holding(), "%s: the fall holds still at first" % mode)
	var held := _run(game, _never, func() -> bool: return not view.holding())
	_check(held >= 4 and held <= 6, "%s: for about %.2f s (%d frames)" % [mode, Feel.HOLD, held])
	var more := _run(game, _never, func() -> bool: return game.state == game.State.OVER)
	var expected := ceili(game.DEATH_PAUSE / DT)
	_check(absi(held + more - expected) <= 1, "%s: the game over comes when it did before (%d frames, expected %d)" % [mode, held + more, expected])
	await _drop(game)


func _test_death_shake_is_smooth(mode: String) -> void:
	var game = await _game(mode)
	_to_death(game)
	_check(game.trauma.value >= Feel.DEATH_TRAUMA - 0.05, "%s: a death shakes (%.2f)" % [mode, game.trauma.value])
	var u: float = game.run.unit
	var speed := Vector2(Feel.AMPLITUDE.x * 1.7, Feel.AMPLITUDE.y * 2.3) * Feel.SPEED
	var bound := speed.length() * u * DT * 1.01
	var last: Vector2 = game.camera.offset
	var jumps := 0
	for i in 60:
		game._process(DT)
		var now: Vector2 = game.camera.offset
		if now.distance_to(last) > bound + 0.01:
			jumps += 1
		last = now
	_check(jumps == 0, "%s: the shake never jumps (%d jumps over %.1f px)" % [mode, jumps, bound])
	_check(game.camera.offset == Vector2.ZERO, "%s: and it is over after a second" % mode)
	await _drop(game)


func _test_taps_during_the_hold_do_nothing(mode: String) -> void:
	var game = await _game(mode)
	_to_death(game)
	var run = game.run
	var view = game.views[mode]
	while view.holding():
		game._press()
		_check(game.state == game.State.DYING and game.run == run, "%s: a tap during the hold changes nothing" % mode)
		game._process(DT)
	await _drop(game)


## The end of a test is not a death: no shake.
func _test_intruso_never_shakes() -> void:
	var game = await _game("intruso")
	game._press()
	game.run.current = Intruso.TRAINS - 1
	var most := [0.0]
	_run(game, func(g) -> void: most[0] = maxf(most[0], g.trauma.value), func() -> bool: return game.state == game.State.OVER)
	_check(most[0] == 0.0 and game.camera.offset == Vector2.ZERO, "INTRUSO's end does not shake")
	await _drop(game)


# --- streaks -------------------------------------------------------------------


## Sparks added by one PERFECT at `combo`.
func _sparks(game, combo: int) -> int:
	var before: int = game.fx._particles.size()
	game._reward(true, combo, Callable())
	return game.fx._particles.size() - before


func _test_streak_grows(mode: String) -> void:
	var game = await _game(mode)
	game._press()
	_check(_sparks(game, 2) == 16, "%s: x2 gives 16 sparks" % mode)
	_check(_sparks(game, 10) == 32, "%s: x10 gives 32 sparks" % mode)
	var rings: int = game.fx._rings.size()
	game.trauma.value = 0.0
	game._reward(true, 5, Callable())
	_check(game.fx._rings.size() == rings + 1, "%s: x5 sends a ring" % mode)
	_check(game.trauma.value >= Feel.STEP_TRAUMA - 0.001, "%s: and a nudge" % mode)
	_check(game.views[mode]._flash > 0.0, "%s: and flashes the edge reached" % mode)
	game._reward(true, 6, Callable())
	_check(game.fx._rings.size() == rings + 1, "%s: x6 sends no ring" % mode)
	await _drop(game)


## "PERFECT x3" showed twice at once, under the score and by the ball. The
## words stay in the HUD; by the ball, the points it gave.
func _test_words_show_once(mode: String) -> void:
	var game = await _game(mode)
	game._press()
	game.run.score += 2
	game._reward(true, 3, Callable())
	var last: Dictionary = game.fx._floaters[game.fx._floaters.size() - 1]
	_check(last["text"] == "+2", "%s: by the ball, the points (got %s)" % [mode, last["text"]])
	_check(tr("PERFECT") in game.hud._combo.text, "%s: the words in the HUD" % mode)
	await _drop(game)


# --- landings and turns --------------------------------------------------------


func _playing(sfx, stream) -> bool:
	for p in sfx._players:
		if p.stream == stream and p.playing:
			return true
	return false


func _test_landing_squashes(mode: String) -> void:
	var game = await _game(mode)
	game._press()
	var view = game.views[mode]
	var landed := [false]
	game.run.landed.connect(func(_c = null) -> void: landed[0] = true)
	game.run.tap()  # a jump right away: TORRE's first hole is far, DINO's road is clear
	_run(game, _never, func() -> bool: return landed[0] or game.state != game.State.PLAYING)
	_check(landed[0] and game.state == game.State.PLAYING, "%s: the jump lands" % mode)
	_check(view.squash.busy() and view.squash.scale().y < 1.0, "%s: squashed on landing" % mode)
	_check(_playing(game.sfx, game.sfx._thud), "%s: with a soft thud" % mode)
	_check(game.trauma.value == 0.0, "%s: and no shake" % mode)
	for i in 8:
		game._process(DT)
	_check(view.squash.scale() == Vector2.ONE, "%s: round again a moment later" % mode)
	await _drop(game)


func _test_turn_squashes() -> void:
	var game = await _game("zigzag")
	game._press()
	var view = game.views["zigzag"]
	game.run.tap()
	_check(view.squash.busy(), "zigzag: a turn squashes the ball")
	_check(game.trauma.value == 0.0, "zigzag: and does not shake")
	await _drop(game)
