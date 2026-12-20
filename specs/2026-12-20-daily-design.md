# A reason to come back tomorrow: group 3, part 2 (the daily challenge)

Status: **approved** by the owner on 20 December 2026 ("Run with your design", on the summary in section 10). A builder check and a fact check against the code and the measurements were done on this document. Where the owner made a choice it says *(owner)*; where the writer of this document made it, *(proposal)*, with the reason. Everything else is left to whoever builds it (section 11).

## 1. What it is and why

One More Tap has a daily challenge: the DAILY button (SFIDA in Italian) on the start screen switches every mode to the same track for every player that day, with its own best of the day, no CONTINUE, and for INTRUSO one counted attempt. Group 3 of the improvements is "difficulty and retention"; this is its part 2. Part 1 opened DINO from install and removed the game's only "come back tomorrow" hook, the 3-days-in-a-row gate. The owner's words when approving part 1: the daily challenge's streak becomes the reason to come back.

Today nothing in the daily says "come back tomorrow":
- The DAILY button looks the same whether today's challenge has been played or not.
- Nothing counts days of dailies. The only "days in a row" count in the code (`scripts/streak.gd`) counts days the game was *opened*, and since part 1 it opens nothing.
- The daily game over says nothing about tomorrow.
- If the app stays open past midnight, it stays on yesterday's challenge until it is reopened, or on a phone until it comes back from the background (`_visit_today` runs only at launch and on mobile resume; on web and desktop only at launch).
- A daily run that scores 0 leaves no trace in the save (`Daily.record` refuses a score of 0), so "played today" cannot be read from what is saved today.

The aim: a player sees at a glance that today's challenge is waiting, sees the days in a row they have kept, and knows when the next one comes.

## 2. Goals

1. **A dot on DAILY** while today's challenge has not been played in any mode *(owner)*.
2. **Days in a row**: a count of consecutive days with at least one daily played, in any mode; a missed day starts it over, as in Wordle *(owner)*.
3. **Shown where it fits**: in the start screen's record line when DAILY is on ("TODAY 42 · 4 DAYS IN A ROW"), and on the daily game over in one line above MODES/SHARE ("New challenge in 6 h · 4 days in a row") *(owner)*.
4. **Milestones**: days 3, 7 and 30 get the record sound and a notice ("7 DAYS IN A ROW!") *(owner)*.
5. **The streak in the share text** *(owner)*.
6. **A real midnight**: the challenge moves on to the new day at midnight, even with the app open *(owner)*.

## 3. Non-goals

