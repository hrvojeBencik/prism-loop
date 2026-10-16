class_name StreakSheet
extends CanvasLayer
## Explains the daily streak and freezes: days in a row, the prism milestones, how many freezes
## the player holds and how to get more. Opened from the map's streak chip.

signal closed

const WIDTH := 920.0
const FADE_S := 0.2
const MILESTONES_SIZE := Vector2(WIDTH, 200)
const EARN_TEXT := "Watch an ad · +1 freeze"

## Called when the player asks for an ad freeze; the map shows the ad and refreshes.
var earn := Callable()

var _root: ColorRect
var _box: VBoxContainer
var _streak: StreakModel
var _today := ""


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = ColorRect.new()
	_root.color = Color(Palette.BACKGROUND, 0.98)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = InkTheme.build()
	_root.visible = false
	_root.gui_input.connect(func(event: InputEvent) -> void:
		var touch := event as InputEventMouseButton
		if touch and touch.pressed and touch.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(_root)
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 28)
	_root.add_child(_box)
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func open(streak: StreakModel, today: String) -> void:
	_streak = streak
	_today = today
	_rebuild()
	_root.visible = true
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, FADE_S)


func close() -> void:
	if not _root.visible:
		return
	_root.visible = false
	closed.emit()


func is_open() -> bool:
	return _root.visible


func has_earn_button() -> bool:
	for button in _box.find_children("*", "Button", true, false):
		if (button as Button).text == EARN_TEXT and not button.is_queued_for_deletion():
			return true
	return false


func texts() -> Array[String]:
	var result: Array[String] = []
	for label in _box.find_children("*", "Label", true, false):
		if not label.is_queued_for_deletion():
			result.append((label as Label).text)
	return result


func _rebuild() -> void:
	for child in _box.get_children():
		child.queue_free()
	var flame := Control.new()
	flame.custom_minimum_size = Vector2(0, 170)
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flame.draw.connect(func() -> void: InkIcon.draw(flame, &"flame", flame.size / 2.0, 150.0, Palette.TEXT))
	_box.add_child(flame)
	var count := _streak.count
	var title := InkTheme.title("%d-day streak" % count if count > 0 else "No streak yet")
	title.add_theme_font_size_override("font_size", 112)
	_box.add_child(title)
	_box.add_child(_wrapped("Win at least one level every day.\nEach day in a row adds one to your streak."))
	var goal := next_goal(_streak.count)
	if goal != "":
		var line := InkTheme.body(goal, Palette.item_color(1))
		line.add_theme_font_size_override("font_size", 40)
		_box.add_child(line)
	var milestones := Control.new()
	milestones.custom_minimum_size = MILESTONES_SIZE
	milestones.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	milestones.mouse_filter = Control.MOUSE_FILTER_IGNORE
	milestones.draw.connect(_draw_milestones.bind(milestones))
	_box.add_child(milestones)
	var freezes := PanelContainer.new()
	freezes.add_theme_stylebox_override("panel", InkTheme.card())
	freezes.custom_minimum_size = Vector2(WIDTH, 0)
	freezes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	freezes.mouse_filter = Control.MOUSE_FILTER_STOP
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 16)
	freezes.add_child(inner)
	var head := Control.new()
	head.custom_minimum_size = Vector2(WIDTH, 120)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var held := _streak.freezes
	head.draw.connect(func() -> void:
		InkIcon.draw(head, &"frost", Vector2(80, 66), 56.0, Palette.FROST)
		head.draw_string(InkTheme.SEMIBOLD, Vector2(140, 82), "Streak freezes", HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Palette.TEXT)
		head.draw_string(InkTheme.SEMIBOLD, Vector2(WIDTH - 220, 82), "%d of %d" % [held, StreakModel.MAX_FREEZES],
			HORIZONTAL_ALIGNMENT_RIGHT, 160, 48, Palette.FROST if held > 0 else Palette.TEXT_DIM))
	inner.add_child(head)
	var explain := _wrapped("A freeze saves your streak on a day you miss.\nYou get 1 free every Monday.")
	explain.custom_minimum_size = Vector2(WIDTH - 80, 0)
	inner.add_child(explain)
	if _streak.can_earn_ad_freeze(_today):
		var watch := IconButton.make(&"play", EARN_TEXT, &"OutlineButton", Vector2(760, 140))
		watch.add_theme_font_size_override("font_size", 46)
		watch.pressed.connect(func() -> void:
			if earn.is_valid():
				earn.call())
		inner.add_child(watch)
	else:
		var why := "You hold the most freezes" if held >= StreakModel.MAX_FREEZES else "Watch another ad tomorrow for one more"
		inner.add_child(_wrapped(why))
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 24)
	inner.add_child(pad)
	_box.add_child(freezes)
	var got_it := Button.new()
	got_it.text = "Got it"
	got_it.custom_minimum_size = Vector2(760, 150)
	got_it.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	got_it.focus_mode = Control.FOCUS_NONE
	got_it.pressed.connect(close)
	_box.add_child(got_it)


## "2 more days to Ember": the next prism milestone, or "" once every prism is earned.
static func next_goal(count: int) -> String:
	for days: int in StreakModel.MILESTONES:
		if count < days:
			var name: String = Skins.get_skin(Skins.for_milestone(days))["name"]
			var left := days - count
			return "%d more day%s to %s" % [left, "" if left == 1 else "s", name]
	return ""


func _draw_milestones(canvas: Control) -> void:
	var y := 60.0
	var left := 120.0
	var step := (canvas.size.x - 2.0 * left) / 3.0
	canvas.draw_line(Vector2(left, y), Vector2(left + step * 3.0, y), Palette.SURFACE_LINE, 4.0, true)
	for i in StreakModel.MILESTONES.size():
		var days: int = StreakModel.MILESTONES[i]
		var skin := Skins.get_skin(Skins.for_milestone(days))
		var at := Vector2(left + step * i, y)
		var reached := _streak.count >= days or _streak.best >= days
		var rim: Color = skin["rim"]
		canvas.draw_circle(at, 34.0, Palette.BACKGROUND)
		canvas.draw_arc(at, 28.0, 0.0, TAU, 48, rim if reached else Palette.LINE, 10.0, true)
		if not reached:
			InkIcon.draw(canvas, &"lock", at, 28.0, Palette.TEXT_DIM)
		canvas.draw_string(InkTheme.SEMIBOLD, at + Vector2(-90, 84), "%d days" % days, HORIZONTAL_ALIGNMENT_CENTER, 180, 34, Palette.TEXT)
		canvas.draw_string(InkTheme.REGULAR, at + Vector2(-90, 128), str(skin["name"]), HORIZONTAL_ALIGNMENT_CENTER, 180, 32, Palette.TEXT_DIM)


func _wrapped(text: String) -> Label:
	var label := InkTheme.body(text, Palette.TEXT_DIM)
	label.add_theme_font_size_override("font_size", 40)
	return label
