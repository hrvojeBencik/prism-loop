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
signal share_pressed
signal promo_pressed(game: Dictionary)
## The win screen has landed its stars and shown its buttons.
signal win_presented

const SIDE := 88.0
const TOP := 96.0
## Result and pause content must fit a 16:9 phone (1920 tall) inside the top and bottom margins.
const RESULT_HEIGHT := 1700.0
const BOX_SEPARATION := 24
const RESULT_FADE_S := 0.3
const RESULT_RISE := 24.0
const PRIMARY_SIZE := Vector2(840, 156)
const HALF_SIZE := Vector2(408, 136)
const SHEET_RADIUS := 64
const ACTIONS_FADE_S := 0.2
const PROGRESS_WIDTH := 360.0
const PROGRESS_LINE := 6.0
const FRAME_WINDOW := 120
## HDR 2D blends in linear light, so a layer must be nearly opaque to hide the game.
const LAYER_ALPHA := 0.98
## Result screens hide the game completely.
const RESULT_ALPHA := 1.0
const STAT_SPACING := 4
const PROMO_HEIGHT := 96.0
const PROMO_ICON := 64

var top_inset := 0.0

var _root: Control
var _level_label: Label
var _progress_fill: ColorRect
var _progress_label: Label
var _fps_label: Label
var _sheet: ColorRect
var _sheet_heading: Label
var _sheet_progress: Label
var _sound_button: IconButton
var _haptics_button: IconButton
var _sorted := 0
var _total := 0
var _result: ColorRect
var _result_box: VBoxContainer
## Result-screen nodes outside the centred box (the share button); freed with the box's content.
var _result_extras: Array[Node] = []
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
	_level_label.text = "Daily" if number == 0 else str(number)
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
	var promo: Dictionary = stats.get("promo", {})
	# A win that suggests another game drops this caption, so the screen still fits a 16:9 phone.
	if promo.is_empty():
		var explain := InkTheme.caps_label("Every sort draws a line", Palette.TEXT_DIM)
		explain.add_theme_font_override("font", InkTheme.spaced(InkTheme.SEMIBOLD, STAT_SPACING))
		explain.add_theme_font_size_override("font_size", 30)
		_result_box.add_child(explain)
	var star_row := StarRow.new()
	_result_box.add_child(star_row)
	var cells := [[ResultFormat.combo(best), "Best combo"], [ResultFormat.time(seconds), "Time"]]
	if stats.has("misses"):
		cells.append([str(int(stats["misses"])), "Misses"])
	_result_box.add_child(_stats_card(cells))
	var streak: Dictionary = stats.get("streak", {})
	if not streak.is_empty():
		_result_box.add_child(_streak_pill(streak))
	var teaser: String = stats.get("teaser", "")
	# The suggestion also takes the teaser's place.
	if teaser != "" and promo.is_empty():
		var line := InkTheme.body(teaser, Palette.TEXT_DIM)
		line.add_theme_font_size_override("font_size", 36)
		_result_box.add_child(line)
	_result_box.add_child(_spacer(8))
	# Buttons fade in once the stars have landed, so the celebration reads first.
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", BOX_SEPARATION)
	actions.modulate.a = 0.0
	_result_box.add_child(actions)
	if bool(stats.get("last", false)):
		actions.add_child(_icon_button(&"map", "Level map", &"", PRIMARY_SIZE, map_pressed))
		actions.add_child(_icon_button(&"restart", "Replay", &"OutlineButton", PRIMARY_SIZE, restart_pressed))
	else:
		actions.add_child(_icon_button(&"next", "Next level", &"", PRIMARY_SIZE, next_pressed))
		actions.add_child(_pair(_icon_button(&"restart", "Replay", &"OutlineButton", HALF_SIZE, restart_pressed),
			_icon_button(&"map", "Level map", &"OutlineButton", HALF_SIZE, map_pressed)))
	if not promo.is_empty():
		actions.add_child(_promo_button(promo))
	var share: IconButton
	if bool(stats.get("share", false)):
		# Top right, where the pause button sits during play: it costs the result no height.
		share = IconButton.make(&"share")
		share.modulate.a = 0.0
		share.pressed.connect(func() -> void: share_pressed.emit())
		_result.add_child(share)
		_anchor(share, Vector2(1.0, 0.0), Rect2(-SIDE - IconButton.ROUND, TOP + top_inset - IconButton.ROUND / 2.0, IconButton.ROUND, IconButton.ROUND))
		_result_extras.append(share)
		share.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Taps meant to skip the star animation must not hit the still-invisible Next button.
	_set_buttons_input(actions, false)
	await get_tree().process_frame
	for i in stars:
		if generation != _overlay_generation:
			return
		await star_row.land(i)
		if generation != _overlay_generation:
			return
		star_landed.emit(i)
	if generation == _overlay_generation and is_instance_valid(actions):
		_set_buttons_input(actions, true)
		create_tween().tween_property(actions, "modulate:a", 1.0, ACTIONS_FADE_S)
		if share != null:
			share.mouse_filter = Control.MOUSE_FILTER_STOP
			create_tween().tween_property(share, "modulate:a", 1.0, ACTIONS_FADE_S)
		win_presented.emit()


