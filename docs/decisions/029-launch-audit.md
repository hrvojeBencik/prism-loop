# 029: Launch audit fixes and what waits for after launch

Status: approved, 2026-10-17

## Context
Before store submission, two Fable 5.1 reviewers audited the code (correctness, security, performance, store policy) and the UI (polish, clarity, retention).

## Options considered
1. Fix only release blockers.
2. Fix blockers and the Important findings, plus the UI items that raise clarity and retention, and list the rest for after launch.

## Choice
Option 2.

## Reason
Hrvoje asked for the game as I would ship it myself. The items left for later need either accounts (billing), a device to verify a native plugin (notifications), or a design decision that changes progression (what stars unlock).

## Consequences
Done: ad callback watchdog, safe saves, release builds ignore command-line options, Android back button, pause on leaving the app, purchases hidden in release until billing exists, analytics after consent, PG ad cap, privacy policy setting, Android backups, iOS SKAdNetwork id, cached levels and loop centre, larger pause target, plain level numbers, 5-bin margins, larger colour-blind shapes, tutorial counter hidden in steps 1-2, Play button and named worlds on the map, locked daily card, streak goal line, win teaser, star burst and chimes, button press feel, NEW card layout with chain links.
After launch: store billing (godot-iap), the 7 PM reminder through a notification plugin, a purpose for stars, the full-screen streak moment, clock bins drawn as the bin outline, a share button for the win drawing.
