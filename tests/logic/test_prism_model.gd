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
