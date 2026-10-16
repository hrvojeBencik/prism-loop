extends GdUnitTestSuite


func test_sixty_levels_in_four_worlds() -> void:
	assert_int(LevelCatalog.COUNT).is_equal(60)
	assert_int(LevelCatalog.world_of(1)).is_equal(1)
	assert_int(LevelCatalog.world_of(15)).is_equal(1)
	assert_int(LevelCatalog.world_of(16)).is_equal(2)
	assert_int(LevelCatalog.world_of(60)).is_equal(4)


func test_modifiers_start_where_the_spec_says() -> void:
	assert_float(LevelCatalog.entry(15)["locked"]).is_equal(0.0)
	assert_float(LevelCatalog.entry(16)["locked"]).is_greater(0.0)
	assert_int(LevelCatalog.entry(25)["bombs"]).is_equal(0)
	assert_int(LevelCatalog.entry(26)["bombs"]).is_greater(0)
	assert_int(LevelCatalog.entry(26)["colors"]).is_equal(4)
	assert_float(LevelCatalog.entry(35)["mystery"]).is_equal(0.0)
	assert_float(LevelCatalog.entry(36)["mystery"]).is_greater(0.0)
	assert_bool(LevelCatalog.entry(45)["timed"]).is_false()
	assert_bool(LevelCatalog.entry(46)["timed"]).is_true()
	assert_int(LevelCatalog.entry(5)["colors"]).is_equal(2)
	assert_int(LevelCatalog.entry(6)["colors"]).is_equal(3)


func test_new_mechanic_levels_are_easier_than_the_level_before() -> void:
	for n in [16, 26, 36, 46]:
		assert_float(LevelCatalog.entry(n)["target_stars"]).is_greater(LevelCatalog.entry(n - 1)["target_stars"])


func test_level_one_is_the_tutorial_level() -> void:
	var one := LevelCatalog.make(1, 1.6, 0.9)
	assert_int(one.colors.size()).is_equal(2)
	assert_int(one.bin_target).is_equal(3)
	assert_float(one.ramp_per_sort).is_equal(1.0)


func test_speed_rises_within_each_band_and_drops_at_each_new_mechanic() -> void:
	# 41 adds a fourth colour inside its band, and four colours run slower (bug 2, playtest 2).
	var drops := [2, 6, 16, 26, 36, 41, 46]
	for n in range(3, LevelCatalog.COUNT + 1):
		if drops.has(n):
			assert_float(LevelCatalog.belt_speed(n)).is_less(LevelCatalog.belt_speed(n - 1))
		else:
			assert_float(LevelCatalog.belt_speed(n)).is_greater_equal(LevelCatalog.belt_speed(n - 1))


func test_four_colour_levels_run_slower_than_their_band() -> void:
	for n in range(2, LevelCatalog.COUNT + 1):
		var raw := LevelCatalog.band_speed(n)
		if int(LevelCatalog.entry(n)["colors"]) >= 4:
			assert_float(LevelCatalog.belt_speed(n)).is_equal_approx(raw * LevelCatalog.FOUR_COLOR_SPEED, 0.0001)
		else:
			assert_float(LevelCatalog.belt_speed(n)).is_equal_approx(raw, 0.0001)
