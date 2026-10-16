class_name ItemView
extends Node2D
## One item's visuals: colour shape, chain for locked items, grey "?" for hidden mystery items.
## Pooled by BeltView.

const RADIUS := 40.0
const CHAIN_RADIUS := 54.0
const CHAIN_LINE := 4.0
const LINK := Vector2(10, 18)
const MYSTERY := Color("#4A4A52")
const MARK_SIZE := 48
const FLIP_S := 0.2
const UNLOCK_S := 0.2

var color_id := 0

var _locked := false
var _hidden := false
var _chain_alpha := 0.0
var _tween: Tween
var _chain_tween: Tween


func setup(p_color: int) -> void:
	setup_item(ItemState.new(p_color))


func setup_item(item: ItemState) -> void:
	stop()
	if _chain_tween and _chain_tween.is_valid():
		_chain_tween.kill()
	color_id = item.color
	_locked = item.locked
	_hidden = item.mystery and not item.revealed
	_chain_alpha = 1.0 if _locked else 0.0
	scale = Vector2.ONE
	rotation = 0.0
	visible = true
	queue_redraw()


func is_locked() -> bool:
	return _locked


func is_hidden() -> bool:
	return _hidden


func animate() -> Tween:
	stop()
	_tween = create_tween()
	return _tween


func stop() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = null


func pop_in() -> void:
	scale = Vector2.ZERO
	animate().tween_property(self, "scale", Vector2.ONE, 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func wobble() -> void:
	var tween := animate()
	tween.tween_property(self, "scale", Vector2(1.15, 0.88), 0.05)
	tween.tween_property(self, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_SINE)


## The chain snaps off: it grows and fades over 200 ms.
func unlock() -> void:
	_locked = false
	_chain_tween = create_tween()
	_chain_tween.tween_method(_set_chain_alpha, 1.0, 0.0, UNLOCK_S)


## Flips from grey "?" to the real colour over 200 ms.
func reveal() -> void:
	var tween := animate()
	tween.tween_property(self, "scale:x", 0.0, FLIP_S / 2.0)
	tween.tween_callback(func() -> void:
		_hidden = false
		queue_redraw())
	tween.tween_property(self, "scale:x", 1.0, FLIP_S / 2.0)


func _set_chain_alpha(value: float) -> void:
	_chain_alpha = value
	queue_redraw()


func _draw() -> void:
	if _hidden:
		draw_circle(Vector2.ZERO, RADIUS, MYSTERY)
		draw_string(InkTheme.SEMIBOLD, Vector2(-RADIUS, MARK_SIZE * 0.36), "?", HORIZONTAL_ALIGNMENT_CENTER, RADIUS * 2.0, MARK_SIZE, Palette.TEXT)
	else:
		draw_colored_polygon(Palette.shape_points(Palette.shape_for(color_id), RADIUS), Palette.glow(color_id, 1.3))
	if _chain_alpha > 0.01:
		var grow := 1.0 + (1.0 - _chain_alpha) * 0.3
		var color := Color(Palette.TEXT, 0.75 * _chain_alpha)
		draw_arc(Vector2.ZERO, CHAIN_RADIUS * grow, 0.0, TAU, 48, color, CHAIN_LINE, true)
		for side in [-1.0, 1.0]:
			var at := Vector2(side * CHAIN_RADIUS * grow, 0.0)
			draw_rect(Rect2(at - LINK / 2.0, LINK), color, false, CHAIN_LINE)
