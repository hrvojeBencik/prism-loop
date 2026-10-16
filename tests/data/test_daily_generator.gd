extends GdUnitTestSuite


func test_same_date_same_daily() -> void:
	var a := DailyGenerator.level_for("2026-10-16")
	var b := DailyGenerator.level_for("2026-10-16")
	assert_int(a.number).is_equal(0)
	assert_int(a.rng_seed).is_equal(b.rng_seed)
	assert_float(a.belt_speed).is_equal(b.belt_speed)
	assert_array(a.colors).is_equal(b.colors)
	assert_int(a.bomb_count).is_equal(b.bomb_count)


func test_dates_differ() -> void:
	var seeds := {}
	for day in 7:
		seeds[DailyGenerator.level_for(StreakModel.add_days("2026-10-16", day)).rng_seed] = true
	assert_int(seeds.size()).is_equal(7)


func test_daily_is_winnable() -> void:
	var r := DifficultySim.evaluate(DailyGenerator.level_for("2026-10-16"), 20, 7)
	assert_float(r["win_rate"]).is_greater_equal(0.6)


func test_daily_remembers_its_date() -> void:
	assert_str(DailyGenerator.level_for("2026-10-16").daily_date).is_equal("2026-10-16")
