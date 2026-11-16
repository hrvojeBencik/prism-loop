class_name StarRow
extends Control
## Three stars; earned stars land with a scale-in and glow.

const SIZE := Vector2(560, 200)
const RADIUS := 56.0
const BIG := 1.35
const SPACING := 190.0
const LAND_S := 0.25

var _fills: Array[float] = [0.0, 0.0, 0.0]
var _earned: Array[bool] = [false, false, false]
## Burst progress per star, 0 to 1; above 1 the burst is gone.
var _bursts: Array[float] = [2.0, 2.0, 2.0]

const BURST_S := 0.45
const BURST_RAYS := 10


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func earned_count() -> int:
	return _earned.count(true)


## Fills the first `count` stars at once, for a still picture.
func set_earned(count: int) -> void:
	for i in 3:
		_earned[i] = i < count
		_fills[i] = 1.0 if i < count else 0.0
	queue_redraw()


func land(index: int) -> Signal:
	_earned[index] = true
	var tween := create_tween()
	tween.tween_method(_set_star_fill.bind(index), 0.0, 1.0, LAND_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# A ring and short rays burst out as the star fills; they run past the landing.
	create_tween().tween_method(func(t: float) -> void:
		_bursts[index] = t
		queue_redraw(), 0.0, 1.0, BURST_S).set_ease(Tween.EASE_OUT)
	return tween.finished


func _set_star_fill(value: float, index: int) -> void:
	_fills[index] = value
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
		var radius := RADIUS * (BIG if i == 1 else 1.0)
		var offset := center + Vector2((i - 1) * SPACING, -12.0 if i == 1 else 0.0)
		var points := star_points(radius)
		for poly in fill_polygons(points, _fills[i]):
			var moved := PackedVector2Array()
			for p in poly:
				moved.append(p + offset)
			draw_colored_polygon(moved, Palette.item_color(1))
		if _bursts[i] <= 1.0:
			var t := _bursts[i]
			var fade := Color(Palette.item_color(1), 0.9 * (1.0 - t))
			draw_arc(offset, radius * (1.0 + 0.9 * t), 0.0, TAU, 48, fade, 4.0, true)
			for k in BURST_RAYS:
				var dir := Vector2.from_angle(TAU * k / BURST_RAYS - PI / 2.0)
				draw_line(offset + dir * radius * (1.1 + 0.8 * t), offset + dir * radius * (1.3 + 1.0 * t), fade, 4.0, true)
		# Outline last, so the fill never covers it.
		var outline := PackedVector2Array()
		for p in points:
			outline.append(p + offset)
		outline.append(outline[0])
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
