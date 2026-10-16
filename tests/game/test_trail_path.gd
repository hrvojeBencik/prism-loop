extends GdUnitTestSuite

var _curve := TrackShapes.stadium(Vector2(540, 800), Vector2(860, 1060), 260.0)


func test_span_runs_forward_from_feeder_to_prism() -> void:
	# Feeder at 7 of 14, prism at 0: half a lap.
	assert_float(TrailPath.span(7.0, 0.0, 0, 14)).is_equal_approx(7.0, 0.0001)
	assert_float(TrailPath.span(7.0, 0.0, 2, 14)).is_equal_approx(35.0, 0.0001)


func test_points_follow_an_inner_lane() -> void:
	var points := TrailPath.points(_curve, 14, 7.0, 7.0, 40.0, Vector2(540, 800))
	assert_int(points.size()).is_greater(10)
	var top := _curve.sample_baked(_curve.get_baked_length() * 0.5)
	assert_float(points[0].distance_to(top)).is_equal_approx(40.0, 1.0)


func test_trail_for_many_laps_is_bounded() -> void:
	var points := TrailPath.points(_curve, 14, 7.0, TrailPath.span(7.0, 0.0, 30, 14), 40.0, Vector2(540, 800))
	assert_int(points.size()).is_less_equal(TrailPath.MAX_POINTS)
