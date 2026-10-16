class_name PrismView
extends Node2D
## The rotating prism ring. Exit i sits at local angle PI/2 - i*step, so the
## active exit points down toward the bins when rotation = active_index * step.

const OUTER := 96.0
const INNER := 52.0
const GAP := 0.07
## 8 degrees in radians.
const OVERSHOOT := 0.13962634

var exits: Array[int] = []
var active_index := 0

var _target_angle := 0.0
var _tween: Tween
var _full := {}
var _combo := 0


func setup(p_exits: Array[int]) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	exits = p_exits.duplicate()
	active_index = 0
	_target_angle = 0.0
	rotation = 0.0
	_full.clear()
	_combo = 0
	queue_redraw()


## Spins clockwise to `index`: 60 ms out to the overshoot, 30 ms back.
func set_active(index: int) -> void:
	var count := exits.size()
	var steps := posmod(index - active_index, count)
	if steps == 0:
		steps = count
	active_index = index
	_target_angle += steps * TAU / count
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "rotation", _target_angle + OVERSHOOT, 0.06) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "rotation", _target_angle, 0.03) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	queue_redraw()


func set_full(color: int) -> void:
	_full[color] = true
	queue_redraw()


func set_combo(step: int) -> void:
	_combo = step
	queue_redraw()


func _draw() -> void:
	var count := exits.size()
	if count == 0:
		return
	var step := TAU / count
	for i in count:
		var center := PI / 2.0 - i * step
		var color := Palette.item_color(exits[i])
		if _full.has(exits[i]):
			color = Color(color, 0.25)
		elif i == active_index:
			color = Palette.glow(exits[i], 1.8)
		else:
			color = Color(color, 0.55)
		draw_colored_polygon(_ring_segment(center - step / 2.0 + GAP, center + step / 2.0 - GAP), color)
	if _combo > 0:
		draw_arc(Vector2.ZERO, OUTER + 12.0, 0.0, TAU, 64, Color(1, 1, 1, 0.06 * _combo), 6.0, true)


func _ring_segment(from_angle: float, to_angle: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in 13:
		var angle := lerpf(from_angle, to_angle, k / 12.0)
		points.append(Vector2(cos(angle), sin(angle)) * OUTER)
	for k in 13:
		var angle := lerpf(to_angle, from_angle, k / 12.0)
		points.append(Vector2(cos(angle), sin(angle)) * INNER)
	return points
