class_name StreakChip
extends Button
## Map header pill: flame and streak days, then frost and freezes. Opens the streak sheet.

const SIZE := Vector2(300, 112)

var days := 0
var freezes := 0


static func make(p_days: int, p_freezes: int) -> StreakChip:
	var chip := StreakChip.new()
	chip.days = p_days
	chip.freezes = p_freezes
	chip.flat = true
	chip.focus_mode = Control.FOCUS_NONE
	chip.custom_minimum_size = SIZE
	chip.size = SIZE
	return chip


func _draw() -> void:
	var box := InkTheme.card(int(SIZE.y / 2.0))
	if get_draw_mode() == DRAW_PRESSED:
		box.bg_color = Palette.SURFACE_PRESSED
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	var mid := size.y / 2.0
	InkIcon.draw(self, &"flame", Vector2(64.0, mid), 56.0, Palette.TEXT)
	draw_string(InkTheme.SEMIBOLD, Vector2(102.0, mid + 17.0), str(days), HORIZONTAL_ALIGNMENT_LEFT, 60.0, 48,
		Palette.TEXT if days > 0 else Palette.TEXT_DIM)
	draw_line(Vector2(166.0, mid - 28.0), Vector2(166.0, mid + 28.0), Palette.SURFACE_LINE, 2.0)
	InkIcon.draw(self, &"frost", Vector2(212.0, mid), 44.0, Palette.FROST if freezes > 0 else Palette.TEXT_DIM)
	draw_string(InkTheme.SEMIBOLD, Vector2(244.0, mid + 17.0), str(freezes), HORIZONTAL_ALIGNMENT_LEFT, 40.0, 48,
		Palette.TEXT if freezes > 0 else Palette.TEXT_DIM)
