class_name DailyCard
extends Button
## Map header card for the daily challenge: calendar, title, subtitle and a chevron, or a check
## once today's daily is won.

const HEIGHT := 150.0

var done := false


static func make(p_done: bool, width: float) -> DailyCard:
	var card := DailyCard.new()
	card.done = p_done
	card.text = "Daily  ✓" if p_done else "Daily challenge"
	card.flat = true
	card.focus_mode = Control.FOCUS_NONE
	card.disabled = p_done
	card.custom_minimum_size = Vector2(width, HEIGHT)
	card.size = card.custom_minimum_size
	card.add_theme_color_override("font_color", Color(0, 0, 0, 0))
	card.add_theme_color_override("font_disabled_color", Color(0, 0, 0, 0))
	card.add_theme_color_override("font_pressed_color", Color(0, 0, 0, 0))
	card.add_theme_color_override("font_hover_color", Color(0, 0, 0, 0))
	return card


func _draw() -> void:
	var box := InkTheme.card()
	if get_draw_mode() == DRAW_PRESSED:
		box.bg_color = Palette.SURFACE_PRESSED
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	var mid := size.y / 2.0
	draw_circle(Vector2(84.0, mid), 46.0, Palette.TEXT if not done else Palette.SOCKET)
	InkIcon.draw(self, &"check" if done else &"calendar", Vector2(84.0, mid), 44.0, Palette.BACKGROUND if not done else Palette.TEXT)
	var title := "Daily done" if done else "Daily challenge"
	var subtitle := "A new one tomorrow" if done else "A new level every day"
	draw_string(InkTheme.SEMIBOLD, Vector2(160.0, mid - 4.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Palette.TEXT)
	draw_string(InkTheme.REGULAR, Vector2(160.0, mid + 42.0), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Palette.TEXT_DIM)
	if not done:
		InkIcon.draw(self, &"chevron", Vector2(size.x - 64.0, mid), 40.0, Palette.TEXT_DIM)
