extends GdUnitTestSuite


func test_ready_at_start() -> void:
	var feeder := FeederModel.new([0, 1], 3, 1.0, [], 7)
	assert_bool(feeder.is_ready()).is_true()
	assert_int(feeder.remaining()).is_equal(6)


func test_take_resets_timer_until_interval_passes() -> void:
	var feeder := FeederModel.new([0, 1], 3, 1.0, [], 7)
	feeder.take()
	assert_bool(feeder.is_ready()).is_false()
	feeder.tick(0.5)
	assert_bool(feeder.is_ready()).is_false()
	feeder.tick(0.5)
	assert_bool(feeder.is_ready()).is_true()


func test_random_order_has_exact_counts_per_colour() -> void:
	var feeder := FeederModel.new([0, 1, 2], 4, 0.0, [], 7)
	var counts := {0: 0, 1: 0, 2: 0}
	while feeder.remaining() > 0:
		counts[feeder.take().color] += 1
	assert_dict(counts).is_equal({0: 4, 1: 4, 2: 4})


func test_same_seed_gives_same_order() -> void:
	var a := FeederModel.new([0, 1, 2], 4, 0.0, [], 99)
	var b := FeederModel.new([0, 1, 2], 4, 0.0, [], 99)
	for i in 12:
		assert_int(a.take().color).is_equal(b.take().color)


func test_fixed_sequence_is_used_in_order() -> void:
	var feeder := FeederModel.new([0, 1], 2, 0.0, [1, 0, 0, 1], 7)
	var colors: Array[int] = []
	while feeder.remaining() > 0:
		colors.append(feeder.take().color)
	assert_array(colors).contains_exactly([1, 0, 0, 1])


func test_not_ready_when_empty() -> void:
	var feeder := FeederModel.new([0], 1, 0.0, [], 7)
	feeder.take()
	feeder.tick(5.0)
	assert_bool(feeder.is_ready()).is_false()
