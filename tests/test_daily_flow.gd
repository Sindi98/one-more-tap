extends SceneTree
## Headless tests of the daily challenge in the whole game (scenes/main.tscn):
## a day played, the dot on DAILY, midnight, the days in a row on the start
## screen and the daily game over, the milestones and the share text. The game
## is driven by calling its own handlers, frame by frame; `day_shift` moves
## the date. The save files are put aside and restored, so a developer's save
## survives. Run from the project folder:
##   godot --headless --path . --script res://tests/test_daily_flow.gd
## Exit code 0 = all passed.

const SAVE := "user://save.cfg"
const SAVE_FILES := ["user://save.cfg", "user://save.cfg.bak", "user://save.cfg.tmp", "user://save.cfg.bak.tmp", "user://save.broken.cfg"]
const DT := 1.0 / 60.0
const MAX_FRAMES := 60 * 120

var _fails := 0
var _aside := {}  ## path -> bytes of the developer's files


func _initialize() -> void:
	await process_frame
	_put_saves_aside()
	await _test_dot_on_a_fresh_save()
	await _test_a_zero_point_run_counts()
	await _test_end_and_back_count()
	await _test_intruso_counts_at_start()
	await _test_random_run_does_not_count()
	await _test_run_across_midnight()
	await _test_new_day_brings_the_dot_back()
	await _test_midnight_everywhere()
	await _test_dot_on_an_old_save()
	await _test_dot_is_dark_on_the_filled_button()
	await _test_count_on_the_start_line()
	await _test_intruso_start_lines()
	await _test_start_lines_fit()
	await _test_countdown_texts()
	await _test_line_on_the_daily_game_over()
	await _test_line_above_the_buttons()
	await _test_line_after_midnight()
	await _test_daily_line_fits()
	await _test_milestone_on_the_game_over()
	await _test_milestone_with_intruso()
	await _test_milestone_after_end()
	await _test_no_milestone_at_4()
	await _test_share_with_the_streak()
	await _test_start_line_after_midnight_away()
	await _test_start_line_after_a_refill()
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


## A fresh game with the daily challenge on, in `mode`.
func _daily_game(mode := "zigzag") -> Node:
	var game = await _game()
	if game.mode != mode:
		game._on_mode_pressed(mode)
	if not game.daily_on:
		game._on_daily_pressed()
	return game


## Starts a run and lets it fall without a tap.
func _lose_a_run(game) -> void:
	game._press()
	_run(game, _never, func() -> bool: return game.state == game.State.DYING)


func _dot(game) -> bool:
	return game.hud._daily_dot.visible


# --- a day played, and the dot ----------------------------------------------------------


func _test_dot_on_a_fresh_save() -> void:
	_remove_saves()
	var game = await _game()
	_check(_dot(game), "a fresh save shows the dot on DAILY")
	await _drop(game)


## Even a run that scores nothing has been played.
func _test_a_zero_point_run_counts() -> void:
	_remove_saves()
	var game = await _daily_game()
	_lose_a_run(game)
	_check(game.state == game.State.DYING and game.run.score == 0, "the run falls at once, at 0 points (%d)" % game.run.score)
	_check(game.daily.played_today() and game.daily.streak == 1, "a daily run that ends counts as played (streak %d)" % game.daily.streak)
	_check(not _dot(game), "and the dot goes")
	await _drop(game)
	game = await _game()
	_check(not _dot(game), "it stays gone after a relaunch")
	await _drop(game)


## END on the pause screen, or Back twice, end a run too.
func _test_end_and_back_count() -> void:
	_remove_saves()
	var game = await _daily_game()
	game._press()
	game._pause()
	game._on_end_pressed()
	_check(game.state == game.State.READY, "END leaves the run")
	_check(game.daily.played_today() and not _dot(game), "a daily run left with END counts")
	await _drop(game)
	_remove_saves()
	game = await _daily_game()
	game._press()
	game._back(true)
	game._back(true)
	_check(game.state == game.State.READY, "Back twice leaves the run")
	_check(game.daily.played_today() and not _dot(game), "a daily run left with Back counts")
	await _drop(game)


## INTRUSO's daily attempt is used as soon as it starts: so is the day.
func _test_intruso_counts_at_start() -> void:
	_remove_saves()
	var game = await _daily_game("intruso")
	game._press()
	_check(game.state == game.State.PLAYING, "today's test starts")
	_check(game.daily.played_today() and not _dot(game), "the day counts as soon as the attempt starts")
	await _drop(game)


