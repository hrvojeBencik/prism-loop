class_name BinView
extends Node2D
## A colour bin in Minimal Ink: hairline outline, wobbling liquid, shape marker below.
## Redraws only while the liquid is moving.

const SIZE := Vector2(200, 300)
const INSET := 16.0
const RADIUS := 24
const LINE := 4
const WAVE_SEGMENTS := 16
const WAVE_PX := 9.0
const MIN_LIQUID_PX := 2.0
const SHAPE_RADIUS := 18.0
const SHAPE_TOP := 40.0
const COUNT_GAP := 56.0

var color_id := 0
var target := 6
var count := 0

var _fill := 0.0
var _wobble := 0.0
var _time := 0.0
var _fill_tween: Tween
var _style := StyleBoxFlat.new()


func _ready() -> void:
	set_process(false)


func setup(p_color: int, p_target: int) -> void:
	color_id = p_color
	target = p_target
	count = 0
	_fill = 0.0
	_wobble = 0.0
	scale = Vector2.ONE
	_style.draw_center = false
	_style.border_color = Color(Palette.item_color(color_id), 0.6)
	_style.set_border_width_all(LINE)
	_style.set_corner_radius_all(RADIUS)
	queue_redraw()


func is_full() -> bool:
	return count >= target


## Fill rises over 250 ms; the surface wobbles for 400 ms.
func add_one() -> void:
	count = mini(count + 1, target)
	queue_redraw()
	_wobble = 1.0
	if _fill_tween and _fill_tween.is_valid():
		_fill_tween.kill()
	_fill_tween = create_tween().set_parallel(true)
	_fill_tween.tween_property(self, "_fill", float(count) / target, 0.25) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_fill_tween.tween_property(self, "_wobble", 0.0, 0.4)
	set_process(true)


## 300 ms scale burst when the bin is full.
func burst() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.15, 1.15), 0.12) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE, 0.18)


## Liquid surface polygon inside `inner`. Empty when there is nothing to draw.
static func liquid_polygon(inner: Rect2, fill: float, wobble: float, time: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var height := inner.size.y * fill
	if height < MIN_LIQUID_PX:
		return points
	var top := inner.end.y - height
	# Capping the wave at half the depth keeps it above the floor, so the polygon never self-intersects.
	var amplitude := minf(WAVE_PX * wobble, height * 0.5)
	for k in WAVE_SEGMENTS + 1:
		var x := lerpf(inner.position.x, inner.end.x, float(k) / WAVE_SEGMENTS)
		var y := top + sin(time * 18.0 + k * 0.9) * amplitude
		points.append(Vector2(x, y))
	points.append(inner.end)
	points.append(Vector2(inner.position.x, inner.end.y))
	return points


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	var filling := _fill_tween != null and _fill_tween.is_running()
	if _wobble <= 0.0 and not filling:
		set_process(false)


func _draw() -> void:
	var rect := Rect2(-SIZE / 2.0, SIZE)
	_style.draw(get_canvas_item(), rect)
	var liquid := liquid_polygon(rect.grow(-INSET), _fill, _wobble, _time)
	if not liquid.is_empty():
		var color := Palette.glow(color_id, 1.25) if is_full() else Palette.item_color(color_id)
		draw_colored_polygon(liquid, color)
	var shape := PackedVector2Array()
	for p in Palette.shape_points(Palette.shape_for(color_id), SHAPE_RADIUS):
		shape.append(p + Vector2(0.0, -SIZE.y / 2.0 + SHAPE_TOP))
	draw_colored_polygon(shape, Color(Palette.item_color(color_id), 0.35))
	draw_string(InkTheme.SEMIBOLD, Vector2(-SIZE.x / 2.0, SIZE.y / 2.0 + COUNT_GAP), "%d/%d" % [count, target],
		HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, InkTheme.SIZE_LABEL, Palette.TEXT_DIM)
