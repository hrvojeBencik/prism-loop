class_name TrackShapes
extends RefCounted
## Builds belt paths.

const ARC_SEGMENTS := 12


## A rounded rectangle loop. Starts at bottom centre and runs clockwise on screen.
static func stadium(center: Vector2, size: Vector2, radius: float) -> Curve2D:
	var curve := Curve2D.new()
	curve.bake_interval = 4.0
	var half := size / 2.0
	var r := minf(radius, minf(half.x, half.y))
	var bottom_center := center + Vector2(0.0, half.y)
	curve.add_point(bottom_center)
	_add_arc(curve, center + Vector2(-half.x + r, half.y - r), r, PI / 2.0, PI)
	_add_arc(curve, center + Vector2(-half.x + r, -half.y + r), r, PI, PI * 1.5)
	_add_arc(curve, center + Vector2(half.x - r, -half.y + r), r, PI * 1.5, TAU)
	_add_arc(curve, center + Vector2(half.x - r, half.y - r), r, 0.0, PI / 2.0)
	curve.add_point(bottom_center)
	return curve


static func _add_arc(curve: Curve2D, arc_center: Vector2, r: float, from_angle: float, to_angle: float) -> void:
	for k in ARC_SEGMENTS + 1:
		var angle := lerpf(from_angle, to_angle, float(k) / ARC_SEGMENTS)
		curve.add_point(arc_center + Vector2(cos(angle), sin(angle)) * r)