func show_lose(sorted: int, total: int, can_continue: bool, bins: Array, reason := &"belt_full") -> void:
	_open_result()
	_result_box.add_child(InkTheme.caps_label(_result_heading(), Palette.TEXT_DIM))
	_result_box.add_child(InkTheme.title(ResultFormat.lose_title(sorted, total, reason)))
	_result_box.add_child(InkTheme.body(ResultFormat.sorts_left(maxi(total - sorted, 0)), Palette.TEXT_DIM))
	_result_box.add_child(_spacer(16))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _padded_card(48))
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var mini := MiniBins.new()
	mini.set_bins(bins)
	card.add_child(mini)
	_result_box.add_child(card)
	_result_box.add_child(_spacer(48))
	if can_continue:
		_result_box.add_child(_icon_button(&"play", "Clear 3 spaces  ·  Ad", &"", PRIMARY_SIZE, continue_pressed))
		var note := InkTheme.body("A short video, then you keep this run", Palette.TEXT_DIM)
		note.add_theme_font_size_override("font_size", 34)
		_result_box.add_child(note)
		_result_box.add_child(_spacer(8))
		_result_box.add_child(_pair(_icon_button(&"restart", "Try again", &"OutlineButton", HALF_SIZE, restart_pressed),
			_icon_button(&"map", "Level map", &"OutlineButton", HALF_SIZE, map_pressed)))
	else:
		_result_box.add_child(_icon_button(&"restart", "Try again", &"", PRIMARY_SIZE, restart_pressed))
		_result_box.add_child(_icon_button(&"map", "Level map", &"OutlineButton", PRIMARY_SIZE, map_pressed))


func set_progress(sorted: int, total: int) -> void:
	_sorted = sorted
	_total = total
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
	if paused:
		_sheet_heading.text = _result_heading().to_upper()
		_sheet_progress.text = "%d of %d sorted" % [_sorted, _total]
		_refresh_quick()
	_sheet.visible = paused
	paused_changed.emit(paused)


func is_paused() -> bool:
	return _sheet.visible


func is_result_open() -> bool:
	return _result.visible


## Android back: leaves a result screen for the map, otherwise toggles the pause sheet.
func handle_back() -> void:
	if _result.visible:
		map_pressed.emit()
	else:
		set_paused(not _sheet.visible)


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
	track.size = Vector2(PROGRESS_WIDTH, PROGRESS_LINE)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(track)
	_progress_fill = ColorRect.new()
	_progress_fill.color = Palette.TEXT
	_progress_fill.size = Vector2(0.0, PROGRESS_LINE)
	_progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(_progress_fill)
	_progress_label = Label.new()
	_progress_label.add_theme_font_override("font", InkTheme.SEMIBOLD)
	_progress_label.add_theme_font_size_override("font_size", 40)
	_progress_label.add_theme_color_override("font_color", Palette.TEXT_DIM)
	_progress_label.position = Vector2(SIDE + 96.0 + PROGRESS_WIDTH + 24.0, y - 27.0)
	_root.add_child(_progress_label)
	var pause := PauseIcon.new()
	_root.add_child(pause)
	_anchor(pause, Vector2(1.0, 0.0), Rect2(-SIDE - 132.0 + 10.0, y - 66.0, 132.0, 132.0))
	pause.pressed.connect(func() -> void: set_paused(true))
	if DebugArgs.show_debug_ui():
		_fps_label = Label.new()
		_fps_label.add_theme_font_size_override("font_size", 28)
		_fps_label.add_theme_color_override("font_color", Palette.TEXT_DIM)
		_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_root.add_child(_fps_label)
		_anchor(_fps_label, Vector2(1.0, 0.0), Rect2(-SIDE - 520.0, y + 70.0, 520.0, 40.0))


