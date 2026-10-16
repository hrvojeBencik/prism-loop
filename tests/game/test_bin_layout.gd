extends GdUnitTestSuite


func test_arc_is_centred_and_middle_sags() -> void:
	var three := BinLayout.positions(3, 540.0, 1640.0, 236.0, 40.0)
	assert_float(three[0].x + three[2].x).is_equal_approx(1080.0, 0.001)
	assert_float(three[1].x).is_equal_approx(540.0, 0.001)
	assert_float(three[1].y).is_equal_approx(1680.0, 0.001)
	assert_float(three[0].y).is_equal_approx(1640.0, 0.001)
	var four := BinLayout.positions(4, 540.0, 1640.0, 236.0, 40.0)
	assert_float(four[0].x).is_greater(0.0)
	assert_float(four[3].x).is_less(1080.0)
	assert_float(four[1].y).is_greater(four[0].y)


func test_two_bins_sit_level() -> void:
	var two := BinLayout.positions(2, 540.0, 1640.0, 236.0, 40.0)
	assert_float(two[0].y).is_equal(two[1].y)


func test_five_bins_fit_the_screen() -> void:
	var spacing := BinLayout.fit_spacing(5, 236.0, 170.0, 1040.0)
	assert_float(spacing * 4.0 + 170.0).is_less_equal(1040.0)
	assert_float(BinLayout.fit_spacing(3, 236.0, 200.0, 1040.0)).is_equal(236.0)