func _test_random_run_does_not_count() -> void:
	_remove_saves()
	var game = await _game()
	_lose_a_run(game)
	_check(not game.daily.played_today() and game.daily.streak == 0, "a random run is not a daily")
	_check(_dot(game), "the dot stays")
	await _drop(game)


# --- midnight ----------------------------------------------------------------------------


## Started before midnight, lost after it: it counts for the day it started.
func _test_run_across_midnight() -> void:
	_remove_saves()
	var game = await _daily_game()
	var started: int = game.daily.day
	game._press()
	game.day_shift = 1
	game._check_day(1.0)
	_check(game.daily.day == started + 1, "midnight comes during the run")
	_run(game, _never, func() -> bool: return game.state == game.State.DYING)
	_check(game.daily.played_day == started and game.daily.streak == 1, "the run counts for the day it started")
	_check(not game.daily.played_today() and _dot(game), "and today's challenge is still waiting")
	await _drop(game)


func _test_new_day_brings_the_dot_back() -> void:
	_remove_saves()
	var game = await _daily_game()
	_lose_a_run(game)
	var played: int = game.daily.day
	game._set_mode(game.mode)
	_check(not _dot(game), "played today: no dot")
	game.day_shift = 1
	game._check_day(1.0)
	_check(_dot(game), "a new day brings the dot back")
	_check(game.hud._daily_button.text == tr("DAILY_NUMBER") % Daily.number(played + 1), "with the next number (%s)" % game.hud._daily_button.text)
	_check(game.daily.best_of(game.mode) == 0, "and no best yet")
	_check(game._run_day == game.daily.day, "and today's track behind the start screen")
	await _drop(game)


## The day also moves on in AIR HOCKEY and in the shop, and the next daily plays
## the day it starts on.
func _test_midnight_everywhere() -> void:
	_remove_saves()
	var game = await _game()
	var today: int = game.daily.day
	game._on_hockey_pressed()
	_check(game.state == game.State.HOCKEY, "in AIR HOCKEY")
	game.day_shift = 1
	game._process(1.1)
	_check(game.daily.day == today + 1, "midnight in AIR HOCKEY moves the day on (%d)" % (game.daily.day - today))
	game._on_hockey_closed()
	game._on_daily_pressed()
	game._on_shop_pressed()
	_check(game.state == game.State.SHOP, "in the shop")
	game.day_shift = 2
	game._process(1.1)
	game._on_shop_closed()
	game._press()
	_check(game.daily.day == today + 2 and game._run_day == game.daily.day, "after the shop, the daily plays today's track (%d, %d)" % [game._run_day - today, game.daily.day - today])
	await _drop(game)


# --- old saves and the look of the dot --------------------------------------------------


func _test_dot_on_an_old_save() -> void:
	_remove_saves()
	var cfg := ConfigFile.new()
	cfg.set_value("daily", "day", Daily.day_number(Time.get_date_dict_from_system()))
	cfg.set_value("daily", "best_zigzag", 12)
	cfg.set_value("meta", "version", SaveFile.VERSION)
	cfg.save(SAVE)
	var game = await _game()
	_check(not _dot(game), "a save from before with a best today has played today")
	await _drop(game)


## Filled with the theme colour while DAILY is on, the button needs a dark dot.
func _test_dot_is_dark_on_the_filled_button() -> void:
	_remove_saves()
	var game = await _game()
	_check(game.hud._daily_dot_style.bg_color == game.hud._neon, "outlined DAILY: a theme-colour dot")
	game._on_daily_pressed()
	_check(game.hud._daily_dot_style.bg_color == UiKit.SHADE, "filled DAILY: a dark dot")
	await _drop(game)


# --- the count on the start screen ------------------------------------------------------


func _start_line(game) -> String:
	return game.hud._start_best.text


## The days in a row, `days`, with today played (or not) as `played_today`.
func _set_streak(game, days: int, played_today := true) -> void:
	game.daily.streak = days
	game.daily.played_day = game.daily.day if played_today else game.daily.day - 1
	game._set_mode(game.mode)


func _test_count_on_the_start_line() -> void:
	_remove_saves()
	var game = await _daily_game()
	_set_streak(game, 1)
	_check(_start_line(game).find(" · ") < 0, "one day: no count on the start line (%s)" % _start_line(game))
	_set_streak(game, 4)
	_check(_start_line(game).ends_with(" · " + tr("STREAK_DAYS") % 4), "four days in a row on the start line (%s)" % _start_line(game))
	_set_streak(game, 4, false)
	_check(_start_line(game).ends_with(" · " + tr("STREAK_DAYS") % 4), "still four the day after, until it is kept or lost")
	game._on_daily_pressed()
	_check(_start_line(game).find(" · ") < 0, "random tracks: no count (%s)" % _start_line(game))
	await _drop(game)


