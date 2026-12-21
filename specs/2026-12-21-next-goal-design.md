# A next goal on the game over: group 3, part 3

Status: **approved** by the owner on 21 December 2026 ("Run with your design", on the summary in section 6). A small change: this short design goes with its plan, `specs/2026-12-21-next-goal-plan.md`. Where the owner made a choice it says *(owner)*; where the writer made it, *(proposal)*.

## 1. What and why

The game over says "BEST 30" but never what is within reach. A near goal ("4 TO GO") or the next look still to earn ("ICE AT 25: 22 TO GO") is the reason to tap RETRY instead of closing the game. Only three looks unlock by score (ICE at 25 in ZIGZAG, RING at 25 in TORRE, DESERT at 500 in DINO; `scripts/catalog.gd`), and in the bot model ICE and RING come on a player's first run or two, so after day one the goal that lasts is the player's own best.

## 2. Goals

1. **A goal only when it is close** *(owner)*: when the run came within about 20% of the best, the record line says how many points beat it: "BEST 30 · 4 TO GO"; in the daily, "TODAY 12 · 2 TO GO".
2. **Otherwise the next look of this mode**, while it is still locked: the NEW STYLE row, in muted grey, reads "ICE AT 25: 22 TO GO" *(owner)*.
3. **Nothing extra on a NEW RECORD** *(owner)*: its pop keeps the moment.

## 3. Non-goals

- No new row and no new height in the game over *(owner: the goal goes in lines that exist)*. No new looks, no change to the unlock scores, the shop, CONTINUE or lives.
- INTRUSO's result is unchanged (part 4; its design rules out looks earned by IQ) *(owner)*.
- The share card is unchanged: it prints the record line without the goal *(owner)*.
- No goal in the daily for looks (the daily unlocks nothing) *(proposal, as the daily's rules already say)*.

## 4. Anti-goals

- A goal that is wrong: "1 TO GO" after a tie that would not be a record, a gap from a best raised by this very run, a look shown as locked that is owned.
- Anything that moves: the goal comes in with the panel's fade and does not pop or count; NEW RECORD's pop stays the only thing that moves.
- Text off the screen or onto the death marker: no line wider than the screen, in any of the 6 languages, and no row taller than today's.

## 5. The design

- **The gap** is `best - score + 1`, the points that make a new best (a tie is not a record). It shows when the run is not a new record, the best was above 0, and the gap is at most 20% of that best *(owner for "about 20%"; proposal for the exact rule: `gap <= ceil(best * 0.2)`, so a best of 5 still shows "1 TO GO")*.
- **The best it counts from is the one held when the run started** *(proposal)*: after a CONTINUE, a first death that set a record raises the best, and a gap from that raised best would be one the player made this run. In the daily, the best of the day when the run started.
- **The look goal**: this mode's look with an `unlock` rule whose score the best has not reached yet (after this run), shown only on random tracks, when no gap shows, the run is not a new record, and no look was just unlocked; "ICE AT 25: 22 TO GO" counts `threshold - score` *(proposal for the order: the gap first, it is the nearer goal)*. With today's catalogue each mode has one such look, so the NEW STYLE row never has to show a new look and a goal together.
- **Colours**: the record line stays muted as today; the NEW STYLE row is muted grey for a goal and the theme colour for a new look, as today *(owner: grey)*.
- **With or without a CONTINUE offer** the goal shows the same *(owner)*.
- **The share card** prints the record line as it was before the goal *(owner)*.
- **Texts**: "%d TO GO" and "%s AT %d: %d TO GO" (the look's name, the threshold, the points left) in 6 languages; each line fits 720 units at its font, with "BEST 99999 · 9999 TO GO" and "DESERT AT 500: 500 TO GO" as the longest cases *(proposal)*.

## 6. The owner's choices, as put to them

- Show a goal only when it's close: "4 TO GO" when the run came within about 20% of the best; otherwise, while this mode's look is locked, "DESERT AT 500: 380 TO GO"; otherwise nothing.
- The gap in the record line, "BEST 30 · 4 TO GO", muted like today; "TODAY 12 · 2 TO GO" in the daily; counted from the best held when the run started, so it stays right after a CONTINUE; with or without a CONTINUE offer.
- This mode's next look, while locked and the run isn't close to the best, in the NEW STYLE row in grey: "ICE AT 25: 22 TO GO"; when a record earns it, the row becomes "NEW STYLE: ICE".
- Nothing extra on a NEW RECORD.
- The share card and INTRUSO unchanged.

## 7. Left to the builder

- Where the goal's pure logic lives (a small helper is the plan's pick) and the names.
- The exact wording in the 6 languages within section 5.
