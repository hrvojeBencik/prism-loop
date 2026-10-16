class_name ItemView
extends Node2D
## One item's visuals. Pooled by BeltView.

const RADIUS := 34.0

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
	var base := Palette.item_color(color_id)
	for i in 3:
		draw_circle(Vector2.ZERO, RADIUS * (1.7 - i * 0.2), Color(base, 0.07))
	var points := Palette.shape_points(Palette.shape_for(color_id), RADIUS)
	draw_colored_polygon(points, Palette.glow(color_id, 1.35))
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, Color(1, 1, 1, 0.4), 3.0, true)
