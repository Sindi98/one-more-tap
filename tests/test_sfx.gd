extends SceneTree
## Headless tests for the synthesised sound effects (Sfx): the PERFECT scale.
## Run from the project folder:
##   godot --headless --path . --script res://tests/test_sfx.gd
## Exit code 0 = all passed.

var _fails := 0


func _initialize() -> void:
	var sfx := Sfx.new()
	root.add_child(sfx)
	await process_frame
	_test_scale_keeps_moving()
	_test_scale_gets_quieter(sfx)
	sfx.queue_free()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


## Past the 13th note the scale used to hold its shrillest note for the rest of
## the streak: it now cycles the top five.
func _test_scale_keeps_moving() -> void:
	_check(Sfx.perfect_index(1) == 0, "x1: the first note")
	_check(Sfx.perfect_index(13) == 12, "x13: the top note")
	_check(Sfx.perfect_index(14) == 8, "x14: back down to the 9th")
	_check(Sfx.perfect_index(18) == 12, "x18: the top again")
	_check(Sfx.perfect_index(19) == 8, "x19: and down")
	var top := 0
	for c in range(1, 61):
		top = maxi(top, Sfx.perfect_index(c))
	_check(top == 12, "never past the top note")
	var repeats := 0
	for c in range(14, 61):
		if Sfx.perfect_index(c) == Sfx.perfect_index(c - 1):
			repeats += 1
	_check(repeats == 0, "no note twice in a row past x13")


func _peak(wav: AudioStreamWAV) -> int:
	var data := wav.data
	var peak := 0
	for i in range(0, data.size() - 1, 2):
		peak = maxi(peak, absi(data.decode_s16(i)))
	return peak


## Higher notes sounded louder and harsher: the top is about 3 dB under the
## bottom, so each step sounds as loud as the last.
func _test_scale_gets_quieter(sfx: Sfx) -> void:
	var low := _peak(sfx._perfect[0])
	var high := _peak(sfx._perfect[12])
	var db := 20.0 * log(float(low) / float(high)) / log(10.0)
	_check(db >= 2.5 and db <= 3.5, "the top note is 2.5-3.5 dB under the first (got %.2f dB)" % db)
