class_name BeltModel
extends RefCounted
## Belt slots and their movement. Slot s sits at position (s + offset) mod slot_count.

var slot_count: int
var offset: float = 0.0

var _items: Array[ItemState] = []


func _init(p_slot_count: int) -> void:
	assert(p_slot_count >= 4, "A belt needs at least 4 slots")
	slot_count = p_slot_count
	_items.resize(slot_count)


func get_item(slot: int) -> ItemState:
	return _items[slot]


func set_item(slot: int, item: ItemState) -> void:
	_items[slot] = item


func clear_slot(slot: int) -> void:
	_items[slot] = null


func occupied_count() -> int:
	var count := 0
	for item in _items:
		if item != null:
			count += 1
	return count


func is_full() -> bool:
	return occupied_count() == slot_count


func pressure() -> float:
	return float(occupied_count()) / slot_count


func slot_position(slot: int) -> float:
	return fposmod(slot + offset, slot_count)


## Slots that reach `point` while the offset moves from `from_offset` (exclusive)
## to `to_offset` (inclusive), in arrival order.
func crossings(from_offset: float, to_offset: float, point: float) -> Array[int]:
	var result: Array[int] = []
	var m := floori(from_offset - point) + 1
	var last := floori(to_offset - point)
	while m <= last:
		result.append(posmod(-m, slot_count))
		m += 1
	return result
