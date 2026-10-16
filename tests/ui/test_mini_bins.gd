extends GdUnitTestSuite


func test_share_is_count_over_target() -> void:
	assert_float(MiniBins.share({"color": 0, "count": 3, "target": 6})).is_equal_approx(0.5, 0.0001)
	assert_float(MiniBins.share({"color": 0, "count": 9, "target": 6})).is_equal(1.0)
	assert_float(MiniBins.share({"color": 0, "count": 0, "target": 0})).is_equal(0.0)