func _test_intruso_start_lines() -> void:
	_remove_saves()
	var game = await _daily_game("intruso")
	_set_streak(game, 4, false)
	_check(_start_line(game) == tr("FIRST_IQ") + " · " + tr("STREAK_DAYS") % 4, "before today's test (%s)" % _start_line(game))
	game.daily.attempt_day["intruso"] = game.daily.day
	game.daily.best["intruso"] = 118
	_set_streak(game, 4)
	_check(_start_line(game) == tr("DAILY_IQ_TODAY") % 118 + " · " + tr("STREAK_DAYS") % 4, "after it (%s)" % _start_line(game))
	_set_streak(game, 1)
	_check(_start_line(game) == tr("DAILY_DONE_IQ") % 118, "without a count, the line as before (%s)" % _start_line(game))
	await _drop(game)


## The longest start lines, with 30 days in a row, fit the screen in every
## language as the HUD builds them (the label has a 10-unit outline and does
## not wrap); the short "· 30 DAYS" only where the whole line would not fit.
func _test_start_lines_fit() -> void:
	_remove_saves()
	var game = await _game()
	var font: Font = UiKit.load_font(UiKit.BODY_BOLD_FONT)
	var shorts := 0
	for locale in ["en", "it", "es", "pt", "de", "fr"]:
		TranslationServer.set_locale(locale)
		for key in ["STREAK_DAYS", "STREAK_DAYS_SHORT", "DAILY_IQ_TODAY"]:
			_check(tr(key) != key, "%s: %s exists" % [locale, key])
		for line in [tr("DAILY_FIRST"), tr("DAILY_IQ_TODAY") % 118, tr("DAILY_USED"), tr("FIRST_IQ"), "%s  %d" % [tr("DAILY_BEST"), 99999]]:
			var text: String = game.hud.with_count(line, 30)
			if text.ends_with(tr("STREAK_DAYS_SHORT") % 30):
				shorts += 1
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 10.0
			_check(w <= 720.0, "%s: \"%s\" fits the start screen (%.0f of 720)" % [locale, text, w])
	TranslationServer.set_locale("en")
	_check(shorts <= 3, "the short form is the exception (%d of 30 lines)" % shorts)
	await _drop(game)


# --- the line on the daily game over -----------------------------------------------------


## Lets a run fall without a tap, up to its game over.
func _to_game_over(game) -> void:
	_lose_a_run(game)
	_run(game, _never, func() -> bool: return game.state == game.State.OVER)


## INTRUSO's test, ended at once (as when its last train is answered), up to
## the result.
func _to_intruso_result(game) -> void:
	game._press()
	game.run.finished.emit(100)
	_run(game, _never, func() -> bool: return game.state == game.State.OVER)


func _line(game) -> Label:
	return game.hud._daily_line


func _test_countdown_texts() -> void:
	_remove_saves()
	var game = await _game()
	var h = game.hud
	_check(h.next_challenge_text(21600, 0, false) == tr("NEXT_CHALLENGE_H") % 6, "6 hours left")
	_check(h.next_challenge_text(3599, 0, false) == tr("NEXT_CHALLENGE_MIN") % 60, "under an hour: minutes, rounded up")
	_check(h.next_challenge_text(30, 0, false) == tr("NEXT_CHALLENGE_MIN") % 1, "never 0 min")
	_check(h.next_challenge_text(21600, 4, false) == tr("NEXT_CHALLENGE_H") % 6 + " · " + tr("STREAK_DAYS_LINE") % 4, "with the days in a row")
	_check(h.next_challenge_text(21600, 1, false) == tr("NEXT_CHALLENGE_H") % 6, "one day: no count")
	_check(h.next_challenge_text(5, 4, true) == tr("NEXT_CHALLENGE_READY") + " · " + tr("STREAK_DAYS_LINE") % 4, "the day has moved on: ready")
	await _drop(game)


func _test_line_on_the_daily_game_over() -> void:
	_remove_saves()
	var game = await _daily_game()
	_to_game_over(game)
	_check(game.state == game.State.OVER and _line(game).visible, "a daily game over has the line")
	_check(_line(game).text.begins_with(tr("NEXT_CHALLENGE_H").split("%")[0]) or _line(game).text.begins_with(tr("NEXT_CHALLENGE_MIN").split("%")[0]), "it says when the next one comes (%s)" % _line(game).text)
	await _drop(game)
	_remove_saves()
	game = await _game()
	_to_game_over(game)
	_check(game.state == game.State.OVER and not _line(game).visible, "a random game over has no line")
	await _drop(game)
	_remove_saves()
	game = await _daily_game("intruso")
	_to_intruso_result(game)
	_check(game.state == game.State.OVER and _line(game).visible, "INTRUSO's daily result has the line too")
	await _drop(game)


