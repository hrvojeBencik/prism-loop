class_name ReviewRule
extends RefCounted
## When the game may ask the store for its rating sheet (decision 031). The stores cap how often
## the sheet really appears (Apple: 3 times a year), so every ask is spent on a happy moment:
## a 3-star win, once the player is past the first levels.

const MIN_LEVEL := 6
const MAX_ASKS := 3
const MIN_GAP_S := 30.0 * 86400.0


## `level` is the catalog number (0 for the daily challenge, which never asks).
static func should_ask(level: int, stars: int, asks: int, last_ask_unix: float, now_unix: float) -> bool:
	if stars < 3 or level < MIN_LEVEL or asks >= MAX_ASKS:
		return false
	return asks == 0 or now_unix - last_ask_unix >= MIN_GAP_S
