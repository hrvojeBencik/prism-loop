extends GdUnitTestSuite


func test_time_is_minutes_and_seconds() -> void:
	assert_str(ResultFormat.time(72.4)).is_equal("1:12")
	assert_str(ResultFormat.time(9.0)).is_equal("0:09")


func test_closest_call_combo_and_progress() -> void:
	assert_str(ResultFormat.closest_call(3)).is_equal("3 free")
	assert_str(ResultFormat.combo(9)).is_equal("×9")
	assert_str(ResultFormat.progress(18, 24)).is_equal("18 of 24 sorted")
