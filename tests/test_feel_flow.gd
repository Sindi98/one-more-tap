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
const MAX_FRAMES := 60 * 400  ## an INTRUSO test lasts about 4 minutes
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
	await _test_pause_button_shows_only_in_a_run()
	await _test_pause_button_touch_is_not_a_game_tap()
	for size in [Vector2i(720, 1280), Vector2i(720, 1600), Vector2i(960, 1280)]:
		await _test_pause_button_fits(size)
	await _test_resume_counts_down()
	await _test_countdown_hides_intruso_train()
	await _test_end_asks_twice()
	_test_new_texts_fit()
	await _test_first_score_is_not_a_triumph()
	await _test_beaten_record_sounds_after_the_ad()
	await _test_shop_round_trip_is_quiet()
	await _test_intruso_band_sounds()
	await _test_score_counts_up()
	await _test_record_sparks_behind_the_line()
	await _test_record_after_a_continue_sounds()
	await _test_record_pop_shows_after_the_count()
	await _test_second_tap_on_the_pause_corner_resumes()
	await _test_goal_when_close()
	await _test_no_goal_when_far()
	await _test_look_goal()
	await _test_no_goal_on_a_record()
	await _test_goal_after_a_continue()
	await _test_daily_goal()
	await _test_no_daily_goal_after_midnight()
	await _test_goal_back_from_the_shop()
	await _test_look_goal_stays_grey()
	await _test_share_card_has_no_goal()
	_test_goal_texts_fit()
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


# --- pause -----------------------------------------------------------------------


func _test_pause_button_shows_only_in_a_run() -> void:
	var game = await _game()
	var pause: Control = game.hud._pause_button
	_check(not pause.is_visible_in_tree(), "start screen: no pause button (the tap that starts a run can't hit it)")
	game._press()
	_check(pause.is_visible_in_tree(), "in a run: the pause button")
	game._on_pause_pressed()
	_check(game.state == game.State.PAUSED and not pause.is_visible_in_tree(), "it pauses, and hides on the pause screen")
	game._on_end_pressed()
	game._on_end_pressed()
	game.shop.inventory.tokens = 3
	game._press()
	_run(game, _never, func() -> bool: return game.state == game.State.OVER)
	_check(not pause.is_visible_in_tree(), "game over: no pause button")
	game.run.score = 20
	game._state_time = 1.0
	game._on_continue_pressed()
	_check(game.state == game.State.REVIVE and pause.is_visible_in_tree(), "after CONTINUE, waiting for the tap: the pause button")
	await _drop(game)


