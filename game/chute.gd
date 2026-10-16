class_name Chute
extends Node2D
## Hairline from the active exit down to its bin.

const LINE := 4.0
const ALPHA := 0.6

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _color := -1


func point_to(from: Vector2, to: Vector2, color: int) -> void:
	_from = from
	_to = to
	_color = color
	queue_redraw()


func clear() -> void:
	_color = -1
	queue_redraw()


func _draw() -> void:
	if _color >= 0:
		draw_line(_from, _to, Color(Palette.item_color(_color), ALPHA), LINE, true)
