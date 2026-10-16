extends GdUnitTestSuite

const INNER := Rect2(-52, -85, 104, 170)


func test_liquid_polygon_is_valid_at_tiny_fill_with_full_wobble() -> void:
	for t in [0.0, 0.1, 0.25, 0.4]:
		var points := BinView.liquid_polygon(INNER, 0.002, 1.0, t)
		if points.is_empty():
			continue
		assert_bool(Geometry2D.triangulate_polygon(points).is_empty()).is_false()


func test_liquid_polygon_is_valid_when_full_and_wobbling() -> void:
	var points := BinView.liquid_polygon(INNER, 1.0, 1.0, 0.3)
	assert_bool(Geometry2D.triangulate_polygon(points).is_empty()).is_false()


func test_liquid_stays_inside_the_bin() -> void:
	var points := BinView.liquid_polygon(INNER, 0.05, 1.0, 0.2)
	for p in points:
		assert_float(p.y).is_less_equal(INNER.end.y)
