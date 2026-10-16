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
## Shapes are the colour-blind cue, so they are large enough to read at a glance.
const SHAPE_RADIUS := 24.0
const SHAPE_TOP := 40.0
const COUNT_GAP := 56.0
const RING_RADIUS := 32.0
const PULSE_BELOW_S := 5.0

var color_id := 0
var target := 6
var count := 0
## Size the bin rests at; bursts return to it. Smaller when 5 bins share the screen.
var base_scale := 1.0:
	set(value):
		base_scale = value
		scale = Vector2(value, value)
var _time_left := -1.0
var _time_total := 0.0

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
	scale = Vector2(base_scale, base_scale)
	_style.draw_center = false
	_style.border_color = Color(Palette.item_color(color_id), 0.6)
	_style.set_border_width_all(LINE)
	_style.set_corner_radius_all(RADIUS)
	_time_left = -1.0
	_time_total = 0.0
	queue_redraw()


func is_full() -> bool:
	return count >= target


## Fill rises over 250 ms; the surface wobbles for 400 ms.
func add_one() -> void:
	if color_id == ItemState.TRASH:
		burst()
		return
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
	tween.tween_property(self, "scale", Vector2.ONE * base_scale * 1.15, 0.12) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE * base_scale, 0.18)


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
	var icon_at := Vector2(0.0, -SIZE.y / 2.0 + SHAPE_TOP)
	var radius := SHAPE_RADIUS * (2.0 if color_id == ItemState.TRASH else 1.0)
	if color_id == ItemState.TRASH:
		icon_at = Vector2.ZERO
	var shape := PackedVector2Array()
	for p in Palette.shape_points(Palette.shape_for(color_id), radius):
		shape.append(p + icon_at)
	draw_colored_polygon(shape, Color(Palette.item_color(color_id), 0.35))
	var fraction := time_fraction()
	if fraction >= 0.0:
		var alpha := 0.8
		if _time_left < PULSE_BELOW_S:
			alpha = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 2.0)
		draw_arc(icon_at, RING_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * fraction, 48, Color(Palette.TEXT, alpha), LINE, true)
	var text := count_text()
	if text != "":
		draw_string(InkTheme.SEMIBOLD, Vector2(-SIZE.x / 2.0, SIZE.y / 2.0 + COUNT_GAP), text,
			HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, InkTheme.SIZE_LABEL, Palette.TEXT_DIM)


func count_text() -> String:
	return "" if color_id == ItemState.TRASH else "%d/%d" % [count, target]


## Seconds left before a timed bin closes; -1 hides the ring.
func set_time(left: float, total: float) -> void:
	if is_equal_approx(left, _time_left) and is_equal_approx(total, _time_total):
		return
	_time_left = left
	_time_total = total
	queue_redraw()


func time_fraction() -> float:
	if _time_left < 0.0 or _time_total <= 0.0:
		return -1.0
	return clampf(_time_left / _time_total, 0.0, 1.0)
