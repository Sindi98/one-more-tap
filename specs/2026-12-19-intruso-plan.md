# INTRUSO Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add INTRUSO, a fourth mode: a 24-train odd-one-out test with one tap, ending in an IQ-style result (70-145), with its own daily challenge (first attempt only) and share card.

**Architecture:** Pure-logic grammar (`IntrusoGrammar`: wagons, periodic readings, fairness check, generator) under pure-logic rules (`Intruso extends RunRules`: 24 trains, phases, taps, IQ), both headless-testable. They are drawn by `IntrusoView extends ModeView` with a shared `WagonArt` painter (also used by the share card), and wired into `game.gd`, `hud.gd`, `daily.gd`, `share_card.gd` through small, mode-gated branches (`MODES[mode].get("test", false)`).

**Tech Stack:** Godot 4.7.1, GDScript with static typing as in the existing scripts, headless SceneTree tests run by `tools/run_tests.sh`.

**Spec:** `specs/2026-12-19-intruso-design.md` (Italian). Read it with this plan: it holds the why and the player-facing behaviour; this plan holds names, values and tests.

## Global Constraints

- Godot 4.7.1. After adding any `class_name` or any `strings.csv` key, run `godot --headless --path . --import` before running tests (a new class_name is not found by `--script` runs until then).
- Every test file prints `all tests passed` on success and quits with 1 on failure; `tools/run_tests.sh` must end with `all test files passed`.
- No colour is ever a wagon attribute. Wagons are drawn with the theme hue (`view.hue`), errors in `ModeView.HOT`.
- Rules never read the screen height, the time of day or input history to generate trains; all 24 trains and the card train come from the seed, in `_init`.
- Any button that starts or restarts a test acts on release (`ACTION_MODE_BUTTON_RELEASE`). Mode picker buttons keep `UiKit.on_press`.
- Every new on-screen text is a key in `assets/i18n/strings.csv` with all six columns `en,it,es,pt,de,fr`. Italian and English as given in this plan; write es/pt/de/fr in the same register. In German write "SS", not "ß". The IQ abbreviation is QI (it, fr, pt), IQ (en, de), CI (es). Mode names: it INTRUSO, en ODD ONE, es INTRUSO, pt INTRUSO, de ANDERS, fr INTRUS.
- Width limits (720 px base): mode names at Bungee 26 at most about 132 px of text; RULES lines at most 45 characters; the disclaimer at body 24 at most about 600 px.
- The IQ never depends on time, tap speed or streaks: only on which trains were right.
- Marks and wagons are drawn in code: the fonts (Bungee, Chakra Petch) have no ✓ ✗ ● ○ □ ◇ glyphs.
- Never claim to measure intelligence in any text: the disclaimer "Stima di gioco, non è un test clinico" shows under every result.
- Commits end with the session's attribution lines; no model names in commits.

## Review Focus

1. **Fresh install opened on INTRUSO** (no `user://save.cfg`, saved mode intruso, or the INTRUSO button pressed first): no crash, start screen shows "Scopri il tuo QI". Test: Task 7 `_test_fresh_install`.
2. **A stray tap right after train 24** (the double tap that answered it, a tap during the end pause, taps on the result screen): the result stays, no new test starts, no life is spent. Test: Task 7 `_test_result_is_not_thrown_away`.
3. **Pause in the middle of a train** (notification shade, app switch): wagons are hidden while paused, the train does not move, and the tap that resumes is not an answer. Tests: Task 5 `_test_pause_hides_wagons`, Task 8 `_test_resume_tap_is_not_an_answer`.
4. **Back to another mode after a result**: ZIGZAG's game over panel has its red reason title again, no IQ bar, no disclaimer, CONTINUE offers work. Test: Task 7 `_test_result_then_over_restores_panel`.
5. **Daily attempt interrupted** (app killed mid-test, date moved forward and back): today's attempt stays used after reload, a later attempt is practice and records nothing. Tests: Task 4 `_test_first_attempt_only`, Task 8 `_test_daily_attempt_survives_restart`.

---

### Task 1: Grammar: wagons and periodic readings

**Files:**
- Create: `scripts/intruso_grammar.gd`
- Test: `tests/test_intruso_grammar.gd`

**Interfaces:**
- Produces:
  - `class_name IntrusoGrammar extends RefCounted`
  - `enum Shape { CIRCLE, SQUARE, TRIANGLE, DIAMOND, HEXAGON, ARROW }`, `enum Attr { SHAPE, DIR, DOTS, FILL }`
  - `enum Family { CONSTANT, ALTERNATE, CYCLE3, CYCLE4, COUNT, ROTATE, ROTATE_DUAL, DOUBLE_UP, MIRROR, DUAL }`
  - `const LEVEL := {CONSTANT: 0, ALTERNATE: 1, CYCLE3: 2, CYCLE4: 3, COUNT: 3, ROTATE: 4, ROTATE_DUAL: 5, DOUBLE_UP: 6, MIRROR: 7, DUAL: 8}`, `const MAX_PERIOD := 6`, `const MAX_DOTS := 4`
  - inner `class Wagon`: `var shape: int`, `var dir: int` (0..3, used only by ARROW), `var dots: int` (0..4), `var filled: bool`; `_init(p_shape := 0, p_dir := 0, p_dots := 0, p_filled := true)`; `get_attr(a: int) -> int` (FILL as 0/1); `with_attr(a: int, v: int) -> Wagon` (a copy); `equals(o: Wagon) -> bool`; `diff(o: Wagon) -> Array[int]` (attributes that differ).
  - inner `class Train`: `var wagons: Array` (of Wagon), `var intruder := -1`, `var expected: Wagon = null`, `var family := 0`, `var period := 1`, `var attr := -1` (attribute the intruder changes), `var block := 0`, `var weight := 1`, `var speed := 80.0`, `var result := ""`, `var tapped := -1`.
  - `static func readings(wagons: Array, upto: int) -> Array`. Returns every reading of `wagons[0..upto]` as `{"period": int, "exception": int}`. A reading is a period p in 1..MAX_PERIOD with at most one exception e (-1 = none), where every phase class (positions ≡ r mod p, without e) holds identical wagons and at least 2 of them. e is listed only when `wagons[e]` differs from its phase-mates.
  - `static func is_fair(train: Train, ahead: int) -> bool` (spec 5.5), implemented in this task:
    - **witnesses:** at least 2 regular wagons per phase of `train.period`;
    - if there is an intruder: index ≥ 3 and ≥ period; exactly one attribute differs from `expected`, and it is `train.attr`;
    - **no pop-out** (when `block >= 1` and there is an intruder): the intruder's value of `train.attr` appears in another wagon within `0..min(n-1, intruder+ahead)`;
    - **prefix uniqueness:** for every j from 0 to `intruder + 1` (or to n-1 without an intruder), take `R = readings(wagons, min(n-1, j + ahead))`. For `j == intruder`, R is not empty and every reading has `exception == intruder`. For any other j, no reading has `exception == j`.

