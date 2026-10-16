class_name PrismLayout
extends RefCounted
## Angles for the prism ring. Screen angles (y down, clockwise positive).
## Exit 0 is centred at the bottom (PI/2); later exits follow counter-clockwise,
## so a clockwise turn brings the next exit to the bottom.


static func centers(weights: Array[float]) -> Array[float]:
	var total := _total(weights)
	var result: Array[float] = []
	if total <= 0.0:
		for w in weights:
			result.append(0.0)
		return result
	var first_half := PI * weights[0] / total
	var cursor := 0.0
	for w in weights:
		var span := TAU * w / total
		result.append(PI / 2.0 - (cursor + span / 2.0) + first_half)
		cursor += span
	return result


static func half_span(weights: Array[float], index: int) -> float:
	var total := _total(weights)
	return 0.0 if total <= 0.0 else PI * weights[index] / total


## Next rotation that reaches `desired` turning clockwise. A full turn when already there.
static func forward_target(current: float, desired: float) -> float:
	var diff := fposmod(desired - current, TAU)
	if diff < 0.0001:
		diff = TAU
	return current + diff


## Rotation equivalent to `desired` that is closest to `current`.
static func nearest_target(current: float, desired: float) -> float:
	return current + wrapf(desired - current, -PI, PI)


static func _total(weights: Array[float]) -> float:
	var total := 0.0
	for w in weights:
		total += w
	return total


## The exit the next tap makes active, or -1 when no other exit is open.
static func next_open(active: int, closed: Array[bool]) -> int:
	var count := closed.size()
	for step in range(1, count):
		var index := (active + step) % count
		if not closed[index]:
			return index
	return -1


## Next rotation that reaches `desired` turning counter-clockwise. A full turn when already there.
static func backward_target(current: float, desired: float) -> float:
	var diff := fposmod(current - desired, TAU)
	if diff < 0.0001:
		diff = TAU
	return current - diff


## The exit a counter-clockwise tap makes active, or -1 when no other exit is open.
static func prev_open(active: int, closed: Array[bool]) -> int:
	var count := closed.size()
	for step in range(1, count):
		var index := posmod(active - step, count)
		if not closed[index]:
			return index
	return -1
