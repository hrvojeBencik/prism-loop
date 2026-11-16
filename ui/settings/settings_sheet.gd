class_name SettingsSheet
extends CanvasLayer
## Settings: sound, haptics and reminder switches, prism skins, purchases, the developer's other
## games, rating, sharing and privacy.
## Grouped cards on the background, a close button in the header and Done within thumb reach.

signal closed

## 48 dp at the 1080-unit-wide base resolution on a 412 dp phone (spec "Touch targets").
const TOUCH_MIN := 126.0
const CARD_WIDTH := 920.0
const ROW_SIZE := Vector2(760, TOUCH_MIN)
const HEADER := 220.0
const FADE_S := 0.2
## Project setting with the public privacy policy URL; the row hides while it is empty.
const PRIVACY_URL_SETTING := "prism_loop/privacy_url"

## The save to edit; defaults to the shared one.
var store: SaveStore
## Whether to show "Privacy choices"; tests replace it.
var privacy_required := func() -> bool: return Ads.privacy_options_required()

var _root: ColorRect
var _box: VBoxContainer
## The last purchase result ("Purchase failed", "Ads removed", ...), shown under Purchases.
var _message := ""


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	if store == null:
		store = Save.store
	var inset := SafeArea.top_inset(DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(), get_viewport().get_visible_rect().size)
	_root = ColorRect.new()
	_root.color = Palette.BACKGROUND
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = InkTheme.build()
	_root.visible = false
	add_child(_root)
	var title := InkTheme.title("Settings")
	title.add_theme_font_size_override("font_size", 96)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.position = Vector2(80.0, 70.0 + inset)
	_root.add_child(title)
	var close_button := IconButton.make(&"close")
	close_button.pressed.connect(close)
	_root.add_child(close_button)
	close_button.anchor_left = 1.0
	close_button.anchor_right = 1.0
	close_button.offset_left = -80.0 - IconButton.ROUND
	close_button.offset_right = -80.0
	close_button.offset_top = 74.0 + inset
	close_button.offset_bottom = 74.0 + inset + IconButton.ROUND
	# The cards are taller than a short screen, so they scroll between the header and Done.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = HEADER + inset
	scroll.offset_bottom = -(TOUCH_MIN + 120.0)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(center)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 20)
	_box.mouse_filter = Control.MOUSE_FILTER_PASS
	center.add_child(_box)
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
	# The list and its icons arrive from the website a moment after launch.
	MoreGames.changed.connect(func() -> void:
		if _root.visible:
			_rebuild())


func open() -> void:
	_message = ""
	_rebuild()
	_root.visible = true
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, FADE_S)


func close() -> void:
	_root.visible = false
	closed.emit()


func is_open() -> bool:
	return _root.visible


func toggle(key: StringName) -> void:
	var name := String(key)
	var value: bool = store.settings[name]
	store.set_setting(name, not value)
	_apply()
	for row in _rows():
		if row.get_meta("setting", &"") == key:
			row.set_on(not value, true)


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
	_section("Game")
	var game: Array = []
	# The daily reminder row returns once a notification plugin delivers it (it only logs today).
	for entry: Array in [[&"sound", &"sound", "Sound", ""], [&"haptics", &"haptics", "Haptics", ""]]:
		var row := InkRow.make(entry[1], entry[2], InkRow.Accessory.SWITCH, CARD_WIDTH)
		row.subtitle = entry[3]
		row.set_meta("setting", entry[0])
		row.set_on(store.settings[String(entry[0])])
		row.pressed.connect(toggle.bind(entry[0]))
		game.append(row)
	_box.add_child(InkRow.card(game))
	_section("Prism")
	var skins := PanelContainer.new()
	skins.add_theme_stylebox_override("panel", InkTheme.card())
	skins.custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	var swatches := HBoxContainer.new()
	swatches.alignment = BoxContainer.ALIGNMENT_CENTER
	swatches.add_theme_constant_override("separation", 0)
	skins.add_child(swatches)
	for skin: Dictionary in Skins.ALL:
		var id: String = skin["id"]
		var swatch := SkinSwatch.make(skin, is_skin_selectable(id), store.settings["skin_id"] == id)
		swatch.pressed.connect(select_skin.bind(id))
		swatches.add_child(swatch)
	_box.add_child(skins)
	_box.add_child(_note("Win on more days in a row to unlock prisms"))
	if Iap.is_available():
		_purchases()
	_more_games()
	_about()


