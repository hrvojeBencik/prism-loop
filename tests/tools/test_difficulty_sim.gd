extends GdUnitTestSuite


func test_perfect_bot_wins_every_prototype_level() -> void:
	for level in PrototypeLevels.all():
		var result := DifficultySim.evaluate(level, 3, 1, 0.0, 0.0, 0.0)
		assert_float(result["win_rate"]).is_equal(1.0)


func test_same_seed_gives_same_result() -> void:
	var level := PrototypeLevels.all()[1]
	var a := DifficultySim.evaluate(level, 5, 42)
	var b := DifficultySim.evaluate(level, 5, 42)
	assert_dict(a).is_equal(b)


func test_bot_taps_the_needed_number_of_times() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1, 2], 8, 6, [], 100.0))
	sim.belt.set_item(6, ItemState.new(2))
	var bot := HumanBot.new(1, 0.0, 0.0, 0.0)
	var taps := 0
	for t in [0.0, 0.2, 0.4]:
		var now: float = t
		for i in bot.update(sim, now):
			sim.tap(bot.direction)
			taps += 1
	# Colour 2 is one counter-clockwise tap away on a 3-exit prism.
	assert_int(taps).is_equal(1)
	assert_int(sim.prism.active_color()).is_equal(2)
