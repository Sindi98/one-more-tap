extends SceneTree
## What things cost, checked without a clock (timings on shared machines vary
## too much to fail on): a colour change edits a button's boxes in place in
## one theme notification, and only the screen in view is recoloured; the
## frame cap per state. Run from the project folder:
##   godot --headless --path . --script res://tests/test_perf.gd
## Exit code 0 = all passed.

const SAVE_FILES := ["user://save.cfg", "user://save.cfg.bak", "user://save.cfg.tmp", "user://save.cfg.bak.tmp", "user://save.broken.cfg"]
const DT := 1.0 / 60.0
const MAX_FRAMES := 60 * 120

var _fails := 0
var _aside := {}  ## path -> bytes of the developer's files


func _initialize() -> void:
	await process_frame
	_put_save_aside()
	_test_recolour_in_place()
	_test_picker_recolour()
	await _test_hidden_screens_wait()
	await _test_in_a_run_nothing_restyles()
	await _test_labels_follow_the_colour()
	await _test_frame_cap_per_state()
	await _test_headless_is_never_capped()
	_restore_save()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


func _put_save_aside() -> void:
	for path in SAVE_FILES:
		if FileAccess.file_exists(path):
			_aside[path] = FileAccess.get_file_as_bytes(path)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _restore_save() -> void:
	for path in SAVE_FILES:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for path in _aside:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_buffer(_aside[path])
		f.close()


## No save: the next game starts as a first install (no best, no record).
func _fresh() -> void:
	for path in SAVE_FILES:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _game() -> Node:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	return game


func _drop(game) -> void:
	game.queue_free()
	await process_frame


func _run(game, done: Callable) -> void:
	var frames := 0
	while not done.call() and frames < MAX_FRAMES:
		game._process(DT)
		frames += 1


func _border(b: Button) -> Color:
	return (b.get_theme_stylebox("normal") as StyleBoxFlat).border_color


func _fill(b: Button) -> Color:
	return (b.get_theme_stylebox("normal") as StyleBoxFlat).bg_color


## A hue far from the one shown, so that every theme-coloured thing changes.
func _move_hue(hud) -> void:
	hud.set_hue(fposmod(hud._last_hue + 90.0, 360.0))


# --- colours ---------------------------------------------------------------


func _test_recolour_in_place() -> void:
	var font := UiKit.load_font(UiKit.DISPLAY_FONT)
	var b := Button.new()
	root.add_child(b)
	UiKit.style_button(b, font, 40, Color.RED)
	var normal := b.get_theme_stylebox("normal")
	var pressed := b.get_theme_stylebox("pressed")
	var notified := [0]
	b.theme_changed.connect(func() -> void: notified[0] += 1)
	UiKit.style_button(b, font, 40, Color.BLUE)
	_check(b.get_theme_stylebox("normal") == normal and b.get_theme_stylebox("pressed") == pressed, "a new colour keeps the button's boxes")
	_check(_border(b) == Color.BLUE, "and edits their border (%s)" % _border(b))
	_check((pressed as StyleBoxFlat).bg_color == Color(Color.BLUE, 0.28), "and the pressed fill")
	_check(b.get_theme_color("font_color") == Color.BLUE, "and the text colour")
	_check(notified[0] <= 1, "in one theme notification (%d)" % notified[0])
	b.free()


func _test_picker_recolour() -> void:
	var font := UiKit.load_font(UiKit.DISPLAY_FONT)
	var buttons := {}
	for key in ["a", "b", "c"]:
		buttons[key] = Button.new()
		root.add_child(buttons[key])
	UiKit.style_picker(buttons, "a", font, 26, Color.RED)
	var boxes := {}
	for key in buttons:
		boxes[key] = buttons[key].get_theme_stylebox("normal")
	UiKit.style_picker(buttons, "a", font, 26, Color.BLUE)
	_check(buttons["a"].get_theme_stylebox("normal") == boxes["a"] and _fill(buttons["a"]) == Color.BLUE, "the chosen one keeps its box, filled with the new colour")
	for key in ["b", "c"]:
		_check(buttons[key].get_theme_stylebox("normal") == boxes[key] and _border(buttons[key]) == UiKit.MUTED, "%s keeps its box, grey" % key)
	UiKit.style_picker(buttons, "b", font, 26, Color.BLUE)
	_check(_fill(buttons["b"]) == Color.BLUE and buttons["b"].get_theme_color("font_color") == UiKit.SHADE, "the new choice is filled, dark text")
	_check(_border(buttons["a"]) == UiKit.MUTED and _fill(buttons["a"]) != Color.BLUE, "the old one is outlined grey")
	for key in buttons:
		buttons[key].free()


