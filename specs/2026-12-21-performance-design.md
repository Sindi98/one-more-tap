# Performance: colour shifts, INTRUSO's build, music loads, a frame cap (group 4)

Short design, approved by the owner on 2026-12-21 ("Run with your design").

## Intent

The game should run smoothly and not waste a phone's battery before the store launch. Measured in this repository on 2026-12-21 (desktop CPU, headless; a mid-range phone is roughly 3–6× slower), four things stand in the way:

1. **Colour shifts.** Each time the theme colour moves 1° or more, `Hud.set_hue` rebuilds the style of 26 buttons, most on hidden screens. The hidden AIR HOCKEY lobby alone is 44% of the cost. Each call builds 2 new StyleBoxFlat and about 11 overrides per button, for about 5.6 ms here, likely 17–35 ms on a phone: a dropped frame every time.
   - ARCOBALENO does this about 30 times a second on every screen, ORO about 7 times.
   - Every other look gets up to 0.7 s of it after each colour step: every 12 points in ZIGZAG and TORRE, 100 in DINO, every 4 trains in INTRUSO, and on each tap on a shop card.
2. **INTRUSO's build.** `Intruso.new` takes about 24 ms here, 70–150 ms on a phone, so RETRY, picking INTRUSO, SFIDA and the other screen changes into a test feel like a slow button. 92% of it is `IntrusoGrammar.is_fair`.
3. **Music loads.** The mid-run stall found in the first review is gone: the crossfades load the next track in the background. What is left are synchronous loads on the start screen.
   - 5–15 ms here: the first visit to a list, or a return to a list whose track was freed.
   - Background requests stack on the same path, holding up to all 11 tracks.
4. **No frame cap.** Nothing sets `Engine.max_fps`, and iPhones run at 120 Hz. Every view redraws every frame on still screens too.
   - Under an ad, iOS already stops drawing. Android very likely keeps drawing at full rate, unconfirmed.
   - A still frame costs little CPU except in TORRE (about 1 ms). The saving is GPU work, battery and heat, which cannot be measured here.

## Approaches

The open choice was the frame cap.

1. **Cap still screens at 30 frames a second, full speed in play** (picked). It saves battery and heat on menus, under Android ads and on a phone left idle. Menu animations get a little choppier, and a 30 cap on a 120 Hz iPhone may stutter, so it is checked on a phone. 30 is the floor: the game clamps a frame's delta at 1/30 s, so below 30 its own clocks slow down.
2. Turn off 120 Hz on iPhone (`display/window/ios/allow_high_refresh_rate=false`). Rejected: one setting and half the work on iPhone everywhere, but runs lose ProMotion's smoothness.
3. No cap until measured on a phone. Rejected: the owner chose to cap now and check on a phone.

The other three items had one sensible way each, stated in the approved design:
- Colours: change colours in place and colour hidden screens when they open.
- INTRUSO: a faster fairness check, the same answers.
- Music: keep the outgoing track and prefetch each list's first one.

The alternatives considered were:
- for INTRUSO, building the next test on a worker thread (the web export has no threads, and it adds rules about unfinished builds), or one train per frame (every reader of the trains would need a guard);
- for music, all 11 tracks held for the session (about 12 MB) or an asynchronous start (a few frames late, with races on quick switches).

## What changes

### 1. Colours: recolour in place, hidden screens when they open
- A button keeps its StyleBoxFlat objects. A new theme colour only changes their colours and the font colours, in one theme notification (`begin_bulk_theme_override` / `end_bulk_theme_override`). This applies to `UiKit.style_button` and the picked button of `UiKit.style_picker`.
  - Buttons drawn in grey MUTED, which never use the hue, are not touched by a colour change.
  - A change of state (a mode picked, a button disabled) still restyles fully.
- `set_hue` recolours only what is on screen. A hidden panel gets the current colour when it is shown:
  - the shop, the review page, the AIR HOCKEY lobby (`set_neon` before `hockey.open()`, because the lobby styles itself from it);
  - hidden buttons of the game over (CONTINUE and MISTAKES swap there).
  - The shop recolours its tabs, its action button and its label, not every card: the cards use their rarity's colour.
- Nothing looks different: every button and label shown has the current theme colour.

### 2. INTRUSO: a faster fairness check, the same trains
- `is_fair` (and the readings it uses) gets a faster implementation that answers exactly as today. A prototype packed each wagon into one int, checked the six periods without allocating arrays and reused readings: 12× faster on `is_fair`, identical answers on 2,544 draws.
- Before the change, a committed test pins the exact trains of fixed seeds: one daily day's seed and a few random seeds. The daily must stay the same on every phone, whatever version it runs.
- The old implementation stays in the tests as the reference, and a test compares the two on random wagon arrays, unfair ones included.

### 3. Music: no load on a mode tap
- When the game leaves a list, it keeps that list's current stream, so a return only seeks.
- At start, it requests each list's first track in the background, so a first visit finds it loaded.
- A path already requested or loaded is not requested again, so requests no longer stack. Nothing is left "in use" at exit.
- Launch still loads its first track synchronously, behind the splash screen.

### 4. Frame cap: 30 on still screens
- `Engine.max_fps` is set by state:
  - **30:** the start screen (READY), the game over and INTRUSO's result and review (OVER), the shop, pause, the no-lives wait, an ad (AD) and the AIR HOCKEY lobbies.
  - **0 (the display's rate):** a run (PLAYING, DYING, REVIVE, COUNTDOWN) in every mode, and an AIR HOCKEY match.
  - **On the game over,** the cap waits until the score has counted up and the record has popped, so that moment stays smooth.
- AIR HOCKEY is one game state for both lobby and match, so the match tells the game when it starts and ends.
- Headless runs (the tests) are never capped, so the suite stays as fast as today. The rule itself is a pure function tested per state.

## Goals, non-goals, anti-goals

- Goals: no dropped frames from colour shifts in any look; a quick RETRY and mode pick in INTRUSO; no load on a mode tap; still screens drawn at 30.
- Non-goals:
  - Sfx's sound synthesis at boot (34 ms, behind the splash screen);
  - TORRE's 1 ms per frame in runs;
  - redrawing only when something changed;
  - build size;
  - turning off 120 Hz in runs.
- Anti-goals:
  - a screen in the wrong colour;
  - a daily INTRUSO different from today's version's;
  - any game clock slowed by the cap;
  - a slower or flaky test suite;
  - tests with wall-clock time budgets.

## Constraints

- No wall-clock budgets in tests (the container's timings vary 1.5×). Tests check structure:
  - how many theme notifications a button gets per colour change;
  - that a hidden button's StyleBox object is unchanged;
  - the exact trains of fixed seeds;
  - that a mode tap after warm-up takes no synchronous load;
  - the frame cap per state.
- The web export has no threads (`export_presets.cfg`, `thread_support=false`). Music's background loading must keep its synchronous fallback.
- Phone checks the owner makes:
  - ARCOBALENO on the start screen, in the shop preview and in a ZIGZAG run;
  - the 30 cap's smoothness on a 120 Hz iPhone;
  - whether Android keeps drawing under an ad.

## Left to the builder

- How the StyleBox objects are kept (meta or a dictionary) and how hidden panels are marked for a recolour.
- The fast `is_fair`'s inner representation, as long as it answers exactly as today.
- How the game over knows the count-up has ended (`Hud.after_count` exists).
- How AIR HOCKEY reports a match start and end.
