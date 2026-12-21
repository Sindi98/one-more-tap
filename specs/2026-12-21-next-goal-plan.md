# A next goal on the game over (group 3, part 3) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** When a run comes close to the best, the game over's record line says how many points beat it; otherwise, while this mode's look is locked, the NEW STYLE row names it and the points left.

**Architecture:** A pure helper, `Goal` (`scripts/goal.gd`), works out the gap and the next look. `game.gd` keeps the best held when the run started and asks the HUD to show the goal after the game over panel; `hud.gd` adds the gap to the record line (but not to the share card) and shows the look goal, in grey, in the NEW STYLE row.

**Tech Stack:** Godot 4.7.1, GDScript, headless SceneTree tests (`tools/run_tests.sh`), GitHub Actions.

**Spec:** `specs/2026-12-21-next-goal-design.md` (approved by the owner on 2026-12-21). Read it first.

## Global Constraints

- The gap is `best - score + 1`, shown when the run is not a new record, the best was above 0, and the gap is at most `ceili(best * 0.2)`. The best is the one held when the run started (the best of the day in the daily).
- The look goal: only on random tracks, only when no gap shows, the run is not a new record and no look was just unlocked; `threshold - score` points.
- Nothing extra on a NEW RECORD; nothing on INTRUSO's result; the share card unchanged; no new row or height; nothing animates.
- Texts in all 6 languages (`assets/i18n/strings.csv`: en, it, es, pt, de, fr), fitting 720 units at their fonts. Run `godot --headless --path . --import` after CSV keys or a `class_name`.
- A test that failed first for every behaviour; `tools/run_tests.sh` with `OMT_RELAY_REQUIRED=1` and the relay running must end with "all test files passed".
- Commits end with the session's two trailer lines.

## Review Focus

1. **A CONTINUE whose first death set a record.** The best was raised by this run; after the continue, the gap must come from the best at the run's start (no "1 TO GO" against the player's own fresh record). Test: Task 2, `_test_goal_after_a_continue`.
2. **Back from the shop, or a refill.** The game over panel is drawn again: the goal shows once, not twice ("· 5 TO GO · 5 TO GO"). Test: Task 2, `_test_goal_back_from_the_shop`.
3. **The theme colour changing** while a look goal shows: the row stays grey. Test: Task 2, `_test_look_goal_stays_grey`.
4. **The share card** after a gap: the card's record text is the line without the goal. Test: Task 2, `_test_share_card_has_no_goal`.
5. **The longest texts** in every language fit. Test: Task 2, `_test_goal_texts_fit`.

---

### Task 1: `Goal`, the pure rules

**Files:**
- Create: `scripts/goal.gd`
- Test: `tests/test_goal.gd`

**Interfaces:**
- Produces: `class_name Goal extends RefCounted` with
  - `const CLOSE := 0.2`
  - `static func gap(score: int, best: int) -> int`: `best - score + 1` when `best > 0`, `score <= best` and that is at most `ceili(best * CLOSE)`; else 0.
  - `static func next_look(mode: String, best: int) -> String`: the id in `Catalog.LOOKS` whose `"unlock"` is `[mode, s]` with `best < s` (the lowest `s` if several), else `""`.

