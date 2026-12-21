class_name Intruso
extends RunRules
## INTRUSO: a test of 24 trains. A train of wagons comes down towards a ring;
## the wagons follow a pattern, one of them breaks it, and the player taps
## when that one is in the ring. Some trains have no intruder: then the right
## answer is not to tap. A mistake is counted, never fatal: the right answer
## shows for a moment and the next train comes. After train 24 the right
## answers, the harder ones worth more, give an IQ-style estimate (70-145,
## 100 = average): a game estimate, not a clinical test. No continue.
## Pure logic: no nodes, no drawing, testable headless. Distances are in design
## units (width 390), times in seconds; the view puts the ring at 72% of the
## screen.
##
## The 24 trains are always the same kind, train by train (BLUEPRINT): four
## blocks of six, harder and worth more block after block. The seed picks the
## details: shapes and values, the attribute a pattern drives where the family
## allows two, the lengths inside the block's range, which train of a block has
## no intruder and where the intruder sits. So every test has the same
## structure, and the daily one is the same on every phone.

signal judged(index: int, result: String, right: bool)
signal finished(iq: int)

enum Phase { ARRIVE, FEEDBACK, LEAVE, GAP, DONE }

const BASE_WIDTH := 390.0
const TRAINS := 24
const BLOCK := 6  ## trains per block
const WEIGHTS := [1, 2, 3, 4]  ## what a right answer is worth, per block
const SPEEDS := [80.0, 95.0, 110.0, 120.0]  ## how fast the trains come down, per block
const LENGTHS := [[9, 9], [12, 13], [16, 17], [16, 17]]  ## wagons per train, per block
const PITCH := 50.0  ## from one wagon to the next
const WAGON := 40.0  ## size of a wagon
## The wagons appear this far above the ring, on every screen: when a wagon
## enters the ring, the 6 after it are fully drawn above.
const FOG := 360.0
const FADE := 30.0  ## a wagon fades in over this distance below the fog line
## Passed wagons fade out this far below the ring (over FADE), on every screen:
## the shortest supported screen shows about 190 units below the ring.
const BELOW := 170.0
const GRACE := 0.12  ## a tap this late, just after the intruder left the ring, still takes it
const FEEDBACK_RIGHT := 0.5
const FEEDBACK_WRONG := 1.6  ## time to look at the ghost of the right wagon
const LEAVE_TIME := 0.3
const GAP_TIME := 0.5
const IQ_MIN := 70
const IQ_MAX := 145
## Share of the points (right answers, weighted) -> IQ, straight between the
## points. 100 is where a simulated first-timer lands on average (wrong 15%,
## 35%, 55%, 70% of the time in blocks 1-4): tune it again with real players.
const IQ_CURVE := [[0.25, 70.0], [0.47, 100.0], [0.80, 120.0], [1.0, 145.0]]
const RIGHT := ["hit", "pass"]
## What a wrong answer in INTRUSO is called, briefly, where it happened, and on the review of a test's mistakes.
const RESULT_WORDS := {
	"early": "REASON_EARLY",
	"late": "REASON_LATE",
	"wrong": "RESULT_WRONG",
	"false_alarm": "RESULT_NO_INTRUDER",
	"missed": "RESULT_MISSED",
}
## The kind of each of the 24 trains, the same in every test.
const BLUEPRINT := [
	IntrusoGrammar.Family.CONSTANT,
	IntrusoGrammar.Family.CONSTANT,
	IntrusoGrammar.Family.ALTERNATE,
	IntrusoGrammar.Family.ALTERNATE,
	IntrusoGrammar.Family.CYCLE3,
	IntrusoGrammar.Family.CYCLE3,
	IntrusoGrammar.Family.CYCLE3,
	IntrusoGrammar.Family.CYCLE4,
	IntrusoGrammar.Family.COUNT,
	IntrusoGrammar.Family.CYCLE4,
	IntrusoGrammar.Family.COUNT,
	IntrusoGrammar.Family.ROTATE,
	IntrusoGrammar.Family.ROTATE_DUAL,
	IntrusoGrammar.Family.ROTATE_DUAL,
	IntrusoGrammar.Family.DOUBLE_UP,
	IntrusoGrammar.Family.DOUBLE_UP,
	IntrusoGrammar.Family.MIRROR,
	IntrusoGrammar.Family.MIRROR,
	IntrusoGrammar.Family.ROTATE_DUAL,
	IntrusoGrammar.Family.DOUBLE_UP,
	IntrusoGrammar.Family.MIRROR,
	IntrusoGrammar.Family.MIRROR,
	IntrusoGrammar.Family.DUAL,
	IntrusoGrammar.Family.DUAL,
]

