class_name Flame
extends Control
## Streak flame with the day count. The flame grows at 3, 7, 14 and 30 days.

var count := 0


func _init() -> void:
	custom_minimum_size = Vector2(200, 96)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_count: int) -> void:
	count = p_count
	queue_redraw()


func _draw() -> void:
	var tier := 0
	for milestone: int in StreakModel.MILESTONES:
		if count >= milestone:
			tier += 1
	var r := 22.0 + tier * 4.0
	var c := Vector2(40, 52)
	var points := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		var p := Vector2(sin(t) * r, -cos(t) * r)
		if p.y < 0.0:
			p.x *= 1.0 + p.y / (r * 1.6)
			p.y *= 1.5
		points.append(c + p)
	var color := Palette.item_color(1) if count > 0 else Palette.LINE
	draw_colored_polygon(points, color)
	draw_string(InkTheme.SEMIBOLD, Vector2(80, 68), str(count), HORIZONTAL_ALIGNMENT_LEFT, 120, 48, Palette.TEXT if count > 0 else Palette.TEXT_DIM)
