# DINO for everyone: group 3, part 1

Status: **approved** by the owner on 20 December 2026 ("Run with your design", on the summary in section 10). Where the owner made a choice it says *(owner)*; where the writer of this document made it, *(proposal)*, with the reason. A builder check and a fact check against the code and the measurements were done on this document. Everything else is left to whoever builds it (section 11).

## 1. What it is and why

One More Tap is a one-touch arcade game (ZIGZAG, TORRE, DINO), an IQ-style test (INTRUSO) and AIR HOCKEY, in Godot 4.7.1 for Android and iOS. DINO is the runner: the dino runs on its own, a tap jumps, cacti and low birds must be jumped, high birds must not.

Group 3 of the improvements is "difficulty and retention". It was split into four pieces, done one at a time: **DINO** (this document), the daily challenge, a next goal on the game over, and INTRUSO's result. DINO goes first because its answer decides whether the daily challenge needs its own "days in a row".

The store listing targets the "dino" search, but today DINO opens only after the game is opened on 3 days in a row, and one missed day starts the count over. A player who installs for DINO can't play it on day one. If the gate goes, a new player meets DINO's opening, which is the hardest part of the run for a beginner, and a high bird taught only by one line on the start screen ("High ones fly over: stay down."). At the other end, DINO stops getting harder in timing once it is fast, so a good player can run for a quarter of an hour.

The aim, as the writer reads it: someone who installs for DINO, or comes back on day two, gets through the first 28 seconds, learns the one rule that is not obvious (stay down under a high bird), and a strong player's run still ends in minutes.

Nothing is public yet: the store links in `docs/index.html` are empty, and the only saves are on the owner's and testers' phones. The store text can change at no cost.

## 2. Goals

1. **DINO is open from install** *(owner)*. No "DINO 1/3", no lock message.
2. **A teaching stretch.** The first ~28 seconds (up to 300 points) are forgiving and blend into today's difficulty, with no visible step *(owner)*.
3. **The high bird reads as "stay down".** It flies visibly higher than the dino's head *(owner)*, so that staying down is the only way past it at every score *(proposal)*, and the first high bird a player ever meets carries a "DON'T JUMP" label *(owner)*.
4. **It keeps getting harder.** From 300 points the jump gets quicker and steeper as speed grows, with the same height, so the timing keeps tightening and a sharp player's run ends after about 3 minutes instead of 15 or more, as the README promises ("sempre più difficile") *(owner)*.

## 3. Non-goals