func _touch(at: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.position = at
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await process_frame


## A touch on the pause button is the button's, never a turn.
func _test_pause_button_touch_is_not_a_game_tap() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED  # touches in viewport pixels
	root.size = Vector2i(720, 1280)
	await process_frame
	var game = await _game()
	game._press()
	var turns: int = game.run.turns
	var dir: int = game.run.ball_dir
	await _touch(game.hud._pause_button.get_global_rect().get_center())
	_check(game.state == game.State.PAUSED, "the touch pauses (state %d)" % game.state)
	_check(game.run.turns == turns and game.run.ball_dir == dir, "and the ball did not turn")
	await _drop(game)


## With a notch (a top inset of 60), on tall and wide screens: inside the
## screen, clear of the score and of SOUND.
func _test_pause_button_fits(size: Vector2i) -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = size
	await process_frame
	var game = await _game()
	game._press()
	game.hud._layout(Vector4(0.0, 60.0, 0.0, 0.0))
	await process_frame
	var r: Rect2 = game.hud._pause_button.hit_rect()
	var view := Rect2(Vector2.ZERO, Vector2(size))
	_check(view.encloses(r), "%s: the pause button is on the screen (%s)" % [size, r])
	_check(game.hud._pause_button.get_global_rect().position.y >= 60.0, "%s: below the notch" % size)
	_check(r.size.x >= 96.0 and r.size.y >= 96.0, "%s: 48 dp to the touch (%s)" % [size, r.size])
	var score: Label = game.hud._score
	var font: Font = score.label_settings.font
	var w: float = font.get_string_size("00000", HORIZONTAL_ALIGNMENT_LEFT, -1, score.label_settings.font_size).x
	var text := Rect2(score.get_global_rect().get_center() - Vector2(w * 0.5, score.size.y * 0.5), Vector2(w, score.size.y))
	_check(not r.intersects(text), "%s: clear of the score" % size)
	_check(not r.intersects(game.hud._mute.hit_rect()), "%s: clear of SOUND" % size)
	_check(not game.hud.lobby_panel.exit.is_visible_in_tree(), "%s: AIR HOCKEY's LEAVE, in the same corner, is not shown with it" % size)
	await _drop(game)
	root.size = Vector2i(720, 1280)
	await process_frame


func _test_resume_counts_down() -> void:
	var game = await _game()
	game._press()
	var run = game.run
	game._on_pause_pressed()
	game._on_resume_pressed()
	_check(game.state == game.State.COUNTDOWN, "RESUME starts the 3-2-1")
	var seen := []
	var frames := 0
	while game.state == game.State.COUNTDOWN and frames < 600:
		var n: String = game.hud._count_label.text
		if seen.is_empty() or seen[seen.size() - 1] != n:
			seen.append(n)
		game._press()
		_check(game.run == run and game.state in [game.State.COUNTDOWN, game.State.PLAYING], "a tap in the 3-2-1 does nothing")
		game._process(DT)
		frames += 1
	_check(seen == ["3", "2", "1"], "it shows 3, 2, 1 (got %s)" % [seen])
	_check(absi(frames - roundi(3 * game.COUNT_STEP / DT)) <= 1, "and lasts %.1f s (%d frames)" % [3 * game.COUNT_STEP, frames])
	_check(game.state == game.State.PLAYING and game.run == run, "then the same run goes on")
	game._on_pause_pressed()
	game._on_resume_pressed()
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	for i in 3:
		game._process(DT)
	_check(game.state == game.State.PAUSED, "Back in the 3-2-1 pauses again")
	await _drop(game)


func _test_countdown_hides_intruso_train() -> void:
	var game = await _game("intruso")
	game._press()
	var judged := []
	game.run.judged.connect(func(i: int, _r: String, _ok: bool) -> void: judged.append(i))
	_run(game, _never, func() -> bool: return game.run.in_ring() >= 1)
	game._on_pause_pressed()
	game._on_resume_pressed()
	var hidden := true
	while game.state == game.State.COUNTDOWN:
		game._press()
		game._process(DT)
		hidden = hidden and (game.state != game.State.COUNTDOWN or game.views["intruso"].paused)
	_check(hidden, "the wagons stay hidden through the 3-2-1")
	game._process(DT)
	_check(not game.views["intruso"].paused, "and show on 'go'")
	_check(judged.is_empty(), "no tap in the 3-2-1 answered a train")
	await _drop(game)


func _test_end_asks_twice() -> void:
	var game = await _game()
	game._press()
	game._on_pause_pressed()
	var end: Button = game.hud._end_button
	_check(end.text == tr("END_RUN"), "END RUN in a run")
	end.pressed.emit()
	_check(game.state == game.State.PAUSED and end.text == tr("LEAVE_SURE"), "the first press asks: SURE?")
	end.pressed.emit()
	_check(game.state == game.State.READY, "the second leaves the run")
	await _drop(game)
	game = await _game("intruso")
	game._press()
	game._on_pause_pressed()
	_check(game.hud._end_button.text == tr("END_TEST"), "END TEST in INTRUSO")
	await _drop(game)


## Each new button's words fit it, in every language.
func _test_new_texts_fit() -> void:
	var hud_script := load("res://scripts/hud.gd")
	var font: Font = UiKit.load_font(UiKit.DISPLAY_FONT)
	var cases := [["RESUME", hud_script.BUTTON_W, 40], ["END_RUN", hud_script.MODE_BUTTON_W * 1.3, 26], ["END_TEST", hud_script.MODE_BUTTON_W * 1.3, 26]]
	for locale in ["en", "it", "es", "pt", "de", "fr"]:
		TranslationServer.set_locale(locale)
		for c in cases:
			var text := tr(c[0])
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, c[2]).x
			_check(text != c[0] or locale == "en", "%s: %s is translated" % [locale, c[0]])
			_check(w <= c[1] - 24.0, "%s: %s (%s) fits: %.0f of %.0f" % [locale, c[0], text, w, c[1] - 24.0])
	TranslationServer.set_locale("en")


