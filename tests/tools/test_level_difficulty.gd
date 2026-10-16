extends GdUnitTestSuite

const RUNS := 60


func test_level_one_always_wins() -> void:
	var r := DifficultySim.evaluate(PrototypeLevels.all()[0], RUNS, 1000)
	assert_float(r["win_rate"]).is_equal(1.0)


func test_level_two_is_mostly_won() -> void:
	var r := DifficultySim.evaluate(PrototypeLevels.all()[1], RUNS, 1000)
	assert_float(r["win_rate"]).is_between(0.9, 1.0)
	assert_float(r["mean_stars"]).is_between(1.5, 2.6)


func test_level_three_is_mostly_won_but_rarely_perfect() -> void:
	# With the danger brake, level 3's challenge shows in stars, not losses (decision 016).
	var r := DifficultySim.evaluate(PrototypeLevels.all()[2], RUNS, 1000)
	assert_float(r["win_rate"]).is_between(0.9, 1.0)
	assert_float(r["mean_stars"]).is_between(1.2, 2.0)