- [ ] **Step 1: Write the failing tests** in `tests/test_intruso_grammar.gd` (scaffold as in `tests/test_runner.gd`: `preload("res://scripts/intruso_grammar.gd")`, `_check`, `all tests passed`). Build trains by hand with a helper `_t(shapes: Array, intruder: int, period: int, block := 0) -> Train` that fills `expected` and `attr` (SHAPE).
```gdscript
func _test_readings() -> void:
	# ▲▲▲■▲▲▲▲▲: constant, one exception at 3
	var w := _shapes([T, T, T, S, T, T, T, T, T])
	var r: Array = G.readings(w, 8)
	_check(r.any(func(x): return x.period == 1 and x.exception == 3), "constant with the square out")
	_check(not r.any(func(x): return x.exception == 0), "a one-witness 4-cycle reading does not count")
	# ●■●■●■●■●: a clean alternation has a no-exception reading
	_check(G.readings(_shapes([C, S, C, S, C, S, C, S, C]), 8).any(func(x): return x.period == 2 and x.exception == -1), "alternation, no exception")

func _test_is_fair() -> void:
	_check(G.is_fair(_t([T, T, T, T, S, T, T, T, T], 4, 1), 5), "▲▲▲▲■▲▲▲▲ is fair")
	_check(not G.is_fair(_t([T, S, T, T, T, T, T, T, T], 1, 1), 5), "intruder in the first 3 wagons")
	_check(not G.is_fair(_t([C, S, C, S, C, C, C, S, C], 5, 2), 5), "two readings point at different wagons: rejected")
	# no pop-out from block 1: a hexagon in a ●■▲ cycle is rejected, a ■ in the wrong place is accepted
	_check(not G.is_fair(_t([C, S, T, C, S, T, H, S, T, C, S, T], 6, 3, 1), 5), "pop-out rejected in block 1")
	_check(G.is_fair(_t([C, S, T, C, S, T, S, S, T, C, S, T], 6, 3, 1), 5), "a value seen elsewhere is accepted")
	# empty train: a constant train with no intruder is fair; a train with a lone odd wagon but intruder -1 is not
	_check(G.is_fair(_t([T, T, T, T, T, T, T, T, T], -1, 1), 5), "empty constant train is fair")
	_check(not G.is_fair(_t([T, T, T, T, S, T, T, T, T], -1, 1), 5), "an odd wagon in an 'empty' train is not")
```
  Also test `Wagon.diff`, `with_attr` and `equals` on two wagons that differ only in dots.

- [ ] **Step 2: Run and see it fail.** Run `godot --headless --path . --script res://tests/test_intruso_grammar.gd`. Expected: a parse/load error, because the script does not exist yet.

- [ ] **Step 3: Implement** the Wagon, Train, `readings` and `is_fair` interfaces above in `scripts/intruso_grammar.gd`, with the header doc in the style of `scripts/runner.gd` ("Pure logic: no nodes, no drawing, testable headless"). Brute force is fine: trains have at most 17 wagons.

- [ ] **Step 4: Run** `godot --headless --path . --import`, then the test. Expected: `all tests passed`.

- [ ] **Step 5: Commit** `scripts/intruso_grammar.gd`, its `.uid` and `tests/test_intruso_grammar.gd`: "INTRUSO: wagons, periodic readings and the fairness check".

### Task 2: Grammar: the generator

**Files:**
- Modify: `scripts/intruso_grammar.gd`
- Test: `tests/test_intruso_grammar.gd`

**Interfaces:**
- Consumes: Task 1.
- Produces:
  - `static func make_train(rng: RandomNumberGenerator, family: int, block: int, length: int, has_intruder: bool, ahead: int) -> Train`. Returns a train that passes `is_fair`. It retries with the same rng, so it is deterministic per seed. It gives up after 500 tries with `push_error` (the tests prove it never does).
  - `static func make_card(card_seed: int) -> Train`. The share card's riddle: at most 9 wagons, family in {ALTERNATE, CYCLE3, COUNT with period 3}, block 1 rules (no pop-out), with an intruder. Fair with `ahead` = 9, so the whole train counts.
- Patterns per family (driven attributes and value lists; `expected(i)` = base wagon with each driven attribute at `values[i % period]`; value lists have exactly that minimal period):

| Family | Base | Driven | Period |
|---|---|---|---|
| CONSTANT | random non-arrow wagon | none (intruder changes SHAPE) | 1 |
| ALTERNATE | non-arrow | SHAPE [a, b] | 2 |
| CYCLE3 | non-arrow | SHAPE 3 distinct; from block 1 SHAPE or FILL (repeats allowed, e.g. pieno pieno vuoto) | 3 |
| CYCLE4 | non-arrow | SHAPE 4 distinct, or FILL with minimal period 4 | 4 |
| COUNT | non-arrow | DOTS [s .. s+p-1], p in {3, 4} | 3 or 4 |
| ROTATE | ARROW | DIR (d + step·k) mod 4, step ±1 | 4 |
| ROTATE_DUAL | ARROW | DIR as ROTATE + FILL [x, y] | 4 |
| DOUBLE_UP | non-arrow | block 2: SHAPE [a,a,b,b,c,c]; block 3: DOTS | 6 |
| MIRROR | non-arrow | block 2: SHAPE [a,b,c,c,b,a]; block 3: DOTS | 6 |
| DUAL | non-arrow | SHAPE 3-cycle + DOTS or FILL [x, y]; the intruder changes the second | 6 |

