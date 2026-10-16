class_name MechanicCard
extends CanvasLayer
## The card that introduces a new mechanic: a drawing, a title, one sentence and "Got it".
## Blocks taps while open. Also shows the guide's one-line hint, which never blocks input.

signal dismissed

## Opaque: HDR 2D blends in linear light, so any see-through dim lets the board's numbers show.
const DIM := Palette.BACKGROUND
const FADE_S := 0.25
const DRAWING_Y := 700.0
const BUTTON_SIZE := Vector2(840, 156)
const BUTTON_BOTTOM := 160.0
const HINT_SIZE := 64

var _blocker: ColorRect
var _box: VBoxContainer
var _title: Label
var _body: Label
var _got_it: Button
var _bin: BinView
var _item: ItemView
var _hint: Label
var _kind := ""


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	var theme := InkTheme.build()
	_blocker = ColorRect.new()
	_blocker.color = DIM
	_blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_blocker.theme = theme
	_blocker.visible = false
	add_child(_blocker)
	_bin = BinView.new()
	_bin.visible = false
	_blocker.add_child(_bin)
	_item = ItemView.new()
	_blocker.add_child(_item)
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 36)
	_blocker.add_child(_box)
	var eyebrow := InkTheme.caps_label("New", Palette.item_color(1))
	_box.add_child(eyebrow)
	_title = InkTheme.title("")
	_title.add_theme_font_size_override("font_size", 120)
	_box.add_child(_title)
	_body = InkTheme.body("", Palette.TEXT_DIM)
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(_body)
	_got_it = Button.new()
	_got_it.text = "Got it"
	_got_it.focus_mode = Control.FOCUS_NONE
	_got_it.pressed.connect(press_got_it)
	_blocker.add_child(_got_it)
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_override("font", InkTheme.LIGHT)
	_hint.add_theme_font_size_override("font_size", HINT_SIZE)
	_hint.add_theme_color_override("font_color", Palette.TEXT)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.visible = false
	add_child(_hint)


func show_kind(kind: String) -> void:
	_kind = kind
	var text: Dictionary = MechanicIntros.TEXTS[kind]
	_title.text = text["title"]
	_body.text = text["body"]
	var size := get_viewport().get_visible_rect().size
	_item.visible = kind != "timed"
	if _item.visible:
		var item := ItemState.new(ItemState.TRASH if kind == "bomb" else 0, kind == "locked", kind == "mystery")
		_item.setup_item(item)
		_item.position = Vector2(size.x / 2.0, DRAWING_Y)
		_item.scale = Vector2.ONE * 2.0
	# Timed levels show a real bin with its ring two-thirds full.
	_bin.visible = kind == "timed"
	if _bin.visible:
		_bin.setup(2, 8)
		_bin.set_time(20.0, 30.0)
		_bin.position = Vector2(size.x / 2.0, DRAWING_Y)
	_box.position = Vector2(0.0, DRAWING_Y + 200.0)
	_box.size = Vector2(size.x, 460.0)
	_got_it.position = Vector2((size.x - BUTTON_SIZE.x) / 2.0, size.y - BUTTON_BOTTOM - BUTTON_SIZE.y)
	_got_it.size = BUTTON_SIZE
	_blocker.visible = true
	_blocker.modulate.a = 0.0
	create_tween().tween_property(_blocker, "modulate:a", 1.0, FADE_S)


func press_got_it() -> void:
	if not _blocker.visible:
		return
	_blocker.visible = false
	dismissed.emit()


## Hides the card without emitting `dismissed`, e.g. when the level reloads.
func close() -> void:
	_blocker.visible = false


func is_open() -> bool:
	return _blocker.visible


func title_text() -> String:
	return MechanicIntros.TEXTS[_kind]["title"] if _kind != "" else ""


func blocker_filter() -> int:
	return _blocker.mouse_filter


## One line of hint text at `y`; "" hides it.
func show_hint(text: String, y: float) -> void:
	_hint.visible = text != ""
	_hint.text = text
	_hint.position = Vector2(0.0, y)
	_hint.size = Vector2(get_viewport().get_visible_rect().size.x, 120.0)

