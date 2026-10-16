# 005: GameAnalytics for analytics

Status: approved, 2026-10-16

## Context
The market test needs retention and level funnel data.

## Options considered
1. Firebase Analytics. Free and broad, but needs more Godot plugin setup and custom funnel work.
2. GameAnalytics. Free, game-specific, with retention and progression dashboards built in.

## Choice
Option 2.

## Reason
GameAnalytics shows retention and level drop-off without dashboard setup.
Its progression events map directly onto level start, win and fail.

## Consequences
An Analytics autoload wraps the SDK, so switching provider later touches one file.
The SDK's Godot 4.7 support must be confirmed before integration.
