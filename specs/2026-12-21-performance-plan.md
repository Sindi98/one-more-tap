# Performance (group 4) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** No dropped frames from colour shifts, a quick INTRUSO build, no music load on a mode tap, and still screens drawn at 30 frames a second.

**Architecture:**
- Buttons keep their StyleBoxFlat objects, and a colour change edits them in place inside one bulk theme override. The HUD recolours only the panel on screen and marks the others stale until they are shown.
- `IntrusoGrammar.is_fair` gets a faster body with the same answers, pinned by train fingerprints taken before the change and by a comparison against a test-only copy of the old code.
- Music keeps the stream of a list it leaves, prefetches each list's first track, and never stacks background requests.
- `game.gd` sets `Engine.max_fps` from a per-state rule, except when headless.

**Tech Stack:** Godot 4.7.1, GDScript, headless SceneTree tests (`godot --headless --path . --script res://tests/<file>.gd`, which prints "all tests passed").

**Spec:** `specs/2026-12-21-performance-design.md`

## Global Constraints

- No wall-clock time budgets in any test. Tests check structure: StyleBox identity, theme notifications, exact trains, sync-load counts, `max_fps` per state.
- Nothing looks different: every button and label shown carries the current theme colour; grey (MUTED) buttons stay grey.
- The daily INTRUSO stays the same on every phone and version. The fingerprints below must hold before and after the change.
- The frame cap is never below 30, and it is never set when `DisplayServer.get_name() == "headless"`.
- The web export has no threads: music keeps its synchronous `load()` fallback.
- After a new `class_name` or new CSV keys, run `godot --headless --path . --import` and `git add` the new `.uid` files.

## Review Focus

1. **A button revealed inside a panel that is already on screen**: CONTINUE and MISTAKES swap on the game over; the lobby switches its own pages with `_style_all`. It shows the current colour, never a stale one. Test: Task 1, `_test_hidden_screens_wait` (the game over reached from a run, from the shop, and the lobby after `hockey.open()`).
2. **A colour change over grey or disabled buttons:**
   - the picker's unchosen modes and the lobby's disabled buttons stay MUTED;
   - the review arrows keep their dim disabled colour.
   Test: Task 1, `_test_picker_recolour` and `_test_hidden_screens_wait`.
3. **A mode switch while the colour is sliding:** the old mode turns outlined MUTED, the new one is filled with the current colour. Test: Task 1, `_test_picker_recolour`.
4. **Quick DINO→ZIGZAG→DINO switches while a prefetch is in flight:** no second request for a path, no synchronous load, and the resumed list goes on from where it was. Test: Task 3, `_test_quick_switches`.
5. **The game over drawn again**, back from the shop or a video closed early, which does not count the score again: the cap returns to 30 rather than staying at the display rate. Test: Task 4, `_test_frame_cap_per_state`.

---

### Task 1: Colours: recolour in place, hidden screens when they open

**Files:**
- Modify: `scripts/ui_kit.gd` (`style_button`, `style_picker`), `scripts/hud.gd` (`set_hue`, `_set_panel`), `scripts/shop_panel.gd` (`set_neon`)
- Test: `tests/test_perf.gd` (new)

**Interfaces:**
- Produces:
  - `UiKit.style_button(b, font, font_size, accent)` keeps its signature.
    - On the first call it builds the boxes and keeps them in `b`'s meta `"omt_boxes"` (`[normal, pressed]`).
    - A later call on a styled button edits the same objects (border, pressed fill, the three font colours) between `b.begin_bulk_theme_override()` and `b.end_bulk_theme_override()`; it re-applies the font and size only when they differ.
  - `UiKit.style_picker(...)` keeps its signature.
    - The chosen button's filled box is kept in meta `"omt_on"` and edited in place.
    - Unchosen buttons are styled MUTED once, then left untouched while they stay unchosen.
    - A button that changes between chosen and unchosen gets its overrides swapped.
  - `Hud`:
    - `var _stale := {}`, a panel to `true`;
    - `func _recolour(panel: Control) -> void` restyles that panel's theme-coloured buttons:
      - `_start`: STILI, AIR HOCKEY, DAILY, the mode picker;
      - `_over`: RETRY, CONTINUE, MISTAKES;
      - `_pause`: RESUME;
      - `_no_lives`: REFILL;
      - `shop_panel`, `review_panel`, `lobby_panel`: their `set_neon(_neon)`.
    - `set_hue` recolours the labels and lives views as today, marks the seven panels stale, and recolours the visible ones at once.
    - `_set_panel(panel)` recolours `panel` if it is stale.
  - `ShopPanel.set_neon` restyles the tabs, the action button and its labels, never `refresh()`, so the cards keep their boxes.

