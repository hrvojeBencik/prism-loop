# 009: The feel prototype is a Go with changes

Status: approved, 2026-10-16

## Context
The feel prototype ran on a Galaxy S25+ (Android, Vulkan, Adreno 830).
Hrvoje played the 3 prototype levels and reported the results.

## Options considered
1. Go. The mechanic, feel and haptics are confirmed and need no changes.
2. Go with changes. The mechanic and feel are confirmed; pacing, readability and visuals need work.
3. No-go. The mechanic does not hold attention.

## Choice
Option 2.

## Reason
The mechanic, the feel and the Android haptics were judged very good.
The frame rate was 120 fps with a worst frame of 12.7 ms, against a 25 ms limit.
Four issues need work: level 1 is too long, the game has no tutorial, the player cannot lose, and the UI needs a premium look.
One report describes a tap that skipped an exit with 3 colours. Instrumented taps show input and rotation order are correct; the full-exit skip is the remaining cause.

## Consequences
Decisions 010 to 013 define the changes.
The iPhone checks for frame rate and haptics remain open until an iPhone is connected.

Playtest round 2, 2026-10-16, Galaxy S25+:
- Level 1 and the tutorial work well. The game feels very good and the UI is clearly better.
- Levels 2 and 3 felt too fast. The ramp now stops at 1.4x and both levels start slower.
- A level 2 game got stuck after "Clear 3 spaces" deleted needed balls. Cleared balls now return to the feeder.
- Round 3 adopts the clarity, reward, light-drawing and belt-texture recommendations from the Fable 5.1 and Claude UI reviews.

Playtest round 3, 2026-10-16, Galaxy S25+:
- The round 3 UI feels nice. Lines during play were unclear, so the light drawing now shows only on the win screen.
- Streaks near a full belt were too hard: the danger brake (decision 016) now eases the belt to 0.45x.
- Four colours could need 3 taps in half a second: left and right taps now turn the prism both ways (decision 017).
- Verdict: ready to move on to content and progression.
