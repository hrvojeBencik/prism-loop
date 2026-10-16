class_name StarChip
extends Control
## Map header pill with the total stars earned.

const SIZE := Vector2(200, 112)

var total := 0


static func make(p_total: int) -> StarChip:
	var chip := StarChip.new()
	chip.total = p_total
	chip.custom_minimum_size = SIZE
	chip.size = SIZE
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return chip


func _draw() -> void:
	draw_style_box(InkTheme.card(int(SIZE.y / 2.0)), Rect2(Vector2.ZERO, size))
	InkIcon.draw(self, &"star", Vector2(60.0, size.y / 2.0), 52.0, Palette.item_color(1))
	draw_string(InkTheme.SEMIBOLD, Vector2(98.0, size.y / 2.0 + 17.0), str(total), HORIZONTAL_ALIGNMENT_LEFT, 90.0, 48, Palette.TEXT)
