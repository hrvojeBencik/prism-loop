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


## Moves one exit in `direction` (1 clockwise, -1 counter-clockwise), skipping exits whose bin is full.
func rotate(direction := 1) -> void:
	for i in exits.size():
		active_index = posmod(active_index + direction, exits.size())
		if not _full.has(exits[active_index]):
			return


## Marks a bin full. An active full exit hands over to the next open exit clockwise.
func mark_full(color: int) -> void:
	_full[color] = true
	if active_color() == color:
		rotate()


## Makes `color` the active exit. False when it is full or not on this prism.
func select(color: int) -> bool:
	if _full.has(color) or not exits.has(color):
		return false
	active_index = exits.find(color)
	return true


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


## Signed taps to make `color` active: positive clockwise, negative counter-clockwise.
## 0 when it is already active or cannot be reached. Ties go clockwise.
func steps_to(color: int) -> int:
	var clockwise := taps_to(color)
	if clockwise <= 0:
		return 0
	var counter := _taps_back_to(color)
	return -counter if counter < clockwise else clockwise


func _taps_back_to(color: int) -> int:
	var probe := active_index
	var taps := 0
	while exits[probe] != color:
		probe = posmod(probe - 1, exits.size())
		if not _full.has(exits[probe]):
			taps += 1
	return taps
