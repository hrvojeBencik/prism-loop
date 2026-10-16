class_name AutoplayBot
extends RefCounted
## Plays perfectly enough for soak tests and screenshots.


static func wants_tap(sim: GameSim) -> bool:
	var slot := sim.next_item_slot()
	if slot < 0:
		return false
	return sim.belt.get_item(slot).color != sim.prism.active_color()
