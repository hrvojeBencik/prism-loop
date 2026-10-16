# 007: Haptics start with Godot's built-in vibration

Status: approved, 2026-10-16

## Context
Haptics are a top priority for game feel. Godot offers Input.vibrate_handheld with duration and amplitude.

## Options considered
1. Built-in Input.vibrate_handheld only. No plugin, quality on iPhone unproven.
2. Native Core Haptics plugin for iOS from the start. Best feel, extra build work.
3. Built-in first, native iOS plugin if the prototype test fails.

## Choice
Option 3.

## Reason
The built-in API costs nothing to try.
The prototype on a real iPhone gives a direct answer before content work starts.

## Consequences
All haptics go through one Haptics service, so swapping the backend touches one file.
The decision is revisited at the end of the feel prototype milestone.
