extends GdUnitTestSuite


func test_toggle_changes_the_setting_and_skin_rows_show_locks() -> void:
	var store := SaveStore.new("user://test_settings_save.json", "user://none.cfg")
	store.reset()
	var sheet: SettingsSheet = auto_free(SettingsSheet.new())
	sheet.store = store
	add_child(sheet)
	sheet.open()
	sheet.toggle(&"sound")
	assert_bool(store.settings["sound"]).is_false()
	assert_bool(sheet.is_skin_selectable("ink")).is_true()
	assert_bool(sheet.is_skin_selectable("ember")).is_false()
	sheet.select_skin("ember")
	assert_str(store.settings["skin_id"]).is_equal("ink")
	store.unlocked_skins.append("ember")
	sheet.select_skin("ember")
	assert_str(store.settings["skin_id"]).is_equal("ember")


func test_remove_ads_row_hides_once_bought() -> void:
	var store := SaveStore.new("user://test_settings_save.json", "user://none.cfg")
	store.reset()
	var sheet: SettingsSheet = auto_free(SettingsSheet.new())
	sheet.store = store
	add_child(sheet)
	sheet.open()
	assert_bool(sheet.has_row("Remove ads   3.99 USD")).is_true()
	assert_bool(sheet.has_row("Restore purchases")).is_true()
	store.set_ads_removed(true)
	sheet.open()
	await get_tree().process_frame
	assert_bool(sheet.has_row("Remove ads   3.99 USD")).is_false()


func test_purchase_messages_are_shown() -> void:
	var store := SaveStore.new("user://test_settings_save.json", "user://none.cfg")
	store.reset()
	var sheet: SettingsSheet = auto_free(SettingsSheet.new())
	sheet.store = store
	add_child(sheet)
	sheet.open()
	Iap.finished.emit("Purchase failed")
	await get_tree().process_frame
	assert_str(sheet.message_text()).is_equal("Purchase failed")


func test_every_row_meets_the_48_dp_touch_minimum() -> void:
	var store := SaveStore.new("user://test_settings_save.json", "user://none.cfg")
	store.reset()
	var sheet: SettingsSheet = auto_free(SettingsSheet.new())
	sheet.store = store
	add_child(sheet)
	sheet.open()
	await get_tree().process_frame
	var buttons := sheet.find_children("*", "Button", true, false)
	assert_int(buttons.size()).is_greater(8)
	for button: Button in buttons:
		if not button.is_queued_for_deletion():
			assert_float(button.get_combined_minimum_size().y).is_greater_equal(SettingsSheet.TOUCH_MIN)


func test_privacy_row_shows_only_when_required() -> void:
	var store := SaveStore.new("user://test_settings_save.json", "user://none.cfg")
	store.reset()
	var sheet: SettingsSheet = auto_free(SettingsSheet.new())
	sheet.store = store
	sheet.privacy_required = func() -> bool: return false
	add_child(sheet)
	sheet.open()
	assert_bool(sheet.has_row("Privacy choices")).is_false()
	sheet.privacy_required = func() -> bool: return true
	sheet.open()
	assert_bool(sheet.has_row("Privacy choices")).is_true()
