class_name ItemView
extends Node2D
## One item's visuals. Pooled by BeltView.

const RADIUS := 40.0

var color_id := 0

var _tween: Tween


func setup(p_color: int) -> void:
	stop()
	color_id = p_color
	scale = Vector2.ONE
	rotation = 0.0
	visible = true
	queue_redraw()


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


func _draw() -> void:
	# Glow comes from the HDR colour alone; no filled halo.
	draw_colored_polygon(Palette.shape_points(Palette.shape_for(color_id), RADIUS), Palette.glow(color_id, 1.3))
