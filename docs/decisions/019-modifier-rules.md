# 019: Detailed rules for the four modifiers

Status: approved, 2026-10-16

## Context
The spec named the modifiers but left edge cases open: combos on forced passes, how a bomb occupies 2 slots, what ends a timed level and what bots may see.

## Options considered
1. Locked pass resets the combo like any miss. Simple, but punishes a pass the player cannot avoid.
2. Locked pass keeps the combo. Fair, and the chain-break moment stays positive.
3. Bomb grows to fill 2 slots on the belt. Hard to draw on a curved belt.
4. Bomb leaves debris in the empty slot behind it. Same pressure, clean visuals.
5. Bots read the true colour of mystery items. Overstates how easy mystery levels are.
6. Bots only react to balls a player could see.

## Choice
Options 2, 4 and 6. A closed timed bin loses the level with "Time's up".

## Reason
Each choice keeps losses the player's own fault, and keeps the difficulty simulator honest.

## Consequences
GameSim gains item kinds (normal, bomb, debris) and locked and mystery flags.
The prism gains a trash exit and the bins a trash bin in bomb levels.
