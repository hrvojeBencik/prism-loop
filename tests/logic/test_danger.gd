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


func test_brake_is_off_at_sixty_percent_free_or_more() -> void:
	assert_float(Danger.brake(9, 14)).is_equal(1.0)
	assert_float(Danger.brake(14, 14)).is_equal(1.0)


func test_brake_bottoms_out_at_two_free() -> void:
	assert_float(Danger.brake(2, 14)).is_equal_approx(0.45, 0.0001)
	assert_float(Danger.brake(0, 14)).is_equal_approx(0.45, 0.0001)


func test_brake_eases_in_between() -> void:
	# 5 of 14 free: (8.4 - 5) / (8.4 - 2) of the way from 1.0 to 0.45.
	assert_float(Danger.brake(5, 14)).is_equal_approx(1.0 - 0.55 * 3.4 / 6.4, 0.0001)
