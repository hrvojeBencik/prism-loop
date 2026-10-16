extends GdUnitTestSuite


func test_starts_on_first_exit() -> void:
	var prism := PrismModel.new([0, 1, 2])
	assert_int(prism.active_color()).is_equal(0)


func test_rotate_cycles_through_exits() -> void:
	var prism := PrismModel.new([0, 1, 2])
	prism.rotate()
	assert_int(prism.active_color()).is_equal(1)
	prism.rotate()
	prism.rotate()
	assert_int(prism.active_color()).is_equal(0)


func test_rotate_skips_full_exits() -> void:
	var prism := PrismModel.new([0, 1, 2])
	prism.mark_full(1)
	prism.rotate()
	assert_int(prism.active_color()).is_equal(2)


func test_rotate_with_one_open_exit_stays_there() -> void:
	var prism := PrismModel.new([0, 1, 2])
	prism.mark_full(0)
	prism.mark_full(2)
	prism.rotate()
	assert_int(prism.active_color()).is_equal(1)
	prism.rotate()
	assert_int(prism.active_color()).is_equal(1)


func test_accepts_only_matching_open_colour() -> void:
	var prism := PrismModel.new([0, 1])
	assert_bool(prism.accepts(ItemState.new(0))).is_true()
	assert_bool(prism.accepts(ItemState.new(1))).is_false()
	prism.mark_full(0)
	assert_bool(prism.accepts(ItemState.new(0))).is_false()


func test_full_active_exit_hands_over_clockwise() -> void:
	var prism := PrismModel.new([0, 1, 2])
	prism.mark_full(0)
	assert_int(prism.active_color()).is_equal(1)


func test_open_exits_lists_only_open_colours_in_order() -> void:
	var prism := PrismModel.new([0, 1, 2, 3])
	prism.mark_full(2)
	assert_array(prism.open_exits()).contains_exactly([0, 1, 3])


func test_taps_to_counts_only_open_exits() -> void:
	var prism := PrismModel.new([0, 1, 2, 3])
	assert_int(prism.taps_to(0)).is_equal(0)
	assert_int(prism.taps_to(2)).is_equal(2)
	prism.mark_full(1)
	assert_int(prism.taps_to(2)).is_equal(1)
	assert_int(prism.taps_to(1)).is_equal(-1)
	assert_int(prism.taps_to(9)).is_equal(-1)


func test_rotate_counter_clockwise_skips_full_exits() -> void:
	var prism := PrismModel.new([0, 1, 2, 3])
	prism.rotate(-1)
	assert_int(prism.active_color()).is_equal(3)
	prism.mark_full(2)
	prism.rotate(-1)
	assert_int(prism.active_color()).is_equal(1)


func test_steps_to_takes_the_short_way() -> void:
	var prism := PrismModel.new([0, 1, 2, 3])
	assert_int(prism.steps_to(0)).is_equal(0)
	assert_int(prism.steps_to(1)).is_equal(1)
	assert_int(prism.steps_to(3)).is_equal(-1)
	# A tie goes clockwise.
	assert_int(prism.steps_to(2)).is_equal(2)
	prism.mark_full(3)
	# Clockwise 0 → 1 → 2 is 2 taps; counter-clockwise skips full 3, so 2 is 1 tap away.
	assert_int(prism.steps_to(2)).is_equal(-1)
	assert_int(prism.steps_to(3)).is_equal(0)


func test_select_makes_an_open_colour_active() -> void:
	var prism := PrismModel.new([0, 1, 2, 3])
	assert_bool(prism.select(2)).is_true()
	assert_int(prism.active_color()).is_equal(2)
	prism.mark_full(3)
	assert_bool(prism.select(3)).is_false()
	assert_bool(prism.select(7)).is_false()
	assert_int(prism.active_color()).is_equal(2)
