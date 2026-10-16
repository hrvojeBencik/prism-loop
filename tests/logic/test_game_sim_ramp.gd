extends GdUnitTestSuite


func _sim(ramp: float, ramp_max: float, sequence: Array[int], interval := 100.0) -> GameSim:
	var data := TestLevels.make([0, 1], 8, 6, sequence, interval)
	data.ramp_per_sort = ramp
	data.ramp_max = ramp_max
	return GameSim.new(data)


func test_sort_speeds_up_belt_and_feeder() -> void:
	var sim := _sim(1.03, 1.8, [0])
	TestLevels.run(sim, 5.0)
	assert_int(sim.sorted_count).is_equal(1)
	assert_float(sim.current_belt_speed()).is_equal_approx(1.03, 0.0001)
	assert_float(sim.feeder.interval).is_equal_approx(100.0 / 1.03, 0.001)


func test_ramp_stops_at_max() -> void:
	var sim := _sim(2.0, 1.8, [0])
	TestLevels.run(sim, 5.0)
	assert_float(sim.speed_multiplier).is_equal_approx(1.8, 0.0001)
	assert_float(sim.current_feed_interval()).is_equal_approx(100.0 / 1.8, 0.001)


func test_ramp_off_keeps_speed() -> void:
	var sim := _sim(1.0, 1.8, [0])
	TestLevels.run(sim, 5.0)
	assert_float(sim.current_belt_speed()).is_equal_approx(1.0, 0.0001)


func test_stats_track_combo_free_and_time() -> void:
	var sim := _sim(1.0, 1.8, [0, 0, 1], 1.0)
	TestLevels.run(sim, 7.0)
	assert_int(sim.best_combo).is_equal(2)
	assert_int(sim.sorted_count).is_equal(2)
	assert_int(sim.combo).is_equal(0)
	assert_float(sim.elapsed).is_equal_approx(7.0, 0.0001)
	# 3 items were on the 8-slot belt at once.
	assert_int(sim.min_free).is_equal(5)


func test_free_slots_and_total_items() -> void:
	var sim := _sim(1.0, 1.8, [0])
	sim.belt.set_item(2, ItemState.new(0))
	sim.belt.set_item(5, ItemState.new(1))
	assert_int(sim.free_slots()).is_equal(6)
	assert_int(sim.total_items()).is_equal(12)


func test_next_item_is_the_closest_to_the_prism() -> void:
	var sim := _sim(1.0, 1.8, [0])
	sim.belt.set_item(2, ItemState.new(0))
	sim.belt.set_item(6, ItemState.new(1))
	# Offset 0: slot 6 is 2 slots from the prism at 0, slot 2 is 6 slots away.
	assert_int(sim.next_item_slot()).is_equal(6)
	assert_float(sim.distance_to_prism(6)).is_equal_approx(2.0, 0.0001)


func test_item_sitting_on_the_prism_is_a_full_lap_away() -> void:
	var sim := _sim(1.0, 1.8, [0])
	sim.belt.set_item(0, ItemState.new(0))
	assert_float(sim.distance_to_prism(0)).is_equal_approx(8.0, 0.0001)


func test_next_item_on_empty_belt_is_none() -> void:
	var sim := _sim(1.0, 1.8, [0])
	assert_int(sim.next_item_slot()).is_equal(-1)
