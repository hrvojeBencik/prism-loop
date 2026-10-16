class_name SettingsSheet
extends CanvasLayer
## Settings: haptics, sound, reminder, prism skin. Music and Restore purchases arrive later.

signal closed

## 48 dp at the 1080-unit-wide base resolution on a 412 dp phone (spec "Touch targets").
const TOUCH_MIN := 126.0
const ROW_SIZE := Vector2(760, TOUCH_MIN)

## The save to edit; defaults to the shared one.
var store: SaveStore
## Whether to show "Privacy choices"; tests replace it.
var privacy_required := func() -> bool: return Ads.privacy_options_required()

var _root: ColorRect
var _box: VBoxContainer
## The last purchase result ("Purchase failed", "Ads removed", ...), shown under the Ads rows.
var _message := ""


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	if store == null:
		store = Save.store
	_root = ColorRect.new()
	_root.color = Palette.BACKGROUND
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = InkTheme.build()
	_root.visible = false
	add_child(_root)
	# The rows are taller than a short screen, so the sheet scrolls.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 120.0
	scroll.offset_bottom = -(TOUCH_MIN + 120.0)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	center.add_child(_box)
	# Done stays on screen below the scrolling rows.
	var done := Button.new()
	done.text = "Done"
	done.custom_minimum_size = ROW_SIZE
	done.focus_mode = Control.FOCUS_NONE
	done.pressed.connect(close)
	_root.add_child(done)
	done.anchor_left = 0.5
	done.anchor_right = 0.5
	done.anchor_top = 1.0
	done.anchor_bottom = 1.0
	done.offset_left = -ROW_SIZE.x / 2.0
	done.offset_right = ROW_SIZE.x / 2.0
	done.offset_top = -(TOUCH_MIN + 80.0)
	done.offset_bottom = -80.0
	Iap.finished.connect(func(message: String) -> void:
		_message = message
		if _root.visible:
			_rebuild())


func open() -> void:
	_message = ""
	_rebuild()
	_root.visible = true


func close() -> void:
	_root.visible = false
	closed.emit()


func toggle(key: StringName) -> void:
	var name := String(key)
	var value: bool = store.settings[name]
	store.set_setting(name, not value)
	_apply()
	_rebuild()


func is_skin_selectable(id: String) -> bool:
	return store.unlocked_skins.has(id)


func select_skin(id: String) -> void:
	if not is_skin_selectable(id):
		return
	store.set_setting("skin_id", id)
	_apply()
	_rebuild()


func _apply() -> void:
	if store == Save.store:
		Save.apply_settings()


func _rebuild() -> void:
	for child in _box.get_children():
		child.queue_free()
	_box.add_child(InkTheme.caps_label("Settings", Palette.TEXT_DIM))
	for key: StringName in [&"haptics", &"sound", &"reminder"]:
		var on: bool = store.settings[String(key)]
		var button := Button.new()
		button.text = "%s   %s" % [String(key).capitalize(), "On" if on else "Off"]
		button.theme_type_variation = &"OutlineButton"
		button.custom_minimum_size = ROW_SIZE
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(toggle.bind(key))
		_box.add_child(button)
	_box.add_child(InkTheme.caps_label("Prism", Palette.TEXT_DIM))
	for skin: Dictionary in Skins.ALL:
		var id: String = skin["id"]
		var button := Button.new()
		var selected: bool = store.settings["skin_id"] == id
		if is_skin_selectable(id):
			button.text = ("● " if selected else "") + str(skin["name"])
		else:
			button.text = "%s   %d-day streak" % [skin["name"], int(skin["days"])]
			button.disabled = true
		button.theme_type_variation = &"TextButton"
		button.custom_minimum_size = ROW_SIZE
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(select_skin.bind(id))
		_box.add_child(button)
	_box.add_child(InkTheme.caps_label("Ads", Palette.TEXT_DIM))
	if not store.ads_removed:
		_box.add_child(_row("Remove ads   %s" % Iap.PRICE_TEXT, &"remove_ads"))
	_box.add_child(_row("Restore purchases", &"restore"))
	if privacy_required.call():
		_box.add_child(_row("Privacy choices", &"privacy"))
	if _message != "":
		_box.add_child(InkTheme.body(_message, Palette.TEXT_DIM))


func press(action: StringName) -> void:
	match action:
		&"remove_ads":
			Iap.buy_remove_ads()
		&"restore":
			Iap.restore()
		&"privacy":
			Ads.show_privacy_options()


func has_row(text: String) -> bool:
	for child in _box.get_children():
		if child is Button and not child.is_queued_for_deletion() and (child as Button).text == text:
			return true
	return false


func _row(text: String, action: StringName) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = &"TextButton"
	button.custom_minimum_size = ROW_SIZE
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(press.bind(action))
	return button


func message_text() -> String:
	return _message
