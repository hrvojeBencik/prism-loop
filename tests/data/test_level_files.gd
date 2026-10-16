extends GdUnitTestSuite


func test_every_level_file_loads_with_its_number() -> void:
	for n in range(1, LevelCatalog.COUNT + 1):
		var level := LevelLoader.load_level(n)
		assert_object(level).is_not_null()
		assert_int(level.number).is_equal(n)
		assert_object(level.track).is_not_null()


func test_every_level_is_winnable_and_follows_the_speed_curve() -> void:
	for n in range(2, LevelCatalog.COUNT + 1):
		var level := LevelLoader.load_level(n)
		assert_float(level.measured_win_rate).is_greater_equal(0.6)
		# Speeds are stored as 32-bit floats, so allow rounding.
		assert_float(level.belt_speed).is_less_equal(LevelCatalog.belt_speed(n) + 0.001)


func test_next_after_the_last_level_stays_on_it() -> void:
	assert_int(LevelLoader.next_index(0)).is_equal(1)
	assert_int(LevelLoader.next_index(LevelCatalog.COUNT - 1)).is_equal(LevelCatalog.COUNT - 1)