# --- the end of a run ----------------------------------------------------------


func _sounding(game) -> Array:
	var out := []
	for p in game.sfx._players:
		if p.playing:
			out.append(p.stream)
	return out


## A run without taps, scored as `score`, up to its game over panel.
func _end_run(game, score: int) -> void:
	game._press()
	_run(game, _never, func() -> bool: return game.state == game.State.DYING)
	game.run.score = score
	_run(game, _never, func() -> bool: return game.state != game.State.DYING)


func _test_first_score_is_not_a_triumph() -> void:
	_remove_saves()
	var game = await _game()
	_end_run(game, 3)
	_check(game.state == game.State.OVER and game._new_record, "a first run sets the record")
	await _count_out(game)
	var on := _sounding(game)
	_check(game.sfx._milestone in on and not game.sfx._record in on, "with the light sound, not the jingle")
	await _drop(game)


## The record jingle played as the interstitial opened, and the panel showed
## in silence after it.
func _test_beaten_record_sounds_after_the_ad() -> void:
	_remove_saves()
	var game = await _game()
	game.best["zigzag"] = 2
	var fake = preload("res://tests/fake_ads.gd").new()
	game.ads.add_child(fake)
	game.ads._backend = fake
	fake.interstitial = true
	fake.hold_interstitial = true
	game.ads.pacing = AdPacing.new(game.ads._now() - 1000.0)
	for i in AdPacing.RUNS_BETWEEN:
		game.ads.pacing.run_finished()
	_end_run(game, 9)
	_check(game.state == game.State.AD and fake.held_done.is_valid(), "an interstitial is up")
	_check(not game.sfx._record in _sounding(game), "no jingle under the ad")
	fake.held_done.call()
	await _count_out(game)
	_check(game.state == game.State.OVER and game.sfx._record in _sounding(game), "the jingle with the panel and its count, after the ad")
	await _drop(game)


func _test_shop_round_trip_is_quiet() -> void:
	_remove_saves()
	var game = await _game()
	game.best["zigzag"] = 2
	_end_run(game, 9)
	for p in game.sfx._players:
		p.stop()
	game._state_time = 1.0
	game._open_shop("extra")
	game._on_shop_closed()
	_check(game.state == game.State.OVER, "back on the game over")
	_check(game.hud._record.modulate.a == 1.0, "NEW RECORD on screen, though the shop opened mid-count")
	var on := _sounding(game)
	_check(not game.sfx._record in on and not game.sfx._milestone in on, "no jingle again")
	await _drop(game)


func _test_intruso_band_sounds() -> void:
	_remove_saves()
	var game = await _game("intruso")
	game._press()
	var oracle := func(g) -> void:
		var r = g.run
		if g.state == g.State.PLAYING and r.phase == Intruso.Phase.ARRIVE and r.train().intruder >= 0 and r.in_ring() == r.train().intruder:
			g._press()
	_run(game, oracle, func() -> bool: return game.state == game.State.OVER)
	var on := _sounding(game)
	_check(game.run.iq == 145, "the oracle scores 145 (got %d, %d right, mode %s)" % [game.run.iq, game.run.correct, game.mode])
	_check(game.sfx._rise in on and game.sfx._sparkle in on and not game.sfx._record in on, "a first 145: rising notes and the sparkle, not the record jingle")
	await _drop(game)
	game = await _game("intruso")
	game.best["intruso"] = 120
	game._press()
	_run(game, oracle, func() -> bool: return game.state == game.State.OVER)
	_check(game.sfx._record in _sounding(game), "beating a best of 120: the record jingle")
	await _drop(game)


