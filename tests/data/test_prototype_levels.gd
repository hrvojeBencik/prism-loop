extends GdUnitTestSuite


func test_there_are_three_levels_with_two_three_and_four_colors() -> void:
	var levels := PrototypeLevels.all()
	assert_int(levels.size()).is_equal(3)
	assert_int(levels[0].colors.size()).is_equal(2)
	assert_int(levels[1].colors.size()).is_equal(3)
	assert_int(levels[2].colors.size()).is_equal(4)


func test_every_level_can_be_lost() -> void:
	# The belt can only fill up when more items exist than slots.
	for level in PrototypeLevels.all():
		assert_int(level.slot_count).is_less(level.colors.size() * level.bin_target)


func test_every_level_has_one_prism_away_from_the_feeder() -> void:
	for level in PrototypeLevels.all():
		assert_int(level.prisms.size()).is_equal(1)
		assert_float(level.prisms[0].position).is_not_equal(level.feeder_position)
		assert_object(level.track).is_not_null()
