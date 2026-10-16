# 023: Reminder scheduling before a native plugin exists

Status: approved, 2026-10-16

## Context
Godot has no built-in local notifications. A native plugin needs per-platform setup that comes with M6 (AdMob plugin work). The reminder text was an open question.

## Options considered
1. Delay the whole reminder to M6.
2. Build the reminder rule now with a backend that only logs, and swap in the native plugin in M6.

## Choice
Option 2. The text is "Keep your N-day streak alive".

## Reason
The rule is tested now; only the delivery waits.

## Consequences
A Notifications autoload with schedule and cancel_all. The reminder is rescheduled after every win and every settings change. Hrvoje can change the text before launch.