func _test_score_counts_up() -> void:
	_remove_saves()
	var game = await _game()
	_end_run(game, 40)
	_check(game.hud._final.text != "40", "the score counts up (shows %s at first)" % game.hud._final.text)
	# The count is a tween on real time (COUNT_TIME): wait for it, not for a
	# number of frames, whose length depends on the machine.
	for i in 120:
		if game.hud.count_done():
			break
		await process_frame
		game._process(DT)
	_check(game.hud._final.text == "40" and game.hud.count_done(), "and lands on the score (%s)" % game.hud._final.text)
	game._state_time = game.RESTART_LOCK + 0.01
	game._press()
	_check(game.state == game.State.PLAYING, "a tap after the lock still restarts")
	await _drop(game)


## The sparks of a NEW RECORD go off behind its line, not in a corner.
func _test_record_sparks_behind_the_line() -> void:
	_remove_saves()
	var game = await _game()
	game.best["zigzag"] = 2
	_end_run(game, 9)
	await _count_out(game)
	var size: Vector2 = game.get_viewport_rect().size
	var origin: Vector2 = game.camera.get_screen_center_position() - size * 0.5
	var line: Vector2 = game.hud.record_center()
	var near := 0
	for q in game.fx._particles:
		if (q["p"] - origin).distance_to(line) < 120.0:
			near += 1
	_check(line.y > 100.0, "the record line is laid out (at %s)" % line)
	_check(near >= 10, "the record's sparks start behind its line (%d near it)" % near)
	await _drop(game)


# --- from the final review ---------------------------------------------------------


## Real frames: the tweens and the panel's layout run, as on a phone.
func _real_frames(n: int) -> void:
	for i in n:
		await process_frame


## Until the game over's score has counted up, and the frames after it: the
## record's sound, pop and sparks come then.
func _count_out(game) -> void:
	for i in 60:
		await process_frame
		if game.hud.count_done():
			break
	await _real_frames(3)


## A continue is when a record tends to fall: the second game over of the same
## run gets its count, its pop and its jingle too.
func _test_record_after_a_continue_sounds() -> void:
	_remove_saves()
	var game = await _game()
	game.best["zigzag"] = 30
	game.shop.inventory.tokens = 3
	_end_run(game, 20)
	await _real_frames(30)
	game._state_time = 1.0
	game._on_continue_pressed()
	_check(game.state == game.State.REVIVE, "a token continues")
	game._state_time = 1.0
	game._press()
	for p in game.sfx._players:
		p.stop()
	_run(game, _never, func() -> bool: return game.state == game.State.DYING)
	game.run.score = 45
	_run(game, _never, func() -> bool: return game.state != game.State.DYING)
	_check(game.state == game.State.OVER and game._beat_best, "45 beats 30 after the continue")
	_check(game.hud._final.text != "45", "the score counts up again (shows %s at first)" % game.hud._final.text)
	var heard := false
	for i in 40:
		await process_frame
		heard = heard or game.sfx._record in _sounding(game)
	_check(heard, "and the record jingle plays")
	await _drop(game)