## A colour change recolours the screen on show; the others take it when they
## open, however they are opened.
func _test_hidden_screens_wait() -> void:
	var game = await _game()
	var hud = game.hud
	if game.mode != "zigzag":
		game._on_mode_pressed("zigzag")
	var retry_before := _border(hud._retry)
	_move_hue(hud)
	_check(_border(hud._styles) == hud._neon, "the start screen takes the new colour")
	_check(_border(hud._retry) == retry_before, "the hidden game over does not")
	game._press()
	_run(game, func() -> bool: return game.state == game.State.DYING)
	_run(game, func() -> bool: return game.state != game.State.DYING)
	_check(game.state == game.State.OVER and _border(hud._retry) == hud._neon, "the game over takes it when it shows")
	_move_hue(hud)
	game._open_shop("extra")
	_move_hue(hud)
	game._on_shop_closed()
	_check(_border(hud._retry) == hud._neon, "back from the shop, the current colour")
	game._state_time = 1.0
	game._on_menu_pressed()
	_move_hue(hud)
	game._on_hockey_pressed()
	var lobby = hud.lobby_panel
	for b in [lobby._join, lobby._create_lan, lobby._create_online, lobby._start, lobby._rematch]:
		var want: Color = UiKit.MUTED if b.disabled else hud._neon
		_check(_border(b) == want, "the lobby's %s: %s (got %s)" % [b.text, "grey" if b.disabled else "the current colour", _border(b)])
	game._on_hockey_closed()
	await _drop(game)


func _test_in_a_run_nothing_restyles() -> void:
	var game = await _game()
	var hud = game.hud
	game._press()
	_check(game.state == game.State.PLAYING, "a run")
	var picked: Button = hud._mode_buttons[game.mode]
	var before := [_border(hud._retry), _border(hud._styles), _fill(picked)]
	_move_hue(hud)
	_check([_border(hud._retry), _border(hud._styles), _fill(picked)] == before, "in a run no button is restyled")
	await _drop(game)


# --- frame cap ---------------------------------------------------------------


## The cap the game asked for (`_cap`, applied unless headless) matches its
## rule (`_frame_cap`) and the state: 30 on still screens, the display's rate
## in play.
func _cap_is(game, want: int, what: String) -> void:
	_check(game._frame_cap() == want and game._cap == want, "%s: %d (rule %d, asked %d)" % [what, want, game._frame_cap(), game._cap])


