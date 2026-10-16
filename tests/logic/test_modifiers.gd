extends GdUnitTestSuite


func _sim(colors: Array[int], bombs := 0, timed := {}) -> GameSim:
	var data := TestLevels.make(colors, 8, 6, [0], 100.0)
	data.bomb_count = bombs
	data.timed_bins = timed
	var sim := GameSim.new(data)
	while sim.feeder.remaining() > 0:
		sim.feeder.take()
	return sim


func test_locked_item_passes_once_and_keeps_the_combo() -> void:
	var sim := _sim([0, 1])
	var item := ItemState.new(0, true)
	sim.belt.set_item(3, item)
	sim.combo = 3
	var unlocked := [0]
	var passed := [0]
	sim.item_unlocked.connect(func(_s: int, _i: ItemState) -> void: unlocked[0] += 1)
	sim.item_passed.connect(func(_s: int, _i: ItemState) -> void: passed[0] += 1)
	TestLevels.run(sim, 5.0)
	assert_int(unlocked[0]).is_equal(1)
	assert_int(passed[0]).is_equal(0)
	assert_bool(item.locked).is_false()
	assert_int(sim.combo).is_equal(3)
	assert_object(sim.belt.get_item(3)).is_same(item)
	TestLevels.run(sim, 8.0)
	assert_object(sim.belt.get_item(3)).is_null()
	assert_int(sim.bin_counts[0]).is_equal(1)


func test_mystery_reveals_at_a_quarter_of_the_belt() -> void:
	var sim := _sim([0, 1])
	var item := ItemState.new(1, false, true)
	sim.belt.set_item(3, item)
	var revealed := [0]
	sim.item_revealed.connect(func(_s: int, _i: ItemState) -> void: revealed[0] += 1)
	TestLevels.run(sim, 2.9375)
	assert_bool(item.revealed).is_false()
	TestLevels.run(sim, 0.0625)
	assert_bool(item.revealed).is_true()
	assert_int(revealed[0]).is_equal(1)


func test_bomb_level_adds_a_trash_exit() -> void:
	var sim := _sim([0, 1], 1)
	assert_array(sim.prism.exits).contains_exactly([0, 1, ItemState.TRASH])


func test_passing_bomb_drops_debris_and_sorting_it_clears_the_debris() -> void:
	var sim := _sim([0, 1], 1)
	var bomb := ItemState.new(ItemState.TRASH)
	sim.belt.set_item(3, bomb)
	var removed: Array[int] = []
	sim.item_removed.connect(func(s: int) -> void: removed.append(s))
	TestLevels.run(sim, 5.0)
	var debris := sim.belt.get_item(2)
	assert_object(debris).is_not_null()
	assert_int(debris.color).is_equal(ItemState.DEBRIS)
	sim.tap(-1)
	assert_int(sim.prism.active_color()).is_equal(ItemState.TRASH)
	TestLevels.run(sim, 8.0)
	assert_object(sim.belt.get_item(3)).is_null()
	assert_object(sim.belt.get_item(2)).is_null()
	assert_array(removed).contains_exactly([2])
	assert_int(sim.combo).is_equal(1)
	assert_int(sim.sorted_count).is_equal(0)


func test_debris_is_silent_at_the_prism() -> void:
	var sim := _sim([0, 1], 1)
	sim.belt.set_item(3, ItemState.new(ItemState.DEBRIS))
	sim.combo = 2
	var passed := [0]
	sim.item_passed.connect(func(_s: int, _i: ItemState) -> void: passed[0] += 1)
	TestLevels.run(sim, 5.0)
	assert_int(passed[0]).is_equal(0)
	assert_int(sim.combo).is_equal(2)


func test_bomb_sort_only_removes_its_own_debris() -> void:
	var sim := _sim([0, 1], 1)
	var bomb := ItemState.new(ItemState.TRASH)
	sim.belt.set_item(3, bomb)
	TestLevels.run(sim, 5.0)
	# A continue cleared the debris; an ordinary item now sits in that slot.
	sim.belt.clear_slot(2)
	var other := ItemState.new(1)
	sim.belt.set_item(2, other)
	sim.tap(-1)
	TestLevels.run(sim, 8.0)
	assert_object(sim.belt.get_item(2)).is_same(other)


func test_debris_filling_the_belt_loses() -> void:
	var data := TestLevels.make([0, 1], 4, 6, [0], 100.0, 1.0, 0.0, 2.0)
	data.bomb_count = 1
	var sim := GameSim.new(data)
	while sim.feeder.remaining() > 0:
		sim.feeder.take()
	sim.belt.offset = 0.95
	sim.belt.set_item(3, ItemState.new(ItemState.TRASH))
	sim.belt.set_item(0, ItemState.new(1))
	sim.belt.set_item(1, ItemState.new(1))
	var lost: Array[StringName] = []
	sim.level_lost.connect(func(r: StringName) -> void: lost.append(r))
	sim.step(0.0625)
	assert_array(lost).contains_exactly([&"belt_full"])


func test_timed_bin_loses_when_time_runs_out() -> void:
	var sim := _sim([0, 1], 0, {1: 3.0})
	var lost: Array[StringName] = []
	sim.level_lost.connect(func(r: StringName) -> void: lost.append(r))
	TestLevels.run(sim, 1.0)
	assert_float(sim.time_left(1)).is_equal_approx(2.0, 0.001)
	assert_float(sim.time_left(0)).is_equal(-1.0)
	TestLevels.run(sim, 2.0625)
	assert_array(lost).contains_exactly([&"timed_bin"])


func test_full_timed_bin_never_loses() -> void:
	var sim := _sim([0, 1], 0, {1: 1.0})
	sim.bin_counts[1] = 6
	TestLevels.run(sim, 2.0)
	assert_float(sim.time_left(1)).is_equal(-1.0)
	assert_int(sim.state).is_equal(GameSim.State.PLAYING)


func test_next_actionable_skips_locked_hidden_and_debris() -> void:
	var sim := _sim([0, 1])
	sim.belt.set_item(7, ItemState.new(0, true))
	sim.belt.set_item(6, ItemState.new(1, false, true))
	sim.belt.set_item(5, ItemState.new(ItemState.DEBRIS))
	sim.belt.set_item(2, ItemState.new(1))
	assert_int(sim.next_actionable_slot()).is_equal(2)