var trains: Array = []  ## of IntrusoGrammar.Train
var card: IntrusoGrammar.Train  ## the riddle of the share card, none of the 24
var ahead := 0  ## wagons fully drawn above one entering the ring
var ahead_max := 0  ## and above one leaving it
var current := 0  ## the train coming down, 0..23
var phase := Phase.ARRIVE
var phase_time := 0.0  ## seconds in the current phase
var travel := 0.0  ## how far the train has come since its first wagon was at the fog line
var correct := 0
var streak := 0  ## right answers in a row: the sound climbs, the IQ does not care
var iq := 0  ## the result, once the test is done


func _init(p_width := 720.0, p_seed := 0) -> void:
	unit = p_width / BASE_WIDTH
	ahead = floori((FOG - FADE - PITCH / 2.0) / PITCH)
	ahead_max = floori((FOG - FADE + PITCH / 2.0) / PITCH)
	var rng := RandomNumberGenerator.new()
	if p_seed == 0:
		rng.randomize()
	else:
		rng.seed = p_seed
	# One train per block has no intruder, never one of the first four: never
	# tapping is always worth the same 10 points of 60.
	var empty := []
	for b in TRAINS / BLOCK:
		empty.append(b * BLOCK + rng.randi_range(4 if b == 0 else 0, BLOCK - 1))
	var length := 0
	for i in TRAINS:
		var b := block_of(i)
		var lengths: Array = LENGTHS[b]
		# Never shorter than the train before.
		length = clampi(maxi(rng.randi_range(lengths[0], lengths[1]), length), lengths[0], lengths[1])
		var t := IntrusoGrammar.make_train(rng, BLUEPRINT[i], b, length, not (i in empty), ahead, ahead_max)
		t.weight = WEIGHTS[b]
		t.speed = SPEEDS[b]
		trains.append(t)
	card = IntrusoGrammar.make_card(rng.randi())


static func block_of(index: int) -> int:
	return floori(index / float(BLOCK))


## Seconds from when the first wagon of train `t` appears to when its intruder
## (or, with none, its last wagon) reaches the ring.
func read_time_for(t: int) -> float:
	var train: IntrusoGrammar.Train = trains[t]
	var k := train.intruder if train.intruder >= 0 else train.wagons.size() - 1
	return (FOG + k * PITCH) / train.speed


## Seconds a wagon of train `t` spends in the ring.
func window_for(t: int) -> float:
	return PITCH / (trains[t] as IntrusoGrammar.Train).speed


func train() -> IntrusoGrammar.Train:
	return trains[current]


## Where wagon `i` of the train is, from the ring: below it when positive.
func offset(i: int) -> float:
	return travel - FOG - i * PITCH


## The wagon in the ring (the closest to its centre, within half a step), -1: none.
func in_ring() -> int:
	var n := train().wagons.size()
	var i := roundi((travel - FOG) / PITCH)
	if i < 0 or i >= n or absf(offset(i)) > PITCH / 2.0:
		return -1
	return i


