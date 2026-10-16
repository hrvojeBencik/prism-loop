# 002: The player loses only when the belt is full

Status: approved, 2026-10-16

## Context
The game needs a fail state that creates tension without the frustration of instant death.

## Options considered
1. Instant fail on a wrong sort. Matches Color Switch, but punishes a single mistake.
2. Three-strike overflow tray. Simple, but mistakes stop being recoverable.
3. Fail when every belt slot is occupied. Pressure builds visibly and mistakes are recoverable.

## Choice
Option 3: the player loses when the belt is full, plus when a timed bin closes.

## Reason
The player sees the loss coming, which makes it feel fair.
Near-misses at high belt pressure drive the "one more try" urge.
Peak belt pressure also gives a natural star rating.

## Consequences
Belt pressure must be readable at a glance, through the meter, red pulse and heartbeat haptic.
Rewarded continue removes items from the belt rather than undoing a mistake.