## Just above MODES/SHARE, below the results: clear of where the run was lost.
func _test_line_above_the_buttons() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(720, 1280)
	await process_frame
	for mode in ["zigzag", "tower"]:
		_remove_saves()
		var game = await _daily_game(mode)
		_to_game_over(game)
		for i in 5:
			await process_frame
		var line: Rect2 = _line(game).get_global_rect()
		var row: Rect2 = game.hud._menu_row.get_global_rect()
		var box: Rect2 = game.hud._over_box.get_global_rect()
		_check(line.end.y <= row.position.y, "%s: the line ends above MODES/SHARE (%.0f, %.0f)" % [mode, line.end.y, row.position.y])
		_check(line.position.y >= box.end.y, "%s: and starts below the results (%.0f, %.0f)" % [mode, line.position.y, box.end.y])
		_check(line.position.y >= 1055.0, "%s: below where a fall is marked (%.0f)" % [mode, line.position.y])
		await _drop(game)


func _test_line_after_midnight() -> void:
	_remove_saves()
	var game = await _daily_game()
	_to_game_over(game)
	game.day_shift = 1
	game._check_day(1.0)
	_check(_line(game).text.begins_with(tr("NEXT_CHALLENGE_READY")), "after midnight the line says today's is ready (%s)" % _line(game).text)
	await _drop(game)


func _test_daily_line_fits() -> void:
	var font: Font = UiKit.load_font(UiKit.BODY_FONT)
	for locale in ["en", "it", "es", "pt", "de", "fr"]:
		TranslationServer.set_locale(locale)
		for key in ["NEXT_CHALLENGE_H", "NEXT_CHALLENGE_MIN", "NEXT_CHALLENGE_READY", "STREAK_DAYS_LINE"]:
			_check(tr(key) != key, "%s: %s exists" % [locale, key])
		var days := " · " + tr("STREAK_DAYS_LINE") % 30
		for text in [tr("NEXT_CHALLENGE_READY") + days, tr("NEXT_CHALLENGE_H") % 23 + days, tr("NEXT_CHALLENGE_MIN") % 59 + days]:
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			_check(w <= 680.0, "%s: \"%s\" fits the game over (%.0f of 680)" % [locale, text, w])
	TranslationServer.set_locale("en")


# --- milestones and sharing --------------------------------------------------------------


func _sounding(game) -> Array:
	var out := []
	for p in game.sfx._players:
		if p.playing:
			out.append(p.stream)
	return out


func _quiet(game) -> void:
	for p in game.sfx._players:
		p.stop()


## Real frames, so the score's count-up and the sound after it come.
func _count_out(game) -> void:
	for i in 60:
		await process_frame
		if game.hud.count_done():
			break
	for i in 3:
		await process_frame


## `days` in a row up to yesterday: today's first daily makes it one more.
func _streak_until_yesterday(game, days: int) -> void:
	game.daily.streak = days
	game.daily.played_day = game.daily.day - 1


func _test_milestone_on_the_game_over() -> void:
	_remove_saves()
	var game = await _daily_game()
	_streak_until_yesterday(game, 2)
	_quiet(game)
	_to_game_over(game)
	await _count_out(game)
	_check(game.daily.streak == 3, "today's daily makes 3 days (%d)" % game.daily.streak)
	_check(_line(game).text == tr("STREAK_MILESTONE") % 3, "the line celebrates 3 days (%s)" % _line(game).text)
	var on := _sounding(game)
	_check(game.sfx._record in on, "with the record sound")
	_check(not game.sfx._milestone in on, "and no other end sound")
	game._check_day(1.0)
	_check(_line(game).text == tr("STREAK_MILESTONE") % 3, "it stays while the panel is open")
	await _drop(game)


func _test_milestone_with_intruso() -> void:
	_remove_saves()
	var game = await _daily_game("intruso")
	_streak_until_yesterday(game, 6)
	_quiet(game)
	_to_intruso_result(game)
	var on := _sounding(game)
	_check(_line(game).text == tr("STREAK_MILESTONE") % 7, "INTRUSO's result celebrates 7 days (%s)" % _line(game).text)
	_check(game.sfx._record in on, "with the record sound")
	_check(not (game.sfx._low in on or game.sfx._milestone in on or game.sfx._rise in on), "and not the IQ band's sound")
	await _drop(game)


