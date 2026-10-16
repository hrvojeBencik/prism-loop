extends GdUnitTestSuite


func test_tonight_when_no_win_yet() -> void:
	assert_str(ReminderRule.next_fire("2026-10-16", 10, false, 3, true)).is_equal("2026-10-16")


func test_tomorrow_after_a_win_or_after_seven() -> void:
	assert_str(ReminderRule.next_fire("2026-10-16", 10, true, 3, true)).is_equal("2026-10-17")
	assert_str(ReminderRule.next_fire("2026-10-16", 20, false, 3, true)).is_equal("2026-10-17")


func test_none_without_streak_or_when_off() -> void:
	assert_str(ReminderRule.next_fire("2026-10-16", 10, false, 0, true)).is_equal("")
	assert_str(ReminderRule.next_fire("2026-10-16", 10, false, 3, false)).is_equal("")


func test_text_names_the_streak() -> void:
	assert_str(ReminderRule.text(5)).is_equal("Keep your 5-day streak alive")


func test_no_reminder_tomorrow_for_a_streak_that_ends_tonight() -> void:
	assert_str(ReminderRule.next_fire("2026-10-16", 20, false, 3, true, 0)).is_equal("")
	assert_str(ReminderRule.next_fire("2026-10-16", 20, false, 3, true, 1)).is_equal("2026-10-17")
	assert_str(ReminderRule.next_fire("2026-10-16", 20, true, 3, true, 0)).is_equal("2026-10-17")