func _build_sheet() -> void:
	_sheet = _dim_layer(LAYER_ALPHA)
	var panel := PanelContainer.new()
	var style := InkTheme.card(SHEET_RADIUS)
	style.corner_radius_bottom_left = 0
	style.corner_radius_bottom_right = 0
	style.content_margin_top = 28
	style.content_margin_bottom = 96
	style.content_margin_left = 64
	style.content_margin_right = 64
	panel.add_theme_stylebox_override("panel", style)
	_sheet.add_child(panel)
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 28)
	panel.add_child(box)
	var handle := ColorRect.new()
	handle.color = Palette.SURFACE_LINE
	handle.custom_minimum_size = Vector2(96, 10)
	handle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(handle)
	_sheet_heading = InkTheme.caps_label("Paused", Palette.TEXT_DIM)
	box.add_child(_sheet_heading)
	var title := InkTheme.title("Paused")
	title.add_theme_font_size_override("font_size", 120)
	box.add_child(title)
	_sheet_progress = InkTheme.body("", Palette.TEXT_DIM)
	_sheet_progress.add_theme_font_size_override("font_size", 40)
	box.add_child(_sheet_progress)
	box.add_child(_spacer(8))
	var resume := IconButton.make(&"play", "Resume", &"", PRIMARY_SIZE)
	resume.pressed.connect(func() -> void: set_paused(false))
	box.add_child(resume)
	var restart := IconButton.make(&"restart", "Restart", &"OutlineButton", HALF_SIZE)
	restart.pressed.connect(func() -> void: sheet_action(&"restart"))
	var map := IconButton.make(&"map", "Level map", &"OutlineButton", HALF_SIZE)
	map.pressed.connect(func() -> void: sheet_action(&"map"))
	box.add_child(_pair(restart, map))
	box.add_child(_spacer(8))
	var quick := HBoxContainer.new()
	quick.alignment = BoxContainer.ALIGNMENT_CENTER
	quick.add_theme_constant_override("separation", 56)
	box.add_child(quick)
	_sound_button = _quick(quick, &"sound", "Sound", func() -> void: _toggle_setting("sound"))
	_haptics_button = _quick(quick, &"haptics", "Haptics", func() -> void: _toggle_setting("haptics"))
	_quick(quick, &"gear", "Settings", func() -> void: sheet_action(&"settings"))
	if DebugArgs.show_debug_ui():
		var debug := HBoxContainer.new()
		debug.alignment = BoxContainer.ALIGNMENT_CENTER
		debug.add_theme_constant_override("separation", 24)
		box.add_child(debug)
		for entry: Array in [["Previous", &"prev"], ["Next", &"next"], ["Tutorial", &"replay_tutorial"]]:
			var button := Button.new()
			button.text = entry[0]
			button.theme_type_variation = &"TextButton"
			button.add_theme_font_size_override("font_size", 36)
			button.focus_mode = Control.FOCUS_NONE
			button.custom_minimum_size = Vector2(0, 96)
			var action: StringName = entry[1]
			button.pressed.connect(func() -> void: sheet_action(action))
			debug.add_child(button)


## A round icon button with a caption under it, for the pause sheet's quick settings.
func _quick(parent: Container, kind: StringName, caption: String, action: Callable) -> IconButton:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	parent.add_child(column)
	var button := IconButton.make(kind)
	button.pressed.connect(action)
	column.add_child(button)
	var label := InkTheme.body(caption, Palette.TEXT_DIM)
	label.add_theme_font_size_override("font_size", 30)
	column.add_child(label)
	return button


func _toggle_setting(key: String) -> void:
	var store := Save.store
	store.set_setting(key, not bool(store.settings[key]))
	Save.apply_settings()
	_refresh_quick()


func _refresh_quick() -> void:
	if _sound_button == null:
		return
	var sound_on := bool(Save.store.settings["sound"])
	_sound_button.icon_kind = &"sound" if sound_on else &"sound_off"
	_sound_button.icon_color = Palette.TEXT if sound_on else Palette.TEXT_DIM
	_sound_button.queue_redraw()
	var haptics_on := bool(Save.store.settings["haptics"])
	_haptics_button.icon_color = Palette.TEXT if haptics_on else Palette.TEXT_DIM
	_haptics_button.queue_redraw()


