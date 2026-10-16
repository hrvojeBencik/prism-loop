extends GdUnitTestSuite


func _sheet() -> StreakSheet:
	var sheet: StreakSheet = auto_free(StreakSheet.new())
	add_child(sheet)
	return sheet


func test_explains_the_streak_and_freezes() -> void:
	var streak := StreakModel.new()
	streak.count = 4
	streak.freezes = 1
	var sheet := _sheet()
	sheet.open(streak, "2026-10-17")
	var texts := sheet.texts()
	assert_bool(texts.has("4-day streak")).is_true()
	assert_bool(texts.any(func(t: String) -> bool: return t.contains("saves your streak on a day you miss"))).is_true()
	assert_bool(sheet.has_earn_button()).is_true()


func test_no_ad_offer_when_freezes_are_full_or_earned_today() -> void:
	var streak := StreakModel.new()
	streak.freezes = StreakModel.MAX_FREEZES
	var sheet := _sheet()
	sheet.open(streak, "2026-10-17")
	assert_bool(sheet.has_earn_button()).is_false()
	streak.freezes = 0
	streak.last_ad_freeze_date = "2026-10-17"
	sheet.open(streak, "2026-10-17")
	await get_tree().process_frame
	assert_bool(sheet.has_earn_button()).is_false()


func test_earn_button_calls_back_and_got_it_closes() -> void:
	var streak := StreakModel.new()
	var sheet := _sheet()
	var asked := [0]
	sheet.earn = func() -> void: asked[0] += 1
	sheet.open(streak, "2026-10-17")
	for button: Button in sheet.find_children("*", "Button", true, false):
		if button.text == StreakSheet.EARN_TEXT:
			button.pressed.emit()
	assert_int(asked[0]).is_equal(1)
	for button: Button in sheet.find_children("*", "Button", true, false):
		if button.text == "Got it":
			button.pressed.emit()
	assert_bool(sheet.is_open()).is_false()


func test_next_goal_names_the_next_prism() -> void:
	assert_str(StreakSheet.next_goal(0)).is_equal("3 more days to Ember")
	assert_str(StreakSheet.next_goal(6)).is_equal("1 more day to Tide")
	assert_str(StreakSheet.next_goal(30)).is_empty()
