extends GdUnitTestSuite


func test_equal_weights_space_exits_evenly_from_the_bottom() -> void:
	var centers := PrismLayout.centers([1.0, 1.0, 1.0])
	assert_float(centers[0]).is_equal_approx(PI / 2.0, 0.0001)
	assert_float(centers[1]).is_equal_approx(PI / 2.0 - TAU / 3.0, 0.0001)
	assert_float(centers[2]).is_equal_approx(PI / 2.0 - 2.0 * TAU / 3.0, 0.0001)


func test_closed_exit_takes_no_space() -> void:
	var centers := PrismLayout.centers([1.0, 0.0, 1.0])
	assert_float(centers[0]).is_equal_approx(PI / 2.0, 0.0001)
	assert_float(centers[2]).is_equal_approx(-PI / 2.0, 0.0001)
	assert_float(PrismLayout.half_span([1.0, 0.0, 1.0], 1)).is_equal_approx(0.0, 0.0001)
	assert_float(PrismLayout.half_span([1.0, 0.0, 1.0], 2)).is_equal_approx(PI / 2.0, 0.0001)


func test_all_closed_gives_zero_centres() -> void:
	assert_array(PrismLayout.centers([0.0, 0.0])).contains_exactly([0.0, 0.0])


func test_forward_target_always_turns_clockwise() -> void:
	assert_float(PrismLayout.forward_target(0.0, 1.0)).is_equal_approx(1.0, 0.0001)
	assert_float(PrismLayout.forward_target(1.0, 0.5)).is_equal_approx(0.5 + TAU, 0.0001)


func test_forward_target_makes_a_full_turn_when_already_there() -> void:
	assert_float(PrismLayout.forward_target(2.0, 2.0 + TAU)).is_equal_approx(2.0 + TAU, 0.0001)


func test_nearest_target_takes_the_short_way() -> void:
	assert_float(PrismLayout.nearest_target(0.1, TAU - 0.1)).is_equal_approx(-0.1, 0.0001)


func test_next_open_skips_closed_exits() -> void:
	assert_int(PrismLayout.next_open(0, [false, true, false, false])).is_equal(2)
	assert_int(PrismLayout.next_open(3, [false, false, false, false])).is_equal(0)


func test_next_open_with_one_open_exit_is_none() -> void:
	assert_int(PrismLayout.next_open(1, [true, false, true])).is_equal(-1)


func test_backward_target_always_turns_counter_clockwise() -> void:
	assert_float(PrismLayout.backward_target(1.0, 0.5)).is_equal_approx(0.5, 0.0001)
	assert_float(PrismLayout.backward_target(0.0, 1.0)).is_equal_approx(1.0 - TAU, 0.0001)
	assert_float(PrismLayout.backward_target(2.0, 2.0)).is_equal_approx(2.0 - TAU, 0.0001)


func test_prev_open_skips_closed_exits() -> void:
	assert_int(PrismLayout.prev_open(0, [false, false, true, false])).is_equal(3)
	assert_int(PrismLayout.prev_open(0, [false, false, false, true])).is_equal(2)
	assert_int(PrismLayout.prev_open(1, [true, false, true])).is_equal(-1)
