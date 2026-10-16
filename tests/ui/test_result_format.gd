extends GdUnitTestSuite


func test_time_is_minutes_and_seconds() -> void:
	assert_str(ResultFormat.time(72.4)).is_equal("1:12")
	assert_str(ResultFormat.time(9.0)).is_equal("0:09")


func test_closest_call_combo_and_progress() -> void:
	assert_str(ResultFormat.closest_call(3)).is_equal("3 free")
	assert_str(ResultFormat.combo(9)).is_equal("×9")
	assert_str(ResultFormat.progress(18, 24)).is_equal("18 of 24 sorted")


func test_lose_title_rewards_being_close() -> void:
	assert_str(ResultFormat.lose_title(18, 24)).is_equal("So close")
	assert_str(ResultFormat.lose_title(17, 24)).is_equal("Belt full")


func test_sorts_left_is_singular_for_one() -> void:
	assert_str(ResultFormat.sorts_left(1)).is_equal("1 sort from clear")
	assert_str(ResultFormat.sorts_left(4)).is_equal("4 sorts from clear")
