class_name SkinSwatch
extends Button
## One prism skin in Settings: a ring in the skin's rim colour, its name, or a lock and the
## streak days that unlock it. The selected skin has a white outer ring.

const SIZE := Vector2(168, 236)
const RING := 52.0

var skin: Dictionary
var unlocked := false
var selected := false


static func make(p_skin: Dictionary, p_unlocked: bool, p_selected: bool) -> SkinSwatch:
	var swatch := SkinSwatch.new()
	swatch.skin = p_skin
	swatch.unlocked = p_unlocked
	swatch.selected = p_selected
	swatch.flat = true
	swatch.focus_mode = Control.FOCUS_NONE
	swatch.custom_minimum_size = SIZE
	swatch.disabled = not p_unlocked
	return swatch


func _draw() -> void:
	var c := Vector2(size.x / 2.0, 80.0)
	var rim: Color = skin["rim"]
	if skin["id"] == "ink":
		rim = Palette.TEXT_DIM
	if selected:
		draw_arc(c, RING + 16.0, 0.0, TAU, 64, Palette.TEXT, 4.0, true)
	if unlocked:
		draw_arc(c, RING - 6.0, 0.0, TAU, 64, rim, 14.0, true)
		draw_circle(c, 14.0, Palette.item_color(0))
	else:
		draw_arc(c, RING - 6.0, 0.0, TAU, 64, Color(rim, 0.35), 14.0, true)
		InkIcon.draw(self, &"lock", c, 40.0, Palette.TEXT_DIM)
	var label: String = skin["name"] if unlocked else "%d days" % int(skin["days"])
	draw_string(InkTheme.SEMIBOLD, Vector2(0.0, 196.0), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 34,
		Palette.TEXT if unlocked else Palette.TEXT_DIM)
