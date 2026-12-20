# The daily challenge's streak (group 3, part 2) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A dot says today's challenge is waiting, the days in a row of dailies are counted and shown, days 3, 7 and 30 are celebrated, the streak goes into the share text, and the challenge moves on at midnight with the app open.

**Architecture:** `Daily` (pure, `scripts/daily.gd`) gains "played today" and the days in a row, plus the day-number and time helpers that `Streak` held; `Streak` is retired. `game.gd` marks a day played where a daily run ends (a fall, END, Back twice) or where INTRUSO's attempt starts, checks the day once a second, and builds the texts; `hud.gd` draws the dot on DAILY, adds the count to the start line, and shows one line above MODES/SHARE on the daily game over.

**Tech Stack:** Godot 4.7.1, GDScript, headless SceneTree tests (`tools/run_tests.sh`), GitHub Actions.

**Spec:** `specs/2026-12-20-daily-design.md` (approved by the owner on 2026-12-20). Read it first. Section numbers below (7.1 … 8) are the spec's.

## Global Constraints

- **No material reward**, no change to the daily tracks (seeds), the best of the day, INTRUSO's one counted attempt, lives, CONTINUE (none in the daily) or ads. The game still opens on random tracks (`daily_on` is not saved).
- **Played today** = a daily run that ends (a fall, END from the pause screen, Back twice), whatever its score; INTRUSO's daily when its attempt starts. It counts for the day the run started on.
- **Days in a row**: D after D-1 adds one, D again nothing, a gap restarts at 1, an earlier day (clock moved back) nothing; shown when the last day played is today or yesterday, else 0; shown from 2.
- **Milestones**: 3, 7, 30, the record sound as the run's only end sound.
- **Texts** in all 6 languages (`assets/i18n/strings.csv`: en, it, es, pt, de, fr), each fitting its place at 720 units wide at its font size, outline included. Run `godot --headless --path . --import` after CSV keys or a `class_name` change.
- **Save**: new keys in `[daily]`; `[streak]` is no longer read or written; nothing else changes.
- **A test that failed first** for every behaviour. `tools/run_tests.sh` with `OMT_RELAY_REQUIRED=1` and the relay running (`cd server && node relay.mjs`) must end with "all test files passed".
- **Commits:** each ends with the session's two trailer lines. No model names elsewhere.

## Review Focus

1. **A daily run across midnight.** Started on day D, lost on D+1: it counts for D (the count is not broken), today's dot stays, and its game over says "New challenge ready". Tests: Task 2, `_test_run_across_midnight`; Task 4, `_test_line_after_midnight`.
2. **INTRUSO's milestone left with END TEST.** Its day counts when the attempt starts; if the test is then left, the milestone shows on the start screen with the record sound. Test: Task 5, `_test_milestone_after_end`.
3. **An old save** with today's best above 0 and no new keys: the count is 1 and the dot is off; with INTRUSO's attempt used today, the same. Tests: Task 1, `_test_old_save_streak`; Task 2, `_test_dot_on_an_old_save`.
4. **Midnight in AIR HOCKEY or the shop.** The day still moves on, and the next daily plays the new day's track. Test: Task 2, `_test_midnight_everywhere`.
5. **The longest lines in every language.** INTRUSO's used-attempt line with a count, "Set today's score to beat" with a count, and the game over line with "New challenge ready" fit at 720. Tests: Task 3, `_test_start_lines_fit`; Task 4, `_test_daily_line_fits`.

---

### Task 1: Played today and the days in a row, in `Daily`; `Streak` retired (spec 7.1)

**Files:**
- Modify: `scripts/daily.gd`, `scripts/game.gd`, `tests/test_daily.gd`, `tests/test_shop.gd`, `tests/test_game_flow.gd`, `README.md`
- Delete: `scripts/streak.gd`, `scripts/streak.gd.uid`

**Interfaces:**
- Produces (in `Daily`):
  - `const MILESTONES := [3, 7, 30]`
  - `var played_day := -1` (the last day a daily was played), `var streak := 0` (days in a row up to `played_day`)
  - `func play(run_day: int) -> bool`: marks `run_day` played; true when the count went up (a new day in it)
  - `func played_today() -> bool`: `played_day == day`
  - `func streak_now() -> int`: `streak` if `played_day >= day - 1`, else 0
  - `static func is_milestone(count: int) -> bool`
  - `static func day_number(date: Dictionary) -> int`: moved unchanged from `Streak`
  - `static func seconds_to_midnight(time: Dictionary) -> int`: from `Time.get_time_dict_from_system()`'s hour, minute, second: `86400 - (h·3600 + m·60 + s)`
  - Save keys `[daily] played_day`, `[daily] streak`. An old save without `played_day`: `played_day = day` and `streak = 1` if `best` has a mode above 0 or `attempted_today("intruso")`, else -1 and 0.
