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
