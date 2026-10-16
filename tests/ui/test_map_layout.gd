extends GdUnitTestSuite


func test_level_one_is_at_the_bottom_and_levels_rise() -> void:
	var one := MapLayout.node_position(1, 60, 1080.0)
	var two := MapLayout.node_position(2, 60, 1080.0)
	var sixty := MapLayout.node_position(60, 60, 1080.0)
	assert_float(one.y).is_greater(two.y)
	assert_float(sixty.y).is_less(two.y)
	assert_float(one.y).is_less(MapLayout.content_height(60))


func test_path_snakes_and_stays_on_screen() -> void:
	var xs := {}
	for n in range(1, 61):
		var p := MapLayout.node_position(n, 60, 1080.0)
		assert_float(p.x).is_between(MapLayout.MARGIN, 1080.0 - MapLayout.MARGIN)
		xs[roundi(p.x / 50.0)] = true
	assert_int(xs.size()).is_greater(3)


func test_world_starts() -> void:
	assert_bool(MapLayout.is_world_start(1)).is_true()
	assert_bool(MapLayout.is_world_start(16)).is_true()
	assert_bool(MapLayout.is_world_start(17)).is_false()


func test_no_current_level_once_every_level_is_won() -> void:
	assert_int(MapLayout.current_level(5, 60)).is_equal(5)
	assert_int(MapLayout.current_level(60, 60)).is_equal(60)
	assert_int(MapLayout.current_level(61, 60)).is_equal(0)


func test_top_level_clears_the_header_bar() -> void:
	var top := MapLayout.node_position(60, 60, 1080.0).y - LevelNode.RADIUS
	assert_float(top).is_greater_equal(MapLayout.BAR_HEIGHT + 20.0)
