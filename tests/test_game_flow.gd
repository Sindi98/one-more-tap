extends SceneTree
## Headless tests of the whole game (scenes/main.tscn) outside INTRUSO: the
## Android Back button, the lives (with a fake ad backend), the save. The game is driven by calling its own handlers, frame
## by frame. The save files are put aside and restored, so a developer's save
## survives. Run from the project folder:
##   godot --headless --path . --script res://tests/test_game_flow.gd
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
	_test_back_does_not_quit_the_app()
	await _test_back_on_the_start_screen()
	await _test_back_pauses_then_leaves_a_run()
	await _test_back_from_the_game_over()
	await _test_back_from_the_intruso_result()
	await _test_back_closes_the_shop()
	await _test_back_leaves_air_hockey()
	_test_back_in_a_hockey_match_asks_twice()
	await _test_back_after_a_continue_pauses()
	await _test_holding_back_counts_once()
	await _test_no_video_never_blocks()
	await _test_a_video_still_refills()
	await _test_a_closed_video_is_not_a_free_run()
	await _test_a_quick_fall_gives_the_life_back()
	await _test_a_free_run_gives_nothing_back()
	await _test_a_cut_save_is_read_from_its_copy()
	await _test_dino_open_on_a_fresh_save()
	await _test_dino_daily_on_day_one()
	await _test_old_save_opens_on_dino()
	await _test_label_once_per_install()
	await _test_label_after_a_continue()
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