func _build_result() -> void:
	_result = _dim_layer(RESULT_ALPHA)
	_result_box = _centered_box()
	_result.add_child(_result_box)


func _open_result() -> int:
	_overlay_generation += 1
	for child in _result_box.get_children():
		child.queue_free()
	for extra: Node in _result_extras:
		if is_instance_valid(extra):
			extra.queue_free()
	_result_extras.clear()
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


static func _set_buttons_input(root: Node, enabled: bool) -> void:
	for button in root.find_children("*", "BaseButton", true, false):
		(button as Control).mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE


func _icon_button(kind: StringName, text: String, variation: StringName, min_size: Vector2, pressed_signal: Signal) -> IconButton:
	var button := IconButton.make(kind, text, variation, min_size)
	button.pressed.connect(func() -> void: pressed_signal.emit())
	return button


func _pair(a: Control, b: Control) -> HBoxContainer:
	for half: Control in [a, b]:
		half.add_theme_font_size_override("font_size", 46)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	row.add_child(a)
	row.add_child(b)
	return row


func _padded_card(padding: int) -> StyleBoxFlat:
	var box := InkTheme.card()
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box


## Up to three stats side by side: a big light value over a small spaced label.
func _stats_card(cells: Array) -> PanelContainer:
	var card := PanelContainer.new()
	var style := _padded_card(32)
	card.add_theme_stylebox_override("panel", style)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	card.add_child(row)
	for i in cells.size():
		var cell: Array = cells[i]
		var column := VBoxContainer.new()
		column.custom_minimum_size = Vector2(260, 0)
		column.add_theme_constant_override("separation", 4)
		var value := InkTheme.title(cell[0])
		value.add_theme_font_size_override("font_size", 84)
		column.add_child(value)
		var label := InkTheme.caps_label(cell[1], Palette.TEXT_DIM)
		label.add_theme_font_override("font", InkTheme.spaced(InkTheme.SEMIBOLD, STAT_SPACING))
		label.add_theme_font_size_override("font_size", 28)
		column.add_child(label)
		row.add_child(column)
		if i < cells.size() - 1:
			var line := ColorRect.new()
			line.color = Palette.SURFACE_LINE
			line.custom_minimum_size = Vector2(2, 0)
			row.add_child(line)
	return card


## "More from us: Orbit Drift": a quiet card that opens the other game's store page.
func _promo_button(game: Dictionary) -> Button:
	var button := Button.new()
	button.text = "More from us:  %s  ›" % game["name"]
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = Vector2(0, PROMO_HEIGHT)
	button.add_theme_font_override("font", InkTheme.REGULAR)
	button.add_theme_font_size_override("font_size", 40)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, Palette.TEXT)
	for state in ["normal", "hover", "pressed"]:
		var style := InkTheme.card(int(PROMO_HEIGHT / 2.0))
		if state == "pressed":
			style.bg_color = Palette.SURFACE_PRESSED
		style.content_margin_left = 28
		style.content_margin_right = 40
		button.add_theme_stylebox_override(state, style)
	var icon: Texture2D = game.get("icon_texture")
	if icon != null:
		button.icon = icon
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", PROMO_ICON)
		button.add_theme_constant_override("h_separation", 20)
	button.pressed.connect(func() -> void: promo_pressed.emit(game))
	return button


## "3-day streak", and the new prism when a milestone was reached, in a pill with the flame.
func _streak_pill(streak: Dictionary) -> PanelContainer:
	var count: int = streak["count"]
	var skin: String = streak["skin"]
	var pill := PanelContainer.new()
	var style := InkTheme.card(48)
	style.content_margin_left = 32
	style.content_margin_right = 40
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	pill.add_theme_stylebox_override("panel", style)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	pill.add_child(row)
	var flame := Control.new()
	flame.custom_minimum_size = Vector2(56, 64)
	flame.draw.connect(func() -> void: InkIcon.draw(flame, &"flame", flame.size / 2.0, 52.0, Palette.TEXT))
	row.add_child(flame)
	var text := "%d-day streak" % count
	var color := Palette.TEXT
	if skin != "":
		text += " · New prism: %s" % Skins.get_skin(skin)["name"]
		color = Palette.item_color(1)
	var label := InkTheme.body(text, color)
	label.add_theme_font_size_override("font_size", 40)
	row.add_child(label)
	return pill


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
