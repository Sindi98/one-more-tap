extends SceneTree
## Headless tests of INTRUSO inside the whole game (scenes/main.tscn): picking
## it, playing a test to the end, the HUD during it. The game is driven by
## calling its own handlers, frame by frame. user://save.cfg, its copy and its
## temporary file are put aside and restored, so a developer's save survives. Run from the project folder:
##   godot --headless --path . --script res://tests/test_intruso_flow.gd
## Exit code 0 = all passed.

const SAVE := "user://save.cfg"
const SAVE_FILES := ["user://save.cfg", "user://save.cfg.bak", "user://save.cfg.tmp", "user://save.cfg.bak.tmp", "user://save.broken.cfg"]
const DT := 1.0 / 60.0
const MAX_FRAMES := 60 * 400

var _fails := 0
var _aside := {}  ## path -> bytes of the developer's files


func _initialize() -> void:
	await process_frame
	_put_save_aside()
	await _test_fresh_install()
	await _test_plays_to_the_end()
	await _test_result_is_not_thrown_away()
	await _test_record_and_clamp()
	await _test_resume_tap_is_not_an_answer()
	await _test_daily_first_attempt_counts()
	await _test_daily_attempt_survives_restart()
	await _test_share_texts()
	_restore_save()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


## A first launch: no save at all.
func _fresh() -> void:
	for path in SAVE_FILES:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _put_save_aside() -> void:
	for path in SAVE_FILES:
		if FileAccess.file_exists(path):
			_aside[path] = FileAccess.get_file_as_bytes(path)
	_fresh()


func _restore_save() -> void:
	_fresh()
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
		max_shake[0] = maxf(max_shake[0], g.trauma.value)
	_run(game, watch, func() -> bool: return game.run.current >= 1)
	_check(game.hud._score.text == "2/24", "second train: 2/24 (got %s)" % game.hud._score.text)
	_run(game, watch, func() -> bool: return game.state == game.State.OVER)
	_check(game.state == game.State.OVER, "the test ends in the result")
	_check((game.run as Intruso).correct == 24, "the oracle got all 24")
	_check(max_shake[0] == 0.0, "no fall and no shake: the end of a test is not a death")
	_check(game.hud._score.text == "24/24", "the last train was 24/24")
	await _drop(game)


## A first launch straight into INTRUSO: no save yet, the mode remembered.
func _test_fresh_install() -> void:
	_check(not FileAccess.file_exists(SAVE), "no save to start with")
	var game = await _game()
	game._on_mode_pressed("intruso")  # saves the mode
	await _drop(game)
	game = await _game()
	_check(game.state == game.State.READY and game.mode == "intruso", "reopens on INTRUSO")
	_check(game.hud._start_best.text == tr("FIRST_IQ"), "invites to find out the IQ (got %s)" % game.hud._start_best.text)
	await _drop(game)


## The tap that answered train 24, and any tap after it, must not throw the
## result away and start another test.
func _test_result_is_not_thrown_away() -> void:
	var game = await _game()
	if game.mode != "intruso":
		game._on_mode_pressed("intruso")
	game._press()
	var test = game.run
	var lives: int = game.lives.count
	_run(game, _oracle, func() -> bool: return game.state == game.State.DYING)
	var frames := 0
	while frames < 60 * 4:  # the end pause and 3 s of the result, tapping every frame
		game._press()
		game._process(DT)
		frames += 1
	_check(game.state == game.State.OVER and game.run == test, "taps on the result do not start a new test")
	_check(game.lives.count == lives, "and spend no life")
	_check(game.hud._final.text == "145", "the IQ is on screen (got %s)" % game.hud._final.text)
	_check(game.hud._iq_bar.visible and game.hud._disclaimer.visible, "the IQ bar and the disclaimer show")
	_check(not game.hud._continue.visible and not game.hud._tap_hint.visible, "no CONTINUE, no 'or tap the screen'")
	_check(game.hud._reason.text == tr("IQ_TITLE"), "the title is the IQ, not a reason for a fall")
	game._state_time = 0.5
	game._on_retry_pressed()
	_check(game.state == game.State.OVER, "RETRY waits a moment")
	game._state_time = 1.1
	game._on_retry_pressed()
	_check(game.state == game.State.PLAYING and game.run != test, "then starts a new test")
	await _drop(game)


func _test_record_and_clamp() -> void:
	var game = await _game()
	_check(game.best["intruso"] == 145, "the best IQ is kept (got %d)" % game.best["intruso"])
	await _drop(game)
	var cfg := ConfigFile.new()
	cfg.load(SAVE)
	_check(int(cfg.get_value("score", "best_intruso", 0)) == 145, "saved as best_intruso")
	cfg.set_value("score", "best_intruso", 400)
	cfg.save(SAVE)
	game = await _game()
	_check(game.best["intruso"] == 0, "an IQ out of 70-145 in the save is dropped")
	await _drop(game)


func _intruso(game) -> void:
	if game.mode != "intruso":
		game._on_mode_pressed("intruso")


func _never(_game) -> void:
	pass


