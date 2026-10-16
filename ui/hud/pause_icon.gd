class_name PauseIcon
extends Button
## Round pause button: hairline circle with two bars.

const RADIUS := 44.0


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	# 132 px tap area (48 dp is 126 px) around the 88 px circle.
	custom_minimum_size = Vector2(132.0, 132.0)


func _draw() -> void:
	var c := size / 2.0
	draw_circle(c, RADIUS, Palette.SURFACE_PRESSED if get_draw_mode() == DRAW_PRESSED else Palette.SURFACE)
	draw_arc(c, RADIUS, 0.0, TAU, 64, Palette.SURFACE_LINE, 2.0, true)
	InkIcon.draw(self, &"pause", c, 40.0, Palette.TEXT)
