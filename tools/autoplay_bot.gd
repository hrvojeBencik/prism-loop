class_name AutoplayBot
extends RefCounted
## Plays perfectly enough for soak tests and screenshots.


## Direction to tap for the next item (1 clockwise, -1 counter-clockwise), or 0 to wait.
static func tap_direction(sim: GameSim) -> int:
	var slot := sim.next_actionable_slot()
	if slot < 0:
		return 0
	return signi(sim.prism.steps_to(sim.belt.get_item(slot).color))


static func wants_tap(sim: GameSim) -> bool:
	return tap_direction(sim) != 0