- `game.gd`: no `streak` member; `_visit_today()` calls only `daily.visit(...)` and what follows it; every `Streak.day_number` becomes `Daily.day_number`.

- [ ] **Step 1: Write the failing tests** in `tests/test_daily.gd`:
  - `_test_days_in_a_row`: on a fresh `Daily` with `day = 100`: `play(100)` true, `streak == 1`; `play(100)` false, still 1; `day = 101`, `play(101)` true, 2; `day = 104`, `play(104)` true, 1; `play(102)` false, 1 (clock moved back).
  - `_test_streak_shown`: `streak = 4`, `played_day = 100`: `streak_now()` is 4 with `day` 100 and 101, 0 with `day` 102.
  - `_test_played_today`: false on a fresh `Daily`; true after `play(day)`; false after `visit(day + 1)`.
  - `_test_run_started_yesterday`: `day = 101` and `played_day = 99`, `streak = 3`: `play(100)` (a run started on 100) gives 4, `played_today()` false.
  - `_test_old_save_streak`: a `ConfigFile` with `[daily] day = <today>`, `best_zigzag = 12`, no `played_day`: loads with `played_today()` and `streak == 1`; the same with `attempt_intruso = <today>` and no best; with neither: `played_day == -1`, `streak == 0`.
  - `_test_streak_round_trip`: save and load keep `played_day` and `streak`.
  - `_test_milestones`: `is_milestone` true for 3, 7, 30 only (false for 1, 2, 4, 6, 8, 29, 31, 60).
  - `_test_seconds_to_midnight`: `{hour 18, minute 0, second 0}` → 21600; `{23, 59, 30}` → 30; `{0, 0, 0}` → 86400.
  - `_test_day_numbers`: moved from `tests/test_shop.gd`, calling `Daily.day_number`.
- [ ] **Step 2: Run them**

Run: `godot --headless --path . --script res://tests/test_daily.gd`
Expected: FAIL: `play`, `streak_now`, `day_number` … are not in `Daily`.

- [ ] **Step 3: Implement** as in Interfaces; remove `Streak` from `game.gd` (member, `_visit_today`, load, save); delete `scripts/streak.gd` and its `.uid`; remove the streak tests from `tests/test_shop.gd` (keep the rest); in `tests/test_game_flow.gd`'s `_old_save` use `Daily.day_number` and keep writing the `[streak]` keys an old save has; update `daily.gd`'s header comment and README (the files table and the tests paragraph); run the import.
- [ ] **Step 4: Run the tests**

Run: `/tmp/claude-0/s/921261232245/scratchpad/run_t.sh test_daily test_shop test_game_flow test_intruso_flow`
Expected: all pass; `grep -rn "Streak" scripts tests` prints nothing.

- [ ] **Step 5: Commit.**

---

### Task 2: A day played in the game, the dot, and midnight (spec 7.1, 7.2, 7.6)

**Files:**
- Modify: `scripts/game.gd`, `scripts/hud.gd`
- Create: `tests/test_daily_flow.gd` (the game driven headless, with `user://` saves put aside and restored, as `tests/test_game_flow.gd` does)