- Intruder position: uniform among indices ≥ max(3, period) whose phase has at least 3 wagons in the train. Attribute: a driven one (SHAPE for CONSTANT; the second one for DUAL; in block 3 the non-SHAPE one when there is one). Value: block 0 any other value; from block 1 a value of that attribute already present in the visible prefix.

- [ ] **Step 1: Write the failing tests.**
```gdscript
func _test_generated_trains_are_fair() -> void:
	for s in 2000:
		var rng := RandomNumberGenerator.new()
		rng.seed = s + 1
		for pair in PAIRS:  # every (family, block) the blueprint uses, see below
			var f: int = pair[0]
			var block: int = pair[1]
			var n: int = [9, 12 + s % 2, 16 + s % 2, 16 + s % 2][block]
			for intruder in [true, false]:
				var t: G.Train = G.make_train(rng, f, block, n, intruder, 5)
				_check(G.is_fair(t, 5), "seed %d family %d fair" % [s, f])
				_check(t.wagons.size() == n, "length %d" % n)
				if intruder:
					_check(t.wagons[t.intruder].diff(t.expected) == [t.attr], "one attribute off")

func _test_same_seed_same_train() -> void  # two rngs seeded alike give equal wagons, intruder, attr
func _test_positions_spread() -> void  # over 500 seeds each (family, block, length) gives ≥ 6 distinct intruder indices
func _test_card() -> void  # make_card(s): ≤ 9 wagons, intruder ≥ 0, period ≤ 3, is_fair(card, 9); same seed same card
```
  `const PAIRS := [[CONSTANT, 0], [ALTERNATE, 0], [CYCLE3, 0], [CYCLE3, 1], [CYCLE4, 1], [COUNT, 1], [ROTATE, 1], [ROTATE_DUAL, 2], [DOUBLE_UP, 2], [MIRROR, 2], [ROTATE_DUAL, 3], [DOUBLE_UP, 3], [MIRROR, 3], [DUAL, 3]]` (the blueprint of Task 3 uses exactly these).
  Keep the 2000-seed loop under the 300 s runner timeout: use 2000 seeds for one block-0 family and 200 for the rest if needed, and say so in a comment.

- [ ] **Step 2: Run and see it fail** (`make_train` is not defined).

- [ ] **Step 3: Implement** `make_train`, `make_card` and the private builders, one per family. Every random choice goes through the passed rng, in a fixed order.

- [ ] **Step 4: Run the grammar tests.** Expected: `all tests passed`, in under 60 s.

- [ ] **Step 5: Commit**: "INTRUSO: the train generator".

### Task 3: Rules: the 24 trains

**Files:**
- Create: `scripts/intruso.gd`
- Test: `tests/test_intruso.gd`

**Interfaces:**
- Consumes: `IntrusoGrammar.make_train`, `make_card`, `Train`.
- Produces: `class_name Intruso extends RunRules` with:
  - signals `judged(index: int, result: String, right: bool)` and `finished(iq: int)`;
  - `enum Phase { ARRIVE, FEEDBACK, LEAVE, GAP, DONE }`;
  - constants `BASE_WIDTH := 390.0`, `TRAINS := 24`, `BLOCK := 6`, `WEIGHTS := [1, 2, 3, 4]`, `SPEEDS := [80.0, 95.0, 110.0, 120.0]`, `LENGTHS := [[9, 9], [12, 13], [16, 17], [16, 17]]`, `PITCH := 54.0`, `WAGON := 40.0`, `FOG := 300.0`, `GRACE := 0.12`, `FEEDBACK_RIGHT := 0.5`, `FEEDBACK_WRONG := 1.6`, `LEAVE_TIME := 0.3`, `GAP_TIME := 0.5`, `IQ_MIN := 70`, `IQ_MAX := 145`, `IQ_CURVE := [[0.25, 70.0], [0.55, 100.0], [0.80, 120.0], [1.0, 145.0]]`, `RIGHT := ["hit", "pass"]`;
  - `const BLUEPRINT := [CONSTANT, CONSTANT, ALTERNATE, ALTERNATE, CYCLE3, CYCLE3, CYCLE3, CYCLE4, COUNT, CYCLE4, COUNT, ROTATE, ROTATE_DUAL, ROTATE_DUAL, DOUBLE_UP, DOUBLE_UP, MIRROR, MIRROR, ROTATE_DUAL, DOUBLE_UP, MIRROR, MIRROR, DUAL, DUAL]` (IntrusoGrammar.Family values);
  - fields `var trains: Array`, `var card: IntrusoGrammar.Train`, `var ahead: int` (= `floori(FOG / PITCH)`);
  - `_init(p_width := 720.0, p_seed := 0)`:
    - `unit = p_width / BASE_WIDTH`; seed 0 = `randomize()`;
    - empty slots: one per block, chosen first with the rng; block 0 only index 4 or 5;
    - then the 24 trains in order, with length from `LENGTHS[block]` via the rng and `weight = WEIGHTS[block]`, `speed = SPEEDS[block]`;
    - then `card = IntrusoGrammar.make_card(rng.randi())`;
  - `read_time_for(t: int) -> float` = `(FOG + k * PITCH) / speed`, with k the intruder, or the last wagon when there is none;
  - `window_for(t: int) -> float` = `PITCH / speed`.

