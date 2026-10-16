# 012: Full exits are removed from the prism ring

Status: approved, 2026-10-16

## Context
A full bin's exit was skipped on rotation but still drawn, only faded.
With 3 or more colours a tap could jump over an exit that looked available.
The faded exit also updated 180 ms after the model marked it full.

## Options considered
1. Keep the faded exit and fix the 180 ms lag. Smallest change, still visually ambiguous.
2. Remove full exits from the ring and share the ring among open exits. The next exit is always the visual neighbour.

## Choice
Option 2.

## Reason
The exit a tap moves to is always the one drawn next to the active exit.
In Minimal Ink, inactive exits are outlines, so a faded full exit would look like an open one.

## Consequences
PrismView redraws exits from the open set and animates removals over 200 ms.
The prism view updates on bin_filled, at the same moment as the model.
