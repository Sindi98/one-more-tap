extends SceneTree
## Headless tests for the buttons that act on press (mode picker, DAILY,
## SOUND, the shop's tabs and cards): one touch presses them once, two quick
## taps twice, even when both arrive in the same frame. On a phone Godot
## delivers a touch to a button twice, as the touch and as the left click it
## emulates from it, so a toggle would switch on and straight back off. Run
## from the project folder:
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
	await _test_result_then_over_restores_panel()
	await _test_shop()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


## Two whole taps parsed before a frame: what a phone sends during a hitch.
func _double_tap_in_one_frame(at: Vector2) -> void:
	for pressed in [true, false, true, false]:
		var ev := InputEventScreenTouch.new()
		ev.position = at
		ev.pressed = pressed
		Input.parse_input_event(ev)
	await process_frame
	await process_frame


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
	await _double_tap_in_one_frame(mid)
	_check(count[0] == 5, "two taps in one frame press twice (got %d)" % count[0])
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
	var modes: int = counts.get("mode_pressed", 0)
	_check(modes == 1, "a mode once per touch (got %d)" % modes)
	# Four modes in one row, all on a 720 wide screen.
	_check(hud._mode_buttons.size() == 4, "four modes in the picker")
	for m in hud._mode_buttons:
		var r: Rect2 = hud._mode_buttons[m].get_global_rect()
		_check(r.position.x >= 0.0 and r.end.x <= 720.0, "%s inside the screen (%s)" % [m, r])
	var picked := []
	hud.mode_pressed.connect(func(m: String) -> void: picked.append(m))
	await _touch(hud._mode_buttons["intruso"].get_global_rect().get_center())
	_check(picked == ["intruso"], "INTRUSO once per touch (got %s)" % [picked])
	# Two quick taps on SOUND: off and back on, even in the same frame.
	await _double_tap_in_one_frame(hud._mute.get_global_rect().get_center())
	var mutes: int = counts.get("mute_pressed", 0)
	_check(mutes == 3, "two taps on SOUND in one frame press it twice (got %d)" % mutes)
	hud.queue_free()
	await process_frame


## The INTRUSO result reuses the game over panel: another mode's game over
## must look as before (red reason, no IQ bar, CONTINUE offered). RETRY on the
## result acts on release, so the touch does not answer the first train.
func _test_result_then_over_restores_panel() -> void:
	var hud: Hud = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	await process_frame
	hud.set_mode("intruso", {}, 0)
	hud.show_result(118, 0, true, 19, "", true)
	await process_frame
	_check(hud._iq_bar.visible and hud._disclaimer.visible, "result: IQ bar and disclaimer")
	_check(not hud._continue.visible and not hud._tap_hint.visible, "result: no CONTINUE, no tap hint")
	_check(hud._final.text == "118", "result: the IQ")
	var retries := [0]
	hud.retry_pressed.connect(func() -> void: retries[0] += 1)
	var at := hud._retry.get_global_rect().get_center()
	var down := InputEventScreenTouch.new()
	down.position = at
	down.pressed = true
	Input.parse_input_event(down)
	await process_frame
	await process_frame
	_check(retries[0] == 0, "RETRY does nothing on the press alone")
	var up := InputEventScreenTouch.new()
	up.position = at
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame
	await process_frame
	_check(retries[0] == 1, "RETRY on release, once (got %d)" % retries[0])
	hud.set_mode("zigzag", {}, 0)
	hud.show_over(5, 3, true, "late", "x", [], "video", 0, true)
	await process_frame
	_check(hud._reason.label_settings.font_color == Hud.HOT, "game over: the reason is red again")
	_check(not hud._iq_bar.visible and not hud._disclaimer.visible, "game over: no IQ bar, no disclaimer")
	_check(hud._continue.visible and hud._tap_hint.visible, "game over: CONTINUE and the tap hint are back")
	hud.queue_free()
	await process_frame


## The shop: a tab and a card each picked once per touch (each pick shows its
## look on the game behind: look_previewed).
func _test_shop() -> void:
	var shop := Shop.new()
	root.add_child(shop)
	var hud: Hud = load("res://scripts/hud.gd").new()
	root.add_child(hud)
	await process_frame
	var panel: ShopPanel = hud.shop_panel
	panel.setup(shop, {"zigzag": 0, "tower": 0, "runner": 0})
	hud.show_overlay(panel)
	panel.open("colors")
	await process_frame
	await process_frame
	var picks := []
	panel.look_previewed.connect(func(id: String) -> void: picks.append(id))
	await _touch(panel._tabs["ball"].get_global_rect().get_center())
	_check(panel._tab == "ball", "the tab opens")
	_check(picks.size() == 1, "a tab once per touch (got %d)" % picks.size())
	await process_frame  # the new cards take their place in the grid
	var ids: Array = panel._cards.keys()
	var card: Button = panel._cards[ids[1]]
	picks.clear()
	await _touch(card.get_global_rect().get_center())
	_check(picks == [ids[1]], "a card once per touch (got %s)" % [picks])
	hud.queue_free()
	shop.queue_free()
	await process_frame