func _test_frame_cap_per_state() -> void:
	_fresh()
	var game = await _game()
	var hud = game.hud
	if game.mode != "zigzag":
		game._on_mode_pressed("zigzag")
	_cap_is(game, 30, "the start screen")
	game._press()
	_cap_is(game, 0, "a run")
	game._pause()
	_cap_is(game, 30, "pause")
	game._press()
	_check(game.state == game.State.COUNTDOWN, "a tap on the pause: the 3-2-1")
	_cap_is(game, 0, "the 3-2-1")
	_run(game, func() -> bool: return game.state == game.State.PLAYING)
	_run(game, func() -> bool: return game.state == game.State.DYING)
	game.run.score = 40
	_run(game, func() -> bool: return game.state != game.State.DYING)
	_check(game.state == game.State.OVER and not hud.count_done(), "a game over, the score counting up")
	_cap_is(game, 0, "while it counts")
	for i in 120:
		if hud.count_done():
			break
		await process_frame
	_check(game._new_record, "a first score is a record")
	_cap_is(game, 0, "counted: NEW RECORD pops at the display's rate")
	# Wait for the pop itself (a tween on real time), not for a number of frames.
	if hud._pop_tween != null and hud._pop_tween.is_running():
		await hud._pop_tween.finished
	await process_frame
	_cap_is(game, 30, "once it has popped and its sparks are gone")
	game._state_time = 1.0
	game._on_retry_pressed()
	_run(game, func() -> bool: return game.state == game.State.DYING)
	game.run.score = 3
	_run(game, func() -> bool: return game.state != game.State.DYING)
	for i in 120:
		if hud.count_done():
			break
		await process_frame
	_check(game.state == game.State.OVER and not game._new_record, "a game over with no record")
	_cap_is(game, 30, "no pop: 30 once counted")
	game._open_shop("extra")
	_cap_is(game, 30, "the shop")
	game._on_shop_closed()
	_check(game.state == game.State.OVER, "back on the game over")
	_cap_is(game, 30, "back from the shop")
	game._state_time = 1.0
	game._on_menu_pressed()
	game._on_mode_pressed("intruso")
	game._press()
	await process_frame
	for t in game.run.trains:
		t.result = "hit" if t.intruder >= 0 else "pass"
	game.run.trains[0].result = "missed"
	game.run.finished.emit(100)
	_run(game, func() -> bool: return game.state == game.State.OVER)
	_cap_is(game, 30, "INTRUSO's result")
	game._on_mistakes_pressed()
	_check(hud.review_panel.visible, "the review page")
	_cap_is(game, 30, "the review page")
	game._back(true)
	game._state_time = 1.1
	game._on_menu_pressed()
	game._on_hockey_pressed()
	_cap_is(game, 30, "AIR HOCKEY's lobby")
	game.hockey.phase = HockeyGame.Phase.PLAY
	_cap_is(game, 0, "a match")
	game.hockey.phase = HockeyGame.Phase.RESULT
	_cap_is(game, 30, "a match's result")
	game._on_hockey_closed()
	await _drop(game)


func _test_headless_is_never_capped() -> void:
	var game = await _game()
	_check(Engine.max_fps == 0, "headless: no cap on the start screen (%d)" % Engine.max_fps)
	game._press()
	game._pause()
	_check(Engine.max_fps == 0, "nor on the pause (%d)" % Engine.max_fps)
	await _drop(game)


## Labels in the theme colour only in some states follow it while they are:
## NEW RECORD, the start screen's notice, a milestone on the daily line.
## Grey ones stay grey.
func _test_labels_follow_the_colour() -> void:
	_fresh()
	var game = await _game()
	var hud = game.hud
	if game.mode != "zigzag":
		game._on_mode_pressed("zigzag")
	hud._show_notice("NOTICE")
	_move_hue(hud)
	_check(hud._start_rules.label_settings.font_color == hud._neon, "the start notice follows the colour")
	hud._notice_tween.custom_step(10.0)  # the notice ends, the rules come back
	_move_hue(hud)
	_check(hud._start_rules.label_settings.font_color == UiKit.MUTED, "the rules stay grey")
	game._press()
	_run(game, func() -> bool: return game.state == game.State.DYING)
	game.run.score = 40
	_run(game, func() -> bool: return game.state != game.State.DYING)
	_check(game._new_record, "a first score is a record")
	_move_hue(hud)
	_check(hud._record.label_settings.font_color == hud._neon, "NEW RECORD follows the colour (%s, %s)" % [hud._record.label_settings.font_color, hud._neon])
	hud.show_daily_line("7 DAYS IN A ROW!", true)
	_move_hue(hud)
	_check(hud._daily_line.label_settings.font_color == hud._neon, "a milestone on the daily line follows it")
	hud.show_daily_line("New challenge in 6 h", false)
	_move_hue(hud)
	_check(hud._daily_line.label_settings.font_color == UiKit.MUTED, "the plain daily line stays grey")
	game._state_time = 1.0
	game._on_retry_pressed()
	_run(game, func() -> bool: return game.state == game.State.DYING)
	game.run.score = 3
	_run(game, func() -> bool: return game.state != game.State.DYING)
	_check(not game._new_record, "a game over with no record")
	_move_hue(hud)
	_check(hud._record.label_settings.font_color == UiKit.MUTED, "its best line stays grey")
	await _drop(game)
