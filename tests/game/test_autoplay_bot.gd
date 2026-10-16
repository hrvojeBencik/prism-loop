extends GdUnitTestSuite


func test_taps_when_next_item_does_not_match() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [], 100.0))
	sim.belt.set_item(6, ItemState.new(1))
	assert_bool(AutoplayBot.wants_tap(sim)).is_true()


func test_waits_when_next_item_matches() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [], 100.0))
	sim.belt.set_item(6, ItemState.new(0))
	sim.belt.set_item(2, ItemState.new(1))
	assert_bool(AutoplayBot.wants_tap(sim)).is_false()


func test_waits_on_empty_belt() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [], 100.0))
	assert_bool(AutoplayBot.wants_tap(sim)).is_false()


func test_turns_the_short_way() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1, 2, 3], 8, 6, [], 100.0))
	sim.belt.set_item(6, ItemState.new(3))
	assert_int(AutoplayBot.tap_direction(sim)).is_equal(-1)
