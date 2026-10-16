class_name Hud
extends CanvasLayer
## Minimal Ink HUD: level number, pause button and sheet, win and lose screens,
## and an fps meter in debug builds.

signal restart_pressed
signal prev_pressed
signal next_pressed
signal continue_pressed
signal replay_tutorial_pressed
signal paused_changed(paused: bool)
signal star_landed(index: int)

const SIDE := 88.0
const TOP := 96.0
const RESULT_FADE_S := 0.3
const RESULT_RISE := 24.0
const BUTTON_SIZE := Vector2(760, 176)
const FRAME_WINDOW := 120
## HDR 2D blends in linear light, so a layer must be nearly opaque to hide the game.
const LAYER_ALPHA := 0.98
## Result screens hide the game completely.
const RESULT_ALPHA := 1.0
const STAT_SPACING := 4
const STAT_WIDTH := 720.0

var top_inset := 0.0

var _root: Control
var _level_label: Label
var _fps_label: Label
var _sheet: ColorRect
var _result: ColorRect
var _result_box: VBoxContainer
var _overlay_generation := 0
var _frame_ms := PackedFloat32Array()
var _last_usec := 0
var _fps_refresh := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	top_inset = SafeArea.top_inset(DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(), get_viewport().get_visible_rect().size)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = InkTheme.build()
	add_child(_root)
	_build_top()
	_build_sheet()
	_build_result()
	_last_usec = Time.get_ticks_usec()


func show_level(number: int) -> void:
	_level_label.text = "%02d" % number
	hide_overlay()


func show_win(stars: int, stats: Dictionary) -> void:
	var generation := _open_result()
	var closest: int = stats["closest_call"]
	var best: int = stats["best_combo"]
	var seconds: float = stats["time_s"]
	_result_box.add_child(InkTheme.caps_label("Level %s" % _level_label.text, Palette.TEXT_DIM))
	_result_box.add_child(InkTheme.title("Cleared"))
	var star_row := StarRow.new()
	_result_box.add_child(star_row)
	_result_box.add_child(_hairline())
	_result_box.add_child(_stat_row("Closest call", ResultFormat.closest_call(closest)))
	_result_box.add_child(_stat_row("Best combo", ResultFormat.combo(best)))
	_result_box.add_child(_stat_row("Time", ResultFormat.time(seconds)))
	_result_box.add_child(_spacer(48))
	_result_box.add_child(_button("Next level", &"", next_pressed))
	_result_box.add_child(_button("Replay", &"TextButton", restart_pressed))
	await get_tree().process_frame
	for i in stars:
		if generation != _overlay_generation:
			return
		await star_row.land(i)
		if generation != _overlay_generation:
			return
		star_landed.emit(i)


func show_lose(sorted: int, total: int, can_continue: bool) -> void:
	_open_result()
	_result_box.add_child(InkTheme.caps_label("Level %s" % _level_label.text, Palette.TEXT_DIM))
	_result_box.add_child(InkTheme.title("Belt full"))
	_result_box.add_child(InkTheme.body(ResultFormat.progress(sorted, total), Palette.TEXT_DIM))
	_result_box.add_child(_progress_line(float(sorted) / maxi(total, 1)))
	_result_box.add_child(_spacer(96))
	_result_box.add_child(_button("Try again", &"", restart_pressed))
	if can_continue:
		_result_box.add_child(_button("▶  Clear 3 spaces", &"OutlineButton", continue_pressed))


func hide_overlay() -> void:
	_overlay_generation += 1
	_result.visible = false
	# A lose screen can open over the pause sheet; closing must never leave the game paused.
	if _sheet.visible:
		set_paused(false)


func set_paused(paused: bool) -> void:
	_sheet.visible = paused
	paused_changed.emit(paused)


## Runs a pause-sheet action: always unpauses first, then emits the action.
func sheet_action(action: StringName) -> void:
	set_paused(false)
	match action:
		&"restart":
			restart_pressed.emit()
		&"prev":
			prev_pressed.emit()
		&"next":
			next_pressed.emit()
		&"replay_tutorial":
			replay_tutorial_pressed.emit()


func _process(delta: float) -> void:
	if _fps_label == null:
		return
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
		_fps_label.text = "%d fps · %.1f ms" % [Engine.get_frames_per_second(), worst]


