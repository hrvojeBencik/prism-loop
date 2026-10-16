extends GdUnitTestSuite


func test_notch_inset_scales_to_viewport() -> void:
	# Phone 1080x2340 window, viewport 1080x2340, notch 120 px.
	var inset := SafeArea.top_inset(Rect2i(0, 120, 1080, 2220), Vector2i(1080, 2340), Vector2(1080, 2340))
	assert_float(inset).is_equal_approx(120.0, 0.001)
	# Same phone, viewport scaled to half the pixels.
	inset = SafeArea.top_inset(Rect2i(0, 120, 1080, 2220), Vector2i(1080, 2340), Vector2(540, 1170))
	assert_float(inset).is_equal_approx(60.0, 0.001)


func test_no_notch_gives_zero_inset() -> void:
	assert_float(SafeArea.top_inset(Rect2i(0, 0, 1080, 2340), Vector2i(1080, 2340), Vector2(1080, 2340))).is_equal(0.0)
	assert_float(SafeArea.top_inset(Rect2i(0, 50, 0, 0), Vector2i(0, 0), Vector2(1080, 1920))).is_equal(0.0)
