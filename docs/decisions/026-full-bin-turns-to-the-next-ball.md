# 026: A full bin turns the prism to the next ball

Status: approved, 2026-10-17

## Context
When a bin fills, its exit leaves the ring (decision 012) and the prism handed over to the next exit clockwise. A tap made during the 200 ms ring animation then moved from that new exit, often past the colour the player wanted, and broke the combo.

## Options considered
1. Turn the prism to the colour of the next ball the player can act on, and ignore taps for 200 ms after a fill.
2. Keep full exits on the ring, crossed out, and skip them on taps.
3. Both.

## Choice
Option 1, chosen by Hrvoje.

## Reason
Often no tap is needed after a fill, and an early tap cannot overshoot. Option 2 brings back the skipped-exit confusion that decision 012 removed.

## Consequences
GameSim ignores taps for `FILL_TAP_GUARD_S` (0.2 s) after a fill. Without a ball the player can act on (locked, hidden or none), the clockwise hand-over stays.
