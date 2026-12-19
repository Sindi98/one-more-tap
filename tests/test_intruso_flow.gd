extends SceneTree
## Headless tests of INTRUSO inside the whole game (scenes/main.tscn): picking
## it, playing a test to the end, the HUD during it. The game is driven by
## calling its own handlers, frame by frame. user://save.cfg is put aside and
## restored, so a developer's save survives. Run from the project folder:
##   godot --headless --path . --script res://tests/test_intruso_flow.gd
## Exit code 0 = all passed.

const SAVE := "user://save.cfg"
const DT := 1.0 / 60.0
const MAX_FRAMES := 60 * 400

var _fails := 0
var _saved: PackedByteArray
var _had_save := false


func _initialize() -> void:
	await process_frame
	_put_save_aside()
	await _test_plays_to_the_end()
	_restore_save()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


func _put_save_aside() -> void:
	_had_save = FileAccess.file_exists(SAVE)
	if _had_save:
		_saved = FileAccess.get_file_as_bytes(SAVE)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


func _restore_save() -> void:
	if _had_save:
		var f := FileAccess.open(SAVE, FileAccess.WRITE)
		f.store_buffer(_saved)
		f.close()
	elif FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


func _game() -> Node:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	return game


func _drop(game) -> void:
	game.queue_free()
	await process_frame


## Taps when the intruder is in the ring.
func _oracle(game) -> void:
	var r = game.run
	if game.state == game.State.PLAYING and r.phase == Intruso.Phase.ARRIVE:
		if r.train().intruder >= 0 and r.in_ring() == r.train().intruder:
			game._press()


## Runs the game until `done` says so, calling `bot` before every frame.
func _run(game, bot: Callable, done: Callable) -> int:
	var frames := 0
	while not done.call() and frames < MAX_FRAMES:
		bot.call(game)
		game._process(DT)
		frames += 1
	return frames


func _test_plays_to_the_end() -> void:
	var game = await _game()
	game._on_mode_pressed("intruso")
	_check(game.mode == "intruso" and game.run is Intruso, "INTRUSO picked: an Intruso test behind the start screen")
	_check(game.views["intruso"].visible and not game.views["zigzag"].visible, "its view shows")
	game._press()
	_check(game.state == game.State.PLAYING, "a tap starts the test")
	_check(game.hud._score.text == "1/24", "the top shows the first train (got %s)" % game.hud._score.text)
	_check(game.hud._best.text == "", "no record line during a test")
	var max_shake := [0.0]
	var watch := func(g) -> void:
		_oracle(g)
		max_shake[0] = maxf(max_shake[0], g._shake)
	_run(game, watch, func() -> bool: return game.run.current >= 1)
	_check(game.hud._score.text == "2/24", "second train: 2/24 (got %s)" % game.hud._score.text)
	_run(game, watch, func() -> bool: return game.state == game.State.OVER)
	_check(game.state == game.State.OVER, "the test ends in the result")
	_check((game.run as Intruso).correct == 24, "the oracle got all 24")
	_check(max_shake[0] == 0.0, "no fall and no shake: the end of a test is not a death")
	_check(game.hud._score.text == "24/24", "the last train was 24/24")
	await _drop(game)
