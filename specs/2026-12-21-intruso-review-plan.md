# INTRUSO mistakes review Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** After a normal INTRUSO test, a MISTAKES button beside RETRY opens a page that shows each wrong answer's train at rest, with the test's own marks.

**Architecture:** The judged trains already stay in `game.run` (an `Intruso`) until the next test. `Intruso.mistakes()` lists the wrong ones. `ReviewStrip` draws one train in rows of 9 wagons with the red frame, the ring and the dashed wagon. `ReviewPanel` is a page in the HUD, like the shop's, stepping through the mistakes. The game stays in `State.OVER` while the page is open, so the result, its 1 s wait and its ad timing are untouched; the HUD only swaps the panel.

**Tech Stack:** Godot 4.7.1, GDScript, headless SceneTree tests (`godot --headless --path . --script res://tests/<file>.gd`, which prints "all tests passed").

**Spec:** `specs/2026-12-21-intruso-review-design.md`

## Global Constraints

- No review in the daily challenge, counted attempt and practice alike: the rule checks `_run_day >= 0`, not `_run_counts`.
- The review never changes the IQ, the record, the share card or the share text, and nothing of it is saved.
- RETRY, MODES, the 1 s `RESULT_LOCK` and the interstitial (only in `_leave_result`) work as today. Opening or closing the review shows no ad, plays no sound and does not restart the 1 s wait.
- Words for a mistake are the test's own: `RESULT_WORDS` (TOO EARLY, TOO LATE, NOT THIS ONE, NO ODD ONE, IT WENT BY).
- Six languages (en, it, es, pt, de, fr); texts fit a 720-wide screen; 16:9 is the shortest case.
- After a new `class_name` or new CSV keys, run `godot --headless --path . --import` and `git add` the new `.uid` files.

## Review Focus

1. **An ads or shop change while the page is open** (`_on_ads_changed`, `_on_shop_changed` call `hud.set_continue_offer` in `State.OVER`): the page stays, and back on the result RETRY and MISTAKES keep their side-by-side widths. Test: Task 2, `_test_review_survives_an_ads_change`.
2. **Back, then Back again, then RETRY:** Back (and Esc) on the page returns to the result; a second Back leaves the result as MODES does; RETRY right after closing the page starts a new test with no new wait. Test: Task 2, `_test_review_back_and_retry`.
3. **A daily practice retry,** which plays today's trains but does not count: no MISTAKES button. Test: Task 2, `_test_no_review_in_the_daily`.
4. **The longest train (17 wagons) and the dashed wagon:** every wagon and the dashed wagon stay inside the strip and never overlap, and the strip keeps one size whatever the train, so ‹ › never move under the finger. Test: Task 1, `_test_strip_geometry`.
5. **A false alarm** (no odd one, `expected` is null) and a late tap: no dashed wagon and no ring for the false alarm, the frame on the tapped wagon in both. Test: Task 1, `_test_strip_marks`.

---

### Task 1: The mistakes and a train at rest

**Files:**
- Modify: `scripts/intruso.gd` (add `mistakes()`, take `RESULT_WORDS` from game.gd)
- Modify: `scripts/game.gd` (`RESULT_WORDS` → `Intruso.RESULT_WORDS`, same contents)
- Create: `scripts/review_strip.gd`
- Test: `tests/test_intruso.gd`, `tests/test_intruso_view.gd`

**Interfaces:**
- Produces:
  - `Intruso.RESULT_WORDS: Dictionary` — moved verbatim from game.gd.
  - `Intruso.mistakes() -> PackedInt32Array` — indices of the judged trains whose `result` is not in `RIGHT`, ascending. Unjudged trains (`result == ""`) are not mistakes.
  - `class_name ReviewStrip extends Control`:
    - `const SLOT := 72.0`, `const PER_ROW := 9`, `const PAD := 14.0`, `const SIZE := Vector2(676.0, 316.0)`. SIZE is PER_ROW × SLOT + 2 PAD wide and 2 rows × (2 × SLOT) + 2 PAD tall. Each row is a line of wagons plus a lane under it for the dashed wagon.
    - `func set_train(t: IntrusoGrammar.Train, color: Color) -> void`
    - `func wagon_center(i: int) -> Vector2` — local position of wagon i. Rows of 9, left to right, top to bottom. A one-row train is centred vertically in SIZE.
    - `func frame_index() -> int` — `tapped` if ≥ 0, else `intruder` (the same rule as `IntrusoView._draw_feedback`).
    - `func has_ghost() -> bool` — `intruder >= 0 and expected != null`.
    - `func ghost_center() -> Vector2` — `wagon_center(intruder) + Vector2(0, SLOT)`, in the lane under the odd one.

