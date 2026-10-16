extends GdUnitTestSuite


func test_each_colour_has_its_own_shape() -> void:
	var shapes := {}
	for id in 4:
		shapes[Palette.shape_for(id)] = true
	assert_int(shapes.size()).is_equal(4)


func test_shape_point_counts() -> void:
	assert_int(Palette.shape_points(Palette.Shape.TRIANGLE, 30.0).size()).is_equal(3)
	assert_int(Palette.shape_points(Palette.Shape.SQUARE, 30.0).size()).is_equal(4)
	assert_int(Palette.shape_points(Palette.Shape.HEXAGON, 30.0).size()).is_equal(6)
	assert_int(Palette.shape_points(Palette.Shape.CIRCLE, 30.0).size()).is_equal(32)


func test_colours_match_design_doc() -> void:
	assert_str(Palette.item_color(0).to_html(false)).is_equal("ff4d6d")
	assert_str(Palette.item_color(3).to_html(false)).is_equal("4d9dff")
	assert_str(Palette.BACKGROUND.to_html(false)).is_equal("0e0f1a")