**Interfaces:**
- Consumes: Task 1's `Daily.play`, `played_today`, `streak_now`, `day_number`.
- Produces:
  - `game.gd`:
    - `var day_shift := 0`: added to the system day by `_today()`; tests move the date with it.
    - `func _today() -> int`: `Daily.day_number(Time.get_date_dict_from_system()) + day_shift`; `_visit_today` uses it.
    - `func _daily_played() -> void`: when `_run_day >= 0`: `daily.play(_run_day)`; if that is true and `Daily.is_milestone(daily.streak)`, `_milestone = daily.streak`; `_save()`; `_show_daily_dot()`. Called in `_on_died` (a daily run that is not INTRUSO), in `_start_run` when INTRUSO's first attempt starts (`_run_counts` true), and where a PAUSED run is left (`_back` in PAUSED and `_on_end_pressed`) when it was a daily run that had started.
    - `var _milestone := 0`: a count to celebrate at the run's end (Task 5 shows it), 0 for none.
    - `func _show_daily_dot() -> void`: `hud.set_daily_dot(not daily.played_today())`; also called after loading and in `_visit_today`.
    - `func _check_day(delta: float) -> void`: called at the top of `_process`, before the AIR HOCKEY early return; about once a second, `if _today() != daily.day: _visit_today()`.
    - In `_start_run`: `if daily_on and _run_day != daily.day: _new_run()` first, so a daily run plays the track of the day it starts on.
  - `hud.gd`: `func set_daily_dot(on: bool) -> void`; a drawn dot (a small `Control` child at the DAILY button's top right, `mouse_filter` ignore), in `_neon` while the button is outlined and in the filled button's text colour while DAILY is on (`_style_daily` sets it); the button's size and touch area are unchanged.

- [ ] **Step 1: Write the failing tests** in `tests/test_daily_flow.gd`:
  - `_test_dot_on_a_fresh_save`: fresh save → `hud._daily_dot.visible`.
  - `_test_a_zero_point_run_counts`: DAILY on, ZIGZAG, press, no taps until DYING (score 0) → dot hidden, `daily.played_today()`, `daily.streak == 1`; and after a reload (a new game on the save) the dot is still hidden.
  - `_test_end_and_back_count`: a daily run started, `game._pause()`, then `game._on_end_pressed()` (the HUD asks twice; the game acts on the signal) → counted; another game, a daily run left with `_back(true)` twice (pause, then leave), as `tests/test_game_flow.gd`'s `_back` helper does → counted.
  - `_test_intruso_counts_at_start`: DAILY on, INTRUSO, press → dot hidden at once.
  - `_test_random_run_does_not_count`: DAILY off, a run lost → dot visible, `streak == 0`.
  - `_test_run_across_midnight`: DAILY on, press, then `day_shift = 1` and `_check_day(1.0)`, then the run is lost → `daily.played_day` is the old day, `daily.streak == 1`, `not daily.played_today()`, dot visible.
  - `_test_new_day_brings_the_dot_back`: after a counted run, `day_shift = 1`, `_check_day(1.0)` on the start screen with DAILY on → the dot is back, `hud._daily_button.text` has the next number, `daily.best_of(mode) == 0`, and `game._run_day == game.daily.day`.
  - `_test_midnight_everywhere`: `game._on_hockey_pressed()` (state HOCKEY), `day_shift = 1`, `game._process(1.1)` → `daily.day` moved on; `game._on_hockey_closed()`. Then from the shop: DAILY on, `game._on_shop_pressed()`, `day_shift = 2`, `game._process(1.1)`, `game._on_shop_closed()`, press → `game._run_day == game.daily.day`.
  - `_test_dot_on_an_old_save`: a save with `[daily] day = <today>`, `best_zigzag = 12` and no `played_day` → the dot is hidden.
  - `_test_dot_is_dark_on_the_filled_button`: DAILY on → the dot's colour is the filled button's text colour, not `_neon`.
- [ ] **Step 2: Run them**

Run: `godot --headless --path . --script res://tests/test_daily_flow.gd`
Expected: FAIL: `_daily_dot`, `day_shift`, `_check_day` do not exist.

- [ ] **Step 3: Implement** as in Interfaces.
- [ ] **Step 4: Run the tests**

Run: `/tmp/claude-0/s/921261232245/scratchpad/run_t.sh test_daily_flow test_daily test_game_flow test_intruso_flow test_ui_press test_hit_areas`
Expected: all pass.

- [ ] **Step 5: Commit.**

---

### Task 3: The count on the start screen (spec 7.3)

**Files:**
- Modify: `scripts/hud.gd`, `scripts/game.gd`, `assets/i18n/strings.csv`
- Test: `tests/test_daily_flow.gd`

**Interfaces:**
- Consumes: Task 1's `streak_now()`; Task 2's `_show_daily_dot()` call sites.
- Produces:
  - `hud.gd`: `var daily_streak := 0` (set by the game before `show_start`, like `daily_used`); `show_start` appends `" · " + tr("STREAK_DAYS") % n` to the record line when `_daily > 0` and `n >= 2`. INTRUSO with the attempt used: `tr("DAILY_IQ_TODAY") % best` + the count instead of `DAILY_DONE_IQ` (no count: `DAILY_DONE_IQ` as today). Where a line does not fit, `tr("STREAK_DAYS_SHORT")` replaces `STREAK_DAYS` for that language (decided by the fit test, not at run time).
  - `game.gd`: sets `hud.daily_streak = daily.streak_now()` wherever it sets `hud.daily_used`.
  - Strings: `STREAK_DAYS` ("%d DAYS IN A ROW"), `DAILY_IQ_TODAY` ("TODAY'S IQ %d"), and `STREAK_DAYS_SHORT` ("%d DAYS") only if a language needs it.

- [ ] **Step 1: Write the failing tests**:
  - `_test_count_on_the_start_line`: DAILY on, `daily.streak = 1` played today → the line has no count; `streak = 4` → it ends with `tr("STREAK_DAYS") % 4`; DAILY off → no count.
  - `_test_intruso_start_lines`: INTRUSO, DAILY on, `streak = 4`: before the attempt `tr("FIRST_IQ")` + the count; after it (best 118) `tr("DAILY_IQ_TODAY") % 118` + the count; with `streak = 1` after it, `tr("DAILY_DONE_IQ") % 118`.
  - `_test_start_lines_fit`: for each of the 6 locales, the longest lines ("Set today's score to beat", `DAILY_IQ_TODAY % 118`, `DAILY_USED`, `FIRST_IQ`, `DAILY_BEST` with 99999, each with `STREAK_DAYS % 30`) measured with the start record label's font, size and outline are at most 720 wide (as `tests/test_feel_flow.gd`'s `_test_new_texts_fit` measures).