- [ ] **Step 1: Write the failing tests**

In `tests/test_intruso.gd`, `_test_mistakes()`: a test from `Intruso.new(720.0, 7)`:
- with every train's `result` set to `"hit"` (or `"pass"` when `intruder < 0`), `mistakes()` is empty;
- with trains 3, 10 and 20 set to `"missed"`, `"false_alarm"` and `"late"`, it is `PackedInt32Array([3, 10, 20])`;
- with train 23's `result` set back to `""`, it is still those three.

In `tests/test_intruso_view.gd`, using trains of `Intruso.new(720.0, 11)` (lengths 9 and 16–17 by block):
- `_test_strip_geometry()`: for a 9-wagon train and a 17-wagon train:
  - `custom_minimum_size == ReviewStrip.SIZE` for both;
  - every wagon's box (centre ± `SLOT * 0.36`) lies inside `Rect2(Vector2.ZERO, SIZE)`;
  - no two wagon boxes overlap;
  - wagons 0–8 share one y and wagon 9 starts the next row at x of wagon 0;
  - for a train with an odd one, `ghost_center()` has the odd one's x, a greater y, lies inside the strip, and its box overlaps no wagon box.
- `_test_strip_marks()`:
  - a train with `result = "late"`, `tapped = intruder + 1`: `frame_index() == intruder + 1`, `has_ghost()`;
  - `result = "missed"`, `tapped = -1`: `frame_index() == intruder`;
  - an empty train (`intruder == -1`) with `result = "false_alarm"`, `tapped = 2`: `frame_index() == 2`, `not has_ghost()`;
  - drawing each in a viewport for one frame logs no SCRIPT ERROR.

- [ ] **Step 2: Run them to see them fail**

Run: `godot --headless --path . --script res://tests/test_intruso.gd` and `godot --headless --path . --script res://tests/test_intruso_view.gd`
Expected: FAIL / parse error: `mistakes` and `ReviewStrip` do not exist.

- [ ] **Step 3: Implement**

- `Intruso.mistakes()` as specified.
- Move `RESULT_WORDS` into `Intruso` and point `game.gd`'s one use at `Intruso.RESULT_WORDS`.
- `scripts/review_strip.gd`, drawing like `RiddleStrip`: the dark band `Color(UiKit.SHADE, 0.88)` over SIZE, the tint `Color.from_hsv(color.h, 0.35, 1.0)`, wagon boxes `SLOT * 0.72`, connector lines inside a row only. Then the marks from `IntrusoView._draw_feedback`, without the pulse:
  - the HOT frame `size * 1.24` on `frame_index()`;
  - the white ring `size * 0.78` on the odd one;
  - a dashed line from the odd one down to the dashed wagon, drawn with `WagonArt.draw(..., true)` at `ghost_center()`.
- `mouse_filter = MOUSE_FILTER_IGNORE`, `size_flags_horizontal = SIZE_SHRINK_CENTER`.
- Run `godot --headless --path . --import` and add `scripts/review_strip.gd.uid`.

- [ ] **Step 4: Run the tests**

Run: the two commands of Step 2, plus `godot --headless --path . --script res://tests/test_intruso_flow.gd` (RESULT_WORDS moved)
Expected: "all tests passed" in each.

- [ ] **Step 5: Commit**

```bash
git add scripts/intruso.gd scripts/game.gd scripts/review_strip.gd scripts/review_strip.gd.uid tests/test_intruso.gd tests/test_intruso_view.gd
git commit -m "INTRUSO: the mistakes of a test, and a train drawn at rest with its marks"
```

---

### Task 2: The MISTAKES button and the review page

**Files:**
- Create: `scripts/review_panel.gd`
- Modify: `scripts/hud.gd`, `scripts/game.gd`, `assets/i18n/strings.csv`
- Test: `tests/test_intruso_flow.gd`

