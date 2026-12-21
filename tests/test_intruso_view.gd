extends SceneTree
## Headless tests for the INTRUSO view: where the ring and the wagons are on
## screen, that no wagon shows before the start or during a pause, and that a
## train draws without errors. Run from the project folder:
##   godot --headless --path . --script res://tests/test_intruso_view.gd
## Exit code 0 = all passed.

const IntrusoScript := preload("res://scripts/intruso.gd")
const ReviewStripScript := preload("res://scripts/review_strip.gd")
const ViewScript := preload("res://scripts/intruso_view.gd")
const FxScript := preload("res://scripts/fx.gd")

var _fails := 0


func _initialize() -> void:
	await process_frame
	await _test_pause_hides_wagons()
	await _test_geometry()
	await _test_ring_only_during_the_test()
	await _test_same_train_on_every_screen()
	_test_ghost_shows_what_was_expected()
	_test_dots_are_readable()
	await _test_words_fit_beside_the_train()
	await _test_draws_without_errors()
	_test_strip_geometry()
	await _test_strip_marks()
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


## A taller phone sees more background, not more train: wagons fade in at
## the fog line and out at a fixed distance below the ring, whatever the
## screen's height.
func _test_same_train_on_every_screen() -> void:
	var rules = IntrusoScript.new(720.0, 7)
	var view = _view(rules)
	rules.start()
	var shown := []
	for h in [1280.0, 1560.0]:
		view.view_rect = Rect2(Vector2(0, -0.72 * h), Vector2(720, h))
		var row := []
		var below: float = IntrusoScript.BELOW
		for y in [-IntrusoScript.FOG - 1.0, -IntrusoScript.FOG + IntrusoScript.FADE, 0.0, below - IntrusoScript.FADE, below + 1.0]:
			rules.travel = IntrusoScript.FOG + y  # wagon 0 at offset y
			row.append(view.wagon_alpha(0))
		shown.append(row)
	_check(shown[0] == shown[1], "the same wagons on a short and a tall screen (%s / %s)" % shown)
	var row: Array = shown[0]
	_check(row[0] == 0.0 and row[1] == 1.0 and row[2] == 1.0, "hidden above the fog, fully drawn below it")
	_check(row[3] == 1.0 and row[4] == 0.0, "gone beyond %.0f below the ring" % IntrusoScript.BELOW)
	await _free(view)


## The ghost is the whole wagon that should have been there: its dots and
## its fill too, not only the outline of its shape (in the last block the
## mistake is often in the dots).
func _test_ghost_shows_what_was_expected() -> void:
	var G := preload("res://scripts/intruso_grammar.gd")
	var w = G.Wagon.new(G.Shape.HEXAGON, 0, 4, true)
	var ghost: Dictionary = WagonArt.parts(w, Vector2.ZERO, 74.0, true)
	_check(ghost["ghost"] and ghost["dots"].size() == 4, "the ghost shows its 4 dots")
	_check(ghost["filled"], "and that it is filled")
	var hollow: Dictionary = WagonArt.parts(G.Wagon.new(G.Shape.SQUARE, 0, 0, false), Vector2.ZERO, 74.0, true)
	_check(hollow["dots"].is_empty() and not hollow["filled"], "an empty outlined ghost stays so")


## Dots decide many trains of the last block: big enough to count at a glance,
## inside the box, clear of the shape.
func _test_dots_are_readable() -> void:
	var G := preload("res://scripts/intruso_grammar.gd")
	var size := IntrusoScript.WAGON * 720.0 / IntrusoScript.BASE_WIDTH
	for shape in G.Shape.values():
		var p: Dictionary = WagonArt.parts(G.Wagon.new(shape, 1, 4, true), Vector2.ZERO, size, false)
		var r: float = p["dot_radius"]
		_check(r * 2.0 >= 11.0, "dots at least 11 px across at 720 (%.1f)" % (r * 2.0))
		var shape_bottom := -INF
		for q in p["shape"]:
			shape_bottom = maxf(shape_bottom, q.y)
		for d in p["dots"]:
			_check(absf(d.x) + r <= size * 0.5 and d.y + r <= size * 0.5, "dots inside the box")
			_check(d.y - r > shape_bottom, "dots clear of the shape %d" % shape)