func _purchases() -> void:
	_section("Purchases")
	var buy: Array = []
	if not store.ads_removed:
		var remove := InkRow.make(&"noads", "Remove ads", InkRow.Accessory.VALUE, CARD_WIDTH)
		remove.value_text = Iap.price_text()
		remove.pressed.connect(press.bind(&"remove_ads"))
		buy.append(remove)
	var restore := InkRow.make(&"restart", "Restore purchases", InkRow.Accessory.CHEVRON, CARD_WIDTH)
	restore.pressed.connect(press.bind(&"restore"))
	buy.append(restore)
	_box.add_child(InkRow.card(buy))
	if _message != "":
		_box.add_child(_note(_message))


## The developer's other games; the section is absent until the website lists one.
func _more_games() -> void:
	if MoreGames.games.is_empty():
		return
	_section("More games")
	var rows: Array = []
	for game: Dictionary in MoreGames.games:
		var row := InkRow.make(&"play", game["name"], InkRow.Accessory.CHEVRON, CARD_WIDTH)
		row.subtitle = game["tagline"]
		row.icon_texture = MoreGames.icon(game["id"])
		row.pressed.connect(func() -> void: MoreGames.open(game, &"settings"))
		rows.append(row)
	_box.add_child(InkRow.card(rows))


func _about() -> void:
	var rows: Array = []
	var rate := InkRow.make(&"star", "Rate Prism Loop", InkRow.Accessory.CHEVRON, CARD_WIDTH)
	rate.pressed.connect(press.bind(&"rate"))
	rows.append(rate)
	if Sharing.is_available():
		var share := InkRow.make(&"share", "Share with a friend", InkRow.Accessory.CHEVRON, CARD_WIDTH)
		share.pressed.connect(press.bind(&"share"))
		rows.append(share)
	if privacy_required.call():
		var privacy := InkRow.make(&"shield", "Privacy choices", InkRow.Accessory.CHEVRON, CARD_WIDTH)
		privacy.pressed.connect(press.bind(&"privacy"))
		rows.append(privacy)
	var url := str(ProjectSettings.get_setting(PRIVACY_URL_SETTING, ""))
	if url != "":
		var policy := InkRow.make(&"shield", "Privacy policy", InkRow.Accessory.CHEVRON, CARD_WIDTH)
		policy.pressed.connect(func() -> void: OS.shell_open(url))
		rows.append(policy)
	if not rows.is_empty():
		_section("About")
		_box.add_child(InkRow.card(rows))
	var version := _note("Prism Loop %s" % ProjectSettings.get_setting("application/config/version", ""))
	version.add_theme_font_size_override("font_size", 30)
	_box.add_child(version)


func press(action: StringName) -> void:
	match action:
		&"remove_ads":
			Iap.buy_remove_ads()
		&"restore":
			Iap.restore()
		&"privacy":
			Ads.show_privacy_options()
		&"rate":
			Review.open_store_page()
		&"share":
			Sharing.share_app()


func has_row(text: String) -> bool:
	for row in _rows():
		if row.title == text:
			return true
	return false


func message_text() -> String:
	return _message


func _rows() -> Array[InkRow]:
	var rows: Array[InkRow] = []
	for node in _box.find_children("*", "InkRow", true, false):
		if not node.is_queued_for_deletion():
			rows.append(node)
	return rows


func _section(text: String) -> void:
	var label := InkTheme.caps_label(text, Palette.TEXT_DIM)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.custom_minimum_size = Vector2(CARD_WIDTH, 96.0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_box.add_child(label)


func _note(text: String) -> Label:
	var label := InkTheme.body(text, Palette.TEXT_DIM)
	label.add_theme_font_size_override("font_size", 36)
	label.custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	return label
