class_name FeederModel
extends RefCounted
## The queue of items still to enter the belt, and the insert timer.

var interval: float

var _queue: Array[int] = []
var _timer: float


func _init(colors: Array[int], per_color: int, p_interval: float, sequence: Array[int], rng_seed: int) -> void:
	interval = p_interval
	_timer = interval
	if not sequence.is_empty():
		_queue = sequence.duplicate()
		return
	for color in colors:
		for i in per_color:
			_queue.append(color)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	# Fisher-Yates with our own RNG, so the order depends only on the seed.
	for i in range(_queue.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := _queue[i]
		_queue[i] = _queue[j]
		_queue[j] = swap


func tick(delta: float) -> void:
	_timer = minf(_timer + delta, interval)


func is_ready() -> bool:
	return not _queue.is_empty() and _timer >= interval


func take() -> ItemState:
	_timer = 0.0
	return ItemState.new(_queue.pop_front())


func remaining() -> int:
	return _queue.size()


## Puts a colour back at the end of the queue, e.g. when a continue clears it from the belt.
func give_back(color: int) -> void:
	_queue.append(color)
