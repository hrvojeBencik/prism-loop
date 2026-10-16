# 011: Levels gain a pressure ramp and a visible free-space counter

Status: approved, 2026-10-16

## Context
In the prototype the player could not lose, and could not tell how close a loss was.

## Options considered
1. Levels with a pressure ramp. Keeps the level map and daily streak structure.
2. Endless survival with a score. Closest to Color Switch, less content to collect.
3. Both modes. Most content, delays launch by one feature.
4. Danger shown as sockets on the belt plus a free-space counter. Shows the real lose condition.
5. Danger shown as lives lost per miss. Clear, but changes the fail rule and punishes planning.
6. Danger shown as a bigger fill gauge only. Smallest change, but the eye stays on the belt.

## Choice
Options 1 and 4.

## Reason
Levels keep the long-term structure the market test needs.
Speeding up after each sort makes every level end in a fight without making starts hard.
Sockets and the counter show the actual rule, so a loss never feels unfair.

## Consequences
GameSim gains the ramp. Level numbers are tuned with a human-like bot simulator.
Decision 002 stays: the only loss is a full belt.