- [ ] **Step 2: Run them**

Run: `godot --headless --path . --script res://tests/test_daily_flow.gd`
Expected: FAIL: no count on the line; `STREAK_DAYS` is not a key.

- [ ] **Step 3: Implement** as in Interfaces, the strings in all 6 languages; run the import.
- [ ] **Step 4: Run the tests**

Run: `/tmp/claude-0/s/921261232245/scratchpad/run_t.sh test_daily_flow test_intruso_flow test_feel_flow`
Expected: all pass.

- [ ] **Step 5: Commit.**

---

### Task 4: The line on the daily game over (spec 7.3)

**Files:**
- Modify: `scripts/hud.gd`, `scripts/game.gd`, `assets/i18n/strings.csv`
- Test: `tests/test_daily_flow.gd`

**Interfaces:**
- Consumes: Task 1's `seconds_to_midnight`, `streak_now`; Task 2's `_check_day`.
- Produces:
  - `hud.gd`:
    - `func next_challenge_text(seconds_left: int, streak: int, ready: bool) -> String`: `tr("NEXT_CHALLENGE_READY")` if `ready`; else `tr("NEXT_CHALLENGE_H") % (seconds_left / 3600)` when at least an hour is left, else `tr("NEXT_CHALLENGE_MIN") % ceil(seconds_left / 60.0)` (at least 1); then `" · " + tr("STREAK_DAYS_LINE") % streak` when `streak >= 2`.
    - `func show_daily_line(text: String, highlight := false) -> void` and `hide_daily_line()`: a muted label (theme colour when `highlight`) in the `_over` panel, anchored just above `_menu_row`, outside `_over_box`. `show_over` and `show_result` hide it; the game shows it after them for a daily run.
  - `game.gd`: `func _daily_line() -> void`: for a daily run on OVER, `hud.show_daily_line(hud.next_challenge_text(Daily.seconds_to_midnight(Time.get_time_dict_from_system()), daily.streak_now(), _run_day != daily.day))`; called from `_show_over_panel` and from `_check_day` while OVER (so the hours and "ready" stay true while the panel is open).
  - Strings: `NEXT_CHALLENGE_H` ("New challenge in %d h"), `NEXT_CHALLENGE_MIN` ("New challenge in %d min"), `NEXT_CHALLENGE_READY` ("New challenge ready"), `STREAK_DAYS_LINE` ("%d days in a row").

- [ ] **Step 1: Write the failing tests**:
  - `_test_countdown_texts`: `next_challenge_text(21600, 0, false)` is `NEXT_CHALLENGE_H % 6`; `(3599, 0, false)` → `NEXT_CHALLENGE_MIN % 60`; `(30, 0, false)` → `% 1`; `(21600, 4, false)` ends with `STREAK_DAYS_LINE % 4`; `(21600, 1, false)` has no count; `(5, 4, true)` starts with `NEXT_CHALLENGE_READY`.
  - `_test_line_on_the_daily_game_over`: a lost daily ZIGZAG run → the line is visible; a lost random run → hidden; a daily INTRUSO result → visible.
  - `_test_line_above_the_buttons`: at 720×1280, the line's global rect ends above `_menu_row`'s top and starts below `_over_box`'s bottom, for a daily ZIGZAG and TORRE game over.
  - `_test_line_after_midnight`: a lost daily run, then `day_shift = 1` and `_check_day(1.0)` → the line starts with `NEXT_CHALLENGE_READY`.
  - `_test_daily_line_fits`: in the 6 locales, `NEXT_CHALLENGE_READY` and `NEXT_CHALLENGE_H % 23` each with `STREAK_DAYS_LINE % 30`, measured with the line's font, size and outline, are at most 720 wide.
