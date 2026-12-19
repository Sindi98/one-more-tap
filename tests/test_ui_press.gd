extends SceneTree
## Headless tests for the buttons that act on press (mode picker, DAILY,
## SOUND, the shop's tabs and cards): one touch presses them once. On a phone
## Godot delivers a touch to a button twice, as the touch and as the left
## click it emulates from it, so a toggle would switch on and straight back
## off. Run from the project folder:
##   godot --headless --path . --script res://tests/test_ui_press.gd
## Exit code 0 = all passed.

var _fails := 0


func _initialize() -> void:
	await process_frame  # root joins the tree on the first frame
	# Touches in window pixels land on the same viewport pixels.
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(720, 1280)
	await process_frame
	await _test_helper()
	await _test_hud()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


func _touch(at: Vector2) -> void:
	var down := InputEventScreenTouch.new()
	down.position = at
	down.pressed = true
	Input.parse_input_event(down)
	await process_frame
	var up := InputEventScreenTouch.new()
	up.position = at
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame
	await process_frame


func _click(at: Vector2) -> void:
	for pressed in [true, false]:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.position = at
		mb.global_position = at
		mb.pressed = pressed
		Input.parse_input_event(mb)
		await process_frame
	await process_frame


func _test_helper() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var b := Button.new()
	b.position = Vector2(100, 100)
	b.size = Vector2(200, 80)
	layer.add_child(b)
	var count := [0]
	UiKit.on_press(b, func() -> void: count[0] += 1)
	await process_frame
	_check(b.action_mode == BaseButton.ACTION_MODE_BUTTON_PRESS, "it acts on press")
	var mid := b.get_global_rect().get_center()
	await _touch(mid)
	_check(count[0] == 1, "a touch presses once (got %d)" % count[0])
	await _touch(mid)
	_check(count[0] == 2, "a second touch presses again (got %d)" % count[0])
	await _click(mid)
	_check(count[0] == 3, "a mouse click presses once (got %d)" % count[0])
	layer.queue_free()
	await process_frame


## The real start screen: DAILY and SOUND switch on with one touch and stay on.
func _test_hud() -> void:
	var hud: Hud = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	await process_frame
	hud.set_mode("zigzag", {}, 0)
	hud.show_start(0)
	await process_frame
	var counts := {}
	for sig in ["daily_pressed", "mute_pressed", "mode_pressed"]:
		var s: String = sig
		hud.connect(s, func(_a = null) -> void: counts[s] = counts.get(s, 0) + 1)
	for case in [["daily_pressed", hud._daily_button], ["mute_pressed", hud._mute]]:
		var b: Button = case[1]
		await _touch(b.get_global_rect().get_center())
		var got: int = counts.get(case[0], 0)
		_check(got == 1, "%s once per touch (got %d)" % [case[0], got])
	await _touch(hud._mode_buttons["tower"].get_global_rect().get_center())
	_check(counts.get("mode_pressed", 0) == 1, "a mode once per touch (got %d)" % counts.get("mode_pressed", 0))
	hud.queue_free()
	await process_frame