- [ ] **Step 1: Write the failing tests** in `tests/test_perf.gd`. It is a SceneTree script like `tests/test_ui_press.gd`: `_initialize`, `_check`, and "all tests passed" or the failure count.
  - `_test_recolour_in_place()`:
    - a Button in the tree, styled with `Color.RED`, then with `Color.BLUE`;
    - `get_theme_stylebox("normal")` and `("pressed")` are the same objects as after the first call;
    - normal's `border_color == Color.BLUE`, pressed's `bg_color == Color(Color.BLUE, 0.28)`, `get_theme_color("font_color") == Color.BLUE`;
    - connecting `theme_changed` before the second call, it fires at most once.
  - `_test_picker_recolour()`, with three buttons `a`, `b`, `c`:
    - picked `"a"` with RED, then with BLUE: `a`'s normal box is the same object as before with `bg_color == Color.BLUE`; `b` and `c` keep their box objects with `border_color == UiKit.MUTED`;
    - then picked `"b"` with BLUE: `b` is filled BLUE, and `a` is outlined MUTED.
  - `_test_hidden_screens_wait()`, on `main.tscn` (load, add to the tree, await one frame, as the flow tests do), on the start screen:
    - remember RETRY's normal box `border_color`, then `hud.set_hue(hud._last_hue + 90.0)`;
    - STILI's border is `hud._neon`, and RETRY's border is unchanged;
    - end a ZIGZAG run as `test_feel_flow.gd`'s `_end_run` does: RETRY's border is `hud._neon`;
    - change the hue again on the game over, open the shop with `_open_shop("extra")`, change it again, close the shop: RETRY's border is the current `hud._neon`;
    - from the start screen, `_on_hockey_pressed()`: a lobby button drawn in the theme colour has the current `hud._neon`, and a disabled lobby button stays MUTED.
  - `_test_in_a_run_nothing_restyles()`: press to start a run, remember the normal box border of RETRY, STILI and the chosen mode, `hud.set_hue(hud._last_hue + 90.0)`: all three are unchanged.

- [ ] **Step 2: Run to see them fail**

Run: `godot --headless --path . --script res://tests/test_perf.gd`
Expected: FAIL: new box objects on every call; RETRY recoloured on the start screen.

- [ ] **Step 3: Implement** the UiKit, Hud and ShopPanel changes in the Interfaces block. `hud.set_mode`'s own `_style_mode_buttons()` and `_style_daily()` calls stay as they are.

- [ ] **Step 4: Run the tests**

Run: `godot --headless --path . --script res://tests/<file>.gd` for `test_perf`, `test_ui_press`, `test_hit_areas`, `test_feel_flow`, `test_intruso_flow`, `test_game_flow`, `test_daily_flow`, `test_lobby` and `test_shop`
Expected: "all tests passed" in each.

- [ ] **Step 5: Commit**

```bash
git add scripts/ui_kit.gd scripts/hud.gd scripts/shop_panel.gd tests/test_perf.gd
git commit -m "Colours: buttons recoloured in place, hidden screens when they open"
```

---

### Task 2: INTRUSO: a faster fairness check, the same trains

**Files:**
- Create: `tests/fairness_reference.gd` (no `class_name`; loaded with `preload`)
- Modify: `scripts/intruso_grammar.gd` (`is_fair` and what it calls)
- Test: `tests/test_intruso.gd`, `tests/test_intruso_grammar.gd`

**Interfaces:**
- Produces:
  - `IntrusoGrammar.is_fair(train, ahead, ahead_max := -1) -> bool`, the same signature with the same answers.
  - `IntrusoGrammar.readings(wagons, upto) -> Array` keeps its signature and output; it may share the fast code.
  - `tests/fairness_reference.gd` holds static `readings`, `_odd_one` and `is_fair`, copied verbatim from `scripts/intruso_grammar.gd` at this task's base, with `IntrusoGrammar.` prefixes where they reach the grammar's constants.