- [ ] **Step 2: Run them**

Run: `godot --headless --path . --script res://tests/test_daily_flow.gd`
Expected: FAIL: `next_challenge_text` does not exist.

- [ ] **Step 3: Implement** as in Interfaces, the strings in all 6 languages; run the import.
- [ ] **Step 4: Run the tests**

Run: `/tmp/claude-0/s/921261232245/scratchpad/run_t.sh test_daily_flow test_feel_flow test_game_flow test_intruso_flow`
Expected: all pass.

- [ ] **Step 5: Commit.**

---

### Task 5: Milestones and sharing (spec 7.4, 7.5)

**Files:**
- Modify: `scripts/game.gd`, `assets/i18n/strings.csv`
- Test: `tests/test_daily_flow.gd`

**Interfaces:**
- Consumes: Task 2's `_milestone`; Task 4's `show_daily_line`.
- Produces (in `game.gd`):
  - On a daily game over with `_milestone > 0`: `hud.show_daily_line(tr("STREAK_MILESTONE") % _milestone, true)` instead of the countdown, and `_end_sound` plays `sfx.record()` in place of the run's own end sound (the first-score `sfx.milestone()`, or INTRUSO's band sound); in ZIGZAG, TORRE and DINO after the count, as today; NEW BEST TODAY still pops. `_milestone` is then 0.
  - Where a PAUSED daily run is left with `_milestone > 0`: the start screen shows `tr("STREAK_MILESTONE") % _milestone` as its notice (`hud.show_start(best, notice)`) and `sfx.record()` plays; `_milestone` is then 0.
  - `_share_text()`: for a daily run that counts, the last argument becomes `tr("STREAK_SHARE") % n + " " + Social.SITE_URL` when `daily.streak_now() >= 2` (no change to `DAILY_SHARE_TEXT` or `DAILY_SHARE_TEXT_INTRUSO`).
  - Strings: `STREAK_MILESTONE` ("%d DAYS IN A ROW!"), `STREAK_SHARE` ("%d days in a row.").

- [ ] **Step 1: Write the failing tests**:
  - `_test_milestone_on_the_game_over`: `daily.streak = 2`, `played_day = day - 1`; a daily ZIGZAG run lost at 0 points → the line is `STREAK_MILESTONE % 3`; after the count `sfx._record` is among the playing streams and `sfx._milestone` is not.
  - `_test_milestone_with_intruso`: the same at INTRUSO's daily, played to its result with the oracle bot of `tests/test_feel_flow.gd`'s `_test_intruso_band_sounds` (an IQ of 145, whose band sound is `sfx._rise` with the sparkle) → the line is `STREAK_MILESTONE % 3`, `sfx._record` plays, `sfx._rise` does not.
  - `_test_milestone_after_end`: INTRUSO daily started with `streak = 6` the day before, then left with END TEST → the start screen's notice is `STREAK_MILESTONE % 7` and `sfx._record` plays.
  - `_test_no_milestone_at_4`: `streak = 3` the day before → the line is the countdown, the end sound as today.
  - `_test_share_with_the_streak`: a counted daily run with `streak_now() == 4` → the share text contains `STREAK_SHARE % 4` right before the link; with 1 it does not; an INTRUSO practice retry's text is as before.
- [ ] **Step 2: Run them**

Run: `godot --headless --path . --script res://tests/test_daily_flow.gd`
Expected: FAIL: no milestone line, the first-score sound plays.

- [ ] **Step 3: Implement** as in Interfaces, the strings in all 6 languages; run the import.
- [ ] **Step 4: Run the tests**

Run: `/tmp/claude-0/s/921261232245/scratchpad/run_t.sh test_daily_flow test_feel_flow test_intruso_flow test_sfx`
Expected: all pass.

- [ ] **Step 5: Commit.**

---

## Finish

- README: the daily challenge section (the dot, the days in a row, the line, the milestones, the share text, midnight) and the tests paragraph.
- Run the whole suite: `OMT_RELAY_REQUIRED=1 tools/run_tests.sh godot` with the relay running. Expected: "all test files passed", no part skipped.
- Screenshots at 720×1280 with a banner: the start screen with the dot, and with DAILY on and a count; the daily game over of ZIGZAG, TORRE at 0 points (its arc visible) and INTRUSO, with the line; a milestone.
- Push, check the GitHub run, then the final review (superpowers:executing-plans).
