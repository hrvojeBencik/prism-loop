class_name TrailPath
extends RefCounted
## The path a sorted ball travelled, on a lane inside the belt.

const STEP_PX := 8.0
const MAX_POINTS := 600
## Lanes: each colour has its own inset and each extra lap moves inwards, so every level
## draws a different picture (decision 015).
const BASE_INSET := 28.0
const COLOR_STEP := 16.0
const LAP_STEP := 6.0
const MAX_INSET := 120.0


## Forward distance in slots from `from_pos` to `to_pos`, plus whole `laps`.
static func span(from_pos: float, to_pos: float, laps: int, slot_count: int) -> float:
	var forward := fposmod(to_pos - from_pos, slot_count)
	if forward <= 0.0:
		forward = slot_count
	return forward + laps * slot_count


static func points(curve: Curve2D, slot_count: int, from_pos: float, span_slots: float, inset: float, center: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	var length := curve.get_baked_length()
	var start := fposmod(from_pos, slot_count) / slot_count * length
	# Laps retrace the same lane, so draw at most one full lap.
	var distance := minf(span_slots, float(slot_count)) / slot_count * length
	var count := clampi(ceili(distance / STEP_PX) + 1, 2, MAX_POINTS)
	for i in count:
		var p := curve.sample_baked(fposmod(start + distance * i / (count - 1), length))
		result.append(p + (center - p).normalized() * inset)
	return result


static func lane_inset(color: int, laps: int) -> float:
	return minf(BASE_INSET + color * COLOR_STEP + laps * LAP_STEP, MAX_INSET)
