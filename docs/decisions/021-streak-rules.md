# 021: Exact daily streak rules

Status: approved, 2026-10-16

## Context
The spec states the streak, freeze and clock rules in prose. Edge cases need fixed answers: frozen days, the weekly grant day, and a clock that moves backwards.

## Options considered
1. A frozen day adds 1 to the streak. Rewards absence.
2. A frozen day keeps the streak but adds nothing.
3. The weekly free freeze arrives only when the game is opened on a Monday.
4. The weekly free freeze arrives on the first launch on or after that week's Monday.

## Choice
Options 2 and 4. A win dated before the last counted win changes nothing.

## Reason
The streak counts real wins. A player who skips Monday still gets that week's freeze.

## Consequences
StreakModel works on local "YYYY-MM-DD" strings and is tested with fixed dates. A Clock autoload supplies today's date, and a debug argument can set it.
