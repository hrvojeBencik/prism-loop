# 022: The five prism skins

Status: approved, 2026-10-16

## Context
The spec gives 4 streak milestones (3, 7, 14 and 30 days) a skin each, but names none. This closes the open question "Which 4 prism skins are the streak rewards?".

## Options considered
1. Skins change the ball colours. This breaks colour recognition and the shape coding.
2. Skins change only the prism rim colour, the glow strength of the exits and the spark amount.

## Choice
Option 2. Ink (default, grey rim), Ember (3 days, orange), Tide (7 days, cyan), Aurora (14 days, violet), Gold (30 days, yellow).

## Reason
The game stays readable for colourblind players, and each skin still looks different.

## Consequences
PrismView.set_skin and Juice.set_spark_amount. Skins are picked in Settings.
