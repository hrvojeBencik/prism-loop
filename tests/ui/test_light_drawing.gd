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


func test_drawing_paints_in_over_the_reveal() -> void:
	assert_int(LightDrawing.visible_count(0.0, 10)).is_equal(0)
	assert_int(LightDrawing.visible_count(LightDrawing.REVEAL_S / 2.0, 10)).is_equal(5)
	assert_int(LightDrawing.visible_count(LightDrawing.REVEAL_S, 10)).is_equal(10)
	assert_int(LightDrawing.visible_count(9.0, 10)).is_equal(10)
	assert_int(LightDrawing.visible_count(1.0, 0)).is_equal(0)


func test_fit_into_a_box_smaller_than_the_margin_is_identity() -> void:
	assert_bool(LightDrawing.fit(Rect2(0, 0, 100, 100), Vector2(30, 30), 20.0) == Transform2D.IDENTITY).is_true()