- [ ] **Step 1: Write the failing tests** in `tests/test_goal.gd` (the project's headless SceneTree test style, `_check`, "all tests passed"):
  - `_test_gap`: `gap(26, 30) == 5`; `gap(25, 30) == 6`; `gap(24, 30) == 0` (7 is over 6); `gap(30, 30) == 1` (a tie is not a record); `gap(31, 30) == 0` (a record); `gap(3, 0) == 0` (nothing to beat); `gap(5, 5) == 1`; `gap(4, 5) == 0`.
  - `_test_next_look`: `next_look("zigzag", 0) == "ghiaccio"`; `next_look("zigzag", 25) == ""`; `next_look("tower", 3) == "anello"`; `next_look("runner", 499) == "deserto"`; `next_look("runner", 500) == ""`; `next_look("intruso", 0) == ""`.
- [ ] **Step 2: Run them** — `godot --headless --path . --script res://tests/test_goal.gd`. Expected: FAIL (no `Goal`).
- [ ] **Step 3: Implement** `scripts/goal.gd`; run the import.
- [ ] **Step 4: Run them** — Expected: "all tests passed".
- [ ] **Step 5: Commit** (with the `.uid` files the import makes).

---

### Task 2: The goal on the game over

**Files:**
- Modify: `scripts/game.gd`, `scripts/hud.gd`, `assets/i18n/strings.csv`
- Test: `tests/test_feel_flow.gd` (its end-of-run section has `_end_run(game, score)`, `_real_frames`, `_sounding`)

**Interfaces:**
- Consumes: Task 1's `Goal.gap`, `Goal.next_look`.
- Produces:
  - `game.gd`: `var _run_best := 0`, set in `_start_run` (after its midnight check): the best of the day if `_run_day >= 0`, else `best[mode]`; a revive does not touch it. In `_show_over_panel`, for a run that is not INTRUSO, after `hud.show_over(...)`: `hud.show_goal(gap, look)` with `gap = 0 if _new_record else Goal.gap(run.score, _run_best)`, and `look` = `""` unless `_run_day < 0`, not `_new_record`, `gap == 0` and `_unlocked_looks` is empty and `Goal.next_look(mode, best[mode])` names one: then `tr("LOOK_GOAL") % [tr(name), threshold, threshold - run.score]`.
  - `hud.gd`: `var _record_plain := ""` (the record line as `show_over` set it, which `share_image` passes to the card instead of `_record.text`); `var _unlocked_goal := false`; `func show_goal(gap: int, look: String) -> void`: with `gap > 0` the record line becomes `_record_plain + " · " + tr("TO_GO") % gap`; with `look` not empty and no new look shown, the NEW STYLE row shows `look` in `MUTED` and `_unlocked_goal = true`. `show_over` resets both (record line to `_record_plain`, row hidden or the new look, neon, `_unlocked_goal = false`), so a panel drawn again shows the goal once. `_unlocked` leaves `_neon_labels`; `set_hue` gives it the theme colour only when `not _unlocked_goal`.
  - Strings: `TO_GO` ("%d TO GO"; it "ANCORA %d", es "FALTAN %d", pt "FALTAM %d", de "NOCH %d", fr "ENCORE %d"), `LOOK_GOAL` ("%s AT %d: %d TO GO"; it "%s A %d: ANCORA %d", es "%s A %d: FALTAN %d", pt "%s EM %d: FALTAM %d", de "%s BEI %d: NOCH %d", fr "%s À %d : ENCORE %d").

- [ ] **Step 1: Write the failing tests** in `tests/test_feel_flow.gd`, each from `_remove_saves()` and a ZIGZAG `_game()`, setting `game.best["zigzag"]` before the run:
  - `_test_goal_when_close`: best 30, `_end_run(game, 26)` → the record line is `"%s  %d" % [tr("BEST"), 30] + " · " + tr("TO_GO") % 5`.
  - `_test_no_goal_when_far`: best 30 (ICE owned), score 10 → the record line is `"%s  %d" % [tr("BEST"), 30]` and the NEW STYLE row is hidden.
  - `_test_look_goal`: best 10, score 3 → no gap; the row is visible, reads `tr("LOOK_GOAL") % [tr("LOOK_GHIACCIO"), 25, 22]`, in `UiKit.MUTED`.
  - `_test_no_goal_on_a_record`: best 10, score 12 → NEW RECORD, the row hidden.
  - `_test_goal_after_a_continue`: best 30, tokens 3; a death at 32 (a record, best now 32), CONTINUE with a token, a death with no new point → the record line is `"%s  %d" % [tr("BEST"), 32]` with no goal (as `_test_record_after_a_continue_sounds` drives a continue).
  - `_test_daily_goal`: DAILY on, `game.daily.best["zigzag"] = 12` before the run, score 10 → `"%s  %d" % [tr("DAILY_BEST"), 12] + " · " + tr("TO_GO") % 3`; with best 12 and score 2 nothing (no look goal in the daily).
  - `_test_goal_back_from_the_shop`: the close case, `_open_shop("extra")`, `_on_shop_closed()` → the record line ends with `tr("TO_GO") % 5` once (`count(" · ") == 1`).
  - `_test_look_goal_stays_grey`: the look-goal case, then `game.hud.set_hue(200.0)` → the row's colour is still `UiKit.MUTED`.
  - `_test_share_card_has_no_goal`: the close case → `game.hud._record_plain == "%s  %d" % [tr("BEST"), 30]`.
  - `_test_goal_texts_fit`: in the 6 locales, `"%s  %d" % [tr("BEST"), 99999] + " · " + tr("TO_GO") % 9999` measured with the record line's font and size, and `tr("LOOK_GOAL") % [longest look name, 500, 500]` with the NEW STYLE row's font and size, are at most 680 wide.
- [ ] **Step 2: Run them** — `godot --headless --path . --script res://tests/test_feel_flow.gd`. Expected: FAIL (`show_goal`, `TO_GO` and `LOOK_GOAL` do not exist).
- [ ] **Step 3: Implement** as in Interfaces; run the import.
- [ ] **Step 4: Run the tests** — `/tmp/claude-0/s/921261232245/scratchpad/run_t.sh test_feel_flow test_goal test_game_flow test_daily_flow test_intruso_flow test_shop`. Expected: all pass (INTRUSO's result and the record pop unchanged).
- [ ] **Step 5: Commit.**

---

## Finish

- README: the game over's goal (the arcade modes' section, or where the game over is described) and the tests paragraph.
- Run the whole suite: `OMT_RELAY_REQUIRED=1 tools/run_tests.sh godot` with the relay running. Expected: "all test files passed", no part skipped.
- Screenshots at 720×1280: a close game over, a look goal, a NEW RECORD with nothing added, the daily goal.
- Push, check the GitHub run, then the final review (superpowers:executing-plans).
