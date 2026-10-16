extends GdUnitTestSuite


func _lost_sim() -> GameSim:
	var sequence: Array[int] = [1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0]
	var sim := GameSim.new(TestLevels.make([0, 1], 4, 6, sequence, 0.25))
	TestLevels.run(sim, 10.0)
	return sim


func test_continue_clears_three_and_resumes() -> void:
	var sim := _lost_sim()
	assert_int(sim.state).is_equal(GameSim.State.LOST)
	var removed: Array[int] = []
	sim.item_removed.connect(func(slot: int) -> void: removed.append(slot))
	assert_bool(sim.continue_after_loss()).is_true()
	assert_int(sim.state).is_equal(GameSim.State.PLAYING)
	assert_int(removed.size()).is_equal(3)
	assert_int(sim.free_slots()).is_equal(3)


func test_continue_only_once_and_only_after_loss() -> void:
	var playing := GameSim.new(TestLevels.make([0, 1], 8, 6, [0], 100.0))
	assert_bool(playing.continue_after_loss()).is_false()
	var sim := _lost_sim()
	assert_bool(sim.continue_after_loss()).is_true()
	TestLevels.run(sim, 10.0)
	assert_int(sim.state).is_equal(GameSim.State.LOST)
	assert_bool(sim.continue_after_loss()).is_false()


func test_level_stays_winnable_after_continue() -> void:
	var sim := _lost_sim()
	sim.continue_after_loss()
	# A perfect player: turn the prism to every approaching item's colour.
	var t := 0.0
	while sim.state == GameSim.State.PLAYING and t < 300.0:
		var slot := sim.next_item_slot()
		if slot >= 0:
			for i in maxi(sim.prism.taps_to(sim.belt.get_item(slot).color), 0):
				sim.tap()
		sim.step(TestLevels.STEP)
		t += TestLevels.STEP
	assert_int(sim.state).is_equal(GameSim.State.WON)
