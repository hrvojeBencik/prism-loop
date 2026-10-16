class_name Danger
extends RefCounted
## How close the belt is to full, from the free slot count. Thresholds from docs/02-spec.md.

enum Level { NORMAL, WARNING, DANGER }

const DANGER_FREE := 2


static func level_for(free: int, slot_count: int) -> Level:
	if free <= DANGER_FREE:
		return Level.DANGER
	if free * 2 < slot_count:
		return Level.WARNING
	return Level.NORMAL
