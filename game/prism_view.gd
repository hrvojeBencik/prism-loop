class_name PrismView
extends Node2D
## The prism ring in Minimal Ink. Open exits share the ring; the active exit
## points down toward the bins. Full exits shrink away over 200 ms.

const OUTER := 112.0
const INNER := 68.0
const RIM := 150.0
const GAP := 0.06
const LINE := 4.0
## 8 degrees in radians.
const OVERSHOOT := 0.13962634
const CLOSE_S := 0.2
const SHAPE_RADIUS := 16.0
const TICK := 18.0

var exits: Array[int] = []
var active_index := 0

var _weights: Array[float] = []
var _from_weights: Array[float] = []
var _closed := {}
var _rotation_tween: Tween
var _weight_tween: Tween
var _combo := 0
var _skin := Skins.get_skin("ink")
## rotation = _base + _spin. _base follows the ring layout; _spin is the tap animation on top,
## so a layout change during a spin never fights the spin.
var _base := 0.0
var _spin := 0.0


func setup(p_exits: Array[int]) -> void:
	_kill(_rotation_tween)
	_kill(_weight_tween)
	exits = p_exits.duplicate()
	active_index = 0
	_combo = 0
	_closed.clear()
	_weights.clear()
	for e in exits:
		_weights.append(1.0)
	_spin = 0.0
	_base = desired_rotation()
	rotation = _base
	queue_redraw()


## Rotation that puts the active exit at the bottom, using the final (post-animation) layout.
func desired_rotation() -> float:
	return PI / 2.0 - PrismLayout.centers(_final_weights())[active_index]


## Spins to `index` in `direction` (1 clockwise, -1 counter-clockwise): 60 ms out to the overshoot, 30 ms back.
func set_active(index: int, direction := 1) -> void:
	active_index = index
	_kill(_rotation_tween)
	var visual := rotation
	var layout := _layout_rotation(_weights)
	_base = PrismLayout.forward_target(visual, layout) if direction >= 0 else PrismLayout.backward_target(visual, layout)
	_spin = visual - _base
	var overshoot := OVERSHOOT * signf(direction)
	_rotation_tween = create_tween()
	_rotation_tween.tween_method(_set_spin, _spin, overshoot, 0.06) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_rotation_tween.tween_method(_set_spin, overshoot, 0.0, 0.03) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	queue_redraw()


func close_exit(color: int) -> void:
	var index := exits.find(color)
	if index < 0 or _closed.has(index):
		return
	_closed[index] = true
	_kill(_weight_tween)
	_from_weights = _weights.duplicate()
	_weight_tween = create_tween()
	_weight_tween.tween_method(_blend_weights, 0.0, 1.0, CLOSE_S)


func set_combo(step: int) -> void:
	_combo = step
	queue_redraw()


func _blend_weights(t: float) -> void:
	var finals := _final_weights()
	for i in _weights.size():
		_weights[i] = lerpf(_from_weights[i], finals[i], t)
	# The base follows the re-sharing ring; any running spin stays on top of it.
	_base = PrismLayout.nearest_target(_base, _layout_rotation(_weights))
	rotation = _base + _spin
	queue_redraw()


func _set_spin(value: float) -> void:
	_spin = value
	rotation = _base + _spin


func _layout_rotation(weights: Array[float]) -> float:
	return PI / 2.0 - PrismLayout.centers(weights)[active_index]


func _final_weights() -> Array[float]:
	var finals: Array[float] = []
	for i in exits.size():
		finals.append(0.0 if _closed.has(i) else 1.0)
	return finals


func _draw() -> void:
	if exits.is_empty():
		return
	draw_arc(Vector2.ZERO, RIM, 0.0, TAU, 96, _skin["rim"], LINE, true)
	var centers := PrismLayout.centers(_weights)
	var closed: Array[bool] = []
	for i in exits.size():
		closed.append(_closed.has(i))
	for i in exits.size():
		var half := PrismLayout.half_span(_weights, i)
		var from_angle := centers[i] - half + GAP
		var to_angle := centers[i] + half - GAP
		if to_angle <= from_angle:
			continue
		var base := Palette.item_color(exits[i])
		if i == active_index:
			draw_colored_polygon(_ring_segment(from_angle, to_angle), Palette.glow(exits[i], float(_skin["glow"])))
			continue
		# Inactive exits: one faint arc plus the colour's shape, so the active one reads at a glance.
		var mid := (OUTER + INNER) / 2.0
		draw_arc(Vector2.ZERO, mid, from_angle, to_angle, 24, Color(base, 0.4), LINE, true)
		var at := Vector2(cos(centers[i]), sin(centers[i])) * mid
		var shape := PackedVector2Array()
		for p in Palette.shape_points(Palette.shape_for(exits[i]), SHAPE_RADIUS):
			shape.append(p.rotated(-rotation) + at)
		draw_colored_polygon(shape, Color(base, 0.6))
	# Ticks on the exits a right tap and a left tap would bring to the bottom.
	var next := PrismLayout.next_open(active_index, closed)
	var prev := PrismLayout.prev_open(active_index, closed)
	var targets: Array[int] = []
	for index: int in [next, prev]:
		if index >= 0 and not targets.has(index):
			targets.append(index)
	for index in targets:
		var dir := Vector2(cos(centers[index]), sin(centers[index]))
		var tip := dir * (RIM + 6.0)
		var side := Vector2(-dir.y, dir.x) * TICK * 0.5
		draw_colored_polygon(PackedVector2Array([tip, tip + dir * TICK + side, tip + dir * TICK - side]), Color(Palette.TEXT, 0.7))
	if _combo > 1:
		draw_arc(Vector2.ZERO, RIM + 16.0, 0.0, TAU, 96, Color(1, 1, 1, 0.05 * _combo), 6.0, true)


func _ring_segment(from_angle: float, to_angle: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in 17:
		var angle := lerpf(from_angle, to_angle, k / 16.0)
		points.append(Vector2(cos(angle), sin(angle)) * OUTER)
	for k in 17:
		var angle := lerpf(to_angle, from_angle, k / 16.0)
		points.append(Vector2(cos(angle), sin(angle)) * INNER)
	return points


static func _kill(tween: Tween) -> void:
	if tween and tween.is_valid():
		tween.kill()


func is_spinning() -> bool:
	return _rotation_tween != null and _rotation_tween.is_running()


func set_skin(skin: Dictionary) -> void:
	_skin = skin
	queue_redraw()
