# 025: Stars come from misses, not belt fill

Status: approved, 2026-10-17

## Context
Stars came from peak belt fill: 3 stars below 50%. The feeder fills every empty slot it passes, and it sits half a lap before the prism, so a perfect player always peaks at exactly 50%. Levels 2 to 59 gave 2 stars to every winner. Hrvoje saw 2 stars after perfect runs on the Galaxy S25+.

## Options considered
1. Move the 3-star threshold above 50%. Still measures the feeder, not the player.
2. Count misses: balls that reach the prism and go past it.

## Choice
Option 2. 3 stars for at most 1 miss, 2 stars for misses up to a quarter of the level's balls (rounded down), 1 star otherwise. A locked ball's forced first pass and debris do not count.

## Reason
A perfect run earns 3 stars on every level. The average-player simulator now averages 2.6 stars early and 1.35 at level 60.

## Consequences
GameSim counts `misses`. `stars_for_peak` is replaced by `stars_for_misses`. Peak pressure stays for the danger effects only. Best stars already saved are kept.
