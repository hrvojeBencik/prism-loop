class_name Hud
extends CanvasLayer
## Minimal Ink HUD: level number, pause button and sheet, win and lose screens,
## and an fps meter in debug builds.

signal restart_pressed
signal prev_pressed
signal next_pressed
signal continue_pressed
signal replay_tutorial_pressed
signal map_pressed
signal settings_pressed
signal paused_changed(paused: bool)
signal star_landed(index: int)

const SIDE := 88.0
const TOP := 96.0
## Result and pause content must fit a 16:9 phone (1920 tall) inside the top and bottom margins.
const RESULT_HEIGHT := 1700.0
const BOX_SEPARATION := 24
const RESULT_FADE_S := 0.3
const RESULT_RISE := 24.0
const BUTTON_SIZE := Vector2(760, 176)
const PROGRESS_WIDTH := 300.0
const FRAME_WINDOW := 120
## HDR 2D blends in linear light, so a layer must be nearly opaque to hide the game.
const LAYER_ALPHA := 0.98
## Result screens hide the game completely.
const RESULT_ALPHA := 1.0
const STAT_SPACING := 4

var top_inset := 0.0

var _root: Control
var _level_label: Label
var _progress_fill: ColorRect
var _progress_label: Label
var _fps_label: Label
var _sheet: ColorRect
var _result: ColorRect
var _result_box: VBoxContainer
var _overlay_generation := 0
var _result_tween: Tween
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
	# Level 0 is the daily challenge.
	_level_label.text = "Daily" if number == 0 else "%02d" % number
	hide_overlay()


func show_win(stars: int, stats: Dictionary) -> void:
	var generation := _open_result()
	var best: int = stats["best_combo"]
	var seconds: float = stats["time_s"]
	var trails: Array = stats["trails"]
	var bounds: Rect2 = stats["bounds"]
	_result_box.add_child(InkTheme.caps_label(_result_heading(), Palette.TEXT_DIM))
	_result_box.add_child(InkTheme.title("Cleared"))
	var drawing := LightDrawing.new()
	drawing.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var outline: PackedVector2Array = stats.get("outline", PackedVector2Array())
	drawing.set_drawing(trails, bounds, outline)
	_result_box.add_child(drawing)
	var explain := InkTheme.caps_label("Every sort draws a line", Palette.TEXT_DIM)
	explain.add_theme_font_override("font", InkTheme.spaced(InkTheme.SEMIBOLD, STAT_SPACING))
	_result_box.add_child(explain)
	var star_row := StarRow.new()
	_result_box.add_child(star_row)
	var hero := InkTheme.title(ResultFormat.combo(best))
	_result_box.add_child(hero)
	var caption := InkTheme.caps_label("Best combo · %s" % ResultFormat.time(seconds), Palette.TEXT_DIM)
	caption.add_theme_font_override("font", InkTheme.spaced(InkTheme.SEMIBOLD, STAT_SPACING))
	_result_box.add_child(caption)
	var streak: Dictionary = stats.get("streak", {})
	if not streak.is_empty():
		var count: int = streak["count"]
		var increased: bool = streak["increased"]
		var skin: String = streak["skin"]
		if skin == "":
			_result_box.add_child(InkTheme.caps_label("%d-day streak" % count, Palette.TEXT if increased else Palette.TEXT_DIM))
		else:
			# Plain text, not spaced capitals, so the longer line fits the screen width.
			var skin_name: String = Skins.get_skin(skin)["name"]
			_result_box.add_child(InkTheme.body("%d-day streak · New prism: %s" % [count, skin_name], Palette.item_color(1)))
	_result_box.add_child(_spacer(24))
	if bool(stats.get("last", false)):
		_result_box.add_child(_button("Level map", &"", map_pressed))
	else:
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


func show_lose(sorted: int, total: int, can_continue: bool, bins: Array, reason := &"belt_full") -> void:
	_open_result()
	_result_box.add_child(InkTheme.caps_label(_result_heading(), Palette.TEXT_DIM))
	_result_box.add_child(InkTheme.title(ResultFormat.lose_title(sorted, total, reason)))
	_result_box.add_child(InkTheme.body(ResultFormat.sorts_left(maxi(total - sorted, 0)), Palette.TEXT))
	_result_box.add_child(_spacer(24))
	var mini := MiniBins.new()
	mini.set_bins(bins)
	_result_box.add_child(mini)
	_result_box.add_child(_spacer(96))
	_result_box.add_child(_button("Try again", &"", restart_pressed))
	if can_continue:
		_result_box.add_child(_button("▶  Clear 3 spaces", &"OutlineButton", continue_pressed))


func set_progress(sorted: int, total: int) -> void:
	_progress_fill.size.x = PROGRESS_WIDTH * (0.0 if total <= 0 else clampf(float(sorted) / total, 0.0, 1.0))
	_progress_label.text = "%d/%d" % [sorted, total]


func progress_text() -> String:
	return _progress_label.text


func hide_overlay() -> void:
	_overlay_generation += 1
	if _result_tween and _result_tween.is_valid():
		_result_tween.kill()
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
		&"map":
			map_pressed.emit()
		&"settings":
			settings_pressed.emit()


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
	var track := ColorRect.new()
	track.color = Palette.SOCKET
	track.position = Vector2(SIDE + 96.0, y)
	track.size = Vector2(PROGRESS_WIDTH, InkTheme.LINE)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(track)
	_progress_fill = ColorRect.new()
	_progress_fill.color = Palette.TEXT
	_progress_fill.size = Vector2(0.0, InkTheme.LINE)
	_progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(_progress_fill)
	_progress_label = Label.new()
	_progress_label.add_theme_font_override("font", InkTheme.SEMIBOLD)
	_progress_label.add_theme_font_size_override("font_size", 32)
	_progress_label.add_theme_color_override("font_color", Palette.TEXT_DIM)
	_progress_label.position = Vector2(SIDE + 96.0 + PROGRESS_WIDTH + 24.0, y - 22.0)
	_root.add_child(_progress_label)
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
	box.add_child(_sheet_button("Level map", &"TextButton", &"map"))
	box.add_child(_sheet_button("Settings", &"TextButton", &"settings"))
	if OS.is_debug_build():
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
	if _result_tween and _result_tween.is_valid():
		_result_tween.kill()
	_result_tween = create_tween().set_parallel(true)
	var tween := _result_tween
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
	box.add_theme_constant_override("separation", BOX_SEPARATION)
	_anchor(box, Vector2(0.5, 0.5), Rect2(-420, -RESULT_HEIGHT / 2.0, 840, RESULT_HEIGHT))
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


func result_content_height() -> float:
	return _result_box.get_combined_minimum_size().y


func _result_heading() -> String:
	return "Daily challenge" if _level_label.text == "Daily" else "Level %s" % _level_label.text
