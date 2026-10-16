extends GdUnitTestSuite


func test_half_or_more_free_is_normal() -> void:
	assert_int(Danger.level_for(7, 14)).is_equal(Danger.Level.NORMAL)
	assert_int(Danger.level_for(14, 14)).is_equal(Danger.Level.NORMAL)


func test_below_half_free_is_warning() -> void:
	assert_int(Danger.level_for(6, 14)).is_equal(Danger.Level.WARNING)
	assert_int(Danger.level_for(3, 14)).is_equal(Danger.Level.WARNING)


func test_two_or_fewer_free_is_danger() -> void:
	assert_int(Danger.level_for(2, 14)).is_equal(Danger.Level.DANGER)
	assert_int(Danger.level_for(0, 14)).is_equal(Danger.Level.DANGER)
