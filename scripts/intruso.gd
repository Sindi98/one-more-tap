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
## blocks of six, harder and worth more block after block. The seed picks only
## the shapes, the values, the lengths and where the intruder sits, so every
## test is as hard as any other and the daily one is the same on every phone.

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
const FOG := 300.0  ## the wagons appear this far above the ring, on every screen
const GRACE := 0.12  ## a tap this late, just after the intruder left the ring, still takes it
const FEEDBACK_RIGHT := 0.5
const FEEDBACK_WRONG := 1.6  ## time to look at the ghost of the right wagon
const LEAVE_TIME := 0.3
const GAP_TIME := 0.5
const IQ_MIN := 70
const IQ_MAX := 145
## Share of the points (right answers, weighted) -> IQ, straight between the
## points. Starting values: tuned in play (see the README).
const IQ_CURVE := [[0.25, 70.0], [0.55, 100.0], [0.80, 120.0], [1.0, 145.0]]
const RIGHT := ["hit", "pass"]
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
var ahead := 0  ## wagons the player sees above the ring


func _init(p_width := 720.0, p_seed := 0) -> void:
	unit = p_width / BASE_WIDTH
	ahead = floori(FOG / PITCH)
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
		var t := IntrusoGrammar.make_train(rng, BLUEPRINT[i], b, length, not (i in empty), ahead)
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
