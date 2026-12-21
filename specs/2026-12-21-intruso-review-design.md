# INTRUSO: review your mistakes after a test (group 3, part 4)

Short design, approved by the owner on 2026-12-21 ("right").

## Intent

INTRUSO's result says the IQ and "17 right out of 24", but not which trains went wrong or why. A disappointing IQ should make the player want one more test, not give up: after a normal test they can look back at each mistake, calmly, with the whole train in view. During the test, a train never fits on the screen and moves.

## Approaches

The open choice was what to do in the daily challenge. There, everyone plays the same 24 trains all day, and practice retries are that same test. The game hides today's trains everywhere outside the timed run, and the share card uses a separate riddle.

1. **No review in the daily** (picked). The daily stays secret. Normal tests use the same kinds of trains in the same order, so that is where the player learns.
2. Yesterday's daily opens for review the next day. Rejected: it needs the results saved and the test rebuilt (about 25 ms), plus a generator version so an update does not rebuild different trains. Midnight is the phone's own, so friends in other time zones may still be playing.
3. Only the numbers of the missed trains in the daily, without the wagons. Rejected: little to learn from, and still a hint.

## What the player sees

- On a **normal** INTRUSO result with at least one wrong answer, a **MISTAKES 7** button (the number of wrong answers) sits beside RETRY, where CONTINUE sits on the other game overs. There is no button with 24 of 24 right.
- It opens a page of its own (the result screen has no room for drawn trains). The page shows one mistake at a time:
  ```
          MISTAKES · 3 / 7
     TRAIN 14 OF 24 · IT WENT BY
   ▲ ▲ ● ▲ ▲ ● ▲ ■ ●
   ▲ ▲ ● ▲ ▲ ● ▲ ▲
     ‹            3 / 7            ›
                BACK
  ```
  - The whole train is drawn at rest, in rows big enough to read. Up to 9 wagons a row, so the longest trains (17) take two rows.
  - The marks are the ones from the test:
    - the odd one circled;
    - the player's tap framed red (or the odd one framed, when nothing was tapped);
    - the wagon the pattern wanted, in dashes, joined to the odd one.
  - A tap on a train with no odd one ("NO ODD ONE") shows only the red frame on the tapped wagon.
  - The word is the test's own: TOO EARLY, TOO LATE, NOT THIS ONE, NO ODD ONE, IT WENT BY.
  - Mistakes come in test order. ‹ and › step through them.
  - BACK and Android Back return to the result.
- RETRY, MODES, the 1 s wait and the ad between tests stay as they are. The ad still comes only when leaving the result. Opening or closing the review never shows one, and coming back from it plays no sound or pop again.
- In the **daily**, counted attempt and practice alike, there is no MISTAKES button and no way to the review.
- The review lasts until the next test. It is never saved.

## Goals, non-goals, anti-goals

- Goals: see each wrong answer of the test just played, with the right answer marked, at rest.
- Non-goals:
  - no names of rules or families ("mirror", "counting"): the marks and the dashed wagon say it;
  - no review of right answers;
  - nothing saved between tests;
  - no change to the IQ, the record, the share card or the share text.
- Anti-goals:
  - today's daily trains visible anywhere outside the timed run;
  - an ad, a sound or a lost result from opening or closing the review;
  - a text or a row of wagons that does not fit the screen in one of the six languages.

## Constraints

- The 24 judged trains already stay in memory until the next test (`Intruso.trains`, with `result`, `tapped`, `intruder`, `expected`).
- The share picture draws the game world, not the HUD. A review drawn in the HUD can never reach it.
- On a grace tap, `tapped` holds the odd one, not the wagon touched. The review shows it as a hit, which it was.
- Six languages. The base screen is 720 wide; 16:9 is the shortest case.

## Left to the builder

- Sizes, colours, spacing, the shade behind the page, where the dashed wagon sits (beside or under the odd one, never on top of another wagon).
- How the page is built: a panel like the shop's is the nearest model.
- The new strings in six languages ("MISTAKES %d", the page title, "TRAIN %d OF %d").
- Whether the 1 s RETRY wait starts again on the way back from the review. My call: it does not, because the player was already on the result.
