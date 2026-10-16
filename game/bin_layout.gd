class_name BinLayout
extends RefCounted
## Bins in a shallow arc under the prism: centred, middle bins lower by `sag`.


static func positions(count: int, center_x: float, base_y: float, spacing: float, sag: float) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var middle := (count - 1) / 2.0
	var half_width := maxf(middle, 1.0)
	for i in count:
		var d := absf(i - middle) / half_width
		result.append(Vector2(center_x + (i - middle) * spacing, base_y + sag * (1.0 - d * d)))
	return result


## Spacing that keeps `count` bins of `bin_width` inside `max_width`, never wider than `spacing`.
static func fit_spacing(count: int, spacing: float, bin_width: float, max_width: float) -> float:
	if count <= 1:
		return spacing
	return minf(spacing, (max_width - bin_width) / (count - 1))
