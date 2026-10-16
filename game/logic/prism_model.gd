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


## Marks a bin full. An active full exit hands over to the next open exit clockwise.
func mark_full(color: int) -> void:
	_full[color] = true
	if active_color() == color:
		rotate()


func is_full(color: int) -> bool:
	return _full.has(color)


func accepts(item: ItemState) -> bool:
	return item.color == active_color() and not _full.has(item.color)


func open_exits() -> Array[int]:
	var result: Array[int] = []
	for color in exits:
		if not _full.has(color):
			result.append(color)
	return result


## How many taps make `color` active. -1 when the colour is full or not on this prism.
func taps_to(color: int) -> int:
	if _full.has(color) or not exits.has(color):
		return -1
	var probe := active_index
	var taps := 0
	while exits[probe] != color:
		probe = (probe + 1) % exits.size()
		if not _full.has(exits[probe]):
			taps += 1
	return taps
