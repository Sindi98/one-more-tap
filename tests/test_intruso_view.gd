extends SceneTree
## Headless tests for the INTRUSO view: where the ring and the wagons are on
## screen, that no wagon shows before the start or during a pause, and that a
## train draws without errors. Run from the project folder:
##   godot --headless --path . --script res://tests/test_intruso_view.gd
## Exit code 0 = all passed.

const IntrusoScript := preload("res://scripts/intruso.gd")
const ViewScript := preload("res://scripts/intruso_view.gd")
const FxScript := preload("res://scripts/fx.gd")

var _fails := 0


func _initialize() -> void:
	await process_frame
	await _test_pause_hides_wagons()
	await _test_geometry()
	await _test_ring_only_during_the_test()
	await _test_draws_without_errors()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


func _view(rules) -> Node2D:
	var view = ViewScript.new()
	view.fx = FxScript.new()
	root.add_child(view.fx)
	root.add_child(view)
	view.reset(rules)
	return view


func _free(view) -> void:
	view.fx.queue_free()
	view.queue_free()
	await process_frame


func _test_pause_hides_wagons() -> void:
	var rules = IntrusoScript.new(720.0, 7)
	var view = _view(rules)
	_check(not view.shows_wagons(), "no wagons on the start screen: the train is not to be studied")
	rules.start()
	_check(view.shows_wagons(), "wagons once the test runs")
	view.paused = true
	_check(not view.shows_wagons(), "no wagons while paused")
	var travel: float = rules.travel
	for i in 60:
		rules.update(0.0)  # paused: game.gd does not move the rules on
	_check(rules.travel == travel, "the train does not move while paused")
	await _free(view)


func _test_geometry() -> void:
	var rules = IntrusoScript.new(720.0, 7)
	var view = _view(rules)
	rules.start()
	var k: int = rules.train().intruder if rules.train().intruder >= 0 else 0
	rules.travel = IntrusoScript.FOG + k * IntrusoScript.PITCH  # wagon k right in the ring
	_check(is_equal_approx(rules.offset(k), 0.0), "wagon k is in the ring")
	_check(is_equal_approx(view.wagon_world(k).y, view.ring_world().y), "and drawn on it")
	_check(view.wagon_world(k + 1).y < view.ring_world().y, "the next one is above")
	_check(is_equal_approx(view.ring_world().x, 360.0), "the ring is in the middle of 720")
	var target: Vector2 = view.camera_target(Vector2(720, 1280), false)
	var on_screen: float = view.ring_world().y - (target.y - 640.0)
	_check(absf(on_screen - 0.72 * 1280.0) < 0.5, "the ring at 72%% of the screen (%.1f)" % on_screen)
	var tall: Vector2 = view.camera_target(Vector2(720, 1560), false)
	_check(absf(view.ring_world().y - (tall.y - 780.0) - 0.72 * 1560.0) < 0.5, "also on a taller screen")
	_check(view.ball_position() == view.ring_world(), "sparks in the ring while a train comes")
	await _free(view)


## The ring is drawn only while the test runs: on the start screen and the
## result it would sit under the hearts and the RETRY button.
func _test_ring_only_during_the_test() -> void:
	var rules = IntrusoScript.new(720.0, 7)
	var view = _view(rules)
	_check(not view.shows_ring(), "no ring on the start screen")
	rules.start()
	_check(view.shows_ring(), "the ring while the test runs")
	view.paused = true
	_check(view.shows_ring(), "the ring stays in a pause (only the wagons hide)")
	view.paused = false
	rules.phase = IntrusoScript.Phase.DONE
	_check(not view.shows_ring(), "no ring under the result")
	# the word of a feedback goes beside the train, not over the answer
	var word: Vector2 = view.word_position()
	_check(word.x < view.ring_world().x - IntrusoScript.WAGON * rules.unit, "the feedback word sits left of the train")
	await _free(view)


## A whole first train answered by the oracle, a wrong one with its ghost, and
## the end of the test, drawn frame after frame: the runner fails on any
## SCRIPT ERROR this prints.
func _test_draws_without_errors() -> void:
	var rules = IntrusoScript.new(720.0, 11)
	var view = _view(rules)
	view.view_rect = Rect2(Vector2(0, -922), Vector2(720, 1280))
	rules.start()
	var frames := 0
	while rules.current < 2 and frames < 4000:
		var t = rules.train()
		var want: int = t.intruder if rules.current == 0 else t.intruder - 2
		if rules.phase == IntrusoScript.Phase.ARRIVE and t.intruder >= 0 and rules.in_ring() == want:
			rules.tap()
		rules.update(1.0 / 60.0)
		view.tick(1.0 / 60.0)
		if rules.phase == IntrusoScript.Phase.FEEDBACK and not t.result in IntrusoScript.RIGHT:
			_check(view.ball_position() != view.ring_world(), "sparks where the answer was")
		await process_frame
		frames += 1
	_check(rules.current >= 2, "two trains went by (%d frames)" % frames)
	await _free(view)
