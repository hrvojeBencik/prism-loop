extends GdUnitTestSuite

const DAY := 86400.0


func test_first_ask_needs_three_stars_past_the_first_levels() -> void:
	assert_bool(ReviewRule.should_ask(6, 3, 0, 0.0, 1000.0)).is_true()
	assert_bool(ReviewRule.should_ask(6, 2, 0, 0.0, 1000.0)).is_false()
	assert_bool(ReviewRule.should_ask(5, 3, 0, 0.0, 1000.0)).is_false()


func test_the_daily_challenge_never_asks() -> void:
	assert_bool(ReviewRule.should_ask(0, 3, 0, 0.0, 1000.0)).is_false()


func test_asks_are_a_month_apart_and_stop_after_three() -> void:
	var first := 1000.0
	assert_bool(ReviewRule.should_ask(20, 3, 1, first, first + 29.0 * DAY)).is_false()
	assert_bool(ReviewRule.should_ask(20, 3, 1, first, first + 30.0 * DAY)).is_true()
	assert_bool(ReviewRule.should_ask(20, 3, 3, first, first + 400.0 * DAY)).is_false()