## The tap that resumes from a pause is not an answer.
func _test_resume_tap_is_not_an_answer() -> void:
	var game = await _game()
	_intruso(game)
	game._press()
	var judged := []
	game.run.judged.connect(func(i: int, _r: String, _ok: bool) -> void: judged.append(i))
	_run(game, _never, func() -> bool: return game.run.in_ring() >= 1)
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._process(DT)
	_check(game.state == game.State.PAUSED and game.views["intruso"].paused, "paused, the wagons hidden")
	game._press()
	_check(game.state == game.State.COUNTDOWN, "the tap starts the 3-2-1")
	_run(game, func(g) -> void: g._press(), func() -> bool: return game.state == game.State.PLAYING)
	_check(game.state == game.State.PLAYING, "then the test resumes")
	game._process(DT)
	_check(not game.views["intruso"].paused, "the wagons show again")
	_check(judged.is_empty() and game.run.train().result == "", "the resuming tap, and the taps in the 3-2-1, answered nothing")
	await _drop(game)


func _trains(run) -> Array:
	var out := []
	for t in run.trains:
		var w := []
		for x in t.wagons:
			w.append([x.shape, x.dir, x.dots, x.filled])
		out.append([t.intruder, w])
	return out


## Today's INTRUSO counts once: the first attempt is today's IQ (and may be a
## record), a retry plays the same 24 trains as practice and records nothing.
func _test_daily_first_attempt_counts() -> void:
	_fresh()
	var game = await _game()
	_intruso(game)
	game._on_daily_pressed()
	_check(game.daily_on and game.hud._start_rules.text == tr("DAILY_ON_INTRUSO"), "the daily notice for INTRUSO")
	var today := _trains(game.run)
	game._press()
	_run(game, _oracle, func() -> bool: return game.state == game.State.OVER)
	_check(game.hud._note.visible and game.hud._note.text == tr("DAILY_COUNTED"), "the first attempt counts")
	_check(game.daily.best_of("intruso") == 145, "today's IQ is 145")
	_check(game.best["intruso"] == 145, "and it is the best IQ too")
	game._state_time = 1.1
	game._on_retry_pressed()
	_check(_trains(game.run) == today, "a retry plays the same 24 trains")
	_run(game, _never, func() -> bool: return game.state == game.State.OVER)
	_check(game.hud._note.text == tr("DAILY_PRACTICE"), "a retry is practice")
	_check(game.daily.best_of("intruso") == 145 and game.best["intruso"] == 145, "and records nothing")
	game._state_time = 1.1
	game._on_menu_pressed()
	_check(game.hud._start_best.text == tr("DAILY_DONE_IQ") % 145, "the start screen keeps today's IQ, and that retries don't count")
	await _drop(game)


## The app killed in the middle of today's test: the attempt is used anyway,
## or the answers seen so far would make a free second first attempt.
func _test_daily_attempt_survives_restart() -> void:
	_fresh()
	var game = await _game()
	_intruso(game)
	game._on_daily_pressed()
	game._press()
	_run(game, _oracle, func() -> bool: return game.run.current >= 3)
	await _drop(game)  # killed: no result, no save at the end
	game = await _game()
	_check(game.daily.attempted_today("intruso"), "today's attempt is used")
	_intruso(game)
	if not game.daily_on:
		game._on_daily_pressed()
	_check(game.hud._start_rules.text == tr("DAILY_USED"), "the start screen says so")
	_check(game.hud._start_best.text == tr("DAILY_USED"), "and keeps saying it once the notice is gone")
	game._press()
	_run(game, _oracle, func() -> bool: return game.state == game.State.OVER)
	_check(game.hud._note.text == tr("DAILY_PRACTICE"), "the next one is practice")
	_check(game.daily.best_of("intruso") == 0 and game.best["intruso"] == 0, "and records nothing")
	await _drop(game)


func _test_share_texts() -> void:
	_fresh()
	var game = await _game()
	_intruso(game)
	game._press()
	_run(game, _oracle, func() -> bool: return game.state == game.State.OVER)
	var text: String = game._share_text()
	_check("145" in text and Social.SITE_URL in text, "the text has the IQ and the link (%s)" % text)
	_check(text == tr("SHARE_TEXT_INTRUSO") % [145, Social.SITE_URL], "INTRUSO's own wording")
	var strip := RiddleStrip.new()
	strip.set_train(game.run.card, Color.WHITE)
	_check(strip.count == game.run.card.wagons.size(), "the riddle shows every wagon of the card train")
	_check(strip.custom_minimum_size.x <= 720.0, "and fits the card (%.0f of 720)" % strip.custom_minimum_size.x)
	strip.free()
	# today's attempt shares as the daily challenge; a retry as a plain test
	game._state_time = 1.1
	game._on_menu_pressed()
	game._on_daily_pressed()
	game._press()
	_run(game, _oracle, func() -> bool: return game.state == game.State.OVER)
	_check("#" in game._share_text(), "the attempt that counts shares as the daily challenge")
	game._state_time = 1.1
	game._on_retry_pressed()
	_run(game, _never, func() -> bool: return game.state == game.State.OVER)
	_check(game._share_text() == tr("SHARE_TEXT_INTRUSO") % [70, Social.SITE_URL], "a practice run shares as a plain test")
	await _drop(game)
