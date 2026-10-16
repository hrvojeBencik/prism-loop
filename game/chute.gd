class_name Chute
extends Node2D
## Hairline from the active exit down to its bin.

const LINE := 4.0
const ALPHA := 0.6

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _color := 0
## A separate flag: the trash exit uses colour -1, so a colour cannot mean "no chute".
var _active := false


func point_to(from: Vector2, to: Vector2, color: int) -> void:
	_from = from
	_to = to
	_color = color
	_active = true
	queue_redraw()


func clear() -> void:
	_active = false
	queue_redraw()


func is_showing() -> bool:
	return _active


func _draw() -> void:
	if _active:
		draw_line(_from, _to, Color(Palette.item_color(_color), ALPHA), LINE, true)
