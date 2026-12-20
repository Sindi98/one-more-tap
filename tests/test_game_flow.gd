extends SceneTree
## Headless tests of the whole game (scenes/main.tscn) outside INTRUSO: the
## Android Back button. The game is driven by calling its own handlers, frame
## by frame. The save files are put aside and restored, so a developer's save
## survives. Run from the project folder:
##   godot --headless --path . --script res://tests/test_game_flow.gd
## Exit code 0 = all passed.

const SAVE := "user://save.cfg"
const SAVE_FILES := ["user://save.cfg", "user://save.cfg.bak", "user://save.cfg.tmp", "user://save.broken.cfg"]
const DT := 1.0 / 60.0
const MAX_FRAMES := 60 * 120

var _fails := 0
var _aside := {}  ## path -> bytes of the developer's files


func _initialize() -> void:
	await process_frame
	_put_saves_aside()
	_test_back_does_not_quit_the_app()
	await _test_back_on_the_start_screen()
	await _test_back_pauses_then_leaves_a_run()
	await _test_back_from_the_game_over()
	await _test_back_from_the_intruso_result()
	await _test_back_closes_the_shop()
	await _test_back_leaves_air_hockey()
	_test_back_in_a_hockey_match_asks_twice()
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


func _game() -> Node:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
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


## Android Back, as the system sends it.
func _back(game) -> void:
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)


## Esc on a desktop or in a browser.
func _esc(game) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	game._unhandled_input(ev)


## The quits the game asks for, counted instead of done.
func _count_quits(game) -> Array:
	for c in game.quit_asked.get_connections():
		game.quit_asked.disconnect(c["callable"])
	var quits := [0]
	game.quit_asked.connect(func() -> void: quits[0] += 1)
	return quits


## With the default, Back closes the app at once from any screen.
func _test_back_does_not_quit_the_app() -> void:
	_check(
		ProjectSettings.get_setting("application/config/quit_on_go_back", true) == false,
		"Back does not close the app by itself (application/config/quit_on_go_back)"
	)


func _test_back_on_the_start_screen() -> void:
	var game = await _game()
	var quits := _count_quits(game)
	_esc(game)
	_check(quits[0] == 0 and game.state == game.State.READY, "Esc on the start screen does nothing")
	_back(game)
	_check(quits[0] == 1, "Back on the start screen closes the game, as on any Android app")
	await _drop(game)


func _test_back_pauses_then_leaves_a_run() -> void:
	var game = await _game()
	var quits := _count_quits(game)
	game._press()
	var run = game.run
	_check(game.state == game.State.PLAYING, "a tap starts a run")
	_back(game)
	_check(game.state == game.State.PAUSED and game.run == run, "Back in a run pauses it")
	_check(game.hud._pause.visible, "the pause screen shows")
	_back(game)
	_check(game.state == game.State.READY, "Back again leaves the run for the start screen")
	_check(game.run != run and not game.run.started, "a fresh run waits behind it")
	_check(quits[0] == 0, "the game stays open")
	game._press()
	_esc(game)
	_check(game.state == game.State.PAUSED, "Esc pauses too")
	await _drop(game)


func _test_back_from_the_game_over() -> void:
	var game = await _game()
	var quits := _count_quits(game)
	game._press()
	_run(game, _never, func() -> bool: return game.state == game.State.OVER)
	_check(game.state == game.State.OVER, "a run without taps ends in the game over")
	game._state_time = 0.0
	_back(game)
	_check(game.state == game.State.OVER, "Back right after the fall waits, like MODES")
	game._state_time = 1.0
	_back(game)
	_check(game.state == game.State.READY, "then goes back to the start screen")
	_check(quits[0] == 0, "the game stays open")
	await _drop(game)


func _test_back_from_the_intruso_result() -> void:
	var game = await _game()
	game._on_mode_pressed("intruso")
	game._press()
	_back(game)
	_check(game.state == game.State.PAUSED, "Back in the test pauses it")
	game._process(DT)
	_check(game.views["intruso"].paused, "the wagons hide")
	game._press()
	game.run.current = Intruso.TRAINS - 1
	_run(game, _never, func() -> bool: return game.state == game.State.OVER)
	game._state_time = 0.5
	_back(game)
	_check(game.state == game.State.OVER, "Back on the IQ result waits like RETRY and MODES")
	game._state_time = 1.1
	_back(game)
	_check(game.state == game.State.READY and game.mode == "intruso", "then goes back to INTRUSO's start screen")
	await _drop(game)


func _test_back_closes_the_shop() -> void:
	var game = await _game()
	var quits := _count_quits(game)
	game._on_shop_pressed()
	_check(game.state == game.State.SHOP, "the shop opens")
	_back(game)
	_check(game.state == game.State.READY, "Back closes it")
	_check(quits[0] == 0, "the game stays open")
	await _drop(game)


func _test_back_leaves_air_hockey() -> void:
	var game = await _game()
	var quits := _count_quits(game)
	if not game.hockey.available():
		print("skip AIR HOCKEY Back: no network here")
		await _drop(game)
		return
	game._on_hockey_pressed()
	_check(game.state == game.State.HOCKEY, "AIR HOCKEY opens")
	_back(game)
	_check(game.state == game.State.READY, "Back on its lobbies goes to the start screen")
	_check(quits[0] == 0, "the game stays open")
	await _drop(game)


## In a match, ESCI asks once more: Back does the same.
func _test_back_in_a_hockey_match_asks_twice() -> void:
	var panel := LobbyPanel.new()
	root.add_child(panel)
	var left := [0]
	panel.leave_pressed.connect(func() -> void: left[0] += 1)
	panel.show_play()
	panel.go_back()
	_check(left[0] == 0 and panel.exit.text == tr("LEAVE_SURE"), "the first Back in a match asks to confirm")
	panel.go_back()
	_check(left[0] == 1, "the second leaves the match")
	panel.queue_free()
