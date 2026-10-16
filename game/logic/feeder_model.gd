class_name FeederModel
extends RefCounted
## The queue of items still to enter the belt, and the insert timer.

const FIRST_BOMB_AT := 3

var interval: float

var _queue: Array[ItemState] = []
var _timer: float


func _init(colors: Array[int], per_color: int, p_interval: float, sequence: Array[int], rng_seed: int,
		locked_share := 0.0, mystery_share := 0.0, bomb_count := 0) -> void:
	interval = p_interval
	_timer = interval
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var order: Array[int] = []
	if not sequence.is_empty():
		order = sequence.duplicate()
	else:
		for color in colors:
			for i in per_color:
				order.append(color)
		# Fisher-Yates with our own RNG, so the order depends only on the seed.
		for i in range(order.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var swap := order[i]
			order[i] = order[j]
			order[j] = swap
	for color in order:
		var locked := rng.randf() < locked_share
		var mystery := not locked and rng.randf() < mystery_share
		_queue.append(ItemState.new(color, locked, mystery))
	for i in bomb_count:
		var at := rng.randi_range(mini(FIRST_BOMB_AT, _queue.size()), _queue.size())
		_queue.insert(at, ItemState.new(ItemState.TRASH))


func tick(delta: float) -> void:
	_timer = minf(_timer + delta, interval)


func is_ready() -> bool:
	return not _queue.is_empty() and _timer >= interval


func take() -> ItemState:
	_timer = 0.0
	return _queue.pop_front()


func remaining() -> int:
	return _queue.size()


## Puts an item back at the end of the queue, e.g. when a continue clears it from the belt.
## A mystery item re-enters hidden.
func give_back(item: ItemState) -> void:
	item.revealed = not item.mystery
	_queue.append(item)