## The count changed the score's size every frame, the panel re-sorted, and
## the pop's scale was reset before it was drawn. The pop comes after the
## count, as the design says, and the jingle with it.
func _test_record_pop_shows_after_the_count() -> void:
	_remove_saves()
	var game = await _game()
	game.best["zigzag"] = 2
	_end_run(game, 137)
	var biggest := 0.0
	var early := false
	var shown_early: bool = game.hud._record.modulate.a > 0.01
	for i in 50:
		await process_frame
		biggest = maxf(biggest, game.hud._record.scale.x)
		if game.sfx._record in _sounding(game) and not game.hud.count_done():
			early = true
		if game.hud._record.modulate.a > 0.01 and not game.hud.count_done():
			shown_early = true
	_check(biggest >= 1.1, "NEW RECORD pops where it can be seen (largest scale %.2f)" % biggest)
	_check(not early, "its jingle waits for the count")
	_check(not shown_early, "NEW RECORD is not on screen during the count (not shown, then popped)")
	_check(game.hud._record.modulate.a == 1.0, "and stays on screen after its pop")
	var r: Control = game.hud._record
	_check(absf(r.pivot_offset.x - r.size.x * 0.5) < 1.0, "it grows from its middle (pivot %.0f of %.0f)" % [r.pivot_offset.x, r.size.x])
	await _drop(game)


## The pause button sits where PRIVACY is on the menus: tapping that corner
## again, to resume, opened the privacy page in the browser.
func _test_second_tap_on_the_pause_corner_resumes() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(720, 1280)
	await process_frame
	var game = await _game()
	var privacy := [0]
	game.hud.privacy_pressed.connect(func() -> void: privacy[0] += 1)
	game._press()
	var at: Vector2 = game.hud._pause_button.get_global_rect().get_center()
	await _touch(at)
	_check(game.state == game.State.PAUSED, "the pause button pauses")
	await _touch(at)
	_check(privacy[0] == 0, "a second tap there does not open the privacy page")
	_check(game.state == game.State.COUNTDOWN, "it resumes, like a tap anywhere on the pause screen (state %d)" % game.state)
	await _drop(game)



# --- the next goal on the game over ---------------------------------------------------------


func _record_line(game) -> String:
	return game.hud._record.text


func _best_line(best: int, key := "BEST") -> String:
	return "%s  %d" % [tr(key), best]


## A ZIGZAG game over at `score` with `best` held before the run.
func _over_at(score: int, best: int):
	_remove_saves()
	var game = await _game()
	game.best["zigzag"] = best
	_end_run(game, score)
	return game


func _test_goal_when_close() -> void:
	var game = await _over_at(26, 30)
	_check(_record_line(game) == _best_line(30) + " · " + tr("TO_GO") % 5, "close to the best: 5 to go (%s)" % _record_line(game))
	await _drop(game)


func _test_no_goal_when_far() -> void:
	var game = await _over_at(10, 30)
	_check(_record_line(game) == _best_line(30), "far from the best: no goal (%s)" % _record_line(game))
	_check(not game.hud._unlocked.visible, "and ICE, owned, is no goal")
	await _drop(game)


func _test_look_goal() -> void:
	var game = await _over_at(3, 10)
	_check(_record_line(game) == _best_line(10), "too far for a gap (%s)" % _record_line(game))
	_check(game.hud._unlocked.visible and game.hud._unlocked.text == tr("LOOK_GOAL") % [tr("LOOK_GHIACCIO"), 25, 22], "the look still to earn (%s)" % game.hud._unlocked.text)
	_check(game.hud._unlocked.label_settings.font_color == UiKit.MUTED, "in grey")
	await _drop(game)


func _test_no_goal_on_a_record() -> void:
	var game = await _over_at(12, 10)
	_check(game._new_record and not game.hud._unlocked.visible, "a NEW RECORD keeps its moment: no goal")
	await _drop(game)


## A first death that set a record, then a CONTINUE: the gap counts from the
## best held when the run started, not from the one this run just made.
func _test_goal_after_a_continue() -> void:
	_remove_saves()
	var game = await _game()
	game.best["zigzag"] = 30
	game.shop.inventory.tokens = 3
	_end_run(game, 32)
	_check(game._new_record and game.best["zigzag"] == 32, "the first death is a record")
	await _real_frames(30)
	game._state_time = 1.0
	game._on_continue_pressed()
	game._state_time = 1.0
	game._press()
	_run(game, _never, func() -> bool: return game.state == game.State.DYING)
	game.run.score = 32
	_run(game, _never, func() -> bool: return game.state != game.State.DYING)
	_check(game.state == game.State.OVER and not game._new_record, "no new point after the continue")
	_check(_record_line(game) == _best_line(32), "no goal against the record this run made (%s)" % _record_line(game))
	await _drop(game)


