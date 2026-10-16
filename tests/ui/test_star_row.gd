extends GdUnitTestSuite


func test_fill_wipes_from_the_bottom() -> void:
	var star := StarRow.star_points(50.0)
	assert_array(StarRow.fill_polygons(star, 0.0)).is_empty()
	var top := INF
	var bottom := -INF
	for p in star:
		top = minf(top, p.y)
		bottom = maxf(bottom, p.y)
	var line := bottom - (bottom - top) * 0.5
	var half := StarRow.fill_polygons(star, 0.5)
	assert_bool(half.is_empty()).is_false()
	for poly in half:
		for p in poly:
			assert_float(p.y).is_greater_equal(line - 0.01)
	assert_bool(StarRow.fill_polygons(star, 1.0).is_empty()).is_false()
