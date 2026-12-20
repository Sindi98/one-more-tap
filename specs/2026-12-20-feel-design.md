# Game feel: group 2 of the improvements

Status: **proposed** on 20 December 2026, waiting for the owner's approval. Where the owner made a choice it says *(owner)*; where the builder of this document made it, *(proposal)*, with the reason. Everything else is left to whoever builds it (section 11).

## 1. What it is and why

One More Tap is a one-touch arcade game (ZIGZAG, TORRE, DINO), an IQ-style test (INTRUSO) and AIR HOCKEY, in Godot 4.7.1 for Android and iOS. A review of the game with the gamedev skills (`game-feel`, `game-ui-ux`, `audio-design`) found that its moments do not answer the player as strongly as they could. A fall jitters instead of landing like a hit, a PERFECT streak of 11 looks like one of 2, landings are silent, the pause throws the player back in at full speed, and a near miss of a small button starts a run.

The owner picked these as **group 2, "the game feel"**, after group 1 (fixes before release, merged as PR #18). The aim: every tap, landing, streak, fall and the end of a run should *feel* like it, on a phone, in the hand. The rules and the difficulty must not change.

## 2. Goals

1. **The fall is a hit.** The moment of death reads as an impact: a short freeze, a flash, a smooth shake, then the fall as today.
2. **A streak grows.** A PERFECT chain looks and sounds stronger as it grows. Its words show once, and its notes keep moving instead of repeating the shrillest one.
3. **Landings are felt.** TORRE and DINO landings, and ZIGZAG turns, answer with a small squash, dust and a soft sound.
4. **Pausing works on every phone.** An on-screen pause button *(owner)*, a pause screen with RESUME and END, and a 3-2-1 before the run goes on.
5. **Buttons catch near misses.** A thumb that just misses a small button presses it instead of starting a run.
6. **Sound the player can shape.** Effects only, sound off, and vibration off, saved.
7. **Music flows.** Fades between tracks and between modes. A mode's track goes on where it was. DINO gets more 8-bit music. No hitch when a track loads.
8. **The end of a run lands.** The score counts up quickly, NEW RECORD pops with its jingle when the panel shows (not under an ad), and INTRUSO's closing sound fits the IQ band.

## 3. Non-goals

- **No change to the rules:** timing windows, speeds, generators, hitboxes, scores, the daily challenge's tracks, INTRUSO's trains and IQ. The visual changes draw around the same rules (draw transforms, not hitbox changes).
- No new modes, no new shop items, no change to ads or prices (muting ads with the sound is a separate owner decision, not in this group).
- No new art style: the same neon look and hue system. DINO's pixel sprites stay.
- No settings screen. The few new options live on existing corner buttons.

## 4. Anti-goals (a failure even if it works)

- **Juice that hides the game.** Shakes, hit-stops or big bursts on routine taps (every turn or jump). The skill's rule holds: routine events get the small tier only, and only the death gets a freeze.
- **Any change to timing.** A freeze that slows the rules, input dropped during an effect, or the next corner arriving while the player is blinded by a flash.
- **INTRUSO giving extra reading time.** Pausing, the countdown or the pause button must not let a player study the train longer. The wagons stay hidden until "go".
- **A pause button that steals taps.** A tap meant for the game that lands on the button, or the button pausing on the tap that starts a run.
- **Breaking the one-touch rule.** The game stays "tap anywhere". The pause button is the only new thing to touch during a run.
- **Sounds that tire.** A louder or shriller sound at the top of a long streak, or music that cuts in and out.
- **A slower restart.** The score count, the pops or the jingle must not delay RETRY or "tap to retry" (RESTART_LOCK 0.35 s stays).

## 5. Constraints

- Godot 4.7.1, GDScript, gl_compatibility renderer, portrait 720×1280 design (`canvas_items`, `expand`), safe areas already applied (`hud.gd _apply_safe_area`).
- Every text in the 6 languages (`assets/i18n/strings.csv`: en, it, es, pt, de, fr), and it must fit its button in each.
- **Test first.** Every behaviour gets a headless test that was seen to fail. `tools/run_tests.sh` and GitHub Actions (with the relay required) must stay green. Visual results are also checked with screenshots under Xvfb (the drivers in the session's scratchpad are not in the repo; a builder can write its own).
- **Low-end phones.** No per-frame allocations in the new effects, nothing that redraws more than today.
- **Sound effects are synthesised** (`scripts/sfx.gd`, no audio files). New effects follow the same `_make` recipe. Music files are OGG, levelled to -14 LUFS with the README's ffmpeg recipe, with a credit row in README.
- **Music sources.** Pixabay (today's source) answers 403 from the build machine. OpenGameArt is reachable and has CC0 chiptunes (no credit required; credited anyway). Tracks must be CC0 or as free as Pixabay's licence.

## 6. Approaches considered

For how the effects are built, three ways:

- **A. One feedback bundle per event** *(proposal, picked)*. The `game-feel` skill's pattern: a small `Feel` layer (in `fx.gd` and the views) with tiers. *Small* is a tap or a landing: squash and a few particles. *Medium* is a streak step: ring, flash, more particles. *Large* is the death: freeze, flash, trauma shake. Each event asks for its tier with a strength. The game stays proportional, and tuning lives in one place.
- **B. Ad-hoc tweaks in each view.** Quicker to start, but ZIGZAG, TORRE and DINO drift apart and nothing keeps routine events small.
- **C. A data table of effects per event**, edited without code. More than this game needs today.

For the pause control the owner picked **an on-screen pause button** *(owner)*, over pausing only with Back or by leaving the app (no way to pause on purpose on iPhone).

For more DINO music, three ways:

- **CC0 chiptunes from OpenGameArt** *(proposal, picked)*. Reachable from here, free to use. The owner can swap them later.
- **The owner downloads Pixabay tracks.** Their usual source, but it waits on the owner.
- **Synthesised music.** Too much work for the result.

## 7. The design, part by part

### 7.1 The fall (ZIGZAG, TORRE, DINO)

- **Trauma shake.** Replaces the per-frame random offset in `game.gd`. A death adds trauma 0.8. The offset is trauma² × (14, 10) design px × summed sines of the time, `sin(t·1.7)` and `sin(t·2.3)` running at about 30 rad/s, so it moves smoothly. Trauma decays at about 1.5 per second. It uses the same `camera.offset` as today.
- **A short freeze.** It is visual only: the rules have already stopped at death. For about 0.09 s after the death, the view holds the fall and the camera glide still. The ball (TORRE's ball, DINO's dino) is drawn white at about 1.3× size where it hit. Then the fall starts as today. DEATH_PAUSE (0.6 s) and the game over timing are counted from the death, unchanged. `sfx.die()` and the vibration stay on the death frame.
- **The edge that was missed** lights up during the freeze: ZIGZAG's platform rim, TORRE's hole lip, DINO's obstacle. It lights in the danger colour, or white when the theme hue is near red, so it never melts into a red theme. Then the existing miss markers take over at 0.12 s, as today.

### 7.2 PERFECT streaks (ZIGZAG and TORRE)

- **The burst grows with the combo:** 12 + 2·min(combo, 10) particles, at a power of boost·(1 + 0.05·min(combo, 10)). The ball looks' boost stays on top.
- **At every multiple of 5** (×5, ×10, ×15, …) *(proposal: the streak keeps answering after ×10, and a step every 5 is rare enough not to hide the game)*:
  - a neon ring expands from the ball (0.25 s, ease-out), with a second ring from ×10 on;
  - the reached platform's rim, or TORRE's far lip, flashes white for 0.1 s;
  - trauma rises by 0.12, a barely visible nudge, since the shake goes with trauma².

  The particle burst stops growing at ×10, while the rings and the notes go on. Never a freeze: the next corner is already coming.
- **The words show once.** The HUD keeps "PERFECT ×N" and pops it (1.3 → 1 over 0.18 s, overshoot). The world label at the ball shows the points the turn gave ("+2") instead of repeating the words. When a streak of 5 or more breaks, the HUD label dims briefly.
- **The note scale.** After the 13th note it does not hold the top note. It cycles the top five notes, and plays the sparkle on each new cycle. Notes get quieter as the scale climbs, about -3 dB from bottom to top, so each step sounds as loud as the last, not shriller. INTRUSO's streak of right answers uses the same scale and gets the same fix.

### 7.3 Landings and turns

- **TORRE and DINO landings:** the rules gain a `landed` signal. The ball or dino squashes to about (1.3, 0.75) and springs back over 0.12 s with overshoot, drawn around the contact point, so hitboxes are untouched. 5 dust particles go sideways along the ramp or ground. A soft synthesised thud plays, short and low.
- **Take-off:** a small stretch, about (0.85, 1.15).
- **ZIGZAG turns:** the ball squashes for about 0.08 s along its old direction.
- All of this is the small tier: no shake, no freeze, no vibration beyond what is there today.

### 7.4 Pause

- **The pause button** *(owner)*, during a run only (PLAYING, and REVIVE), in the top-left corner inside the safe area. It is small and drawn like the corner buttons (two bars). Its hit area is at least 48 dp square (about 96 design units on a 360 dp phone). A touch on it never reaches the game's tap-anywhere input. It does not show on the start screen, so the tap that starts a run cannot hit it. In INTRUSO it works the same, and the wagons hide as they do today in a pause.
- **The pause screen** gets two buttons, large and centred:
  - **RESUME** (also a tap anywhere outside the buttons, as today);
  - **END RUN** (**END TEST** in INTRUSO). It asks once more ("SURE?"), like LEAVE in an AIR HOCKEY match, and goes to the start screen as Back twice does today. The run is left, not recorded.
- **The 3-2-1.** Resuming shows a 3-2-1 over the frozen, visible run (about 0.6 s per number, with a tick each) before the rules run again. The ball is visible, and taps during it do nothing. In INTRUSO the wagons stay hidden during the count and show on "go". Resuming into REVIVE ("tap when you're ready") needs no count: that screen already waits for the player.
- Android Back and leaving the app keep pausing as today (group 1). Back on the pause screen leaves, as today.

### 7.5 Buttons that catch near misses

- **A padded button.** A UiKit button whose hit area (`_has_point`) is larger than what it draws: at least 48 dp tall for 72-unit buttons, about 18 units more on each side of the 60-unit corner buttons. Half the gap between neighbours goes to each, so a touch in a gap goes to the nearest button and never starts a run.
- **Where:** the start screen's rows (mode picker, STYLES, DAILY, AIR HOCKEY), the corner buttons, the game over row (MODES, SHARE), the no-lives row and the pause screen's buttons. It does not apply to the shop's cards and the lobby panels, which already block taps.
- **The same look:** nothing on screen moves or grows.
- **A layout test** fails when a visible button's hit area is under 48 dp on a 360 dp phone, or when two hit areas overlap.

### 7.6 Sound and vibration settings

- **The SOUND corner button** cycles through three states: SOUND ON, EFFECTS ONLY (music off), SOUND OFF. The label names the current state. The new text is in 6 languages and fits the button.
- **A VIBRATION button** (ON / OFF) next to it, styled the same, saved, default on. Every `_vibrate` call goes through it.
- **Saved** as `settings/music` and `settings/sfx`. The old `settings/muted` is read once to migrate.
- **Audio buses:** `default_bus_layout.tres` with Master (a limiter as a safety net), Music and SFX. Muting works with `AudioServer.set_bus_mute`. The music's RUN/MENU volume moods stay on its player.

### 7.7 Music

- **Crossfades.** Two music players fade into each other: 0.6 s on a playlist change, and about 1.5 s before a track ends, so the next one starts under it.
- **Resuming.** Each playlist remembers its track and position when it is left. DINO → ZIGZAG → DINO resumes the same DINO track where it was.
- **No hitch.** The next track loads in the background (`ResourceLoader.load_threaded_request` when a track starts), with plain `load()` as a fallback.
- **More DINO music:** 3 or 4 CC0 8-bit tracks from OpenGameArt *(proposal)*, about 5 minutes or more of music in the `retro` list before a repeat. They are levelled to -14 LUFS, with a credit row each in README.
- **A test** checks that every PLAYLISTS file exists and imports with loop off, that moods pause and resume, and that the settings survive a save.

### 7.8 The end of a run

- **One rule for the record jingle, in every mode** *(proposal)*. The jingle plays only when the run beats an earlier best above 0: a mode's record, the daily challenge's best of the day, or the best IQ. A first score, with nothing to beat (a mode's first run, the first daily run of the day, the first INTRUSO test), gets a smaller pop and the milestone sound instead. Today those get the full jingle, so a first IQ of 72 sounds like a triumph.
- **ZIGZAG, TORRE, DINO:** the final score counts up in under 0.3 s, with ease-out and a few soft ticks. Then NEW RECORD pops (0 → 1.2 → 1, overshoot), with a burst behind it and its sound on that frame. That happens when the panel shows, after an interstitial if there was one, never under it. It happens only the first time the panel shows for that run, not again when it comes back from the shop. RESTART_LOCK and RETRY are unchanged: a tap during the count restarts, as today.
- **INTRUSO:**
  - **A beaten best IQ** gets the record jingle, plus the sparkle at 130 or more.
  - **Otherwise the closing sound follows the band:**
    - below average: one soft, warm low note;
    - average: today's milestone;
    - above average: three rising notes;
    - very high (130+): three rising notes plus the sparkle.

  The IQ bar's fill animation is left as is: its look is a known open item (PR #17's deferred list).

## 8. How it is checked

- Headless tests for each behaviour:
  - shake decay, and the freeze not changing the death timing;
  - streak particle counts and the label shown once;
  - the note index after 13 and its volume;
  - the `landed` signals;
  - the pause button's visibility, and its taps not reaching the run;
  - the 3-2-1 blocking taps, INTRUSO's wagons hidden during it, END RUN's confirm;
  - padded hit areas, with the layout test;
  - the three sound states, vibration off, and the migration from `muted`;
  - music crossfade and resume, and the playlist files;
  - the record sound after the ad, and INTRUSO's band sounds.
- Screenshots under Xvfb at 720×1280 and one other aspect ratio:
  - the freeze frame and the shake;
  - a ×5 streak;
  - a landing squash;
  - the pause button and the pause screen in each mode;
  - the 3-2-1;
  - the settings buttons in 6 languages.
- `tools/run_tests.sh` green locally and on GitHub. A whole-branch review at the end.
- Not checkable here: how it feels in the hand, the sound level on a phone's speaker, haptics. These go to the owner's phone test.

## 9. Order

These are mostly independent: 7.6 → 7.7 (sound), 7.5 → 7.4 (the pause screen uses the padded buttons), 7.1, 7.2, 7.3 (the views), 7.8 (the panel). A plan may order them by shared files (`game.gd`, `hud.gd`, the views, `sfx.gd`, `music.gd`).

## 10. Owner's choices so far

- Group 2 is next, after group 1 *(owner)*.
- An on-screen pause button *(owner)*.

Calls made in this document for the owner to check: approach A (one feedback bundle per event); CC0 tracks from OpenGameArt for DINO; streak steps at every multiple of 5; one rule for the record jingle (only when an earlier best above 0 is beaten); the SOUND button cycling three states; the 3-2-1 on resume.

## 11. Left to the builder

- Exact particle counts, timings and colours within the ranges above, tuned from screenshots.
- The pause icon's drawing.
- Which OpenGameArt tracks, within the licence and the 8-bit style of the current two.
- The exact sounds of the thud and the INTRUSO band notes, using `sfx.gd`'s recipe.
- Splitting the work into commits.
