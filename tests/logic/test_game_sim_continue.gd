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
