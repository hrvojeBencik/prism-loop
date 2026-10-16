class_name InkTheme
extends RefCounted
## Minimal Ink fonts, sizes and the shared Control theme (docs/04-design.md).

const LIGHT: FontFile = preload("res://assets/fonts/Inter-ExtraLight.ttf")
const REGULAR: FontFile = preload("res://assets/fonts/Inter-Regular.ttf")
const SEMIBOLD: FontFile = preload("res://assets/fonts/Inter-SemiBold.ttf")

const SIZE_COUNTER := 288
const SIZE_TITLE := 152
const SIZE_BUTTON := 60
const SIZE_BODY := 52
const SIZE_LABEL := 40
## Letter spacing for uppercase labels, px at 1080 width.
const LABEL_SPACING := 16
const LINE := 4
const BUTTON_PADDING := Vector2(64, 36)


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = REGULAR
	theme.default_font_size = SIZE_BODY
	theme.set_color("font_color", "Label", Palette.TEXT)

	theme.set_font("font", "Button", SEMIBOLD)
	theme.set_font_size("font_size", "Button", SIZE_BUTTON)
	theme.set_stylebox("normal", "Button", _pill(Palette.TEXT, Color(0, 0, 0, 0)))
	theme.set_stylebox("hover", "Button", _pill(Palette.TEXT, Color(0, 0, 0, 0)))
	theme.set_stylebox("pressed", "Button", _pill(Palette.PRESSED, Color(0, 0, 0, 0)))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(state, "Button", Palette.BACKGROUND)

	theme.set_type_variation(&"OutlineButton", &"Button")
	theme.set_stylebox("normal", "OutlineButton", _pill(Color(0, 0, 0, 0), Palette.LINE))
	theme.set_stylebox("hover", "OutlineButton", _pill(Color(0, 0, 0, 0), Palette.LINE))
	theme.set_stylebox("pressed", "OutlineButton", _pill(Palette.BELT, Palette.LINE))
	theme.set_font("font", "OutlineButton", REGULAR)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(state, "OutlineButton", Palette.TEXT)

	theme.set_type_variation(&"TextButton", &"Button")
	for box in ["normal", "hover", "pressed"]:
		theme.set_stylebox(box, "TextButton", StyleBoxEmpty.new())
	theme.set_font_size("font_size", "TextButton", SIZE_BODY)
	for state in ["font_color", "font_hover_color", "font_focus_color"]:
		theme.set_color(state, "TextButton", Palette.TEXT_DIM)
	theme.set_color("font_pressed_color", "TextButton", Palette.TEXT)
	return theme


## A raised card: surface fill, hairline edge, 40 px corners.
static func card(radius := 40) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.SURFACE
	box.border_color = Palette.SURFACE_LINE
	box.set_border_width_all(2)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	return box


static func spaced(font: Font, spacing: int) -> FontVariation:
	var variation := FontVariation.new()
	variation.base_font = font
	variation.spacing_glyph = spacing
	return variation


static func caps_label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text.to_upper()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", spaced(SEMIBOLD, LABEL_SPACING))
	label.add_theme_font_size_override("font_size", SIZE_LABEL)
	label.add_theme_color_override("font_color", color)
	return label


static func title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", LIGHT)
	label.add_theme_font_size_override("font_size", SIZE_TITLE)
	label.add_theme_color_override("font_color", Palette.TEXT)
	return label


static func body(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", REGULAR)
	label.add_theme_font_size_override("font_size", SIZE_BODY)
	label.add_theme_color_override("font_color", color)
	return label


static func _pill(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(LINE if border.a > 0.0 else 0)
	box.set_corner_radius_all(999)
	box.content_margin_left = BUTTON_PADDING.x
	box.content_margin_right = BUTTON_PADDING.x
	box.content_margin_top = BUTTON_PADDING.y
	box.content_margin_bottom = BUTTON_PADDING.y
	return box
