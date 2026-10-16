extends GdUnitTestSuite


## 4 slots, prism at 0, feeder at 2, three colour-1 items so 1 slot is free; the feeder is drained.
func _crowded_sim() -> GameSim:
	var sim := GameSim.new(TestLevels.make([0, 1], 4, 6, [0], 100.0, 1.0, 0.0, 2.0))
	sim.feeder.take()
	sim.belt.offset = 0.9375
	for slot in [0, 2, 3]:
		sim.belt.set_item(slot, ItemState.new(1))
	return sim


func test_near_miss_fires_when_a_ball_passes_with_one_free() -> void:
	var sim := _crowded_sim()
	var count := [0]
	sim.near_miss.connect(func() -> void: count[0] += 1)
	sim.step(0.0625)
	assert_int(count[0]).is_equal(1)


func test_near_miss_waits_for_the_cooldown() -> void:
	var sim := _crowded_sim()
	var count := [0]
	sim.near_miss.connect(func() -> void: count[0] += 1)
	# Passes at t=0.06 (fires), t=1.06 (cooldown), t=3.06 (fires again).
	TestLevels.run(sim, 3.125)
	assert_int(count[0]).is_equal(2)


func test_near_miss_does_not_fire_after_the_level_ends() -> void:
	var sim := _crowded_sim()
	sim.state = GameSim.State.LOST
	var count := [0]
	sim.near_miss.connect(func() -> void: count[0] += 1)
	TestLevels.run(sim, 3.0)
	assert_int(count[0]).is_equal(0)


func test_speed_steps_fire_once_each_in_order() -> void:
	var data := TestLevels.make([0, 1], 8, 6, [0, 0, 0], 1.0)
	data.ramp_per_sort = 1.15
	data.ramp_max = 1.4
	var sim := GameSim.new(data)
	var steps: Array[int] = []
	sim.speed_step.connect(func(s: int) -> void: steps.append(s))
	TestLevels.run(sim, 10.0)
	assert_array(steps).contains_exactly([1, 2, 3, 4])


func test_laps_count_passes() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [1], 100.0))
	TestLevels.run(sim, 13.0)
	assert_int(sim.belt.get_item(3).laps).is_equal(2)
