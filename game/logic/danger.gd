class_name Danger
extends RefCounted
## How close the belt is to full, from the free slot count. Thresholds from docs/02-spec.md.

enum Level { NORMAL, WARNING, DANGER }

const DANGER_FREE := 2
## Belt speed multiple at DANGER_FREE free slots or fewer (decision 016).
const BRAKE_MIN := 0.45
## Share of free slots below which the brake starts.
const BRAKE_START := 0.6


static func level_for(free: int, slot_count: int) -> Level:
	if free <= DANGER_FREE:
		return Level.DANGER
	if free * 2 < slot_count:
		return Level.WARNING
	return Level.NORMAL


## Danger brake: full speed at BRAKE_START free or more, easing linearly to BRAKE_MIN at DANGER_FREE.
static func brake(free: int, slot_count: int) -> float:
	var start := slot_count * BRAKE_START
	if free >= start:
		return 1.0
	if free <= DANGER_FREE:
		return BRAKE_MIN
	return lerpf(1.0, BRAKE_MIN, (start - free) / (start - DANGER_FREE))
