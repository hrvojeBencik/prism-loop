class_name PrismModel
extends RefCounted
## Prism exits and which one is active.

var exits: Array[int]
var active_index := 0

var _full := {}


func _init(p_exits: Array[int]) -> void:
	assert(not p_exits.is_empty(), "A prism needs at least one exit")
	exits = p_exits.duplicate()


func active_color() -> int:
	return exits[active_index]


## Moves one exit clockwise, skipping exits whose bin is full.
func rotate() -> void:
	for i in exits.size():
		active_index = (active_index + 1) % exits.size()
		if not _full.has(exits[active_index]):
			return


func mark_full(color: int) -> void:
	_full[color] = true


func is_full(color: int) -> bool:
	return _full.has(color)


func accepts(item: ItemState) -> bool:
	return item.color == active_color() and not _full.has(item.color)