**Interfaces:**
- Consumes: `Intruso.mistakes()`, `Intruso.RESULT_WORDS`, `ReviewStrip` (Task 1).
- Produces:
  - `class_name ReviewPanel extends Control`, built like `ShopPanel` (`UiKit.shade(self)`, `box` placed by Hud at `96 + inset.y`, `bottom` row placed at `44 + inset.w` with one BACK wide button):
    - `signal closed`
    - `var page := 0`
    - `func open(trains: Array, picks: PackedInt32Array) -> void` — shows `picks[0]`.
    - `func step(by: int) -> void` — moves `page` by ±1 within `0 .. picks.size() - 1`.
    - `func go_back() -> void` — emits `closed`.
    - `func set_neon(color: Color) -> void`
    - Labels and buttons for the tests: `_title`, `_line`, `_strip: ReviewStrip`, `_prev`, `_page_label`, `_next`.
  - `box`, top to bottom:
    - `_title`: `REVIEW_TITLE`, display 72, neon, glow;
    - `_line`: `tr("REVIEW_TRAIN") % [i + 1, Intruso.TRAINS, tr(Intruso.RESULT_WORDS[result])]`, body bold 30, INK;
    - `_strip`;
    - a row of `_prev` "‹", `_page_label` "%d / %d" (body bold 30, MUTED) and `_next` "›".
    - The arrows are 104 × 104, act on release, and are `disabled` at the first and last page.
  - Hud:
    - `signal mistakes_pressed`
    - `var review_panel: ReviewPanel`, in `_set_panel`'s list, placed in `_apply_safe_area`, recoloured in `set_hue` like `shop_panel`.
    - `var _mistakes: Button`, built like `_continue` (`BUTTON_PAIR_W × 104`, display 40, on release) and placed before `_retry` in the same row.
    - `show_result(iq, best_before, new_record, correct, note, can_share, mistakes := 0)`: `_mistakes.text = tr("MISTAKES") % mistakes`, visible when `mistakes > 0`, set before `set_continue_offer`.
    - `show_over` hides `_mistakes`.
    - `set_continue_offer`: RETRY is `BUTTON_PAIR_W` when CONTINUE **or** `_mistakes` is visible.
    - `func show_review(trains: Array, picks: PackedInt32Array) -> void` (opens the page and `show_overlay(review_panel)`) and `func close_review() -> void` (`_set_panel(_over)`, `_top.visible = false`).
  - Game:
    - `func _review_picks() -> PackedInt32Array` — empty unless the run is a test and `_run_day < 0`.
    - `_show_over_panel` passes `_review_picks().size()`.
    - `_on_mistakes_pressed()`: in `State.OVER` with picks, calls `hud.show_review((run as Intruso).trains, picks)`.
    - `_on_review_closed()`: in `State.OVER`, calls `hud.close_review()`.
    - `_back` in `State.OVER`: `hud.review_panel.go_back()` when `hud.review_panel.visible`, else `_on_menu_pressed()` as today.
  - Strings (new keys; check none exists first):

    | key | en | it | es | pt | de | fr |
    |---|---|---|---|---|---|---|
    | `MISTAKES` | MISTAKES %d | ERRORI %d | ERRORES %d | ERROS %d | FEHLER %d | ERREURS %d |
    | `REVIEW_TITLE` | MISTAKES | ERRORI | ERRORES | ERROS | FEHLER | ERREURS |
    | `REVIEW_TRAIN` | TRAIN %d OF %d · %s | TRENO %d DI %d · %s | TREN %d DE %d · %s | TREM %d DE %d · %s | ZUG %d VON %d · %s | TRAIN %d SUR %d · %s |

- [ ] **Step 1: Write the failing tests** in `tests/test_intruso_flow.gd`, added to `_initialize` before `_restore_save()`

Use a bot `_with_mistakes(game)`, which acts like `_oracle` except:
- it never taps on the trains listed in `_skip`: the first three with an intruder, taken from `game.run.trains` when the test starts;
- on the first train with no intruder it taps once, when `in_ring() >= 0`.

Expected mistakes: `_skip` plus that empty train, sorted.