- [ ] **Step 1: Write the tests** (they pass before the change; they are what the change must keep passing):
  - In `tests/test_intruso.gd`, `_test_same_trains_as_before()`, with this fingerprint:
    ```gdscript
    static func _code(x) -> String:
    	return "-" if x == null else "%d%d%d%d" % [x.shape, x.dir, x.dots, 1 if x.filled else 0]

    static func _fingerprint(test) -> String:
    	var lines := PackedStringArray()
    	for t in test.trains + [test.card]:
    		var w := PackedStringArray()
    		for x in t.wagons:
    			w.append(_code(x))
    		lines.append("%d|%d|%d|%d|%d|%s|%s" % [t.intruder, t.family, t.period, t.attr, t.block, _code(t.expected), ",".join(w)])
    	return "\n".join(lines).md5_text()
    ```
    `_fingerprint(IntrusoScript.new(720.0, seed))` must equal, at widths 720 and 390:

    | seed | fingerprint |
    |---|---|
    | `Daily.seed_for("intruso", 20808)` (1799806858) | `af1b3e2532dddbe803b2c68bd968e2c3` |
    | 1 | `ff0d2f3027c96dfec588b8650885c67a` |
    | 7 | `7a816f99e9a7efe0256c99098b1ba349` |
    | 42 | `09bb3eec9f5815ad3ac7a8e65109cdb7` |
    | 1234567 | `042a01c10ecdaf43a00c969b8558dab1` |

  - In `tests/test_intruso_grammar.gd`, `_test_fast_fairness_agrees()`, with a fixed `RandomNumberGenerator` seed. For 3000 random trains (random wagons, length 6–17, intruder −1 or 0..n−1, period 1–6, attr 0–3, expected null, random, or a wagon of the train with one attribute changed, block 0–3), plus every train of `Intruso.new(720.0, s)` for s in 1..20 with one random wagon mutated:
    - `Ref.is_fair(t, 6, 7) == IntrusoGrammar.is_fair(t, 6, 7)` and `Ref.is_fair(t, 6) == IntrusoGrammar.is_fair(t, 6)`;
    - `Ref.readings(t.wagons, u) == IntrusoGrammar.readings(t.wagons, u)` for a random `u`;
    - the run must include both fair and unfair trains; check that each count is above 0.
- [ ] **Step 2: Run them**

Run: `godot --headless --path . --script res://tests/test_intruso.gd` and `godot --headless --path . --script res://tests/test_intruso_grammar.gd`
Expected: "all tests passed" in each. The fingerprints and the comparison hold on today's code. If a fingerprint differs here, stop: the test or the table is wrong, not the code.

- [ ] **Step 3: Implement** a faster `is_fair` in `scripts/intruso_grammar.gd` that gives the same answers:
  - wagons packed into ints once per call;
  - the periods checked without building arrays;
  - readings computed once per `upto` within one call.
  - Keep `readings()`'s output format.

- [ ] **Step 4: Run the tests**

Run: Step 2's two commands, plus `godot --headless --path . --script res://tests/<file>.gd` for `test_intruso_flow` and `test_daily`
Expected: "all tests passed" in each, with the same fingerprints.

- [ ] **Step 5: Commit**

```bash
git add scripts/intruso_grammar.gd tests/fairness_reference.gd tests/test_intruso.gd tests/test_intruso_grammar.gd
git commit -m "INTRUSO: a faster fairness check, the same trains"
```
(Commit the tests in a commit of their own first, if you want the fingerprints in history before the change.)

---

### Task 3: Music: no load on a mode tap

**Files:**
- Modify: `scripts/music.gd`
- Test: `tests/test_music.gd`

**Interfaces:**
- Produces:
  - `var sync_loads := 0` on Music, counting the plain `load()` calls in `_load` (tests read it).
  - `_resume[list]` becomes `[index, seconds, stream]`. A return to that list plays the kept stream without loading it.
  - `func _request(path: String) -> void` asks for a background load only when the path is neither loaded nor already requested. Music tracks its own requests in `var _requested := {}`, keyed by path, and collects or forgets them when they are taken or when the node leaves the tree.
  - On `_ready` (or the first `set_playlist`), each list's first track (`_next[list]`) is requested.

- [ ] **Step 1: Write the failing tests** in `tests/test_music.gd`:
  - `_test_no_load_on_a_mode_tap()`:
    - a Music in the tree, `set_playlist("neon")`; let up to 300 frames pass until every requested path reports `THREAD_LOAD_LOADED`; remember `sync_loads`;
    - `set_playlist("retro")` (first visit), then `set_playlist("neon")` (a return): `sync_loads` unchanged both times.
  - `_test_quick_switches()`, right after a `set_playlist` and without waiting:
    - `set_playlist("retro")`, `"neon"`, `"retro"`, ten times over;
    - `_requested.size()` never exceeds the number of tracks, and no path is in it twice;
    - after the loads settle, the last `"retro"` resumes at its stored index.
  - `_test_requests_collected_at_exit()`: after a few switches, `queue_free` the Music and await a frame: every path it requested reports `THREAD_LOAD_INVALID_RESOURCE`, so no request still holds a stream.