- [ ] **Step 1: Write the failing tests** in `tests/test_intruso.gd`:
```gdscript
func _test_structure() -> void:
	for s in range(1, 41):
		var r = IntrusoScript.new(720.0, s)
		_check(r.trains.size() == 24, "24 trains")
		var empty := []
		for i in 24:
			var t = r.trains[i]
			_check(t.family == IntrusoScript.BLUEPRINT[i], "the blueprint is the same for every seed")
			_check(t.weight == IntrusoScript.WEIGHTS[i / 6], "weight by block")
			if t.intruder < 0: empty.append(i)
		_check(empty.size() == 4 and empty.all(func(i): return i >= 4), "one empty train per block, never 1-4")
		_check(range(4).all(func(b): return empty.filter(func(i): return i / 6 == b).size() == 1), "one per block")
		var free := 0
		for i in empty: free += r.trains[i].weight
		_check(free == 10, "never tapping is always worth 10 of 60")

func _test_same_trains_any_width() -> void  # seeds 1..20, widths 320/390/720: equal wagons, intruders, card
func _test_difficulty_never_drops() -> void  # speed, length, block*10+LEVEL non-decreasing over the 24 trains
func _test_time_to_read() -> void  # read_time_for(0) >= 5.0; read_time_for(t) >= 3.0; window_for(t) >= 0.4, every seed 1..200
func _test_card_is_not_a_test_train() -> void  # card wagons equal to no train's wagons; building it leaves trains unchanged
```

- [ ] **Step 2: Run and see it fail.**

- [ ] **Step 3: Implement** the construction part of `scripts/intruso.gd`. The header doc says it is a 24-train test with mistakes counted but not fatal, and an IQ-style estimate at the end. Do not say it is endless.

- [ ] **Step 4: Run** the import, then `tests/test_intruso.gd`. Expected: `all tests passed`.

- [ ] **Step 5: Commit**: "INTRUSO: the 24 trains of a test".

### Task 4: Rules: playing a test, the IQ, and the daily first attempt

**Files:**
- Modify: `scripts/intruso.gd`, `scripts/daily.gd`
- Test: `tests/test_intruso.gd`, `tests/test_daily.gd`

**Interfaces:**
- Produces (Intruso):
  - fields `var current := 0`, `var phase := Phase.ARRIVE`, `var phase_time := 0.0`, `var travel := 0.0` (units the current train has moved since its first wagon was at the fog line), `var correct := 0`, `var streak := 0`, `var iq := 0`;
  - `func train() -> IntrusoGrammar.Train`;
  - `func offset(i: int) -> float` = `travel - FOG - i * PITCH` (units from the ring, + below);
  - `func in_ring() -> int` (the wagon with |offset| ≤ PITCH/2, else -1);
  - `func tap() -> Dictionary` (`{}` or `{"index": int, "result": String, "right": bool}`);
  - `func update(delta: float)`;
  - `func can_revive() -> bool` and `func revive() -> bool`, both always false;
  - `func raw() -> float`;
  - `static func iq_for(raw_score: float) -> int`;
  - `static func band_for(value: int) -> String`, giving "below" (< 85), "average" (85-114), "above" (115-129), "high" (≥ 130).
  - `score` = trains judged; `scored(score)` is emitted on each judgement; at the end `alive = false`, `reason = "done"`, then `finished(iq)`. `died` is never emitted.
- Judging (spec 5.2-5.4):
  - **tap in ARRIVE with no result yet:** `j = in_ring()`; if -1, return `{}`. If `j == k + 1` and `offset(k) - PITCH/2 <= GRACE * speed`, then j counts as k. The result is `false_alarm` (no intruder), `hit` (j == k), `early` (j == k-1), `late` (j == k+1) or `wrong`.
  - **without a tap:** `missed` when `offset(k + 1) > PITCH/2`; if k is the last wagon, when `offset(k) > PITCH/2 + GRACE * speed`. `pass` when the last wagon of an empty train passes `PITCH/2`.
  - **then the phases:** FEEDBACK lasts `FEEDBACK_RIGHT` or `FEEDBACK_WRONG`, then LEAVE (`LEAVE_TIME`), then GAP (`GAP_TIME`), then the next train, or DONE after train 24.
  - **while not in ARRIVE:** taps return `{}`, and `travel` does not advance except during LEAVE.
- Produces (Daily):
  - `const FIRST_ONLY := ["intruso"]`, `var attempt_day := {}` (mode -> day of the last started attempt);
  - `func start_attempt(mode: String, run_day: int) -> bool`: true only for the first attempt of `run_day == day`, and it stamps the day;
  - `func attempted_today(mode: String) -> bool`;
  - `func record_first(mode: String, run_day: int, value: int) -> bool`: stores only if `run_day == day` and nothing is stored yet;
  - `visit()` clears `best` but not `attempt_day`; `save_to` writes `daily/attempt_<mode>`; `load_from` reads it for FIRST_ONLY modes, even without a score.

- [ ] **Step 1: Write the failing tests** in `tests/test_intruso.gd`. They use a `_play(r, bot: Callable)` helper that calls `bot.call(r)` and `r.update(1.0 / 120.0)` until `r.phase == DONE`, with a 600 s game-time cap. Bots:
  - an **oracle** that taps when `in_ring() == train().intruder`;
  - a **never-tap** bot;
  - an **always-first-wagon** bot;
  - a **seeded random** bot;
  - a **one-late** bot that taps when `in_ring() == k + 1` and `offset(k) > PITCH/2 + GRACE * speed`;
  - a **grace** bot that taps on the first frame where `in_ring() == k + 1`.
```gdscript
func _test_oracle_gets_145() -> void  # seeds 1..20: correct == 24, iq == 145, finished emitted once with 145, died never
func _test_never_tap() -> void  # results only "pass"/"missed"; correct == 4; iq == 70
func _test_random_is_below_average() -> void  # mean iq of the random bot over 50 seeds < 85
func _test_each_result() -> void  # hit, pass, early, late, wrong, false_alarm, missed each produced by a bot; grace bot gets "hit"
func _test_one_answer_per_train() -> void  # two taps in one frame on the intruder: one judged signal, result hit; a tap during FEEDBACK/GAP returns {}; tap before start() returns {}
func _test_never_revives() -> void  # can_revive() and revive() false before, during and after a test
func _test_iq_curve() -> void  # iq_for(0.0) == 70, iq_for(0.25) == 70, iq_for(0.55) == 100, iq_for(0.80) == 120, iq_for(1.0) == 145; monotonic over 0..1 in 0.01 steps
func _test_bands() -> void  # band_for(84) "below", 85 "average", 114 "average", 115 "above", 129 "above", 130 "high"
func _test_one_more_right_never_lowers() -> void  # for each of 24 trains: flipping a wrong to right never lowers iq_for(raw)
```
  In `tests/test_daily.gd` add `"intruso"` to `MODES` and:
```gdscript
func _test_first_attempt_only() -> void:
	var d = DailyScript.new()
	d.visit(20900)
	_check(d.start_attempt("intruso", 20900), "first attempt of the day")
	_check(not d.start_attempt("intruso", 20900), "a second one is practice")
	_check(d.record_first("intruso", 20900, 118) and not d.record_first("intruso", 20900, 130), "the first IQ stays")
	_check(d.best_of("intruso") == 118, "today's IQ")
	var cfg := ConfigFile.new(); d.save_to(cfg)
	var e = DailyScript.new(); e.load_from(cfg, ["intruso"])
	_check(e.attempted_today("intruso"), "the attempt survives a restart, even without a score")
	e.visit(20901); _check(not e.attempted_today("intruso"), "a new day frees it")
	e.visit(20900); _check(e.attempted_today("intruso"), "the date moved back does not free it again")
	_check(d.record("zigzag", 20900, 10) and d.record("zigzag", 20900, 12), "other modes: best of the day as before")
```

- [ ] **Step 2: Run both test files and see them fail.**

- [ ] **Step 3: Implement** the play part of `Intruso` and the Daily additions.
  - `iq_for` is linear interpolation between `IQ_CURVE` points, `roundi`, clamped to `IQ_MIN..IQ_MAX`.
  - `raw()` = sum of the weights of right trains / 60.
  - Update the header comment of `daily.gd`: retries are unlimited except in FIRST_ONLY modes.

- [ ] **Step 4: Run** both test files, then `tools/run_tests.sh`. Expected: `all test files passed`.

- [ ] **Step 5: Commit**: "INTRUSO: answers, phases and the IQ; daily first attempt".

### Task 5: Drawing: WagonArt and IntrusoView

**Files:**
- Create: `scripts/wagon_art.gd`, `scripts/intruso_view.gd`
- Modify: `scenes/main.tscn`
- Test: `tests/test_intruso_view.gd`

**Interfaces:**
- Consumes: `Intruso` (offset, in_ring, train, phase, phase_time, started), `IntrusoGrammar.Wagon`.
- Produces:
  - `class_name WagonArt extends RefCounted`, `static func draw(ci: CanvasItem, center: Vector2, size: float, w: IntrusoGrammar.Wagon, color: Color, ghost := false) -> void`:
    - the five shapes and the arrow, pointing in `dir` (0 = up, clockwise);
    - 0-4 dots in fixed spots;
    - filled, or outline only;
    - glow passes as in `world_view.gd`;
    - `ghost` draws a dashed outline only.
  - `class_name IntrusoView extends ModeView`:
    - `const RING_SCREEN_Y := 0.72`; `var paused := false`;
    - `func ring_world() -> Vector2` = `Vector2(rules.unit * Intruso.BASE_WIDTH * 0.5, 0.0)`;
    - `func wagon_world(i: int) -> Vector2` = ring + `(0, offset(i) * unit)`;
    - `func shows_wagons() -> bool` = `rules.started and not paused and rules.phase != Intruso.Phase.DONE`;
    - `camera_target(view, _after)` = `ring_world() - Vector2(0, view.y * (RING_SCREEN_Y - 0.5))`;
    - `ball_position()` = the judged wagon's world position if the train has a result, else `ring_world()`;
    - `start_fall()` and `revive()` do nothing.
  - What the view draws:
    - the background like `world_view.gd`;
    - the fog: wagons fade in over the 30 units below the fog line (`offset > -FOG`), and nothing is drawn above it;
    - the neon ring;
    - wagons only when `shows_wagons()`;
    - in FEEDBACK with a wrong result: a HOT frame on the tapped wagon (or on the intruder for `missed`), the true intruder ringed in white, and the ghost (`train().expected`) drawn with `WagonArt.draw(..., ghost = true)` beside the intruder;
    - in LEAVE: the wagons slide down fast.
- `scenes/main.tscn`: an `ext_resource` for `intruso_view.gd`, `load_steps` + 1, and a node `[node name="Intruso" type="Node2D" parent="."]` with `visible = false`, placed **before** `Fx`.

- [ ] **Step 1: Write the failing tests** in `tests/test_intruso_view.gd`:
  - `_test_pause_hides_wagons`: build `Intruso.new(720, 7)` and the view (added to root), `reset(rules)`. Before `start()`, `shows_wagons()` is false. After `start()` it is true. With `paused = true` it is false, and after 1 s of `rules.update()`, which game.gd does not call while paused, `travel` is unchanged. Use 60 calls of `update(0.0)` to model game.gd not calling update.
  - `_test_geometry`: `wagon_world(k).y == ring_world().y` exactly when `offset(k) == 0`. `camera_target(Vector2(720, 1280), false)` puts the ring at 72% of the screen: `ring.y - (target.y - 640) == 0.72 * 1280`, within 0.5.
  - `_test_draws_without_errors`: run the scene tree for 120 frames through a whole first train with the oracle, and check there is no error output (`_check(true, ...)` after awaits; the runner fails on SCRIPT ERROR).

- [ ] **Step 2: Run and see it fail.**

- [ ] **Step 3: Implement** both scripts and the scene node.

- [ ] **Step 4: Run** the import, the view test, then a smoke run: `timeout 60 godot --headless --path . --quit-after 600`. Expected: no `SCRIPT ERROR` and no new `ERROR:` lines (two exit-time leak warnings exist on master too).

- [ ] **Step 5: Commit**: "INTRUSO: the train, the ring and the ghost on screen".

### Task 6: Playing INTRUSO in the game: picker, flow, feedback

**Files:**
- Modify: `scripts/game.gd`, `scripts/hud.gd`, `scripts/sfx.gd`, `assets/i18n/strings.csv`
- Test: `tests/test_ui_press.gd`, new `tests/test_intruso_flow.gd`

