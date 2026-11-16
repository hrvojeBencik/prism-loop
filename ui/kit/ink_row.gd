class_name InkRow
extends Button
## One row of a settings card: icon, title, optional subtitle, and a switch, value or chevron.

enum Accessory { NONE, SWITCH, CHEVRON, VALUE }

const HEIGHT := 140.0
const ICON := 52.0
const ICON_PICTURE := 76.0
const SWITCH := Vector2(104, 60)
const SWITCH_S := 0.16

var title := ""
var subtitle := ""
var icon_kind: StringName
var accessory := Accessory.NONE
var value_text := ""
var on := false
var separator := false
## A picture shown instead of the line icon (another game's app icon).
var icon_texture: Texture2D

var _knob := 0.0


static func make(p_icon: StringName, p_title: String, p_accessory: Accessory, width: float) -> InkRow:
	var row := InkRow.new()
	row.icon_kind = p_icon
	row.title = p_title
	row.accessory = p_accessory
	row.flat = true
	row.focus_mode = Control.FOCUS_NONE
	row.custom_minimum_size = Vector2(width, HEIGHT)
	return row


func set_on(value: bool, animate := false) -> void:
	on = value
	if animate and is_inside_tree():
		create_tween().tween_method(func(v: float) -> void:
			_knob = v
			queue_redraw(), _knob, 1.0 if on else 0.0, SWITCH_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_knob = 1.0 if on else 0.0
		queue_redraw()


func _draw() -> void:
	if get_draw_mode() == DRAW_PRESSED:
		draw_rect(Rect2(Vector2(2, 0), size - Vector2(4, 0)), Palette.SURFACE_PRESSED)
	var dim := disabled
	var text_color := Palette.TEXT_DIM if dim else Palette.TEXT
	if icon_texture != null:
		draw_texture_rect(icon_texture, Rect2(Vector2(64.0 - ICON_PICTURE / 2.0, (size.y - ICON_PICTURE) / 2.0), Vector2(ICON_PICTURE, ICON_PICTURE)), false)
	else:
		InkIcon.draw(self, icon_kind, Vector2(64.0, size.y / 2.0), ICON, Palette.TEXT_DIM)
	var font := InkTheme.REGULAR
	if subtitle == "":
		draw_string(font, Vector2(128.0, size.y / 2.0 + 17.0), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 400.0, 48, text_color)
	else:
		draw_string(font, Vector2(128.0, size.y / 2.0 - 4.0), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 400.0, 48, text_color)
		draw_string(font, Vector2(128.0, size.y / 2.0 + 42.0), subtitle, HORIZONTAL_ALIGNMENT_LEFT, size.x - 320.0, 34, Palette.TEXT_DIM)
	var right := size.x - 48.0
	match accessory:
		Accessory.SWITCH:
			var rect := Rect2(Vector2(right - SWITCH.x, (size.y - SWITCH.y) / 2.0), SWITCH)
			var track := Palette.SOCKET.lerp(Palette.TEXT, _knob)
			var box := StyleBoxFlat.new()
			box.bg_color = track
			box.set_corner_radius_all(int(SWITCH.y / 2.0))
			box.anti_aliasing = true
			draw_style_box(box, rect)
			var r := SWITCH.y / 2.0 - 6.0
			var x := lerpf(rect.position.x + SWITCH.y / 2.0, rect.end.x - SWITCH.y / 2.0, _knob)
			draw_circle(Vector2(x, rect.get_center().y), r, Palette.TEXT_DIM.lerp(Palette.BACKGROUND, _knob))
		Accessory.CHEVRON:
			InkIcon.draw(self, &"chevron", Vector2(right - 16.0, size.y / 2.0), 40.0, Palette.TEXT_DIM)
		Accessory.VALUE:
			var w := font.get_string_size(value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
			var chip := Rect2(Vector2(right - w - 48.0, size.y / 2.0 - 34.0), Vector2(w + 48.0, 68.0))
			var box := StyleBoxFlat.new()
			box.bg_color = Palette.TEXT
			box.set_corner_radius_all(34)
			box.anti_aliasing = true
			draw_style_box(box, chip)
			draw_string(InkTheme.SEMIBOLD, chip.position + Vector2(24.0, 48.0), value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Palette.BACKGROUND)
	if separator:
		draw_line(Vector2(128.0, size.y - 1.0), Vector2(size.x, size.y - 1.0), Palette.SURFACE_LINE, 2.0)


## A card holding rows edge to edge, with hairline separators between them.
static func card(rows: Array) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", InkTheme.card())
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)
	for i in rows.size():
		var row: Control = rows[i]
		if row is InkRow:
			(row as InkRow).separator = i < rows.size() - 1
		box.add_child(row)
	return panel