- **No material reward** for the streak *(owner: "the streak earns nothing beyond itself (no tokens, no looks)")*, and no free lives either *(proposal, in the same spirit)*.
- **The game still opens on random tracks**, as today: DAILY is not remembered across launches *(owner)*.
- No change to the daily tracks (seeds), the best of the day, INTRUSO's one counted attempt, lives, CONTINUE (still none in the daily) or ads.
- No per-mode streaks, no history of past days, no server, no leaderboard (the INTRUSO spec's non-goals still hold: no accounts, no server).
- No change to the store text *(proposal: the owner did not ask; a line about the streak can be added later, in 6 languages)*. The planned store screenshot 3 and the end of the preview video are the daily game over (`store/scheda_store.md`, "Screenshot da rifare"): when they are shot, they will show the new line.

## 4. Anti-goals (a failure even if it works)

- **A streak that breaks unfairly**: lost to a run that crosses midnight, to the app being open at midnight, or to a 0-point run that was played but not counted.
- **Nagging**: a dot that comes and goes as the player switches modes, or any other "come back" cue outside the daily challenge itself. (The line on the daily game over is information for someone already in the daily, and may show on every daily game over.)
- **A crowded start screen**: on a 16:9 phone with a banner the start screen has no room for a new line; the streak must live in an existing line.
- **Covering the game**: on the daily game over, the new line must not cover the place where the run was lost (TORRE's dashed arc and ring, ZIGZAG's ring and arrow), which sit under the results at 720×1280.
- **Sound on sound**: a milestone and the run's own end sound must not both play.
- **A cheat worth having**: moving the phone's date forward may inflate the count (there is no server); it must win nothing but the number.

## 5. Constraints

- Godot 4.7.1, GDScript, the headless test suite (`tools/run_tests.sh`, all files green with `OMT_RELAY_REQUIRED=1`, also on GitHub).
- Every new text in all 6 languages (`assets/i18n/strings.csv`: en, it, es, pt, de, fr), fitting its place at its font size. The fonts have `·` but no `●`: the dot is drawn.
- Measured this morning at 720×1280 (16:9) with a 100-unit banner: the start screen has 35 units free (about 23 calculated for a 4:3 tablet with its larger banner); the DAILY button is 206×72 with 178 units for text at 28 px ("DAILY #123" is already 176 in English), so the count cannot go on the button; the start record line has room for most lines ("TODAY 42 · 4 DAYS IN A ROW" is 367-527 wide across the languages, "Set today's score to beat · 4 DAYS IN A ROW" 557-656) but not for INTRUSO's "TODAY'S IQ 118 · other tries don't count" plus a count (765-960 in full, 634-820 in a short form), and labels do not wrap; the daily game over box ends at 804 (ZIGZAG, TORRE), 751 (DINO), about 885-921 (INTRUSO), and the MODES/SHARE row starts at 1164; on a 0-point fall TORRE's arc and ring reach about 951, ZIGZAG's ring and its halo about 1055. So the clear band is about 1055-1164.
- The day is the local calendar day (`Streak.day_number`, days since 1970 from the phone's date), the same one the daily already uses.
- Tests that pin today's daily: `tests/test_daily.gd`, `tests/test_intruso_flow.gd` (the daily notices, the first attempt, the share texts; several tests turn DAILY on once after launch and expect it on, which stays true), `tests/test_ui_press.gd` (DAILY acts once per press), `tests/test_game_flow.gd` (`_test_dino_daily_on_day_one`; `_old_save` writes `[streak]` keys and calls `Streak.day_number`).
- Nothing is public yet: only testers' saves exist.

## 6. Approaches considered

**What the streak earns** (the owner's choice):
- *Only the streak itself* (picked): the count, milestones with a sound and a notice. No effect on the shop, ads or the store's promise that no purchase helps to win; moving the date wins nothing of value.
- *A token at day 3 and day 7, once each*: shows what a token does; each one replaces one CONTINUE video for a player with ads.
- *A free look at 7 days*: a stronger reward, but new art and the open decision on free against paid looks.

**Where the count lives** *(proposal)*:
- *In `Daily`* (picked): the daily already owns the day, the best of the day and INTRUSO's attempt; "played today" and the days in a row belong with them, pure and testable the same way.
- *A second `Streak`*: the class counts opened days, with the DINO-era section, flag and constant hard-coded; it would need parameters, and the game would keep two "days in a row" counts.

**When a day counts as played**: the owner gave this rule for the dot ("once any daily run ends, even at 0 points, or once INTRUSO's daily attempt starts"); using the same rule for the days in a row is the writer's *(proposal: one meaning of "played today" for both)*.

## 7. The design, part by part

### 7.1 Played today, and the days in a row

- A daily run **counts as played when it ends**, whatever its score, 0 included; INTRUSO's daily counts **when its attempt starts** (the attempt is already used then) *(owner, for the dot)*. "Ends" means however it ends: a fall, END from the pause screen, or Back twice; a run cut off by closing the app does not end and does not count *(proposal)*.
- It counts for **the day it started on** *(proposal: a run across midnight then keeps yesterday's day in the count instead of breaking it; today's dot stays, since today's challenge is not played)*.
- **Days in a row**: playing on day D after last playing on D-1 adds one; on D again changes nothing; after a gap starts over at 1; a day earlier than the last one (the clock moved back) changes nothing *(owner for the reset; proposal for the clock, as `Streak.visit` does today)*.
- **The count shown** is the days in a row if the last day played is today or yesterday (it can still be kept today), else 0 *(proposal: a broken streak shows as broken the morning after, not the day after that)*.
- **Old saves**: the count starts at 0, or at 1 if a daily was already played today *(owner)*: today's best above 0, or INTRUSO's attempt used today *(proposal: what an old save can tell; a 0-point run left no trace)*.
- The count, the last day played and the played marker are saved with the daily (new keys in `[daily]`) *(proposal)*.
- **The old opened-days count goes** *(proposal)*: `scripts/streak.gd` counts days the game was opened, opens nothing since part 1, and would be a second, different "days in a row". Its `day_number` moves to `Daily`, with its test (`tests/test_shop.gd`, `_test_day_numbers`, moves to `tests/test_daily.gd`); the class, its other tests and the `[streak]` keys go (an old save's `[streak]` section is simply no longer read or written). `tests/test_game_flow.gd`'s `_old_save` keeps writing `[streak]` keys, as an old save has them, but takes the day from `Daily`. README (the files table, the tests paragraph) and the comments (`daily.gd`'s header) follow.

### 7.2 The dot on DAILY

- A small dot on the DAILY button **while no daily has been played today in any mode** *(owner)*, whether DAILY is on or off.
- At the button's top right, in the theme colour while the button is outlined, and dark (the filled button's text colour) while DAILY is on and the button is filled with the theme colour *(proposal: a theme-colour dot would vanish on a theme-colour button)*.
- It goes as soon as a day counts as played (7.1), and comes back on a new day (at launch, on resume, or at midnight with the app open).
- It is drawn, not typed *(proposal: its size and colour then do not depend on the font)*, and does not change the button's size or touch area.

### 7.3 Where the count shows

- **Start screen, DAILY on**: the record line reads, for example, "TODAY 42 · 4 DAYS IN A ROW", or "Set today's score to beat · 4 DAYS IN A ROW" *(owner)*.
- **INTRUSO**: before today's attempt, the line it shows today ("Find out your IQ", or "BEST IQ 118") with the count the same way. Once the attempt is used, the line reads "TODAY'S IQ 118 · 4 DAYS IN A ROW": the count takes the place of "other tries don't count", which stays in the notice shown when DAILY is turned on and in the result's PRACTICE note *(proposal: the full line with a count is 765-960 units wide, over the 720 of the screen in every language)*. Without a count the line is as today.
- **The count shows from 2 days** *(proposal: "1 DAY IN A ROW" reads as nothing kept)*.
- Every start line must fit at 720 units wide in all 6 languages at its font size, outline included; where one does not, that language uses a short form ("· 4 DAYS") *(proposal)*.
- **Daily game over** (and INTRUSO's daily result): one line, muted, anchored just above the MODES/SHARE row, not inside the results box, within the clear band of section 5: "New challenge in 6 h · 4 days in a row" *(owner for the line; proposal for the anchoring, which keeps it clear of TORRE's and ZIGZAG's miss markers at 720×1280)*. Under an hour: "in 25 min". Whole hours rounded down, minutes rounded up, never "in 0 min". With a count under 2, only "New challenge in 6 h".
- **Once the day has moved on** (a run that crossed midnight, or the panel still open after it), the countdown would be wrong: the line reads "New challenge ready" (with the count, if any), and RETRY plays the new day's challenge *(proposal)*.
- **Random tracks** (DAILY off): nothing new but the dot.

### 7.4 Milestones

- When a played day takes the count to **3, 7 or 30**, the record sound plays with a notice, "7 DAYS IN A ROW!" *(owner)*.
- **Where the notice shows** *(proposal)*: on the daily game over, the line reads "7 DAYS IN A ROW!" in the theme colour instead of the countdown. A run that reaches the milestone without a game over (END or Back from the pause screen, END TEST in INTRUSO) shows it on the start screen it goes back to, in the rules slot as the DAILY notices do, with the sound. Nothing is kept for later: if the app closes first, that milestone is not shown.
- **One sound only** *(proposal, from the anti-goal)*: the milestone run is the day's first daily, so its own end sound would be the lighter first-score sound (or INTRUSO's band sound, which plays at once). On a milestone, the record sound takes its place: the line says what it celebrates. In ZIGZAG, TORRE and DINO it plays after the score has counted up, as group 2 orders the end of a run; NEW BEST TODAY still pops.
- Each milestone once per streak: a streak that breaks and grows again celebrates again *(proposal)*.

### 7.5 Sharing

- The daily share texts (`DAILY_SHARE_TEXT`, `DAILY_SHARE_TEXT_INTRUSO`) add the count when it is 2 or more, before the link, for example "… Can you beat me? 4 days in a row. https://…" *(owner for sharing; proposal for the place and the threshold)*. A daily retry of INTRUSO, which counts for nothing, is shared as before.

### 7.6 Midnight

- The challenge moves on at midnight with the app open *(owner)*. How *(proposal)*: about once a second, in every state, AIR HOCKEY included (its loop returns early today), the game compares today's day number with the daily's day; when it changes it does what a launch or a resume does (`_visit_today`): the challenge's number moves on, the best of the day clears, the dot comes back, and a start screen with DAILY on gets today's track.
- **A daily run always plays the track of the day it starts on** *(proposal)*: coming back to the start screen from the shop, the no-lives panel or AIR HOCKEY after midnight must not start yesterday's track (today the track is rebuilt only when the day changes on the start screen).
- A run in progress at midnight plays on. Its best of the day then counts for nothing, because the day has moved on (as it already does when a phone comes back from the background after midnight); for the days in a row it counts for the day it started (7.1).

## 8. How it is checked

**Tests** (in the existing suite, each seen to fail first):
- The days in a row, pure (`tests/test_daily.gd`): consecutive days, the same day twice, a gap, the clock moved back, the count shown on the day after the last play and the day after that, a run that started yesterday, old saves (0, or 1 with a best today or INTRUSO's attempt used), the save round trip.
- Played today in the game (`tests/test_game_flow.gd` or a new flow test): a fresh save has the dot; a 0-point daily run that ends removes it; END and Back from the pause screen count; INTRUSO's daily attempt removes it when it starts; a random run does not; a new day brings it back; the dot is dark on the filled button.
- The start line with DAILY on shows the count from 2 days and not before; INTRUSO's before and after its attempt.
- The daily game over line: the countdown text for 6 h, 59 min, 1 min (never 0); with and without the count; "New challenge ready" once the day has moved on; anchored above MODES/SHARE, not overlapping the results box at 720×1280.
- Milestones at 3, 7 and 30, once each: on the daily game over with the record sound as the only end sound (ZIGZAG and INTRUSO), and on the start screen after END.
- The share texts with the count from 2 days, without it below; INTRUSO's retry unchanged.
- Midnight: with the app open on the start screen with DAILY on, a day change moves the number on, clears the best of the day and brings the dot back; also while in AIR HOCKEY; a daily run started after coming back from the shop past midnight plays the new day's track; a run in progress plays on.
- Every new text fits its place in all 6 languages (as `tests/test_feel_flow.gd` checks group 2's texts).
- `tests/test_daily.gd`, `tests/test_intruso_flow.gd`, `tests/test_ui_press.gd` and `tests/test_game_flow.gd` keep passing; `_test_day_numbers` moves to `tests/test_daily.gd`, and the other streak tests in `tests/test_shop.gd` go with `Streak`.

**Screenshots** at 720×1280 with a banner: the start screen with the dot and with DAILY on and a count; the daily game over of ZIGZAG, TORRE (0 points, its arc visible) and INTRUSO with the line; a milestone.

## 9. Order

1. The days in a row and played today, in `Daily`, with the old `Streak` retired.
2. The dot, and the midnight check.
3. The start line and the daily game over line.
4. Milestones and sharing.
5. README; the final screenshots.

## 10. Owner's choices so far

The design the owner approved, as it was put to them:

- A small dot on the DAILY button while today's challenge hasn't been played in any mode; it goes once any daily run ends, even at 0 points, or once INTRUSO's daily attempt starts.
- Count the days in a row with at least one daily played, in any mode. A missed day starts the count over, as in Wordle.
- Show the count in the start screen's record line when DAILY is on ("TODAY 42 · 4 DAYS IN A ROW"), and on the daily game over in one line above MODES/SHARE: "New challenge in 6 h · 4 days in a row".
- Celebrate days 3, 7 and 30 with the record sound and a notice ("7 DAYS IN A ROW!"), and add the streak to the share text.
- Move to the new day's challenge at midnight, even with the app open.
- The game still opens on random tracks, as today.
- Old saves: the count starts at 0, or at 1 if a daily was already played today.
- The streak earns nothing beyond itself (no tokens, no looks).

## 11. Left to the builder

- The exact names, the new save keys' names, and how `day_number` moves to `Daily`.
- The dot's size and exact place within the button's top right, and the line's font size, within section 5's room.
- How the once-a-second check is done (a timer or a counter in `_process`), as long as it costs nothing per frame.
- The wording of the new texts in the 6 languages, within 7.3's examples and the fit rule.
