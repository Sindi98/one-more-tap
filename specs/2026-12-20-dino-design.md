# DINO for everyone: group 3, part 1

Status: **approved** by the owner on 20 December 2026 ("Run with your design"). Where the owner made a choice it says *(owner)*; where the writer of this document made it, *(proposal)*, with the reason. Everything else is left to whoever builds it (section 11).

## 1. What it is and why

One More Tap is a one-touch arcade game (ZIGZAG, TORRE, DINO), an IQ-style test (INTRUSO) and AIR HOCKEY, in Godot 4.7.1 for Android and iOS. DINO is the runner: the dino runs on its own, a tap jumps, cacti and low birds must be jumped, high birds must not.

Group 3 of the improvements is "difficulty and retention". It was split into four pieces, done one at a time: **DINO** (this document), the daily challenge, a next goal on the game over, and INTRUSO's result. DINO goes first because its answer decides whether the daily challenge needs its own "days in a row".

The store listing targets the "dino" search, but today DINO opens only after the game is opened on 3 days in a row, and one missed day starts the count over. A player who installs for DINO can't play it on day one. If the gate goes, a new player meets DINO's opening, which is the hardest part of the run for a beginner, and an untaught high bird. At the other end, DINO stops getting harder in timing once it is fast, so a good player can run for a quarter of an hour.

The aim, as the owner and the writer read it: someone who installs for DINO, or comes back on day two, gets through the first minute, learns the one rule that is not obvious (stay down under a high bird), and a strong player's run still ends in minutes.

Nothing is public yet: the store links in `docs/index.html` are empty, and the only saves are on the owner's and testers' phones. The store text can change at no cost.

## 2. Goals

1. **DINO is open from install** *(owner)*. No "DINO 1/3", no lock message.
2. **A teaching stretch.** The first ~28 seconds (up to 300 points) are forgiving and blend into today's difficulty, with no visible step *(owner)*.
3. **The high bird reads as "stay down".** It flies visibly higher than the dino's head, and the first high birds a player meets carry a "DON'T JUMP" label *(owner)*.
4. **It keeps getting harder.** From 300 points the timing keeps tightening as speed grows, so a strong player's run ends in minutes, not a quarter of an hour, as the README promises ("sempre più difficile") *(owner)*.

## 3. Non-goals

- **No daily streak or reward.** The 3 days in a row unlock nothing any more. A "come back tomorrow" reason belongs to part 2, the daily challenge *(owner: "the daily challenge's streak becomes the reason to return")*.
- No change to ZIGZAG, TORRE, INTRUSO or AIR HOCKEY.
- No change to lives, CONTINUE, ads, prices or the shop. The DESERT look still unlocks at 500 points in DINO *(owner)*.
- No new art beyond moving the high bird. No DINO skins.
- No reset of records: the saved DINO best stays as it is *(owner)*.

## 4. Anti-goals (a failure even if it works)

- **A wall.** A visible step in difficulty, at the end of the teaching stretch or later (for example a sudden kind of cactus group that only fits from some score on).
- **A jump that feels random.** The jump's height changes, a jump changes its arc in the air, or two jumps at nearly the same speed feel different. The change must be smooth with speed and the same for every jump at a given speed.
- **A boring start for veterans.** The easy part lasts no more than about 30 seconds of a run.
- **Unfair-looking deaths.** A bird drawn in one place and hit in another.
- **Lost progress.** Any change to records, DESERT, tokens or bought looks in an existing save.
- **Two phones on the same daily road seeing different obstacles.** The daily challenge must stay the same on every phone of the same version.

## 5. Constraints

