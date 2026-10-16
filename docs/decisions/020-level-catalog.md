# 020: The 60 levels are generated from a table and tuned by simulation

Status: approved, 2026-10-16

## Context
Version 1 needs 60 levels. Hand-tuning 60 sets of numbers by playing each is slow and inconsistent.

## Options considered
1. Hand-written .tres files tuned by playtesting. Full control, slow.
2. A level table in code: per level its colours, items per bin, modifiers and a target win rate; a tuner picks belt speed with the difficulty simulator and writes the .tres files.

## Choice
Option 2.

## Reason
The simulator already predicts playtest results well enough to place levels in bands.
A table makes the saw-tooth curve and modifier introductions easy to read and change.

## Consequences
tools/build_levels.gd writes data/levels/level_001.tres to level_060.tres.
Playtests adjust the table's target win rates, not individual numbers.

Revised during implementation: the danger brake makes the average-player bot win almost every level at any speed, and stars only move between 2 and 3, so tuning speed to a star target picked erratic speeds. Belt speed now follows a designed saw-tooth curve per band (LevelCatalog.SPEED_BANDS); the simulator verifies each level is winnable (at least 60%), slows it if not, and records the measured stars.

## Revision, 2026-10-17
Four-colour levels run at 85% of their band speed (`FOUR_COLOR_SPEED`), because the playtest on 2026-10-17 found them too fast. Level 41, where a fourth colour joins, is slower than level 40.
