extends SceneTree
## A simulated DINO player, for tuning: not part of tools/run_tests.sh.
##   godot --headless --path . --script res://tools/dino_sim.gd -- <sigma_ms> <runs> <react_ms> <cap_s>
## The bot aims each take-off at the middle of its window, with a Gaussian
## error of <sigma_ms>; it taps at least 120 ms apart, and no sooner than
## <react_ms> (plus the size of its error) after an obstacle comes within
## 0.86 of a 720-wide screen. It never jumps a high bird. Runs stop at
## <cap_s>. Seeds 1000 + i, rng seed 777: the same runs every time.
## Every number is the bot's, not a person's: it reads birds perfectly, and what
## a short view of the road costs a person is not in it.
## Typical models: novice 60 ms, ordinary 40 ms, sharp 25 ms, all with 300 ms.

const DT := 1.0 / 60.0
const MIN_GAP := 0.12
const BANDS := [[0, 99], [100, 299], [300, 499], [500, 999], [1000, 1499], [1500, 1999], [2000, 2499], [2500, 2999], [3000, 3999], [4000, 4999]]
const STEP := 50  ## points per step of step_shares
const STEPS := 10

var rng := RandomNumberGenerator.new()
var sigma := 0.04
var react := 0.3
var cap := 900.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	sigma = float(args[0]) / 1000.0
	var runs := int(args[1])
	react = float(args[2]) / 1000.0
	cap = float(args[3])
	rng.seed = 777
	var scores: Array = []
	var times: Array = []
	var died: Array = []  # score at death, or -1 if alive at the cap
	var band_time: Array = []
	var band_deaths: Array = []
	for b in BANDS:
		band_time.append(0.0)
		band_deaths.append(0)
	for i in runs:
		var res := _play(1000 + i, band_time)
		scores.append(res["score"])
		times.append(res["time"])
		died.append(res["score"] if not res["alive"] else -1)
		if not res["alive"]:
			var bi := _band(res["score"])
			if bi >= 0:
				band_deaths[bi] += 1
	var n := float(runs)
	var sorted_scores := scores.duplicate()
	sorted_scores.sort()
	var sorted_times := times.duplicate()
	sorted_times.sort()
	print("runs %d" % runs)
	print("median_points %d" % sorted_scores[runs / 2])
	print("p10_time %.1f" % sorted_times[runs / 10])
	print("median_time %.1f" % sorted_times[runs / 2])
	print("p90_time %.1f" % sorted_times[runs * 9 / 10])
	print("before_100 %.0f" % (100.0 * died.filter(func(s: int) -> bool: return s >= 0 and s < 100).size() / n))
	print("reach_500 %.0f" % (100.0 * scores.filter(func(s: int) -> bool: return s >= 500).size() / n))
	print("over_300s %.0f" % (100.0 * times.filter(func(t: float) -> bool: return t > 300.0).size() / n))
	var shares := PackedStringArray()
	for k in STEPS:
		var lo := k * STEP
		var alive := scores.filter(func(s: int) -> bool: return s >= lo).size()
		var ended := died.filter(func(s: int) -> bool: return s >= lo and s < lo + STEP).size()
		shares.append("%.0f" % (100.0 * ended / alive) if alive > 0 else "-")
	print("step_shares ", " ".join(shares))
	var per_min := PackedStringArray()
	for b in BANDS.size():
		var mins: float = band_time[b] / 60.0
		per_min.append("%d-%d:%s" % [BANDS[b][0], BANDS[b][1], "%.2f" % (band_deaths[b] / mins) if mins > 0.5 else "-"])
	print("deaths_per_min ", " ".join(per_min))
	quit()


func _band(score: int) -> int:
	for b in BANDS.size():
		if score >= BANDS[b][0] and score <= BANDS[b][1]:
			return b
	return -1


func _err() -> float:
	return rng.randfn(0.0, sigma)


## The runner's jump at speed v: [gravity, take-off speed], scaled.
func _jump(r: Runner, v: float) -> Array:
	if r.has_method("jump_gravity"):
		return [r.call("jump_gravity", v), r.call("jump_speed", v)]
	return [Runner.GRAVITY * r.unit, Runner.JUMP_V * r.unit]


## The gravity of the jump under way.
func _gravity_now(r: Runner) -> float:
	if r.has_method("jump_gravity"):
		return r.get("jump_g")
	return Runner.GRAVITY * r.unit


func _next_to_jump(r: Runner) -> Runner.Obstacle:
	var me := r.dino_box()
	for o in r.obstacles:
		if o.kind == Runner.Kind.BIRD_HIGH:
			continue
		if o.hitbox(Runner.HIT_INSET * r.unit).end.x > me.position.x:
			return o
	return null


## Seconds to wait before the middle of the take-off window for `o`.
func _wait_for(r: Runner, o: Runner.Obstacle) -> float:
	var me := r.dino_box()
	var box := o.hitbox(Runner.HIT_INSET * r.unit)
	var v := r.speed_at(r.x)
	var p := _jump(r, v)
	var g: float = p[0]
	var v0: float = p[1]
	var need := box.end.y - Runner.DINO_HIT.position.y * r.unit
	var root := sqrt(maxf(0.0, v0 * v0 - 2.0 * g * need))
	var t1 := (v0 - root) / g
	var t2 := (v0 + root) / g
	var t_enter := (box.position.x - me.end.x) / v
	var t_exit := (box.end.x - me.position.x) / v
	return ((t_exit - t2) + (t_enter - t1)) * 0.5


func _play(s: int, band_time: Array) -> Dictionary:
	var r := Runner.new(720.0, s)
	r.start()
	var t := 0.0
	var plan := INF
	var planned := -1
	var last_tap := -10.0
	var seen := {}
	while r.alive and t < cap:
		var o := _next_to_jump(r)
		if o != null and not seen.has(o.index) and o.x - r.x <= 0.86 * 720.0:
			seen[o.index] = t
		if o != null and planned != o.index and seen.has(o.index):
			var ideal := t + _wait_for(r, o)
			plan = maxf(ideal + _err(), last_tap + MIN_GAP)
			plan = maxf(plan, seen[o.index] + react + absf(_err()))
			planned = o.index
		if t + DT >= plan:
			r.tap()
			last_tap = t
			plan = INF
		var bi := _band(r.score)
		if bi >= 0:
			band_time[bi] += DT
		r.update(DT)
		t += DT
	return {"score": r.score, "time": t, "alive": r.alive}