func _test_daily_goal() -> void:
	_remove_saves()
	var game = await _game()
	game._on_daily_pressed()
	game.daily.best["zigzag"] = 12
	_end_run(game, 10)
	_check(_record_line(game) == _best_line(12, "DAILY_BEST") + " · " + tr("TO_GO") % 3, "the daily: 3 to beat today's best (%s)" % _record_line(game))
	await _drop(game)
	_remove_saves()
	game = await _game()
	game._on_daily_pressed()
	game.daily.best["zigzag"] = 12
	_end_run(game, 2)
	_check(not game.hud._unlocked.visible, "no look goal in the daily")
	await _drop(game)


## A daily run that ends after midnight counts for nothing: no goal against
## yesterday's best, which no score of that run can beat.
func _test_no_daily_goal_after_midnight() -> void:
	_remove_saves()
	var game = await _game()
	game._on_daily_pressed()
	game.daily.best["zigzag"] = 12
	game._press()
	game.day_shift = 1
	_run(game, _never, func() -> bool: return game.state == game.State.DYING)
	game.run.score = 10
	_run(game, _never, func() -> bool: return game.state != game.State.DYING)
	_check(game.state == game.State.OVER and not game._new_record, "the run ended after midnight")
	_check(not _record_line(game).contains(" · "), "no goal for a run that counts for nothing (%s)" % _record_line(game))
	await _drop(game)


## The panel is drawn again on the way back from the shop: the goal shows once.
func _test_goal_back_from_the_shop() -> void:
	var game = await _over_at(26, 30)
	game._state_time = 1.0
	game._open_shop("extra")
	game._on_shop_closed()
	_check(_record_line(game) == _best_line(30) + " · " + tr("TO_GO") % 5, "back from the shop, the goal once (%s)" % _record_line(game))
	await _drop(game)


func _test_look_goal_stays_grey() -> void:
	var game = await _over_at(3, 10)
	game.hud.set_hue(200.0)
	_check(game.hud._unlocked.label_settings.font_color == UiKit.MUTED, "the theme colour changes, the goal stays grey")
	await _drop(game)


## The share card prints the record line without the goal.
func _test_share_card_has_no_goal() -> void:
	var game = await _over_at(26, 30)
	_check(game.hud._record_plain == _best_line(30), "the card's record text has no goal (%s)" % game.hud._record_plain)
	await _drop(game)


func _test_goal_texts_fit() -> void:
	var bold: Font = UiKit.load_font(UiKit.BODY_BOLD_FONT)
	var longest := ""
	for locale in ["en", "it", "es", "pt", "de", "fr"]:
		TranslationServer.set_locale(locale)
		for key in ["TO_GO", "LOOK_GOAL"]:
			_check(tr(key) != key, "%s: %s exists" % [locale, key])
		for best_key in ["BEST", "DAILY_BEST"]:
			var line := "%s  %d" % [tr(best_key), 99999] + " · " + tr("TO_GO") % 9999
			var w := bold.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
			_check(w <= 680.0, "%s: \"%s\" fits (%.0f of 680)" % [locale, line, w])
		for name in ["LOOK_GHIACCIO", "LOOK_ANELLO", "LOOK_DESERTO"]:
			var goal := tr("LOOK_GOAL") % [tr(name), 500, 500]
			var gw := bold.get_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
			_check(gw <= 680.0, "%s: \"%s\" fits (%.0f of 680)" % [locale, goal, gw])
	TranslationServer.set_locale("en")