## The Back key as Godot passes it on Android: a key event, `echo` when it is
## the repeat Android sends for a Back held down.
func _back_key(game, echo: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_BACK
	ev.physical_keycode = KEY_BACK
	ev.pressed = true
	ev.echo = echo
	game._input(ev)


## Two frames: the game decides on a Back once the key event that came with it
## has arrived too.
func _frames(game, n := 2) -> void:
	for i in n:
		game._process(DT)


## Android Back pressed on purpose: the key and the request to go back (in
## either order, a frame apart at most). Without the key, as with Android 16's
## back gesture, only the request comes.
func _back(game, with_key := true, key_after := false) -> void:
	if with_key and not key_after:
		_back_key(game, false)
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	if with_key and key_after:
		_back_key(game, false)
	_frames(game)


## Android Back held a little long: Android sends the key again, as a repeat,
## and Godot asks to go back again. key_after: the repeat key comes after the
## request, a frame later.
func _back_repeat(game, key_after := false) -> void:
	if not key_after:
		_back_key(game, true)
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	if key_after:
		_frames(game, 1)
		_back_key(game, true)
	_frames(game)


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


## After CONTINUA, the run waits for a tap: Back there pauses like in a run,
## and does not throw away the token or the video just paid for.
func _test_back_after_a_continue_pauses() -> void:
	var game = await _game()
	if game.mode != "zigzag":
		game._on_mode_pressed("zigzag")
	game.shop.inventory.tokens = 3
	game._press()
	_run(game, _never, func() -> bool: return game.state == game.State.OVER)
	var run = game.run
	run.score = 20  # worth a continue
	game._state_time = 1.0
	game._on_continue_pressed()
	_check(game.state == game.State.REVIVE and game.shop.inventory.tokens == 2, "a token continues the run")
	_back(game)
	_check(game.state == game.State.PAUSED and game.run == run, "Back after the continue pauses, the run kept")
	_check(game.run.score == 20, "with its score")
	game._press()
	_check(game.state == game.State.REVIVE, "a tap goes back to 'tap when ready', not straight into the run")
	game._state_time = 1.0
	game._press()
	_check(game.state == game.State.PLAYING and game.run == run, "then the run goes on")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._press()
	_check(game.state == game.State.COUNTDOWN, "a later pause in the run resumes into the run, after a 3-2-1")
	_frames(game, ceili(3 * game.COUNT_STEP / DT) + 1)
	_check(game.state == game.State.PLAYING and game.run == run, "the same run")
	_run(game, _never, func() -> bool: return game.state == game.State.OVER)
	await _drop(game)


## Held a little long, Android sends Back again, however late (half a second
## or more): that is one press, not "pause" and then "leave". Pressed again on
## purpose, quickly, it counts every time.
func _test_holding_back_counts_once() -> void:
	var game = await _game()
	game._press()
	var run = game.run
	_back(game)
	_back_repeat(game)
	_check(game.state == game.State.PAUSED and game.run == run, "a held Back only pauses")
	_back_repeat(game, true)
	_check(game.state == game.State.PAUSED and game.run == run, "also when its key comes a frame after")
	_back(game, true, true)
	_check(game.state == game.State.READY, "Back pressed again at once leaves the run")
	game._press()
	_back(game, false)
	_check(game.state == game.State.PAUSED, "a Back with no key (Android 16's gesture) pauses")
	_back(game, false)
	_check(game.state == game.State.READY, "and again leaves")
	await _drop(game)


# --- lives -------------------------------------------------------------------


## Ads as on a phone, with a fake backend: lives on, as the game turns them on
## where ads run, and all five of them (an earlier test may have saved fewer).
func _with_ads(game):
	var fake = preload("res://tests/fake_ads.gd").new()
	game.ads.add_child(fake)
	game.ads._backend = fake
	game.lives_on = true
	game.lives = Lives.new()
	if game.mode != "zigzag":
		game._on_mode_pressed("zigzag")  # an earlier test may have saved INTRUSO, which never falls
	return fake


func _no_lives(game) -> void:
	game.lives = Lives.new(0, game._now())


## Offline, or with no ad to show: the game promises to play offline, so a
## missing video must not hold the next run back for 15 minutes.
func _test_no_video_never_blocks() -> void:
	var game = await _game()
	_with_ads(game)
	_no_lives(game)
	game.ads._video_seen -= Ads.NO_VIDEO_GRACE + 1.0
	game._press()
	_check(game.state == game.State.PLAYING, "no lives and no video for a while: the run starts anyway")
	_check(game.lives.count == 0, "and costs nothing")
	await _drop(game)


## With a video to watch, no lives still means the panel and the video.
func _test_a_video_still_refills() -> void:
	var game = await _game()
	var fake = _with_ads(game)
	_no_lives(game)
	fake.video = true
	game._press()
	_check(game.state == game.State.NO_LIVES, "no lives, a video ready: the panel asks for it")
	_check(game.hud._refill.visible, "with the WATCH button")
	fake.video = false  # the connection went away while the panel was up
	game.ads._video_seen -= Ads.NO_VIDEO_GRACE + 1.0
	game._process(DT)
	_check(game.state == game.State.READY, "the video gone for a while: back to the start screen")
	_check(game.hud._start_rules.text == tr("FREE_RUN"), "which says the run is free (got %s)" % game.hud._start_rules.text)
	game._press()
	_check(game.state == game.State.PLAYING and game.lives.count == 0, "and the tap plays it")
	await _drop(game)


## Closing the video early is no way around the lives.
func _test_a_closed_video_is_not_a_free_run() -> void:
	var game = await _game()
	var fake = _with_ads(game)
	_no_lives(game)
	fake.video = true
	fake.earn = false
	game._press()
	game._on_refill_pressed()
	_check(game.state == game.State.NO_LIVES and fake.shown == 1, "the video was closed early: still no lives")
	game._process(DT)
	_check(game.state == game.State.NO_LIVES, "the next video may be loading: the panel stays")
	game._on_menu_pressed()
	game._press()
	_check(game.state == game.State.NO_LIVES, "a tap on the start screen asks again, no free run")
	await _drop(game)


## A run lost in its first seconds was a fumble: its life comes back.
func _test_a_quick_fall_gives_the_life_back() -> void:
	var game = await _game()
	_with_ads(game)
	game._press()
	_check(game.lives.count == Lives.MAX - 1, "a run costs a life")
	_run(game, _never, func() -> bool: return game.state == game.State.OVER)
	_check(game._run_time < game.REFUND_TIME, "a run without taps ends at once (%.1f s)" % game._run_time)
	_check(game.lives.count == Lives.MAX, "and gives its life back")
	var cfg := ConfigFile.new()
	cfg.load(SAVE)
	_check(int(cfg.get_value("lives", "count", -1)) == Lives.MAX, "saved")
	game._state_time = 1.0
	game._on_retry_pressed()
	_check(game.lives.count == Lives.MAX - 1, "RETRY costs a life")
	game._run_time = game.REFUND_TIME + 1.0
	_run(game, _never, func() -> bool: return game.state == game.State.OVER)
	_check(game.lives.count == Lives.MAX - 1, "a longer run keeps it")
	await _drop(game)


func _test_a_free_run_gives_nothing_back() -> void:
	var game = await _game()
	_with_ads(game)
	_no_lives(game)
	game.ads._video_seen -= Ads.NO_VIDEO_GRACE + 1.0
	game._press()
	_run(game, _never, func() -> bool: return game.state == game.State.OVER)
	_check(game.lives.count == 0, "a free run lost at once gives no life")
	await _drop(game)


# --- the save ----------------------------------------------------------------


## The phone died while saving: the save is empty. The game reads its copy
## instead of starting from zero, and saves whole again.
func _test_a_cut_save_is_read_from_its_copy() -> void:
	_remove_saves()
	var game = await _game()
	game.best["zigzag"] = 57
	game.shop.inventory.tokens = 27
	game._save()
	game.best["zigzag"] = 58
	game._save()
	await _drop(game)
	_check(FileAccess.file_exists(SAVE + ".bak"), "the save before is kept as a copy")
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.close()  # empty, as after a power cut
	game = await _game()
	_check(game.best["zigzag"] == 57, "the record comes back from the copy (got %d)" % game.best["zigzag"])
	_check(game.shop.inventory.tokens == 27, "and the tokens bought")
	_check(FileAccess.file_exists("user://save.broken.cfg"), "the empty save is kept aside")
	game._save()
	var cfg := ConfigFile.new()
	_check(cfg.load(SAVE) == OK and int(cfg.get_value("score", "best", 0)) == 57, "the next save is whole again")
	_check(int(cfg.get_value("meta", "version", 0)) == SaveFile.VERSION, "with its version")
	await _drop(game)



# --- DINO open from install ------------------------------------------------------


func _test_dino_open_on_a_fresh_save() -> void:
	_remove_saves()
	var game = await _game()
	var text: String = game.hud._mode_buttons["runner"].text
	_check(text == tr(Hud.MODE_NAMES["runner"]), "DINO's button has no day counter (reads %s)" % text)
	game._on_mode_pressed("runner")
	_check(game.mode == "runner", "DINO can be picked on the first day (mode %s)" % game.mode)
	game._press()
	_check(game.state == game.State.PLAYING and game.run is Runner, "and a tap starts a DINO run")
	await _drop(game)


## A friend's shared DINO challenge can be played the day the game is installed.
func _test_dino_daily_on_day_one() -> void:
	_remove_saves()
	var game = await _game()
	game._on_daily_pressed()
	game._on_mode_pressed("runner")
	_check(game.daily_on and game.mode == "runner", "today's DINO challenge can be picked on the first day")
	game._press()
	_check(game.state == game.State.PLAYING and game.run is Runner, "and played")
	await _drop(game)


func _old_save(days: int, best_runner: int) -> void:
	_remove_saves()
	var cfg := ConfigFile.new()
	cfg.set_value("streak", "last_day", Streak.day_number(Time.get_date_dict_from_system()))
	cfg.set_value("streak", "days", days)
	cfg.set_value("streak", "dino", false)
	cfg.set_value("settings", "mode", "runner")
	cfg.set_value("score", "best_runner", best_runner)
	cfg.set_value("meta", "version", SaveFile.VERSION)
	cfg.save(SAVE)


## A tester's save from before: two days of three, and DINO last picked.
func _test_old_save_opens_on_dino() -> void:
	_old_save(2, 0)
	var game = await _game()
	_check(game.mode == "runner", "a save at DINO 2/3 opens on DINO (mode %s)" % game.mode)
	await _drop(game)
	_old_save(1, 600)
	game = await _game()
	_check(game.shop.inventory.has_look("deserto", game.best), "a DINO record of 600 still gives DESERT")
	await _drop(game)


# --- "DON'T JUMP" over the first high bird -----------------------------------------


## Lays the road out ahead until a high bird is on it; returns it.
func _first_high_bird(r: Runner) -> Runner.Obstacle:
	while true:
		for o in r.obstacles:
			if o.kind == Runner.Kind.BIRD_HIGH:
				return o
		r.x = r._next_x
		r._ensure_ahead()
	return null


func _dino_run(game) -> void:
	game._on_mode_pressed("runner")
	game._press()


func _test_label_once_per_install() -> void:
	_remove_saves()
	var game = await _game()
	_dino_run(game)
	var bird := _first_high_bird(game.run)
	game._update_high_bird_tip()
	var view = game.views["runner"]
	_check(view.tip_index == bird.index, "the first high bird gets DON'T JUMP (labels %d, bird %d)" % [view.tip_index, bird.index])
	bird.passed = true
	game._update_high_bird_tip()
	_check(game.tip_high_seen and view.tip_index == -1, "once it has gone past, the label is done")
	var cfg := ConfigFile.new()
	_check(cfg.load(SAVE) == OK and bool(cfg.get_value("tips", "high_bird", false)), "and that is saved")
	await _drop(game)
	game = await _game()
	_dino_run(game)
	_first_high_bird(game.run)
	game._update_high_bird_tip()
	_check(game.views["runner"].tip_index == -1, "the next launch shows no label")
	await _drop(game)


## A CONTINUE clears the road ahead, and with it the bird that had the label.
func _test_label_after_a_continue() -> void:
	_remove_saves()
	var game = await _game()
	_dino_run(game)
	var r: Runner = game.run
	var bird := _first_high_bird(r)
	game._update_high_bird_tip()
	r.x = bird.x - 60.0 * r.unit
	r._die(r.obstacles[0])
	_check(r.revive(), "the run continues")
	_check(not r.obstacles.has(bird), "the continue cleared the labelled bird")
	game._update_high_bird_tip()
	var view = game.views["runner"]
	var labelled: bool = view.tip_index == -1
	for o in r.obstacles:
		if o.index == view.tip_index:
			labelled = o.kind == Runner.Kind.BIRD_HIGH
	_check(labelled, "the label moves to a high bird still ahead, or to none (%d)" % view.tip_index)
	_check(not game.tip_high_seen, "a bird cleared away was never met")
	await _drop(game)
