extends GdUnitTestSuite


func test_stadium_starts_and_ends_at_bottom_center() -> void:
	var curve := TrackShapes.stadium(Vector2(540, 800), Vector2(860, 1060), 260.0)
	var start := curve.get_point_position(0)
	var end := curve.get_point_position(curve.point_count - 1)
	assert_vector(start).is_equal(Vector2(540, 1330))
	assert_vector(end).is_equal(Vector2(540, 1330))


func test_stadium_length_matches_geometry() -> void:
	var curve := TrackShapes.stadium(Vector2(540, 800), Vector2(860, 1060), 260.0)
	var expected := 2.0 * (860 - 520) + 2.0 * (1060 - 520) + TAU * 260.0
	assert_float(curve.get_baked_length()).is_equal_approx(expected, expected * 0.01)


func test_stadium_runs_clockwise_from_bottom_center() -> void:
	var curve := TrackShapes.stadium(Vector2(540, 800), Vector2(860, 1060), 260.0)
	var length := curve.get_baked_length()
	# A quarter of the way along, the point is on the left half of the screen.
	assert_float(curve.sample_baked(length * 0.25).x).is_less(540.0)
	# Half way along, the point is the top centre.
	var top := curve.sample_baked(length * 0.5)
	assert_float(top.x).is_equal_approx(540.0, 2.0)
	assert_float(top.y).is_equal_approx(270.0, 2.0)