## A milestone reached by a run with no game over shows on the start screen.
func _test_milestone_after_end() -> void:
	_remove_saves()
	var game = await _daily_game("intruso")
	_streak_until_yesterday(game, 6)
	game._press()
	_quiet(game)
	game._pause()
	game._on_end_pressed()
	_check(game.state == game.State.READY, "END TEST goes back to the start screen")
	_check(game.hud._start_rules.text == tr("STREAK_MILESTONE") % 7, "the start screen celebrates 7 days (%s)" % game.hud._start_rules.text)
	_check(game.sfx._record in _sounding(game), "with the record sound")
	await _drop(game)


func _test_no_milestone_at_4() -> void:
	_remove_saves()
	var game = await _daily_game()
	_streak_until_yesterday(game, 3)
	_quiet(game)
	_to_game_over(game)
	await _count_out(game)
	_check(game.daily.streak == 4, "4 days in a row")
	_check(_line(game).text != tr("STREAK_MILESTONE") % 4, "4 is not a milestone (%s)" % _line(game).text)
	_check(not game.sfx._record in _sounding(game), "no record sound for a 0-point run")
	await _drop(game)


func _test_share_with_the_streak() -> void:
	_remove_saves()
	var game = await _daily_game()
	_streak_until_yesterday(game, 3)
	_to_game_over(game)
	var text: String = game._share_text()
	_check(text.find(tr("STREAK_SHARE") % 4 + " " + Social.SITE_URL) >= 0, "the share text says 4 days in a row, before the link (%s)" % text)
	await _drop(game)
	_remove_saves()
	game = await _daily_game()
	_to_game_over(game)
	_check(game._share_text().find(tr("STREAK_SHARE") % 1) < 0, "one day: not in the share text")
	await _drop(game)
	_remove_saves()
	game = await _daily_game("intruso")
	game.daily.attempt_day["intruso"] = game.daily.day  # today's attempt already used
	_streak_until_yesterday(game, 3)
	game.daily.play(game.daily.day)
	_to_intruso_result(game)
	_check(game._share_text() == tr("SHARE_TEXT_INTRUSO") % [game._result(), Social.SITE_URL], "a practice retry is shared as before")
	await _drop(game)


# --- from the final review ----------------------------------------------------------------


## Midnight while in the shop or on the no-lives panel: back on the start
## screen, the line is today's (the count can be broken, INTRUSO's attempt is
## open again), and so is the track behind it.
func _test_start_line_after_midnight_away() -> void:
	_remove_saves()
	var game = await _daily_game()
	_set_streak(game, 4, false)
	_check(_start_line(game).ends_with(tr("STREAK_DAYS") % 4), "four days, kept until today")
	game._on_shop_pressed()
	game.day_shift = 1
	game._process(1.1)
	game._on_shop_closed()
	_check(_start_line(game).find(" · ") < 0, "back from the shop after midnight: the count is broken (%s)" % _start_line(game))
	_check(game._run_day == game.daily.day, "and today's track waits behind the start screen")
	await _drop(game)
	_remove_saves()
	game = await _daily_game("intruso")
	game.daily.attempt_day["intruso"] = game.daily.day
	game.daily.best["intruso"] = 118
	_set_streak(game, 4)
	_check(_start_line(game).begins_with(tr("DAILY_IQ_TODAY") % 118), "today's IQ on the start line")
	game._set_state(game.State.NO_LIVES)
	game.day_shift = 1
	game._process(1.1)
	_check(game.state == game.State.READY, "the no-lives panel goes")
	_check(_start_line(game) == tr("FIRST_IQ") + " · " + tr("STREAK_DAYS") % 4, "after midnight, the new day's test is open (%s)" % _start_line(game))
	await _drop(game)


## A daily game over, then RETRY with no lives and a video that refills them:
## the start line has the count this run just made, not the one before it.
func _test_start_line_after_a_refill() -> void:
	_remove_saves()
	var game = await _daily_game()
	_set_streak(game, 3, false)
	_to_game_over(game)
	_check(game.daily.streak == 4, "the run made 4 days")
	game._set_state(game.State.NO_LIVES)
	game._on_refill_closed(true)
	_check(game.state == game.State.READY, "the refill opens the start screen")
	_check(_start_line(game).ends_with(tr("STREAK_DAYS") % 4), "with today's count (%s)" % _start_line(game))
	await _drop(game)
