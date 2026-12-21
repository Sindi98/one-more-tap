class_name Goal
extends RefCounted
## The game over's next goal, pure rules: how many points beat a best that is
## close (the record line says "4 TO GO"), and the look a score still unlocks
## in a mode ("ICE AT 25: 22 TO GO"). Testable headless.

const CLOSE := 0.2  ## a gap shows when it is at most this share of the best


## The points that make a new best after a run of `score` against `best` (a
## tie is not a record), when they are close enough to show; 0 otherwise: no
## best yet, a record, or too far.
static func gap(score: int, best: int) -> int:
	if best <= 0 or score > best:
		return 0
	var left := best - score + 1
	return left if left <= ceili(best * CLOSE) else 0


## The id of the look a score in `mode` still unlocks with this `best` (the
## nearest, if several), or "" when none is left.
static func next_look(mode: String, best: int) -> String:
	var found := ""
	var at := 0
	for id in Catalog.LOOKS:
		var unlock: Array = Catalog.LOOKS[id].get("unlock", [])
		if unlock.is_empty() or unlock[0] != mode or best >= int(unlock[1]):
			continue
		if found.is_empty() or int(unlock[1]) < at:
			found = id
			at = int(unlock[1])
	return found