**Interfaces:**
- Consumes: `Intruso`, `IntrusoView`, `Daily.FIRST_ONLY`.
- Produces:
  - **game.gd:**
    - `MODES["intruso"] = {"theme_every": 4, "continue_min": 9999, "music": "neon", "test": true}`;
    - `best` gets `"intruso": 0`; `views` gets `"intruso": $Intruso`;
    - `func _is_test() -> bool` = `MODES[mode].get("test", false)`;
    - an `"intruso"` branch in `_new_run`, connecting `judged` and `finished`;
    - `_on_judged(index: int, result: String, right: bool)`. Right: `fx.burst(at, 8, neon, 0.8)`, `fx.float_text(tr("RIGHT"), …)` and `sfx.perfect(streak)`. Wrong: `fx.burst(at, 6, HOT, 0.6)`, `fx.float_text` with the result word, `sfx.wrong()` and `_vibrate(20)`. No `_shake`;
    - `_on_finished(iq: int)` → `_set_state(State.DYING)` with no fall, shake, die sound or long vibration;
    - in `_process`, DYING waits `TEST_END_PAUSE := 0.8` for tests (`DEATH_PAUSE` otherwise), and `views[mode].paused = state == State.PAUSED` when the view is an `IntrusoView`;
    - in `_set_state`, music mood MENU while PLAYING a test;
    - an Intruso branch in `_stats()`: `tr("STATS_INTRUSO") % [i.correct, Intruso.TRAINS]`;
    - `_on_scored` calls `hud.set_progress(score, Intruso.TRAINS)` for tests, `set_best(0)` while playing a test.
  - **hud.gd:**
    - `const PICKER_BUTTON_W := 160.0`, `const PICKER_FONT := 26` (picker only; `MODE_BUTTON_W` unchanged);
    - `MODE_NAMES["intruso"] = "MODE_INTRUSO"` (last);
    - `RULES["intruso"]`;
    - `REASONS["intruso"] = {"late": ["IQ_TITLE", "IQ_DISCLAIMER"]}` (fallback only);
    - `func set_progress(done: int, total: int) -> void` shows "%d/%d" in the big top label (`done` + 1, capped at total, while a train is coming).
  - **sfx.gd:** `func wrong() -> void`: two short soft falling notes (triangle, about 0.2 volume), not `_die`.
  - **strings.csv** (it / en):

| Key | Italian | English |
|---|---|---|
| MODE_INTRUSO | INTRUSO | ODD ONE |
| RULES_INTRUSO_1 | Trova la forma che rompe lo schema. | Find the shape that breaks the pattern. |
| RULES_INTRUSO_2 | Toccala quando passa nell'anello. | Tap it as it passes through the ring. |
| RULES_INTRUSO_3 | Nessun intruso? Non toccare. | No odd one? Don't tap. |
| RIGHT | GIUSTO | RIGHT |
| RESULT_WRONG | NON ERA QUESTO | NOT THIS ONE |
| RESULT_NO_INTRUDER | NESSUN INTRUSO | NO ODD ONE |
| RESULT_MISSED | È PASSATO | IT WENT BY |
| STATS_INTRUSO | %d giuste su %d | %d right out of %d |
| IQ_TITLE | IL TUO QI | YOUR IQ |
| IQ_DISCLAIMER | Stima di gioco, non è un test clinico | A game estimate, not a clinical test |

  `early` and `late` reuse REASON_EARLY / REASON_LATE.

- [ ] **Step 1: Write the failing tests.**
  - In `tests/test_ui_press.gd` `_test_hud`: the picker has 4 buttons; every button is inside 0..720 (`get_global_rect()` within the viewport); the INTRUSO button fires `mode_pressed("intruso")` once per touch.
  - New `tests/test_intruso_flow.gd`:
    - it backs up and restores `user://save.cfg` around the test, and deletes it at the start;
    - it instantiates `res://scenes/main.tscn` and drives it by calling `game._on_mode_pressed("intruso")`, `game._press()` and `game._process(1.0 / 60.0)` in loops, with no frame awaits needed for the logic;
    - `_test_plays_to_the_end`: with an oracle that calls `game._press()` when `game.run.in_ring() == game.run.train().intruder`, the game reaches `State.OVER` after train 24 and never goes through `start_fall`. Count `game.sfx` die calls by watching that `game._shake` stays 0.

- [ ] **Step 2: Run and see them fail.**

- [ ] **Step 3: Implement** the game, HUD, sfx and strings changes above. Run the import after the CSV edit.

- [ ] **Step 4: Run** `tools/run_tests.sh` and the smoke run. Expected: `all test files passed`, and no errors in the smoke run.

- [ ] **Step 5: Commit**: "INTRUSO: a fourth mode in the picker, played to the end".

### Task 7: The result screen

**Files:**
- Create: `scripts/iq_bar.gd`
- Modify: `scripts/hud.gd`, `scripts/game.gd`, `assets/i18n/strings.csv`
- Test: `tests/test_intruso_flow.gd`, `tests/test_ui_press.gd`

