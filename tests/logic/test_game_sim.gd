extends GdUnitTestSuite

var _events: Array = []


func _record(sim: GameSim) -> void:
	_events = []
	sim.item_inserted.connect(func(slot: int, item: ItemState) -> void: _events.append(["inserted", slot, item.color]))
	sim.item_sorted.connect(func(slot: int, item: ItemState) -> void: _events.append(["sorted", slot, item.color]))
	sim.item_passed.connect(func(slot: int, item: ItemState) -> void: _events.append(["passed", slot, item.color]))
	sim.bin_filled.connect(func(color: int) -> void: _events.append(["bin_filled", color]))
	sim.combo_changed.connect(func(step: int) -> void: _events.append(["combo", step]))
	sim.level_won.connect(func(stars: int) -> void: _events.append(["won", stars]))
	sim.level_lost.connect(func(reason: StringName) -> void: _events.append(["lost", reason]))


func _named(name: String) -> Array:
	return _events.filter(func(e: Array) -> bool: return e[0] == name)


func test_first_item_enters_at_feeder() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [0], 100.0))
	_record(sim)
	TestLevels.run(sim, 1.0)
	assert_array(_named("inserted")).contains_exactly([["inserted", 3, 0]])


func test_matching_item_is_sorted() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [0], 100.0))
	_record(sim)
	TestLevels.run(sim, 5.0)
	assert_array(_named("sorted")).contains_exactly([["sorted", 3, 0]])
	assert_int(sim.bin_counts[0]).is_equal(1)
	assert_object(sim.belt.get_item(3)).is_null()


func test_mismatched_item_passes_and_stays() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [1], 100.0))
	_record(sim)
	TestLevels.run(sim, 5.0)
	assert_array(_named("passed")).contains_exactly([["passed", 3, 1]])
	assert_int(sim.belt.get_item(3).color).is_equal(1)


func test_combo_counts_sorts_and_resets_on_pass() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [0, 0, 1], 1.0))
	_record(sim)
	TestLevels.run(sim, 7.0)
	assert_array(_named("combo")).contains_exactly([["combo", 1], ["combo", 2], ["combo", 0]])
	assert_int(sim.combo).is_equal(0)


func test_full_bin_emits_and_wins_when_all_full() -> void:
	var sim := GameSim.new(TestLevels.make([0], 8, 1, [0], 100.0))
	_record(sim)
	TestLevels.run(sim, 5.0)
	assert_array(_named("bin_filled")).contains_exactly([["bin_filled", 0]])
	# No misses.
	assert_array(_named("won")).contains_exactly([["won", 3]])
	assert_int(sim.state).is_equal(GameSim.State.WON)


func test_belt_full_loses() -> void:
	var sequence: Array[int] = [1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0]
	var sim := GameSim.new(TestLevels.make([0, 1], 4, 6, sequence, 0.25))
	_record(sim)
	TestLevels.run(sim, 10.0)
	assert_array(_named("lost")).contains_exactly([["lost", &"belt_full"]])
	assert_int(sim.state).is_equal(GameSim.State.LOST)


func test_nothing_happens_after_the_level_ends() -> void:
	var sim := GameSim.new(TestLevels.make([0], 8, 1, [0], 100.0))
	TestLevels.run(sim, 5.0)
	var offset := sim.belt.offset
	sim.step(0.05)
	sim.tap()
	assert_float(sim.belt.offset).is_equal(offset)
	assert_int(sim.prism.active_index).is_equal(0)


func test_step_clamps_large_delta() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [0], 100.0, 2.0))
	sim.step(5.0)
	assert_float(sim.belt.offset).is_equal_approx(2.0 * GameSim.MAX_STEP, 0.0001)


func test_tap_spam_counts_every_tap() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1, 2], 8, 6, [0], 100.0))
	var rotations: Array[int] = []
	sim.prism_rotated.connect(func(index: int) -> void: rotations.append(index))
	for i in 5:
		sim.tap()
	assert_array(rotations).contains_exactly([1, 2, 0, 1, 2])
	assert_int(sim.prism.active_index).is_equal(2)