- [ ] **Step 2: Run to see them fail**

Run: `godot --headless --path . --script res://tests/test_music.gd`
Expected: FAIL: no `sync_loads` / `_requested`; the first visit loads synchronously.

- [ ] **Step 3: Implement** the Music changes in the Interfaces block. `_start` keeps its crossfade and its "next track in the background" request, now through `_request`. The plain `load()` fallback stays: the web export has no threads.

- [ ] **Step 4: Run the tests**

Run: `godot --headless --path . --script res://tests/<file>.gd` for `test_music`, `test_game_flow` and `test_feel_flow`
Expected: "all tests passed" in each.

- [ ] **Step 5: Commit**

```bash
git add scripts/music.gd tests/test_music.gd
git commit -m "Music: the list left is kept, each list's first track is ready, no stacked requests"
```

---

### Task 4: Frame cap: 30 on still screens

**Files:**
- Modify: `scripts/game.gd`, `scripts/hockey_game.gd`
- Test: `tests/test_perf.gd`

**Interfaces:**
- Consumes: `Hud.count_done()` and `Hud.after_count(then)` (existing).
- Produces:
  - `const STILL_FPS := 30` in `game.gd`.
  - `func _frame_cap() -> int`:
    - `0` in PLAYING, DYING, REVIVE and COUNTDOWN;
    - `0` in HOCKEY while `hockey.phase == HockeyGame.Phase.PLAY`;
    - `0` in OVER while `not hud.count_done()`;
    - otherwise `STILL_FPS`. That covers READY, OVER after the count, SHOP, PAUSED, NO_LIVES, AD, and HOCKEY in BROWSE, ROOM and RESULT.
  - `func _apply_frame_cap() -> void`: `Engine.max_fps = _frame_cap()`, unless `DisplayServer.get_name() == "headless"`.
  - It is called:
    - at the end of `_set_state`;
    - at the end of `_show_over_panel`, after the panel and its count started;
    - inside the `after_count` callback when the count ends;
    - on `HockeyGame.phase_changed`.
  - `HockeyGame`: `signal phase_changed`, emitted wherever `phase` is assigned.

- [ ] **Step 1: Write the failing tests** in `tests/test_perf.gd`:
  - `_test_frame_cap_per_state()`, on `main.tscn`:
    - the start screen → 30; a run → 0; pause → 30; the 3-2-1 out of pause → 0; a ZIGZAG game over while counting (`hud.count_done()` false) → 0, then → 30 once `hud.count_done()`;
    - back from the shop on that game over (`_open_shop("extra")` → 30, `_on_shop_closed()`) → 30;
    - an INTRUSO result → 30, and with the review page open → 30;
    - AIR HOCKEY: the lobby → 30; with `hockey.phase` set to PLAY and `phase_changed` emitted → 0; RESULT → 30.
  - `_test_headless_is_never_capped()`: across those states, `Engine.max_fps` stays 0.

- [ ] **Step 2: Run to see them fail**

Run: `godot --headless --path . --script res://tests/test_perf.gd`
Expected: FAIL: `_frame_cap` does not exist.

- [ ] **Step 3: Implement** the game and HockeyGame changes in the Interfaces block.

- [ ] **Step 4: Run the tests**

Run: `godot --headless --path . --script res://tests/<file>.gd` for `test_perf`, `test_game_flow`, `test_feel_flow`, `test_intruso_flow`, `test_hockey` and `test_lobby`
Expected: "all tests passed" in each.

- [ ] **Step 5: Commit**

```bash
git add scripts/game.gd scripts/hockey_game.gd tests/test_perf.gd
git commit -m "Frame cap: 30 on still screens, the display's rate in play"
```

---

## Finish

- README (Italian):
  - the frame cap and the colour change, in the section on the theme colour or performance;
  - `tests/test_perf.gd` and `tests/fairness_reference.gd` in the tests table and paragraph;
  - the music line about loading.
- Run the whole suite: `OMT_RELAY_REQUIRED=1 tools/run_tests.sh godot` with the relay running (`cd server && node relay.mjs`). Expected: "all test files passed", no part skipped.
- Measure before and after on this container and report it in the final message; this is not a test. Base: this plan's first commit's parent.
  - `hud.set_hue` on the start screen, in a run and with the shop open;
  - `Intruso.new`;
  - a DINO→INTRUSO tap;
  - a first-visit `set_playlist`.
- Screenshots at 720×1280 with ARCOBALENO worn: the start screen, a game over, the shop and the lobby. Every theme-coloured button matches the screen's colour.
- Push, check the GitHub run, then the final review (superpowers:executing-plans).