- `_test_mistakes_button()`: a normal test played with `_with_mistakes`:
  - `(game.run as Intruso).mistakes()` is the expected 4 indices;
  - `hud._mistakes.visible`, its text is `tr("MISTAKES") % 4`, and `hud._retry.custom_minimum_size.x == Hud.BUTTON_PAIR_W`;
  - a test played with `_oracle`: `not hud._mistakes.visible`.
- `_test_review_pages()`: after `_with_mistakes`, `game._on_mistakes_pressed()`:
  - `review_panel.visible`, `not hud._over.visible`, `game.state == OVER`;
  - `_line.text == tr("REVIEW_TRAIN") % [first + 1, Intruso.TRAINS, tr(Intruso.RESULT_WORDS["missed"])]`, `_page_label.text == "1 / 4"`, `_prev.disabled`;
  - three `step(1)` calls reach `"4 / 4"`, the false alarm's line reads `RESULT_NO_INTRUDER`, and `_next.disabled`;
  - a fourth `step(1)` stays on 4.
- `_test_review_back_and_retry()`: with `_state_time` 1.1, open the page, then `game._back(true)`:
  - the result is back (`hud._over.visible`, the IQ text unchanged), state OVER, `_state_time >= 1.1`;
  - `_on_retry_pressed()` starts a new test (`state == PLAYING`, a new `run`);
  - after that test ends, its MISTAKES count is its own.
  - On another result, `_back(true)` twice: the second leaves for the start screen (`state == READY`).
- `_test_review_survives_an_ads_change()`: page open, `game._on_ads_changed()` and `game._on_shop_changed()`:
  - the page is still visible;
  - after `_back(true)`, `_mistakes.visible` and both buttons are `BUTTON_PAIR_W` wide.
- `_test_no_review_in_the_daily()`: in the daily (`_on_daily_pressed`, as `_test_daily_first_attempt_counts` does), the counted attempt played with `_never`, then a practice retry also with `_never`: `not hud._mistakes.visible` both times, and `_on_mistakes_pressed()` leaves `review_panel` hidden.
- `_test_review_texts_fit()`, in the six locales:
  - `MISTAKES` and `REVIEW_TITLE` and `REVIEW_TRAIN` are translated (`tr(key) != key`);
  - `_mistakes` with `tr("MISTAKES") % 24`, plus 20, plus `_retry`'s combined minimum width, is ≤ 680;
  - the widest `REVIEW_TRAIN % [24, 24, word]` over the five words is ≤ 680 at body bold 30;
  - `REVIEW_TITLE` is ≤ 680 at display 72.

- [ ] **Step 2: Run to see them fail**

Run: `godot --headless --path . --script res://tests/test_intruso_flow.gd`
Expected: FAIL: no `_mistakes`, `review_panel` or `MISTAKES` key.

- [ ] **Step 3: Implement** ReviewPanel, the Hud and Game changes and the strings as in the Interfaces block. Append the CSV rows keeping the file's line ends. Run `godot --headless --path . --import` and add `scripts/review_panel.gd.uid`.

- [ ] **Step 4: Run the tests**

Run: `godot --headless --path . --script res://tests/<file>.gd` for `test_intruso_flow`, `test_intruso`, `test_intruso_view`, `test_game_flow`, `test_hit_areas` and `test_feel_flow`
Expected: "all tests passed" in each.

- [ ] **Step 5: Commit**

```bash
git add scripts/review_panel.gd scripts/review_panel.gd.uid scripts/hud.gd scripts/game.gd assets/i18n/strings.csv tests/test_intruso_flow.gd
git commit -m "INTRUSO: MISTAKES on a normal test's result opens a page with each wrong train"
```

---

## Finish

- README (Italian):
  - the review in the INTRUSO section, and that there is none in the daily;
  - `review_strip.gd` and `review_panel.gd` in the scripts table;
  - the new tests in the tests paragraph.
- Run the whole suite: `OMT_RELAY_REQUIRED=1 tools/run_tests.sh godot` with the relay running (`cd server && node relay.mjs`). Expected: "all test files passed", no part skipped.
- Screenshots at 720×1280:
  - a result with MISTAKES beside RETRY;
  - the page on a one-row train that went by;
  - the page on a two-row train with a late tap;
  - the page on a false alarm.
- Push, check the GitHub run, then the final review (superpowers:executing-plans).
