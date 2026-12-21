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
var _skip := []  ## _with_mistakes: the trains it lets go by
var _empty := -1  ## _with_mistakes: the train with no odd one it taps on
var _empty_tapped := false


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
	await _test_mistakes_button()
	await _test_review_pages()
	await _test_review_back_and_retry()
	await _test_review_survives_an_ads_change()
	await _test_no_review_in_the_daily()
	await _test_review_texts_fit()
	await _test_double_tap_on_back()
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


# --- the review of the mistakes ---------------------------------------------


## The mistakes _with_mistakes will make in the test behind the screen: the
## first three trains with an odd one go by, and the first with none gets a tap.
func _plan_mistakes(game) -> PackedInt32Array:
	_skip = []
	_empty = -1
	_empty_tapped = false
	for i in game.run.trains.size():
		var t = game.run.trains[i]
		if t.intruder >= 0 and _skip.size() < 3:
			_skip.append(i)
		elif t.intruder < 0 and _empty < 0:
			_empty = i
	var out := PackedInt32Array(_skip + [_empty])
	out.sort()
	return out


## Like _oracle, but makes the mistakes _plan_mistakes chose.
func _with_mistakes(game) -> void:
	var r = game.run
	if game.state != game.State.PLAYING or r.phase != Intruso.Phase.ARRIVE:
		return
	if r.current == _empty:
		if not _empty_tapped and r.in_ring() >= 0:
			_empty_tapped = true
			game._press()
		return
	if r.current in _skip:
		return
	_oracle(game)


## A normal test played to its result with four mistakes; returns them.
func _result_with_mistakes(game) -> PackedInt32Array:
	_intruso(game)
	var expected := _plan_mistakes(game)
	game._press()
	_run(game, _with_mistakes, func() -> bool: return game.state == game.State.OVER)
	return expected


func _test_mistakes_button() -> void:
	_fresh()
	var game = await _game()
	var expected := _result_with_mistakes(game)
	var hud = game.hud
	var test := game.run as Intruso
	_check(test.mistakes() == expected, "the mistakes are the trains let go by and the false alarm (got %s, wanted %s)" % [test.mistakes(), expected])
	_check(hud._mistakes.visible and hud._mistakes.text == tr("MISTAKES_N") % expected.size(), "MISTAKES %d beside RETRY (%s)" % [expected.size(), hud._mistakes.text])
	_check(hud._retry.custom_minimum_size.x == Hud.BUTTON_PAIR_W, "RETRY takes half the row")
	game._state_time = 1.1
	game._on_retry_pressed()
	_run(game, _oracle, func() -> bool: return game.state == game.State.OVER)
	_check(not hud._mistakes.visible and hud._retry.custom_minimum_size.x == Hud.BUTTON_W, "24 of 24 right: no MISTAKES, RETRY alone")
	await _drop(game)


func _test_review_pages() -> void:
	_fresh()
	var game = await _game()
	var expected := _result_with_mistakes(game)
	var hud = game.hud
	var panel = hud.review_panel
	game._on_mistakes_pressed()
	_check(panel.visible and not hud._over.visible and game.state == game.State.OVER, "MISTAKES opens the page over the result")
	# A label translates its text once more on screen: the title must not be a key.
	_check(panel._title.atr(panel._title.text) == tr("REVIEW_TITLE"), "the title reads %s on screen (got %s)" % [tr("REVIEW_TITLE"), panel._title.atr(panel._title.text)])
	var display: Font = UiKit.load_font(UiKit.DISPLAY_FONT)
	for arrow in [panel._prev, panel._next]:
		_check(display.has_char(arrow.text.unicode_at(0)), "the arrow %s is drawn by the font" % arrow.text)
		_check(arrow.get_theme_color("font_disabled_color").a <= 0.35, "a dead arrow is dimmed (alpha %.2f)" % arrow.get_theme_color("font_disabled_color").a)
	for page in expected.size():
		var i: int = expected[page]
		var word: String = "RESULT_NO_INTRUDER" if i == _empty else Intruso.RESULT_WORDS["missed"]
		_check(panel.page == page, "page %d" % (page + 1))
		_check(panel._line.text == tr("REVIEW_TRAIN") % [i + 1, Intruso.TRAINS, tr(word)], "page %d names train %d and what went wrong (%s)" % [page + 1, i + 1, panel._line.text])
		_check(panel._page_label.text == "%d / %d" % [page + 1, expected.size()], "page %d counts (%s)" % [page + 1, panel._page_label.text])
		_check(panel._prev.disabled == (page == 0), "page %d: back arrow %s" % [page + 1, "off" if page == 0 else "on"])
		_check(panel._next.disabled == (page == expected.size() - 1), "page %d: next arrow" % (page + 1))
		if page < expected.size() - 1:
			panel.step(1)
	panel.step(1)
	_check(panel.page == expected.size() - 1, "past the last page it stays on the last")
	panel.step(-1)
	_check(panel.page == expected.size() - 2, "the back arrow goes back one")
	await _drop(game)


