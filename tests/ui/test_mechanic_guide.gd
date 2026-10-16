extends GdUnitTestSuite

var _hints: Array[String] = []
var _scales: Array[float] = []


func _sim(colors: Array[int], bombs := 0) -> GameSim:
	var data := TestLevels.make(colors, 8, 6, [0], 100.0)
	data.bomb_count = bombs
	var sim := GameSim.new(data)
	while sim.feeder.remaining() > 0:
		sim.feeder.take()
	return sim


func _guide(sim: GameSim, kind: String) -> MechanicGuide:
	_hints = []
	_scales = []
	var guide := MechanicGuide.new()
	guide.hint_changed.connect(func(text: String) -> void: _hints.append(text))
	guide.time_scale_requested.connect(func(s: float) -> void: _scales.append(s))
	guide.start(sim, kind)
	return guide


func _run(sim: GameSim, guide: MechanicGuide, seconds: float) -> void:
	for i in roundi(seconds / TestLevels.STEP):
		sim.step(TestLevels.STEP)
		guide.update(TestLevels.STEP)


func test_first_locked_ball_slows_at_the_prism_then_says_it_opened() -> void:
	var sim := _sim([0, 1])
	sim.belt.set_item(5, ItemState.new(0, true))
	var guide := _guide(sim, "locked")
	_run(sim, guide, 2.0)
	assert_array(_scales).contains_exactly([MechanicGuide.SLOW_SCALE])
	assert_array(_hints).contains_exactly([MechanicIntros.TEXTS["locked"]["hint"]])
	_run(sim, guide, 2.0)
	assert_array(_scales).contains_exactly([MechanicGuide.SLOW_SCALE, 1.0])
	assert_str(_hints.back()).is_equal(MechanicGuide.UNLOCKED_HINT)
	_run(sim, guide, MechanicGuide.HINT_S + 0.5)
	assert_str(_hints.back()).is_empty()
	assert_bool(guide.active).is_false()


func test_first_bomb_slows_until_it_is_sorted() -> void:
	var sim := _sim([0], 1)
	sim.belt.set_item(5, ItemState.new(ItemState.TRASH))
	sim.tap()
	assert_int(sim.prism.active_color()).is_equal(ItemState.TRASH)
	var guide := _guide(sim, "bomb")
	_run(sim, guide, 3.5)
	assert_int(sim.belt.occupied_count()).is_equal(0)
	assert_array(_scales).contains_exactly([MechanicGuide.SLOW_SCALE, 1.0])
	assert_array(_hints).contains_exactly([MechanicIntros.TEXTS["bomb"]["hint"], ""])
	assert_bool(guide.active).is_false()


func test_first_mystery_ball_slows_when_it_shows_its_colour() -> void:
	var sim := _sim([0, 1])
	var item := ItemState.new(1)
	item.mystery = true
	item.revealed = false
	sim.belt.set_item(1, item)
	var guide := _guide(sim, "mystery")
	_run(sim, guide, 1.0)
	assert_array(_scales).is_empty()
	_run(sim, guide, 7.0)
	assert_array(_scales).contains_exactly([MechanicGuide.SLOW_SCALE, 1.0])
	assert_str(_hints[0]).is_equal(MechanicIntros.TEXTS["mystery"]["hint"])
	assert_bool(guide.active).is_false()


func test_timed_hint_shows_at_once_and_ends_by_itself() -> void:
	var sim := _sim([0, 1])
	var guide := _guide(sim, "timed")
	assert_array(_hints).contains_exactly([MechanicIntros.TEXTS["timed"]["hint"]])
	_run(sim, guide, MechanicGuide.HINT_S + 0.5)
	assert_array(_scales).is_empty()
	assert_str(_hints.back()).is_empty()
	assert_bool(guide.active).is_false()


func test_abort_restores_normal_speed_and_clears_the_hint() -> void:
	var sim := _sim([0, 1])
	sim.belt.set_item(5, ItemState.new(0, true))
	var guide := _guide(sim, "locked")
	_run(sim, guide, 2.0)
	guide.abort()
	assert_float(_scales.back()).is_equal(1.0)
	assert_str(_hints.back()).is_empty()
	assert_bool(guide.active).is_false()