func _build_top() -> void:
	var y := TOP + top_inset
	_level_label = Label.new()
	_level_label.add_theme_font_override("font", InkTheme.SEMIBOLD)
	_level_label.add_theme_font_size_override("font_size", InkTheme.SIZE_BODY)
	_level_label.position = Vector2(SIDE, y - 36.0)
	_root.add_child(_level_label)
	var line := ColorRect.new()
	line.color = Palette.LINE
	line.position = Vector2(SIDE + 96.0, y)
	line.size = Vector2(300.0, InkTheme.LINE)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(line)
	var pause := PauseIcon.new()
	_root.add_child(pause)
	_anchor(pause, Vector2(1.0, 0.0), Rect2(-SIDE - 112.0, y - 56.0, 112.0, 112.0))
	pause.pressed.connect(func() -> void: set_paused(true))
	if OS.is_debug_build():
		_fps_label = Label.new()
		_fps_label.add_theme_font_size_override("font_size", 28)
		_fps_label.add_theme_color_override("font_color", Palette.TEXT_DIM)
		_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_root.add_child(_fps_label)
		_anchor(_fps_label, Vector2(1.0, 0.0), Rect2(-SIDE - 520.0, y + 70.0, 520.0, 40.0))


func _build_sheet() -> void:
	_sheet = _dim_layer(LAYER_ALPHA)
	var box := _centered_box()
	_sheet.add_child(box)
	box.add_child(InkTheme.caps_label("Paused", Palette.TEXT_DIM))
	box.add_child(_spacer(48))
	box.add_child(_sheet_button("Resume", &"", &"resume"))
	box.add_child(_sheet_button("Restart", &"OutlineButton", &"restart"))
	box.add_child(_sheet_button("Previous level", &"TextButton", &"prev"))
	box.add_child(_sheet_button("Next level", &"TextButton", &"next"))
	if OS.is_debug_build():
		box.add_child(_sheet_button("Replay tutorial", &"TextButton", &"replay_tutorial"))


func _build_result() -> void:
	_result = _dim_layer(RESULT_ALPHA)
	_result_box = _centered_box()
	_result.add_child(_result_box)


func _open_result() -> int:
	_overlay_generation += 1
	for child in _result_box.get_children():
		child.queue_free()
	_result.visible = true
	_result.modulate.a = 0.0
	# The whole layer rises from a fixed offset, so reopening mid-animation never drifts.
	_result.position.y = RESULT_RISE
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_result, "modulate:a", 1.0, RESULT_FADE_S)
	tween.tween_property(_result, "position:y", 0.0, RESULT_FADE_S) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return _overlay_generation


func _dim_layer(alpha: float) -> ColorRect:
	var layer := ColorRect.new()
	layer.color = Color(Palette.BACKGROUND, alpha)
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.visible = false
	_root.add_child(layer)
	return layer


func _centered_box() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 32)
	_anchor(box, Vector2(0.5, 0.5), Rect2(-420, -760, 840, 1520))
	return box


func _button(text: String, variation: StringName, pressed_signal: Signal) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.custom_minimum_size = BUTTON_SIZE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void: pressed_signal.emit())
	return button


func _sheet_button(text: String, variation: StringName, action: StringName) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.custom_minimum_size = BUTTON_SIZE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	if action == &"resume":
		button.pressed.connect(func() -> void: set_paused(false))
	else:
		button.pressed.connect(func() -> void: sheet_action(action))
	return button


func _stat_row(label: String, value: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(STAT_WIDTH, 0)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var left := InkTheme.caps_label(label, Palette.TEXT_DIM)
	left.add_theme_font_override("font", InkTheme.spaced(InkTheme.SEMIBOLD, STAT_SPACING))
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var right := InkTheme.body(value, Palette.TEXT)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(right)
	return row


func _hairline() -> ColorRect:
	var line := ColorRect.new()
	line.color = Palette.LINE
	line.custom_minimum_size = Vector2(STAT_WIDTH, InkTheme.LINE)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return line


func _progress_line(share: float) -> Control:
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(480, 12)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.draw.connect(func() -> void:
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Palette.SOCKET)
		bar.draw_rect(Rect2(Vector2.ZERO, Vector2(bar.size.x * clampf(share, 0.0, 1.0), bar.size.y)), Palette.TEXT))
	return bar


func _spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	return spacer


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
