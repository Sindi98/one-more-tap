extends SceneTree
## Headless tests for the buttons' touch areas (PadButton): at least 48 dp tall
## on a 360 dp phone (96 design units), never overlapping, and a touch that
## just misses a button presses it instead of starting a run. On 720x1280,
## 720x1600 and 960x1280. The save files are put aside and restored. Run from
## the project folder:
##   godot --headless --path . --script res://tests/test_hit_areas.gd
## Exit code 0 = all passed.

const SAVE_FILES := ["user://save.cfg", "user://save.cfg.bak", "user://save.cfg.tmp", "user://save.cfg.bak.tmp", "user://save.broken.cfg"]
const MIN_H := 96.0  ## 48 dp on a 360 dp phone: 720 units are 360 dp
const DT := 1.0 / 60.0
const SIZES := [Vector2i(720, 1280), Vector2i(720, 1600), Vector2i(960, 1280)]

var _fails := 0
var _aside := {}


func _initialize() -> void:
	await process_frame
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED  # touches in viewport pixels
	_put_saves_aside()
	for size in SIZES:
		root.size = size
		await process_frame
		await _test_every_button_is_48dp(size)
		await _test_a_near_miss_presses_the_button(size)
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
	await process_frame
	if game.mode != "zigzag":
		game._on_mode_pressed("zigzag")
	game.hud._apply_safe_area()
	await process_frame
	return game


func _drop(game) -> void:
	game.queue_free()
	await process_frame


func _pads(node: Node, out: Array) -> Array:
	if node is PadButton and (node as Control).is_visible_in_tree():
		out.append(node)
	for c in node.get_children():
		_pads(c, out)
	return out


func _check_screen(game, screen: String, size: Vector2i) -> void:
	var pads := _pads(game.hud, [])
	_check(not pads.is_empty(), "%s %s: there are padded buttons" % [screen, size])
	for b in pads:
		var r: Rect2 = b.hit_rect()
		_check(r.size.y >= MIN_H - 0.5, "%s %s: %s is %.0f tall to the touch, at least %.0f" % [screen, size, b.text, r.size.y, MIN_H])
	for i in pads.size():
		for j in range(i + 1, pads.size()):
			var a: Rect2 = pads[i].hit_rect()
			var c: Rect2 = pads[j].hit_rect()
			_check(not a.grow(-0.5).intersects(c.grow(-0.5)), "%s %s: %s and %s overlap to the touch" % [screen, size, pads[i].text, pads[j].text])


func _test_every_button_is_48dp(size: Vector2i) -> void:
	var game = await _game()
	_check_screen(game, "start", size)
	game._press()
	_check(game.hud._mute.margins == Vector4.ZERO, "%s: in a run SOUND takes no touches beyond itself: they are the game's" % size)
	var frames := 0
	while game.state != game.State.OVER and frames < 60 * 60:
		game._process(DT)
		frames += 1
	await process_frame
	_check_screen(game, "game over", size)
	await _drop(game)
	game = await _game()
	var fake = preload("res://tests/fake_ads.gd").new()
	game.ads.add_child(fake)
	game.ads._backend = fake
	game.lives_on = true
	game.lives = Lives.new(0, game._now())
	fake.video = true
	game._press()
	await process_frame
	_check(game.state == game.State.NO_LIVES, "no lives %s: the panel shows" % size)
	_check_screen(game, "no lives", size)
	await _drop(game)


func _touch(at: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.position = at
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await process_frame
	await process_frame


## A thumb that lands between two buttons, or just above one, used to start a
## run (and spend a life, or today's INTRUSO attempt).
func _test_a_near_miss_presses_the_button(size: Vector2i) -> void:
	var game = await _game()
	var a: Control = game.hud._mode_buttons["zigzag"]
	var b: Control = game.hud._mode_buttons["tower"]
	var gap := Vector2((a.get_global_rect().end.x + b.get_global_rect().position.x) * 0.5, a.get_global_rect().get_center().y)
	await _touch(gap)
	_check(game.state == game.State.READY, "%s: a touch between two modes does not start a run (state %d)" % [size, game.state])
	_check(game.mode == "tower" or game.mode == "zigzag", "%s: it picks one of them" % size)
	var styles: Control = game.hud._styles
	var above := styles.get_global_rect().position + Vector2(styles.size.x * 0.5, -5.0)
	await _touch(above)
	_check(game.state == game.State.SHOP, "%s: a touch just above STYLES opens the shop (state %d)" % [size, game.state])
	await _drop(game)
