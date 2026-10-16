class_name PauseIcon
extends Button
## Round pause button: hairline circle with two bars.

const RADIUS := 44.0


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(RADIUS * 2.0 + 24.0, RADIUS * 2.0 + 24.0)


func _draw() -> void:
	var c := size / 2.0
	draw_arc(c, RADIUS, 0.0, TAU, 64, Palette.LINE, InkTheme.LINE, true)
	draw_rect(Rect2(c + Vector2(-14, -18), Vector2(9, 36)), Palette.TEXT_DIM)
	draw_rect(Rect2(c + Vector2(5, -18), Vector2(9, 36)), Palette.TEXT_DIM)