## The word of a feedback must fit beside the train in every language, or the
## clamp at the screen edge pushes it over the wagons.
func _test_words_fit_beside_the_train() -> void:
	var rules = IntrusoScript.new(720.0, 7)
	var view = _view(rules)
	view.fx.reset(rules.unit)  # as the game does: labels at the game's size
	view.view_rect = Rect2(Vector2(0, -922), Vector2(720, 1280))
	rules.start()
	var room: float = view.word_room()
	_check(room > 150.0, "room for a word beside the train (%.0f)" % room)
	for word in ["DEMASIADO PRONTO", "DEMASIADO TARDE", "NENHUM INTRUSO", "CE N'ÉTAIT PAS ÇA", "NICHT DIESER"]:
		var size: int = view.fx.text_size(word, room)
		var width: float = view.fx.text_width(word, size)
		_check(width <= room, "%s fits in %.0f (%.0f at %d)" % [word, room, width, size])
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


# --- the review: a train at rest ---------------------------------------------


## A train of `n` wagons with an odd one, from the tests of a few seeds.
func _train_of(n: int, with_intruder := true):
	for seed in range(11, 60):
		for t in IntrusoScript.new(720.0, seed).trains:
			if t.wagons.size() == n and (t.intruder >= 0) == with_intruder:
				return t
	return null


func _box(c: Vector2) -> Rect2:
	var half := ReviewStripScript.SLOT * 0.36
	return Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0)


func _test_strip_geometry() -> void:
	var size: Vector2 = ReviewStripScript.SIZE
	var whole := Rect2(Vector2.ZERO, size)
	for n in [9, 17]:
		var t = _train_of(n)
		_check(t != null, "a %d-wagon train with an odd one exists" % n)
		if t == null:
			continue
		var strip = ReviewStripScript.new()
		strip.set_train(t, Color.CYAN)
		_check(strip.custom_minimum_size == size, "%d wagons: the strip keeps one size (%s)" % [n, strip.custom_minimum_size])
		var boxes := []
		for i in n:
			var b := _box(strip.wagon_center(i))
			_check(whole.encloses(b), "%d wagons: wagon %d inside the strip" % [n, i])
			for other in boxes:
				_check(not b.intersects(other), "%d wagons: wagon %d overlaps no other" % [n, i])
			boxes.append(b)
		for i in mini(n, ReviewStripScript.PER_ROW):
			_check(is_equal_approx(strip.wagon_center(i).y, strip.wagon_center(0).y), "%d wagons: the first row is one line" % n)
		if n > ReviewStripScript.PER_ROW:
			var first: Vector2 = strip.wagon_center(0)
			var next: Vector2 = strip.wagon_center(ReviewStripScript.PER_ROW)
			_check(is_equal_approx(next.x, first.x) and next.y > first.y, "%d wagons: wagon 9 starts the next row" % n)
		_check(strip.has_ghost(), "%d wagons: the odd one has its dashed wagon" % n)
		var g: Vector2 = strip.ghost_center()
		var odd: Vector2 = strip.wagon_center(t.intruder)
		_check(is_equal_approx(g.x, odd.x) and g.y > odd.y, "%d wagons: the dashed wagon sits under the odd one" % n)
		_check(whole.encloses(_box(g)), "%d wagons: the dashed wagon inside the strip" % n)
		for b in boxes:
			_check(not _box(g).intersects(b), "%d wagons: the dashed wagon covers no wagon" % n)
		strip.free()


func _test_strip_marks() -> void:
	var t = _train_of(9)
	var k: int = t.intruder
	var strip = ReviewStripScript.new()
	root.add_child(strip)
	t.result = "late"
	t.tapped = k + 1 if k + 1 < t.wagons.size() else k - 1
	strip.set_train(t, Color.CYAN)
	_check(strip.frame_index() == t.tapped and strip.has_ghost(), "a late tap: the frame on the wagon tapped, the dashed wagon shown")
	await process_frame
	t.result = "missed"
	t.tapped = -1
	strip.set_train(t, Color.CYAN)
	_check(strip.frame_index() == k, "it went by: the frame on the odd one")
	await process_frame
	var empty = _train_of(9, false)
	_check(empty != null, "a 9-wagon train with no odd one exists")
	if empty != null:
		empty.result = "false_alarm"
		empty.tapped = 2
		strip.set_train(empty, Color.CYAN)
		_check(strip.frame_index() == 2 and not strip.has_ghost(), "a false alarm: the frame on the wagon tapped, no dashed wagon")
		await process_frame
	strip.queue_free()
	await process_frame