func test_sort_before_insert_in_same_frame() -> void:
	# 4 slots, prism at 0, feeder at 2. Stepping from offset 0.95 past 1.0
	# brings slot 3 to the prism and slot 1 to the feeder in the same frame.
	# (The danger brake slows this crowded belt slightly, hence the margin.)
	var sim := GameSim.new(TestLevels.make([0, 1], 4, 6, [0], 100.0, 1.0, 0.0, 2.0))
	_record(sim)
	sim.belt.offset = 0.95
	sim.belt.set_item(0, ItemState.new(1))
	sim.belt.set_item(2, ItemState.new(1))
	sim.belt.set_item(3, ItemState.new(0))
	sim.step(0.0625)
	assert_array(_named("sorted")).contains_exactly([["sorted", 3, 0]])
	assert_array(_named("inserted")).contains_exactly([["inserted", 1, 0]])
	assert_array(_named("lost")).is_empty()


func test_combo_step_caps_at_eight() -> void:
	var sim := GameSim.new(TestLevels.make([0], 8, 6, [0], 100.0))
	sim.combo = 11
	assert_int(sim.combo_step()).is_equal(8)


func test_stars_for_misses() -> void:
	assert_int(GameSim.stars_for_misses(0, 24)).is_equal(3)
	assert_int(GameSim.stars_for_misses(1, 24)).is_equal(3)
	assert_int(GameSim.stars_for_misses(2, 24)).is_equal(2)
	assert_int(GameSim.stars_for_misses(6, 24)).is_equal(2)
	assert_int(GameSim.stars_for_misses(7, 24)).is_equal(1)


func test_perfect_run_on_a_crowded_belt_earns_three_stars() -> void:
	# Fast feed: the belt is more than half full, but every ball is sorted on its first pass.
	var sim := GameSim.new(TestLevels.make([0], 8, 6, [0, 0, 0, 0, 0, 0], 0.1))
	_record(sim)
	TestLevels.run(sim, 20.0)
	assert_float(sim.peak_pressure).is_greater_equal(0.5)
	assert_int(sim.misses).is_equal(0)
	assert_array(_named("won")).contains_exactly([["won", 3]])


func test_every_pass_counts_as_a_miss() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [1], 100.0))
	TestLevels.run(sim, 5.0)
	assert_int(sim.misses).is_equal(1)


func test_filling_the_active_bin_turns_to_the_next_balls_colour() -> void:
	# Ball 0 fills its bin; ball 2 is already on the belt, so the prism skips exit 1 and turns to 2.
	var sim := GameSim.new(TestLevels.make([0, 1, 2], 8, 1, [0, 2], 1.0))
	var rotations: Array[int] = []
	sim.prism_rotated.connect(func(index: int) -> void: rotations.append(index))
	TestLevels.run(sim, 5.0)
	assert_int(sim.bin_counts[0]).is_equal(1)
	assert_array(rotations).contains_exactly([2])
	assert_int(sim.prism.active_color()).is_equal(2)


func test_taps_right_after_a_bin_fills_are_ignored() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1, 2], 8, 1, [0, 2], 1.0))
	var filled_at := [-1.0]
	sim.bin_filled.connect(func(_c: int) -> void: filled_at[0] = sim.elapsed)
	while filled_at[0] < 0.0:
		sim.step(TestLevels.STEP)
	sim.tap()
	assert_int(sim.prism.active_color()).is_equal(2)
	TestLevels.run(sim, GameSim.FILL_TAP_GUARD_S + TestLevels.STEP)
	sim.tap()
	assert_int(sim.prism.active_color()).is_equal(1)


func test_filling_the_active_bin_rotates_to_next_open_exit() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1, 2], 8, 1, [0], 100.0))
	var rotations: Array[int] = []
	var order: Array[String] = []
	sim.bin_filled.connect(func(_c: int) -> void: order.append("filled"))
	sim.prism_rotated.connect(func(index: int) -> void:
		rotations.append(index)
		order.append("rotated"))
	TestLevels.run(sim, 5.0)
	assert_array(rotations).contains_exactly([1])
	assert_array(order).contains_exactly(["filled", "rotated"])


func test_hold_freezes_belt_feeder_and_clock() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [0], 100.0))
	sim.hold = true
	TestLevels.run(sim, 3.0)
	assert_float(sim.belt.offset).is_equal(0.0)
	assert_float(sim.elapsed).is_equal(0.0)
	assert_int(sim.belt.occupied_count()).is_equal(0)
	sim.tap()
	assert_int(sim.prism.active_index).is_equal(1)


func test_tap_turns_in_the_given_direction_and_remembers_it() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1, 2, 3], 8, 6, [0], 100.0))
	sim.tap(-1)
	assert_int(sim.prism.active_color()).is_equal(3)
	assert_int(sim.last_turn).is_equal(-1)
	sim.tap(1)
	assert_int(sim.prism.active_color()).is_equal(0)
	assert_int(sim.last_turn).is_equal(1)
