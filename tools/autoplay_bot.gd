class_name AutoplayBot
extends RefCounted
## Plays perfectly enough for soak tests and screenshots.


static func wants_tap(sim: GameSim) -> bool:
	var best_slot := -1
	var best_distance := INF
	for slot in sim.belt.slot_count:
		if sim.belt.get_item(slot) == null:
			continue
		var distance := fposmod(sim.prism_point - sim.belt.slot_position(slot), sim.belt.slot_count)
		if distance < best_distance:
			best_distance = distance
			best_slot = slot
	if best_slot < 0:
		return false
	return sim.belt.get_item(best_slot).color != sim.prism.active_color()
