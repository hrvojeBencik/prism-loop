class_name StarRow
extends Control
## Three stars; earned stars land with a scale-in and glow.

const SIZE := Vector2(560, 200)
const RADIUS := 56.0
const BIG := 1.35
const SPACING := 190.0
const LAND_S := 0.25

var _scales: Array[float] = [1.0, 1.0, 1.0]
var _earned: Array[bool] = [false, false, false]


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func earned_count() -> int:
	return _earned.count(true)


func land(index: int) -> Signal:
	_earned[index] = true
	_scales[index] = 2.2
	var tween := create_tween()
	tween.tween_method(_set_star_scale.bind(index), 2.2, 1.0, LAND_S) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween.finished


func _set_star_scale(value: float, index: int) -> void:
	_scales[index] = value
	queue_redraw()


static func star_points(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		var r := radius if i % 2 == 0 else radius * 0.42
		var angle := -PI / 2.0 + i * PI / 5.0
		points.append(Vector2(cos(angle), sin(angle)) * r)
	return points


func _draw() -> void:
	var center := size / 2.0
	for i in 3:
		var base := RADIUS * (BIG if i == 1 else 1.0) * _scales[i]
		var offset := center + Vector2((i - 1) * SPACING, -12.0 if i == 1 else 0.0)
		var points := star_points(base)
		for k in points.size():
			points[k] += offset
		if _earned[i]:
			draw_colored_polygon(points, Palette.item_color(1))
		else:
			var outline := points.duplicate()
			outline.append(points[0])
			draw_polyline(outline, Palette.LINE, InkTheme.LINE, true)


## The part of `star` below a line that rises with `fill` (0 empty, 1 full).
static func fill_polygons(star: PackedVector2Array, fill: float) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	if fill <= 0.0:
		return result
	var top := INF
	var bottom := -INF
	for p in star:
		top = minf(top, p.y)
		bottom = maxf(bottom, p.y)
	var line := bottom - (bottom - top) * clampf(fill, 0.0, 1.0)
	var wipe := PackedVector2Array([Vector2(-9999, line), Vector2(9999, line), Vector2(9999, bottom + 1.0), Vector2(-9999, bottom + 1.0)])
	for poly in Geometry2D.intersect_polygons(star, wipe):
		result.append(poly)
	return result