- **No daily streak or reward.** The 3 days in a row unlock nothing any more *(proposal, following the owner's "the daily challenge's streak becomes the reason to return": a reward for coming back belongs to part 2)*.
- No change to ZIGZAG, TORRE, INTRUSO or AIR HOCKEY.
- No change to lives, CONTINUE, ads, prices or the shop. The DESERT look still unlocks at 500 points in DINO *(owner)*.
- No new art beyond moving the high bird. No DINO skins.
- No reset of records: the saved DINO best stays as it is *(owner)*.

## 4. Anti-goals (a failure even if it works)

- **A wall.** A visible step in difficulty, at the end of the teaching stretch or later (for example a kind of cactus group that suddenly starts to fit from some score on). Section 8 says how it is measured.
- **A jump that feels random.** The jump's height changes, a jump changes its arc in the air, or two jumps at nearly the same speed feel different. The change must be smooth with speed and the same for every jump at a given speed.
- **A boring start for veterans.** The easy part lasts no more than about 30 seconds of a run.
- **Unfair-looking deaths.** A bird drawn in one place and hit in another.
- **Lost progress.** Any change to records, DESERT, tokens or bought looks in an existing save.
- **Two phones on the same daily road seeing different obstacles.** The daily challenge must stay the same on every phone of the same version.

## 5. Constraints

- Godot 4.7.1, GDScript, the existing headless test suite (`tools/run_tests.sh`, all files green with `OMT_RELAY_REQUIRED=1`, also on GitHub).
- The generator is seeded and never sees the screen (the runner always uses the 720-unit playfield), so the daily challenge gives every phone of the same version the same road; `tests/test_daily.gd` checks that the same seed gives the same road up to 2400 points, with birds, groups of four and chains. That must still hold.
- The rule "never easier than before at any score" (commit 886dce0, October 2026, enforced in `tests/test_runner.gd`, `_test_never_stops_getting_harder`) now holds **from 300 points on** *(owner)*. Below 300 points the teaching stretch is easier on purpose. From 300 points it means *(proposal: the player's view of the October rule)*: within a run no value eases as the score grows (the existing test, from 300 points), and the real take-off windows, measured by bands of score, are never wider than today's in the same band. The window floor may move either way as long as both hold.
- DESERT is not a saved flag: it comes from the DINO record (`best_runner >= 500`). Old saves with any DINO record already force DINO open at load; with the gate gone that line is no longer needed.
- Every number here comes from a simulated player (a bot with Gaussian timing error, a fixed 0.3 s reaction from the moment an obstacle comes into view, and at least 0.12 s between taps), not from people. The bot always reads birds right, and what a short preview of the road costs a person at speed is not modelled. So the tuning targets in section 8 are for the bot, and a phone playtest by people comes before release.
- The measurement scripts used so far are in this session's scratch folder, which will not survive it (section 11).

## 6. Approaches considered

**The gate.**
- *Open DINO from install* (picked by the owner). The only option that reaches players who never come back; the store sentence changes in 6 languages; the come-back hook moves to the daily challenge (part 2).
- *3 different days instead of 3 in a row.* One line of code and "in a row" removed from the store text, but a player who installs for DINO still can't play it on day one.
- *A once-a-day taste of a locked DINO.* The most code, and it raises questions about lives, CONTINUE, the daily and the old-save unlock (any DINO record opens DINO for good).

**The opening** (bot model, novice timing error 60 ms; "today" first).
- Today: 46% of novice runs end before 100 points; 81% of first obstacles have a take-off window of 0.21 s or less, and one in five is three small cacti at 0.12 s, the tightest the game allows.
- *A ramp* (picked): the smallest allowed window starts at 0.22 s and fades into today's curve by 300 points, with the chance of large cacti unchanged. Novice runs ending before 100 points: 22%; no step (the share of runs ending in each 50-point stretch stays at 6-21%); the middle game as today (ordinary runs that reach 300 points: median 1423 against 1471).
- *A step at 150 points* (0.22 s floor below 150 only): helps the first seconds more (9% end before 100) but makes a wall at 150 (31% of the runs alive there end before 200).
- *Three easy cacti, then today's road*: no test changes, but it only moves the wall 4 seconds later (28% end before 100).
- Not taken: the review's lower chance of large cacti from the start. That chance rides the same 1500-point curve, so it makes the whole run easier, not just the opening.

**The high bird.**
- *Higher, plus a label* (picked): it removes the look of a head-height bird and teaches the rule where it applies.
- *Low birds first*: teaches "birds are for jumping" just before the bird that must not be jumped.

**The late game** (bot model: ordinary timing error 40 ms, sharp 25 ms).
- Today the take-off window widens with speed (median 0.20 s at the start, 0.30 s past 2500 points), because a jump covers more road at speed. The ordinary bot's longest tenth of runs last over 7 minutes; the sharp bot is alive after 15 minutes in 9 runs out of 10.
- *A quicker, steeper jump at speed, same height* (picked): from 300 points, the jump's air time shrinks as speed grows (0.54 s at 300 points, about 0.40 s at top speed at the strength measured). The window keeps shrinking slowly (median 0.23 s down to 0.21 s). Ordinary bot: longest tenth about 2 minutes, none over 5; sharp bot: median about 3 minutes. The only tried change that ends a sharp player's run.
- *A target window that shrinks* (the review's variant): grows cactus groups instead. It barely touches the sharp bot (243 of 300 still alive at 15 minutes), eases off again after 2500 points, and from 1500 points every group is four cacti wide.
- *Reword the README*: no change in play; late DINO stays an endurance test.

## 7. The design, part by part

### 7.1 DINO open from install

- DINO is selectable on a fresh install *(owner)*, on every platform, phones and web *(proposal: one game, one rule)*. The mode button shows "DINO" with no counter; tapping it never shows the lock message.
- The DINO daily challenge is playable on day one, so a shared DINO challenge works for someone who just installed (README:67 then becomes true).
- Existing saves: a player at 1/3 or 2/3 finds DINO open; a player who opened it already sees no change. No notice for the change *(proposal: nothing to announce before the first release)*.
- The days-in-a-row count itself (`Streak`, save keys `[streak] last_day/days/dino`) stays in the code and keeps counting, unused, so that part 2 can decide whether to build on it *(proposal: removing it now and maybe re-adding it in part 2 would churn the save)*. The lock code (`LOCKED_MODE`, `_mode_open`, `_mode_locks`, the "1/3" label, the lock and unlock notices) goes.
- The strings `DINO_LOCKED` and `DINO_OPEN` are no longer used and are removed *(proposal)*.
- Store text (`store/scheda_store.md`): the sentence that DINO opens after three days in a row goes, in the 6 descriptions (lines 55, 102, 149, 196, 243, 290) and in the English note for Apple's review (line 350). README: every line about the gate is updated (at least lines 42, 98, 184, 208, 235, 284), and `PUBBLICAZIONE.md:210` ("DINO aperto" among what a backup restores).

### 7.2 The teaching stretch (0 to 300 points)

- The smallest allowed take-off window (`min_window_at`) starts more forgiving and blends smoothly into today's curve by **300 points** *(owner)*: from **0.22 s** at 0 points *(proposal: the measured variant)*, as `max(today, lerp(0.22, today, points / 300))`. In practice, as measured: the first obstacle is always a single small cactus; pairs of small cacti can come from about 30 points, a single large cactus from about 65, three small from about 155, two large from about 245, all by chance as today.
- Nothing else in the opening changes: speed, the 2.4 s before the first obstacle, the chance of large cacti, birds from 250 points.
- From 300 points on, every value is as today or harder, never easier (the October rule, now from 300 points).

### 7.3 The high bird

- The high bird flies higher: `BIRD_HIGH_Y` from 50 to about 58-62 design px, in the rules and the drawing together, so it is drawn where it hits *(owner: "a little higher, a visible gap over the head")*. A clear gap shows over the dino's head.
- **Staying down is the only way past it, at every score** *(proposal: README's rule "stay down" then holds everywhere; today a jump can clear a high bird late in a run, by 0.07-0.11 s)*. The height is chosen together with the late-game jump (7.4): with today's jump, 58 can still be cleared from about 1300 points (0.02-0.03 s windows), 62 never; with a quicker jump at speed (K_END about 1.3 or more), 58 is enough. A test pins it at every speed. Only 58 and 62 were run against `tests/test_runner.gd`, and both passed.
- **"DON'T JUMP" over the first high bird a player ever meets** *(owner)*. As it comes on screen, the existing `REASON_HIGH` text ("DON'T JUMP", 6 languages) shows above it and stays with it until it has passed the dino. It shows once per install, saved under a new key (for example `[tips] high_bird`); an old save sees it once. *(Considered and not taken, as it differs from the owner's choice: showing it on every high bird until one is passed alive, so a player who dies to the first one gets the hint again.)*
- The label is drawn in DINO's view, tied to the bird, readable over the road and the theme colour, and does not change the rules or the input.

### 7.4 It keeps getting harder (from 300 points)

- From 300 points, each jump gets quicker and steeper as speed grows, **with the same height** *(owner)*: if the jump's speed is multiplied by k, gravity is multiplied by k², so the top of the jump stays at the same height and the air time is today's divided by k. k is 1 up to 300 points and rises smoothly with speed to **K_END at top speed (620 px/s)**.
- **Each jump keeps the arc it took off with** *(proposal: a jump that changes in the air would feel random)*. Everything that uses `air_time()` today uses the air time of the current speed: the spacing of obstacles and chains (an obstacle right after a landing) and the clear road after a CONTINUE. The jump buffer stays 0.12 s of real time.
- After a CONTINUE the run restarts slower, as today, and k follows the speed.
- K_END and the window floor (`MIN_WINDOW_START/END`) are tuned together *(proposal)*: at K_END 1.35 alone, groups of three large cacti start to fit around 1000 points with windows near 0.10 s, a visible bump in difficulty. The tuning targets are in section 8.
- Records: `best_runner` stays as it is. High old records become hard to beat; NEW RECORD may not show for a while to a player with a very high old record *(owner: "existing records stay; they'll be hard to beat")*.

## 8. How it is checked

**Tests** (in the existing suite, each seen to fail first):
- A fresh save: DINO is selectable, its button has no counter, its daily is playable; a save at 2/3 opens DINO; no lock message anywhere.
- The opening: below 300 points every group's window is at least the ramp's floor; the first obstacle is a single small cactus; the floor fades smoothly (no jump bigger than a small step between neighbouring scores).
- "Never easier than before" holds from 300 points (the existing test, moved), and a new test pins the real take-off windows by bands of score (300-499, 500-999, 1000-1499, 1500-1999, 2000-2499, 2500-2999, 3000-3999, 4000-4999): the median window falls from the first band to the last, never rises by more than 0.005 s between neighbouring bands, and is never wider than today's in the same band *(proposal: the measured quicker jump rises by 0.001 s once, so "never rises" alone would fail on noise)*.
- The jump: same apex at every speed; air time 0.54 s up to 300 points and shorter at speed; a jump's arc does not change in the air; the buffer and a chain still work at top speed (new: no test today runs at top speed; the buffer test runs at the start speed and the chain test checks only the layout).
- The high bird: drawn and hit at the same height; a jump into it ends the run at every speed; no jump can clear it at any speed; staying down passes it.
- The label: shows on the first high bird of a fresh save, not on the next one, not on a low bird; saved.
- The daily: the same seed still gives the same road (the existing test in `tests/test_daily.gd`).
- The good-bot tests (`_test_good_bot_survives_and_layout`, `_test_late_game_stays_fair`) keep passing, or are updated with the reason written down: a perfect bot must still be able to survive at top speed with fair windows.

**Tuning targets for the bot** (to be measured on the final code, not on each change apart):

| Measure | Today | Target |
|---|---|---|
| Novice (60 ms): runs ending before 100 points | 46% | about 25% or less |
| Novice: share of runs alive at a 50-point stretch that end in it, below 500 points | up to 30% | never above about 25% (no wall in the opening) |
| Ordinary: deaths per minute by score band (the bands above), from 300 points | 0.50-0.78 | never more than 1.5 times the band before (no wall later) |
| Ordinary (40 ms): share of runs reaching 500 points (DESERT) | 60% | about 55% or more |
| Ordinary: longest tenth of runs | about 7.5 min | about 2-3 min, none over 5 min |
| Sharp (25 ms, 0.3 s reaction): median run | over 15 min | about 2-4 min |
| Median take-off window from 300 points, by band | rises 0.24 → 0.30 s | falls slowly (see the test above) |

**When targets pull against each other** *(proposal)*: no wall comes first, then the ordinary bot's long runs (none over 5 minutes), then the sharp bot's median. The levers are K_END, the shape of k against speed and the window floor (`MIN_WINDOW_START/END`); if those can't meet the targets, K_END goes down rather than the generator growing new rules. The kinds of obstacle that start at fixed scores today (birds at 250, chains at 400, groups of four at 800) stay as they are and are judged by the same deaths-per-band measure.

**On a phone, by people, before release** (not something the builder can do in the cloud): the first minute for someone who never played DINO; a run past 1500 points, to judge whether the quicker jump still feels like the same dino; the label over the bird.

## 9. Order

1. The gate (7.1): independent of the rest.
2. The high bird's height and label (7.3).
3. The teaching stretch (7.2) and the late game (7.4), built and tuned together, because they share the generator, the window floor and the same test.
4. README and store text; the final measurements against section 8.

## 10. Owner's choices so far

The design the owner approved, as it was put to them:

- Open DINO from install. The DESERT look still unlocks at 500 points.
- Ease the first 28 seconds: jumps start a little more forgiving and blend into today's difficulty by 300 points; the "never easier" rule then applies from 300 points on.
- High birds fly a little higher, with a visible gap over the head; the first one a player ever meets carries a "DON'T JUMP" label.
- From 300 points the jump gets quicker and steeper as speed grows, with the same height: an ordinary player's longest runs shrink from about 7 minutes to about 2, a sharp player's runs end after about 3 minutes instead of 15 or more.
- Existing records stay; they'll be hard to beat.
- A phone playtest before release.
- The daily challenge's streak (part 2) becomes the reason to come back.

## 11. Left to the builder

- The exact shape of the opening ramp and of k against speed, the exact K_END, the window floor and the bird's height, within section 8's targets.
- Whether to keep the bot measurement scripts in the repository (for example under `tools/`) so the numbers can be made again *(proposal: yes, as the first step, small and headless, not part of `run_tests.sh`)*. The numbers above come from copies and variants in this session's scratch folder (`/tmp/claude-0/s/921261232245/scratchpad/`): `g3/c2c4/` (sim2.gd with variant/runner_*.gd, the ramp being runner_R0.gd; first.gd, open.gd, firstbird.gd, highy.gd), `g3/C3/` (sim2.gd, windows2.gd, runner_air.gd, runner_C.gd), `g3/C8/gate.gd`, and the review's originals in `review-C/`.
- How the label is drawn and placed, within 7.3.
- How the code is split (for example a small function for the jump's k), and the test helpers.
