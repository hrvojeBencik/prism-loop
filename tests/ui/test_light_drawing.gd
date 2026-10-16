extends GdUnitTestSuite


func test_fit_scales_bounds_into_size_and_centres() -> void:
	var t := LightDrawing.fit(Rect2(100, 200, 800, 1000), Vector2(500, 500), 20.0)
	var center := t * Vector2(500, 700)
	assert_float(center.x).is_equal_approx(250.0, 0.01)
	assert_float(center.y).is_equal_approx(250.0, 0.01)
	var top := t * Vector2(500, 200)
	assert_float(top.y).is_equal_approx(20.0, 0.01)


func test_fit_with_empty_bounds_is_identity() -> void:
	assert_bool(LightDrawing.fit(Rect2(), Vector2(500, 500), 20.0) == Transform2D.IDENTITY).is_true()