func _test_review_back_and_retry() -> void:
	_fresh()
	var game = await _game()
	_result_with_mistakes(game)
	var hud = game.hud
	var panel = hud.review_panel
	var iq: String = hud._final.text
	game._state_time = 1.1
	game._on_mistakes_pressed()
	game._back(true)
	_check(hud._over.visible and not panel.visible and game.state == game.State.OVER, "Back: the result again")
	_check(hud._final.text == iq and hud._mistakes.visible, "as it was")
	_check(game._state_time >= 1.1, "with no new wait")
	game._on_mistakes_pressed()
	game._back(false)
	_check(hud._over.visible and not panel.visible, "Esc does the same")
	var test = game.run
	game._on_retry_pressed()
	_check(game.state == game.State.PLAYING and game.run != test, "RETRY at once starts a new test")
	_run(game, _never, func() -> bool: return game.state == game.State.OVER)
	var count := (game.run as Intruso).mistakes().size()
	_check(count == 20 and hud._mistakes.text == tr("MISTAKES_N") % count, "that test's MISTAKES are its own (%s)" % hud._mistakes.text)
	game._state_time = 1.1
	game._on_mistakes_pressed()
	_check(panel._page_label.text == "1 / %d" % count, "and the page shows them")
	game._back(true)
	game._back(true)
	_check(game.state == game.State.READY, "a second Back leaves the result, as MODES does")
	await _drop(game)


func _test_review_survives_an_ads_change() -> void:
	_fresh()
	var game = await _game()
	_result_with_mistakes(game)
	var hud = game.hud
	game._on_mistakes_pressed()
	game._on_ads_changed()
	game._on_shop_changed()
	_check(hud.review_panel.visible, "an ads or shop change leaves the page open")
	game._back(true)
	_check(hud._mistakes.visible, "MISTAKES is still there")
	_check(hud._mistakes.custom_minimum_size.x == Hud.BUTTON_PAIR_W and hud._retry.custom_minimum_size.x == Hud.BUTTON_PAIR_W, "side by side with RETRY (%.0f, %.0f)" % [hud._mistakes.custom_minimum_size.x, hud._retry.custom_minimum_size.x])
	await _drop(game)


## Today's trains are the same for everyone all day: no review of them, for
## the attempt that counts or for practice.
func _test_no_review_in_the_daily() -> void:
	_fresh()
	var game = await _game()
	_intruso(game)
	game._on_daily_pressed()
	game._press()
	_run(game, _never, func() -> bool: return game.state == game.State.OVER)
	var hud = game.hud
	_check(hud._note.text == tr("DAILY_COUNTED") and not hud._mistakes.visible, "the daily's attempt: no MISTAKES")
	game._on_mistakes_pressed()
	_check(not hud.review_panel.visible, "and no way to the page")
	game._state_time = 1.1
	game._on_retry_pressed()
	_run(game, _never, func() -> bool: return game.state == game.State.OVER)
	_check(hud._note.text == tr("DAILY_PRACTICE") and not hud._mistakes.visible, "practice plays today's trains: no MISTAKES either")
	game._on_mistakes_pressed()
	_check(not hud.review_panel.visible, "and no way to the page")
	await _drop(game)


func _test_review_texts_fit() -> void:
	_fresh()
	var game = await _game()
	_result_with_mistakes(game)
	var hud = game.hud
	var bold: Font = UiKit.load_font(UiKit.BODY_BOLD_FONT)
	var display: Font = UiKit.load_font(UiKit.DISPLAY_FONT)
	for locale in ["en", "it", "es", "pt", "de", "fr"]:
		TranslationServer.set_locale(locale)
		for key in ["MISTAKES_N", "REVIEW_TITLE", "REVIEW_TRAIN"]:
			_check(tr(key) != key, "%s: %s exists" % [locale, key])
		_check(tr(tr("REVIEW_TITLE")) == tr("REVIEW_TITLE"), "%s: the title is no key of its own (%s)" % [locale, tr(tr("REVIEW_TITLE"))])
		hud._mistakes.text = tr("MISTAKES_N") % 24
		hud._retry.text = tr("RETRY")
		var row: float = hud._mistakes.get_combined_minimum_size().x + 20.0 + hud._retry.get_combined_minimum_size().x
		_check(row <= 680.0, "%s: MISTAKES 24 and RETRY fit one row (%.0f of 680)" % [locale, row])
		var widest := 0.0
		for key in Intruso.RESULT_WORDS.values():
			widest = maxf(widest, bold.get_string_size(tr("REVIEW_TRAIN") % [24, 24, tr(key)], HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x)
		_check(widest <= 680.0, "%s: the train line fits (%.0f of 680)" % [locale, widest])
		var title := display.get_string_size(tr("REVIEW_TITLE"), HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x
		_check(title <= 680.0, "%s: the title fits (%.0f of 680)" % [locale, title])
	TranslationServer.set_locale("en")
	await _drop(game)


## BACK sits where MODES is: a second tap on that spot right after closing the
## page must not leave the result (and bring the ad between tests).
func _test_double_tap_on_back() -> void:
	_fresh()
	var game = await _game()
	_result_with_mistakes(game)
	var hud = game.hud
	game._state_time = 5.0
	game._on_mistakes_pressed()
	hud.review_panel.closed.emit()  # BACK on the page
	hud.menu_pressed.emit()  # the same spot, a moment later: MODES
	_check(game.state == game.State.OVER and hud._over.visible, "a double tap on BACK stays on the result")
	game._state_time += 0.4
	hud.menu_pressed.emit()
	_check(game.state == game.State.READY, "MODES works once the moment has passed")
	# The next result does not inherit the wait.
	_result_with_mistakes(game)
	game._state_time = 1.1
	hud.menu_pressed.emit()
	_check(game.state == game.State.READY, "on the next result MODES works as usual")
	await _drop(game)
