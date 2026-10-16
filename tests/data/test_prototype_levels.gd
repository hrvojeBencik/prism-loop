extends GdUnitTestSuite


func test_there_are_three_levels_with_two_three_and_four_colors() -> void:
	var levels := PrototypeLevels.all()
	assert_int(levels.size()).is_equal(3)
	assert_int(levels[0].colors.size()).is_equal(2)
	assert_int(levels[1].colors.size()).is_equal(3)
	assert_int(levels[2].colors.size()).is_equal(4)


func test_level_one_cannot_be_lost() -> void:
	var level := PrototypeLevels.all()[0]
	assert_int(level.colors.size()).is_equal(2)
	assert_int(level.bin_target).is_equal(3)
	assert_int(level.colors.size() * level.bin_target).is_less(level.slot_count)
	assert_float(level.ramp_per_sort).is_equal(1.0)


func test_later_levels_hold_two_to_three_belts_of_items() -> void:
	for level in PrototypeLevels.all().slice(1):
		var items: int = level.colors.size() * level.bin_target
		assert_int(items).is_greater_equal(level.slot_count * 2)
		assert_int(items).is_less_equal(level.slot_count * 3)


func test_first_item_reaches_the_prism_within_two_seconds() -> void:
	var level := PrototypeLevels.all()[0]
	var sim := GameSim.new(level)
	var reached := [-1.0]
	sim.item_passed.connect(func(_s: int, _i: ItemState) -> void:
		if reached[0] < 0.0:
			reached[0] = sim.elapsed)
	sim.item_sorted.connect(func(_s: int, _i: ItemState) -> void:
		if reached[0] < 0.0:
			reached[0] = sim.elapsed)
	TestLevels.run(sim, 3.0)
	assert_float(reached[0]).is_between(0.0, 2.0)


func test_every_level_has_one_prism_away_from_the_feeder() -> void:
	for level in PrototypeLevels.all():
		assert_int(level.prisms.size()).is_equal(1)
		assert_float(level.prisms[0].position).is_not_equal(level.feeder_position)
		assert_object(level.track).is_not_null()
