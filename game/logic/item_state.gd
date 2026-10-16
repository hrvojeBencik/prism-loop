class_name ItemState
extends RefCounted
## One item on the belt.

var color: int
## How many times the item passed the prism before it was sorted.
var laps := 0


func _init(p_color: int) -> void:
	color = p_color
