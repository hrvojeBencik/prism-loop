class_name IconButton
extends Button
## A theme button with an InkIcon. With text: the icon sits left of the label inside the pill.
## Without text: a round surface button, `ROUND` px wide.

const ROUND := 128.0
const ICON := 48.0
const GAP := 20.0

var icon_kind: StringName
var icon_color := Color(0, 0, 0, 0)


static func make(kind: StringName, label := "", variation := &"", min_size := Vector2.ZERO) -> IconButton:
	var button := IconButton.new()
	button.icon_kind = kind
	button.text = label
	button.theme_type_variation = variation
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if label == "":
		button.flat = true
		button.custom_minimum_size = Vector2(ROUND, ROUND)
	else:
		button.custom_minimum_size = min_size
	return button


func _ready() -> void:
	if text == "":
		return
	# Room for the icon: the label shifts right by half of it and stays centred as a group.
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := get_theme_stylebox(state)
		if box == null:
			continue
		var wider := box.duplicate() as StyleBox
		wider.content_margin_left = box.content_margin_left + ICON + GAP
		add_theme_stylebox_override(state, wider)


func _draw() -> void:
	var color := icon_color
	if color.a == 0.0:
		color = get_theme_color("font_color")
	if text == "":
		var c := size / 2.0
		var fill := Palette.SURFACE_PRESSED if get_draw_mode() == DRAW_PRESSED else Palette.SURFACE
		draw_circle(c, ROUND / 2.0 - 4.0, fill)
		draw_arc(c, ROUND / 2.0 - 4.0, 0.0, TAU, 48, Palette.SURFACE_LINE, 2.0, true)
		InkIcon.draw(self, icon_kind, c, ICON, icon_color if icon_color.a > 0.0 else Palette.TEXT)
		return
	var font := get_theme_font("font")
	var font_size := get_theme_font_size("font_size")
	var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var group := ICON + GAP + text_w
	var left := (size.x - group) / 2.0
	InkIcon.draw(self, icon_kind, Vector2(left + ICON / 2.0, size.y / 2.0), ICON * 0.8, color)