- Godot 4.7.1, GDScript, the existing headless test suite (`tools/run_tests.sh`, all files green with `OMT_RELAY_REQUIRED=1`, also on GitHub).
- The generator is seeded: the daily challenge gives every phone the same road (tests check it up to 2400 points, with birds, groups of four and chains). That must still hold.
- The rule "never easier than before at any score" (commit 886dce0, October 2026, enforced in `tests/test_runner.gd`, `_test_never_stops_getting_harder`) now holds **from 300 points on** *(owner)*. Below 300 points the teaching stretch is easier on purpose.
- DESERT is not a saved flag: it comes from the DINO record (`best_runner >= 500`). Old saves with any DINO record already force DINO open at load; with the gate gone that line is no longer needed.
- Every number here comes from a simulated player (a bot with Gaussian timing error, a 0.3 s reaction to a new obstacle and at least 0.12 s between taps), not from people. The bot always reads birds right and ignores how little of the road is visible at speed. So the tuning targets in section 8 are for the bot, and a phone playtest by people comes before release.
- The measurement scripts used so far are in a temporary folder that will not survive this session (section 11).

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

- DINO is selectable on a fresh install, on every platform (phones and web) *(owner)*. The mode button shows "DINO" with no counter; tapping it never shows the lock message.
- The DINO daily challenge is playable on day one, so a shared DINO challenge works for someone who just installed (README:67 then becomes true).
- Existing saves: a player at 1/3 or 2/3 finds DINO open; a player who opened it already sees no change. No notice for the change *(proposal: nothing to announce before the first release)*.
- The days-in-a-row count itself (`Streak`, save keys `[streak] last_day/days/dino`) stays in the code and keeps counting, unused, so that part 2 can decide whether to build on it *(proposal: removing it now and maybe re-adding it in part 2 would churn the save)*. The lock code (`LOCKED_MODE`, `_mode_open`, `_mode_locks`, the "1/3" label, the lock and unlock notices) goes.
- The strings `DINO_LOCKED` and `DINO_OPEN` are no longer used and are removed *(proposal)*.
- Store text (`store/scheda_store.md`, 6 languages): the sentence that DINO opens after three days in a row goes. README: every line about the gate is updated (at least lines 42, 184, 208, 235, 284).

### 7.2 The teaching stretch (0 to 300 points)

- The smallest allowed take-off window (`min_window_at`) starts at **0.22 s** at 0 points and blends into today's curve by **300 points**, smoothly *(owner)*. In practice: the first obstacles are single small cacti, pairs come from about 75 points, large cacti and groups of three come back bit by bit.
- Nothing else in the opening changes: speed, the 2.4 s before the first obstacle, the chance of large cacti, birds from 250 points.
- From 300 points on, every value is as today or harder, never easier (the October rule, now from 300 points).

### 7.3 The high bird

- The high bird flies higher: `BIRD_HIGH_Y` from 50 to **about 58** design px, in the rules and the drawing together, so it is drawn where it hits *(owner; the exact value is the builder's, 58-62 measured as passing today's tests)*. A clear gap shows over the dino's head.
- A side effect, accepted: at speed a dino can no longer jump over a high bird (today a 0.07-0.11 s chance late in a run). "Stay down" becomes true at every score.
- **"DON'T JUMP" over the first high birds.** When a high bird comes on screen, the existing `REASON_HIGH` text ("DON'T JUMP", 6 languages) shows above it and stays with it until it has passed the dino *(owner for the label; proposal for when)*: on every high bird **until the player has once passed a high bird alive**, then never again. That is saved (a new key, for example `[tips] high_bird`). *(proposal: "once per install" teaches nothing to a player who dies to that first bird; "until learned" stops as soon as it has done its job, and needs no rule for old saves: an old player sees it once more at most.)*
- The label is drawn in DINO's view, tied to the bird, readable over the road and the theme colour, and does not change the rules or the input.

### 7.4 It keeps getting harder (from 300 points)

