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
	assert_str(Palette.BACKGROUND.to_html(false)).is_equal("0b0b0d")
	assert_str(Palette.BELT.to_html(false)).is_equal("1d1d21")
	assert_str(Palette.LINE.to_html(false)).is_equal("3a3a40")
	assert_str(Palette.SOCKET.to_html(false)).is_equal("2c2c30")
	assert_str(Palette.TEXT_DIM.to_html(false)).is_equal("8e8e93")
	assert_str(Palette.TEXT.to_html(false)).is_equal("f5f5f7")
	assert_str(Palette.WARNING.to_html(false)).is_equal("ff9f0a")
	assert_str(Palette.DANGER.to_html(false)).is_equal("ff375f")
	assert_str(Palette.item_color(0).to_html(false)).is_equal("ff375f")
	assert_str(Palette.item_color(1).to_html(false)).is_equal("ffd60a")
	assert_str(Palette.item_color(2).to_html(false)).is_equal("30d158")
	assert_str(Palette.item_color(3).to_html(false)).is_equal("0a84ff")


func test_bomb_and_debris_have_their_own_look() -> void:
	assert_int(Palette.shape_for(ItemState.TRASH)).is_equal(Palette.Shape.CROSS)
	assert_int(Palette.shape_for(ItemState.DEBRIS)).is_equal(Palette.Shape.SHARD)
	assert_int(Palette.shape_points(Palette.Shape.CROSS, 30.0).size()).is_equal(12)
	assert_int(Palette.shape_points(Palette.Shape.SHARD, 30.0).size()).is_equal(4)
	assert_str(Palette.item_color(ItemState.TRASH).to_html(false)).is_equal("8e8e93")
	assert_str(Palette.item_color(ItemState.DEBRIS).to_html(false)).is_equal("3a3a40")
