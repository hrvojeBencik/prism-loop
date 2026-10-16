class_name SettingsSheet
extends CanvasLayer
## Settings: haptics, sound, reminder, prism skin. Music and Restore purchases arrive later.

signal closed

const ROW_SIZE := Vector2(760, 120)

## The save to edit; defaults to the shared one.
var store: SaveStore

var _root: ColorRect
var _box: VBoxContainer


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
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 24)
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.anchor_top = 0.5
	_box.anchor_bottom = 0.5
	_box.offset_left = -400.0
	_box.offset_right = 400.0
	_box.offset_top = -800.0
	_box.offset_bottom = 800.0
	_root.add_child(_box)
	Iap.finished.connect(func(_message: String) -> void:
		if _root.visible:
			_rebuild())


func open() -> void:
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
		button.custom_minimum_size = Vector2(ROW_SIZE.x, 96)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(select_skin.bind(id))
		_box.add_child(button)
	_box.add_child(InkTheme.caps_label("Ads", Palette.TEXT_DIM))
	if not store.ads_removed:
		_box.add_child(_row("Remove ads   %s" % Iap.PRICE_TEXT, &"remove_ads"))
	_box.add_child(_row("Restore purchases", &"restore"))
	var done := Button.new()
	done.text = "Done"
	done.custom_minimum_size = ROW_SIZE
	done.focus_mode = Control.FOCUS_NONE
	done.pressed.connect(close)
	_box.add_child(done)


func press(action: StringName) -> void:
	match action:
		&"remove_ads":
			Iap.buy_remove_ads()
		&"restore":
			Iap.restore()


func has_row(text: String) -> bool:
	for child in _box.get_children():
		if child is Button and not child.is_queued_for_deletion() and (child as Button).text == text:
			return true
	return false


func _row(text: String, action: StringName) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = &"TextButton"
	button.custom_minimum_size = Vector2(ROW_SIZE.x, 96)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(press.bind(action))
	return button