- From 300 points, each jump gets quicker and steeper as speed grows, **with the same height** *(owner)*: if the jump's speed is multiplied by k, gravity is multiplied by k², so the top of the jump stays at the same height and the air time is today's divided by k. k is 1 up to 300 points and rises smoothly with speed to **K_END at top speed (620 px/s)**.
- **Each jump keeps the arc it took off with** *(proposal: a jump that changes in the air would feel random)*. The jump buffer, chains (an obstacle right after a landing) and the spacing of obstacles use the air time of the current speed.
- After a CONTINUE the run restarts slower, as today, and k follows the speed.
- K_END and the window floor (`MIN_WINDOW_START/END`) are tuned together *(proposal)*: at K_END 1.35 alone, groups of three large cacti start to fit around 1000 points with windows near 0.10 s, a visible bump in difficulty. The tuning targets are in section 8.
- Records: `best_runner` stays as it is. High old records become hard to beat; NEW RECORD may not show for a while to a player with a very high old record *(owner: "existing records stay; they'll be hard to beat")*.

## 8. How it is checked

**Tests** (in the existing suite, each seen to fail first):
- A fresh save: DINO is selectable, its button has no counter, its daily is playable; a save at 2/3 opens DINO; no lock message anywhere.
- The opening: below 300 points every group's window is at least the ramp's floor; the first obstacle is a single small cactus; the floor fades smoothly (no jump bigger than a small step between neighbouring scores).
- "Never easier than before" holds from 300 points (the existing test, moved), and a new test pins the real take-off windows by bands of score: from 300 points the median window never rises from one band to the next.
- The jump: same apex at every speed; air time 0.54 s up to 300 points and shorter at speed; a jump's arc does not change in the air; the buffer and chains still work at top speed (the existing chain and buffer tests at speed).
- The high bird: drawn and hit at the same height; a jump into it still ends the run at every speed; staying down passes it.
- The label: shows on a high bird before the first one passed alive, not after; saved; never on a low bird.
- The daily: two phones of different screen sizes still get the same road (the existing test).
- The good-bot tests (`_test_good_bot_survives_and_layout`, `_test_late_game_stays_fair`) keep passing, or are updated with the reason written down: a perfect bot must still be able to survive at top speed with fair windows.

**Tuning targets for the bot** (to be measured on the final code, not on each change apart):

| Measure | Today | Target |
|---|---|---|
| Novice (60 ms): runs ending before 100 points | 46% | about 25% or less |
| Novice: share of runs alive at a 50-point stretch that end in it, below 600 points | up to 30% | never above about 25% (no wall) |
| Ordinary (40 ms): share of runs reaching 500 points (DESERT) | 60% | about 55% or more |
| Ordinary: longest tenth of runs | about 7.5 min | about 2-3 min, none over 5 min |
| Sharp (25 ms, 0.3 s reaction): median run | over 15 min | about 2-4 min |
| Median take-off window from 300 points, by band | rises 0.24 → 0.30 s | falls slowly, never rises |

**On a phone, by people, before release** (not something the builder can do in the cloud): the first minute for someone who never played DINO; a run past 1500 points, to judge whether the quicker jump still feels like the same dino; the label over the bird.

## 9. Order

1. The gate (7.1): independent of the rest.
2. The high bird's height and label (7.3).
3. The teaching stretch (7.2) and the late game (7.4), built and tuned together, because they share the generator, the window floor and the same test.
4. README and store text; the final measurements against section 8.

## 10. Owner's choices so far

- DINO open from install; nothing replaces the 3-day unlock in this part; the daily challenge's streak (part 2) becomes the reason to return.
- DESERT stays at 500 points in DINO.
- A teaching stretch that blends into today's difficulty by 300 points; the "never easier" rule from 300 points.
- High birds visibly higher; "DON'T JUMP" over the first high birds.
- From 300 points, a quicker and steeper jump as speed grows, same height.
- Existing records stay.
- A phone playtest before release.

## 11. Left to the builder

- The exact shape of the opening ramp and of k against speed, the exact K_END, the window floor and the bird's height, within section 8's targets.
- Whether to keep the bot measurement script in the repository (for example under `tools/`) so the numbers can be made again; *(proposal: yes, small and headless, not part of `run_tests.sh`)*. The scripts used for the numbers above are `review-C/sim.gd` and `windows.gd` and their copies in the session's scratch folder, which will be gone after this session.
- How the label is drawn and placed, within 7.3.
- How the code is split (for example a small function for the jump's k), and the test helpers.
