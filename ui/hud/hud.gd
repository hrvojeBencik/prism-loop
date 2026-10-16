class_name Hud
extends CanvasLayer
## Prototype HUD: level label, pressure bar, fps meter, level switcher and result overlay.

signal restart_pressed
signal prev_pressed
signal next_pressed
signal star_landed(index: int)

const BAR_SIZE := Vector2(600, 16)
const FRAME_WINDOW := 120
const STAR_S := 0.25

var _root: Control
var _level_label: Label
var _bar_fill: ColorRect
var _fps_label: Label
var _overlay: Control
var _title: Label
var _stars: Array[Label] = []
var _next_button: Button
var _frame_ms := PackedFloat32Array()
var _last_usec := 0
var _fps_refresh := 0.0
## Bumped whenever the overlay closes, so a running star animation knows to stop.
var _overlay_generation := 0


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font_size = 40
	_root.theme = theme
	add_child(_root)
	_build_top()
	_build_bottom()
	_build_overlay()
	_last_usec = Time.get_ticks_usec()


func show_level(number: int) -> void:
	_level_label.text = "Level %d" % number
	set_pressure(0.0)
	hide_overlay()


func set_pressure(value: float) -> void:
	_bar_fill.size.x = BAR_SIZE.x * clampf(value, 0.0, 1.0)
	_bar_fill.color = Palette.DANGER if value > 0.8 else Palette.TEXT_DIM


func show_win(stars: int) -> void:
	_title.text = "Level complete"
	_next_button.visible = true
	_overlay.visible = true
	var generation := _overlay_generation
	for star in _stars:
		star.visible = true
		star.modulate = Color(1, 1, 1, 0.15)
		star.scale = Vector2.ONE
	await get_tree().process_frame
	for i in stars:
		if generation != _overlay_generation:
			return
		var star := _stars[i]
		star.pivot_offset = star.size / 2.0
		star.modulate = Color(1.6, 1.3, 0.4)
		star.scale = Vector2(2.2, 2.2)
		var tween := create_tween()
		tween.tween_property(star, "scale", Vector2.ONE, STAR_S) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await tween.finished
		if generation != _overlay_generation:
			return
		star_landed.emit(i)


func show_lose() -> void:
	_title.text = "Belt full"
	_next_button.visible = false
	for star in _stars:
		star.visible = false
	_overlay.visible = true


func hide_overlay() -> void:
	_overlay_generation += 1
	_overlay.visible = false


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	_frame_ms.append((now - _last_usec) / 1000.0)
	_last_usec = now
	if _frame_ms.size() > FRAME_WINDOW:
		_frame_ms.remove_at(0)
	_fps_refresh -= delta
	if _fps_refresh <= 0.0:
		_fps_refresh = 0.5
		var worst := 0.0
		for ms in _frame_ms:
			worst = maxf(worst, ms)
		_fps_label.text = "%d fps · worst %.1f ms" % [Engine.get_frames_per_second(), worst]


func _build_top() -> void:
	_level_label = Label.new()
	_level_label.position = Vector2(48, 56)
	_level_label.add_theme_color_override("font_color", Palette.TEXT)
	_root.add_child(_level_label)
	var bar_back := ColorRect.new()
	bar_back.color = Palette.SURFACE
	bar_back.size = BAR_SIZE
	bar_back.position = Vector2(48, 130)
	bar_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bar_back)
	_bar_fill = ColorRect.new()
	_bar_fill.size = Vector2(0, BAR_SIZE.y)
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_back.add_child(_bar_fill)
	_fps_label = Label.new()
	_fps_label.add_theme_font_size_override("font_size", 24)
	_fps_label.add_theme_color_override("font_color", Palette.TEXT_DIM)
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_fps_label)
	_anchor(_fps_label, Vector2(1.0, 0.0), Rect2(-460, 60, 412, 40))


func _build_bottom() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	_root.add_child(row)
	_anchor(row, Vector2(0.5, 1.0), Rect2(-360, -210, 720, 120))
	row.add_child(_button("Prev", prev_pressed))
	row.add_child(_button("Restart", restart_pressed))
	row.add_child(_button("Next", next_pressed))


func _build_overlay() -> void:
	_overlay = ColorRect.new()
	(_overlay as ColorRect).color = Color(Palette.BACKGROUND, 0.85)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_overlay)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 40)
	_overlay.add_child(box)
	_anchor(box, Vector2(0.5, 0.5), Rect2(-300, -260, 600, 520))
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 56)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	var star_row := HBoxContainer.new()
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 24)
	box.add_child(star_row)
	for i in 3:
		var star := Label.new()
		star.text = "★"
		star.add_theme_font_size_override("font_size", 120)
		star_row.add_child(star)
		_stars.append(star)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	box.add_child(buttons)
	buttons.add_child(_button("Retry", restart_pressed))
	_next_button = _button("Next", next_pressed)
	buttons.add_child(_next_button)
	_overlay.visible = false


## Pins `control` to one anchor point; `rect` is the offset box around that point.
static func _anchor(control: Control, anchor: Vector2, rect: Rect2) -> void:
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.end.x
	control.offset_bottom = rect.end.y


func _button(text: String, pressed_signal: Signal) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(180, 110)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(func() -> void: pressed_signal.emit())
	return button