**Interfaces:**
- Produces:
  - `class_name IqBar extends Control`:
    - `var color := Color.WHITE`;
    - `func set_iq(value: int, previous_best: int) -> void`;
    - `custom_minimum_size = Vector2(520, 70)`, `SIZE_SHRINK_CENTER`;
    - it draws the 70-145 scale, band zones at 85/115/130 (MUTED lines), a marker at the value in `color`, a small tick at `previous_best` when > 0, and the labels "70" and "145".
  - `Hud.show_result(iq: int, best_before: int, new_record: bool, correct: int, note: String, can_share: bool) -> void`. note is "" for a normal test, "daily" for the attempt that counts, "practice" for a daily retry. It reuses `_over`:
    - `_reason`: `tr("IQ_TITLE")`, in neon (added to recolouring in `set_hue`);
    - `_reason_sub`: the band (`tr("BAND_" + Intruso.band_for(iq).to_upper())`);
    - `_final`: `str(iq)`;
    - the IqBar, shown;
    - `_record`: NEW_RECORD or `tr("BEST_IQ") % best_before`;
    - `_stats`: `tr("STATS_INTRUSO") % [correct, 24]`;
    - a new `_disclaimer` label (body 24, MUTED, `tr("IQ_DISCLAIMER")`);
    - a note label for daily/practice (`tr("DAILY_COUNTED")` / `tr("DAILY_PRACTICE")`);
    - CONTINUE, its hint and the tap hint hidden;
    - RETRY at `BUTTON_W`.

    `show_over` restores the HOT title and hides the bar, the disclaimer and the note.
  - **game.gd:**
    - `const RESULT_LOCK := 1.0`;
    - `func _result() -> int` (the IQ for tests, `run.score` otherwise), used for the record comparison, `best`, the look unlock loop and the share text;
    - `_show_over_panel` calls `hud.show_result(...)` for tests;
    - in `_press`, OVER does nothing for tests;
    - `_on_retry_pressed` and `_on_menu_pressed` require `_state_time >= RESULT_LOCK` for tests;
    - for tests, `_show_over` does not show the interstitial before the panel. Instead `_leave_result(then: Callable)`, called by retry and menu, shows `ads.show_interstitial_if_due(then)` (state AD) or calls `then`;
    - the review ask also requires `_result() >= 100` for tests;
    - the end sound: `sfx.record()` for a new best IQ (as today), otherwise `sfx.milestone()` for tests;
    - `best_before` passed to `show_result` is the record before this test, captured before `best` is updated;
    - `_load_save` keeps `best_intruso` only if it is 0 or within 70..145.
  - **strings.csv** (it / en):

| Key | Italian | English |
|---|---|---|
| BEST_IQ | RECORD QI %d | BEST IQ %d |
| FIRST_IQ | Scopri il tuo QI | Find out your IQ |
| BAND_BELOW | SOTTO LA MEDIA | BELOW AVERAGE |
| BAND_AVERAGE | NELLA MEDIA | AVERAGE |
| BAND_ABOVE | SOPRA LA MEDIA | ABOVE AVERAGE |
| BAND_HIGH | MOLTO ALTO | VERY HIGH |

  `show_start` for INTRUSO uses BEST_IQ / FIRST_IQ.

- [ ] **Step 1: Write the failing tests** in `tests/test_intruso_flow.gd`:
```gdscript
func _test_result_is_not_thrown_away() -> void
	# oracle to the end; keep tapping (game._press()) every frame through DYING and 3 s of OVER:
	# state stays OVER, the same run object, lives.count unchanged since the test started;
	# hud._final.text == "145"; hud._disclaimer.visible; not hud._continue.visible
	# game._on_retry_pressed() at _state_time 0.5 does nothing; at 1.1 starts a new test (state PLAYING)
func _test_fresh_install() -> void
	# no save.cfg, settings/mode = intruso saved by a first _save(): reload main.tscn, state READY,
	# hud._start_best.text == tr("FIRST_IQ"), no error
func _test_record_and_clamp() -> void
	# after the oracle test best["intruso"] == 145 and saved as best_intruso; a save with best_intruso = 400 loads as 0
```
  In `tests/test_ui_press.gd` add `_test_result_then_over_restores_panel`: `hud.set_mode("intruso")`, `show_result(118, 0, true, 19, "", true)`, then `hud.set_mode("zigzag")`, `show_over(5, 3, true, "late", "x", [], "video", 0, true)`. Expect `_reason` HOT, the bar hidden, `_disclaimer` hidden and `_continue` visible. Also: RETRY on the result acts on release (a touch press alone emits nothing; press + release emits `retry_pressed` once).

- [ ] **Step 2: Run and see them fail.**

- [ ] **Step 3: Implement** the IqBar, the result branch and the game changes above.

- [ ] **Step 4: Run** `tools/run_tests.sh` and the smoke run. Expected: `all test files passed`.

- [ ] **Step 5: Commit**: "INTRUSO: the IQ result screen".

### Task 8: Daily challenge in the game

**Files:**
- Modify: `scripts/game.gd`, `scripts/hud.gd`, `assets/i18n/strings.csv`
- Test: `tests/test_intruso_flow.gd`

**Interfaces:**
- Consumes: `Daily.start_attempt`, `attempted_today`, `record_first`, `FIRST_ONLY`.
- Produces (game.gd):
  - `var _run_counts := true`;
  - `_start_run`: for FIRST_ONLY modes in the daily, `_run_counts = daily.start_attempt(mode, _run_day)`, then `_save()` whatever `lives_on` is;
  - `_show_over` for tests in the daily: if `_run_counts`, `daily.record_first(...)`, and the IQ also updates `best[mode]` when higher; otherwise nothing is recorded and the note is "practice";
  - the start screen notice when DAILY is turned on for INTRUSO: `DAILY_ON_INTRUSO`, or, when today is already attempted, `DAILY_DONE_IQ % daily.best_of(mode)` (or `DAILY_USED` when there is no score);
  - `hud.show_start` shows `DAILY_IQ % best` / `FIRST_IQ` for INTRUSO in the daily.
- **strings.csv** (it / en):

| Key | Italian | English |
|---|---|---|
| DAILY_ON_INTRUSO | Stessi 24 treni per tutti, solo oggi.\nConta solo la prima prova! | The same 24 trains for everyone, today only.\nOnly your first try counts! |
| DAILY_IQ | QI DI OGGI %d | TODAY'S IQ %d |
| DAILY_DONE_IQ | QI DI OGGI %d · le altre prove non contano | TODAY'S IQ %d · other tries don't count |
| DAILY_USED | Prova di oggi già usata | Today's try is used |
| DAILY_COUNTED | IL TUO QI DI OGGI | YOUR IQ TODAY |
| DAILY_PRACTICE | PROVA LIBERA · NON CONTA | PRACTICE · DOESN'T COUNT |