## The one control: "it is this one". The first tap that picks a wagon is the
## answer of the train; any other tap does nothing.
func tap() -> Dictionary:
	if not started or not alive or phase != Phase.ARRIVE:
		return {}
	var j := in_ring()
	var t := train()
	var k := t.intruder
	# The tolerance holds for an intruder in last place too, with no wagon in
	# the ring after it.
	if j < 0 and k == t.wagons.size() - 1 and offset(k) > PITCH / 2.0:
		if offset(k) - PITCH / 2.0 <= GRACE * t.speed:
			return _judge("hit", k)
	if j < 0:
		return {}
	if k < 0:
		return _judge("false_alarm", j)
	# Right after the intruder left the ring, the tap was meant for it.
	if j == k + 1 and offset(k) - PITCH / 2.0 <= GRACE * t.speed:
		j = k
	if j == k:
		return _judge("hit", j)
	if j == k - 1:
		return _judge("early", j)
	if j == k + 1:
		return _judge("late", j)
	return _judge("wrong", j)


func update(delta: float) -> void:
	if not started or not alive:
		return
	phase_time += delta
	var t := train()
	match phase:
		Phase.ARRIVE:
			travel += t.speed * delta
			_judge_without_tap()
		Phase.FEEDBACK:
			if phase_time >= (FEEDBACK_RIGHT if t.result in RIGHT else FEEDBACK_WRONG):
				_set_phase(Phase.LEAVE)
		Phase.LEAVE:
			# The rest of the train flies off downwards.
			travel += (FOG + t.wagons.size() * PITCH) / LEAVE_TIME * delta
			if phase_time >= LEAVE_TIME:
				_set_phase(Phase.GAP)
		Phase.GAP:
			if phase_time >= GAP_TIME:
				_next()


func can_revive() -> bool:
	return false


func revive() -> bool:
	return false


## The trains answered wrong, in test order (the review shows them). A train
## not judged yet is no mistake.
func mistakes() -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in trains.size():
		var result: String = trains[i].result
		if result != "" and not result in RIGHT:
			out.append(i)
	return out


## The share of the points taken: right answers, weighted by their block.
func raw() -> float:
	var points := 0
	var total := 0
	for t in trains:
		total += t.weight
		if t.result in RIGHT:
			points += t.weight
	return points / float(total) if total > 0 else 0.0


static func iq_for(raw_score: float) -> int:
	var value: float = IQ_CURVE[0][1]
	for i in range(1, IQ_CURVE.size()):
		var a: Array = IQ_CURVE[i - 1]
		var b: Array = IQ_CURVE[i]
		if raw_score <= a[0]:
			break
		value = lerpf(a[1], b[1], clampf((raw_score - a[0]) / (b[0] - a[0]), 0.0, 1.0))
	return clampi(roundi(value), IQ_MIN, IQ_MAX)


## "below" under 85, "average" up to 114, "above" up to 129, "high" from 130.
static func band_for(value: int) -> String:
	if value >= 130:
		return "high"
	if value >= 115:
		return "above"
	if value >= 85:
		return "average"
	return "below"


## No tap: the intruder went by once the wagon after it left the ring (or,
## when it is the last wagon, once the tolerance is over); a train with no
## intruder is right once its last wagon has gone.
func _judge_without_tap() -> void:
	var t := train()
	var k := t.intruder
	var n := t.wagons.size()
	if k < 0:
		if offset(n - 1) > PITCH / 2.0:
			_judge("pass", -1)
	elif k + 1 < n:
		if offset(k + 1) > PITCH / 2.0:
			_judge("missed", -1)
	elif offset(k) > PITCH / 2.0 + GRACE * t.speed:
		_judge("missed", -1)


func _judge(result: String, tapped: int) -> Dictionary:
	var t := train()
	t.result = result
	t.tapped = tapped
	var right := result in RIGHT
	if right:
		correct += 1
		streak += 1
	else:
		streak = 0
	score = current + 1
	_set_phase(Phase.FEEDBACK)
	scored.emit(score)
	judged.emit(current, result, right)
	return {"index": current, "result": result, "right": right}


func _next() -> void:
	if current >= TRAINS - 1:
		phase = Phase.DONE
		iq = iq_for(raw())
		alive = false
		reason = "done"
		finished.emit(iq)
		return
	current += 1
	travel = 0.0
	_set_phase(Phase.ARRIVE)


func _set_phase(p: Phase) -> void:
	phase = p
	phase_time = 0.0