- [ ] **Step 1: Write the failing tests** in `tests/test_intruso_flow.gd`:
```gdscript
func _test_daily_first_attempt_counts() -> void
	# daily on, oracle: result note "daily", daily.best_of("intruso") == 145, best["intruso"] == 145
	# retry: run plays the same 24 trains (equal wagons), result note "practice", daily.best_of unchanged
func _test_daily_attempt_survives_restart() -> void
	# daily on, start a test, play 3 trains, free the scene without finishing (app killed);
	# reload main.tscn: daily.attempted_today("intruso"); a new daily test ends with note "practice" and records nothing
func _test_resume_tap_is_not_an_answer() -> void
	# mid-train: game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT) -> PAUSED, view.paused;
	# game._press() resumes; train().result is still "" and no judged signal fired
```

- [ ] **Step 2: Run and see them fail.**

- [ ] **Step 3: Implement** the daily changes above.

- [ ] **Step 4: Run** `tools/run_tests.sh`. Expected: `all test files passed`.

- [ ] **Step 5: Commit**: "INTRUSO: today's test counts once".

### Task 9: Sharing

**Files:**
- Modify: `scripts/share_card.gd`, `scripts/hud.gd`, `scripts/game.gd`, `assets/i18n/strings.csv`
- Create: `scripts/riddle_strip.gd`
- Test: `tests/test_intruso_flow.gd`

**Interfaces:**
- Consumes: `WagonArt.draw`, `Intruso.card`.
- Produces:
  - `class_name RiddleStrip extends Control`: `func set_train(t: IntrusoGrammar.Train, color: Color) -> void`. It draws all wagons in one horizontal row, centred, at most 110 px per wagon in card pixels, with no ghost or marks.
  - `ShareCard.render(..., riddle: IntrusoGrammar.Train = null)`:
    - with a riddle: the strip shown in the clear band (58%-80% of the height), the challenge label set to `tr("CARD_RIDDLE")`, and a small `tr("CARD_IQ_NOTE")` line;
    - without: as today. The challenge label is kept as a field, so it can change per call.
  - `Hud.share_image(world, center, riddle: IntrusoGrammar.Train = null)`. For INTRUSO the mode line is `tr("CARD_IQ") % tr(MODE_NAMES[_mode])` ("QI · INTRUSO"), and in the daily `DAILY_CARD` as today.
  - game.gd `_on_share_pressed` for tests passes `(run as Intruso).card`. The text is `tr("SHARE_TEXT_INTRUSO") % [iq, Social.SITE_URL]`, or `tr("DAILY_SHARE_TEXT_INTRUSO") % [number, iq, Social.SITE_URL]` only when the run counted. A practice run shares the normal text.
- **strings.csv** (it / en):

| Key | Italian | English |
|---|---|---|
| CARD_IQ | QI · %s | IQ · %s |
| CARD_RIDDLE | TROVI L'INTRUSO? | CAN YOU FIND THE ODD ONE? |
| CARD_IQ_NOTE | Stima di gioco | Game estimate |
| SHARE_TEXT_INTRUSO | Ho fatto QI %d a INTRUSO su One More Tap (stima di gioco). Trovi l'intruso? %s | I got IQ %d in ODD ONE on One More Tap (a game estimate). Can you find the odd one? %s |
| DAILY_SHARE_TEXT_INTRUSO | Sfida del giorno #%d su One More Tap: QI %d a INTRUSO. Riesci a fare meglio? %s | Daily challenge #%d on One More Tap: IQ %d in ODD ONE. Can you beat it? %s |

  The mode name inside the share texts is written per language, as in the table.

- [ ] **Step 1: Write the failing tests** in `tests/test_intruso_flow.gd`:
  - `_test_share_texts`: after an oracle test, build the share text through a new helper `game._share_text() -> String`, extracted from `_on_share_pressed` so that it can be tested. It contains "145" and the site URL. A daily practice run's text is the normal one.
  - A RiddleStrip given the card train has `size.x <= 1080` and the same wagon count as the train.

- [ ] **Step 2: Run and see them fail.**

- [ ] **Step 3: Implement** the strip, the card changes, the HUD and game changes, and `_share_text()`.

- [ ] **Step 4: Run** `tools/run_tests.sh`. Expected: `all test files passed`.

- [ ] **Step 5: Commit**: "INTRUSO: the share card riddle and texts".

### Task 10: README, tuning check, playtest

**Files:**
- Modify: `README.md`

- [ ] **Step 1: Update README**, as spec 7.10 lists:
  - a `### INTRUSO` section;
  - the intro no longer says every mode is endless;
  - the daily exception;
  - file table rows for `intruso_grammar.gd`, `intruso.gd`, `intruso_view.gd`, `wagon_art.gd`, `iq_bar.gd`, `riddle_strip.gd` and the three new test files, plus the test commands;
  - the tuning constants in "Prossimi passi".
- [ ] **Step 2: Duration check.** A throwaway script in the scratchpad (not committed) runs the oracle and the random bot over 200 seeds and prints the mean, min and max test duration in game seconds. Expected: the oracle's mean is between 180 and 240 s. If not, adjust `FOG` or `SPEEDS` within the timing tests and rerun everything.
- [ ] **Step 3: Calibration check.** In the same throwaway script, an "average first-timer" bot: a wrong answer with probability 0.15, 0.35, 0.55, 0.7 in blocks 1-4, otherwise right, tapping 0.25 s after the intruder enters the ring. Print its mean IQ over 200 seeds. Expected: 95-105. If not, move the 0.55 anchor of `IQ_CURVE` and rerun the IQ tests. Record the numbers in the commit message.
- [ ] **Step 4: Visual playtest** under Xvfb at 720x1280 with `--rendering-driver opengl3`, using a driver script that selects INTRUSO and taps with the oracle. Take screenshots:
  - a block-1 train;
  - a block-4 train;
  - a wrong answer with its ghost;
  - the result screen;
  - the start screen with the 4-button picker;
  - the daily start notice.

  Look at each one, and fix anything unreadable.
- [ ] **Step 5: Run** `tools/run_tests.sh` with the relay running (`npm start` in `server/`) and the smoke run. Expected: `all test files passed`.
- [ ] **Step 6: Commit**: "INTRUSO: README and tuning".
