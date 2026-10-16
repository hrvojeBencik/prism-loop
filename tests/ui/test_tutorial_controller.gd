extends GdUnitTestSuite

var _scales: Array[float] = []
var _steps: Array[int] = []


func _start(sequence: Array[int], interval := 1.0) -> Array:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 3, sequence, interval))
	var tutorial := TutorialController.new()
	_scales = []
	_steps = []
	tutorial.time_scale_requested.connect(func(s: float) -> void: _scales.append(s))
	tutorial.step_changed.connect(func(s: int) -> void: _steps.append(s))
	tutorial.start(sim)
	return [sim, tutorial]


func _run(sim: GameSim, tutorial: TutorialController, seconds: float) -> void:
	var steps := roundi(seconds / TestLevels.STEP)
	for i in steps:
		sim.step(TestLevels.STEP)
		tutorial.update(TestLevels.STEP)


func test_starts_on_step_one_with_the_belt_held() -> void:
	var pair := _start([0, 0, 0, 1, 1, 1])
	var sim: GameSim = pair[0]
	var tutorial: TutorialController = pair[1]
	assert_int(tutorial.step).is_equal(1)
	assert_bool(sim.hold).is_true()


func test_tap_releases_hold() -> void:
	var pair := _start([0, 0, 0, 1, 1, 1])
	var sim: GameSim = pair[0]
	var tutorial: TutorialController = pair[1]
	sim.tap()
	assert_bool(sim.hold).is_false()
	assert_int(tutorial.step).is_equal(0)


func test_full_happy_path() -> void:
	# A 2 s feed keeps the belt below the brake threshold, so arrival times stay exact.
	var pair := _start([0, 0, 0, 1, 1, 1], 2.0)
	var sim: GameSim = pair[0]
	var tutorial: TutorialController = pair[1]
	sim.tap()
	sim.tap()
	# First item: inserted at t=1 into slot 3, 1.5 slots from the prism at t=3.5, sorted at t=5.
	_run(sim, tutorial, 3.5)
	assert_int(tutorial.step).is_equal(2)
	assert_array(_scales).contains_exactly([0.4])
	_run(sim, tutorial, 1.5)
	assert_int(tutorial.step).is_equal(0)
	assert_array(_scales).contains_exactly([0.4, 1.0])
	tutorial.on_sort_landed()
	assert_int(tutorial.step).is_equal(3)
	tutorial.update(2.0)
	assert_int(tutorial.step).is_equal(0)
	tutorial.on_sort_landed()
	tutorial.on_sort_landed()
	assert_int(tutorial.step).is_equal(4)
	var finished := [false]
	tutorial.finished.connect(func() -> void: finished[0] = true)
	tutorial.update(2.0)
	assert_bool(finished[0]).is_true()
	assert_bool(tutorial.active).is_false()


func test_missed_item_repeats_step_two() -> void:
	# A 100 s feed interval keeps a single item on the belt.
	var pair := _start([0, 0, 0, 1, 1, 1], 100.0)
	var sim: GameSim = pair[0]
	var tutorial: TutorialController = pair[1]
	# One tap leaves the prism on colour 1, so the colour-0 item passes at t=5.
	sim.tap()
	_run(sim, tutorial, 5.0)
	assert_int(tutorial.step).is_equal(0)
	assert_array(_scales).contains_exactly([0.4, 1.0])
	# One lap later (8 s at 1 slot/s) the same item approaches again.
	_run(sim, tutorial, 6.5)
	assert_int(tutorial.step).is_equal(2)


func test_finish_now_restores_time_scale() -> void:
	var pair := _start([0, 0, 0, 1, 1, 1])
	var sim: GameSim = pair[0]
	var tutorial: TutorialController = pair[1]
	sim.tap()
	sim.tap()
	_run(sim, tutorial, 3.5)
	tutorial.finish_now()
	assert_float(_scales[-1]).is_equal(1.0)
	assert_bool(sim.hold).is_false()
	assert_bool(tutorial.active).is_false()


func test_abort_does_not_finish() -> void:
	var pair := _start([0, 0, 0, 1, 1, 1])
	var tutorial: TutorialController = pair[1]
	var finished := [false]
	tutorial.finished.connect(func() -> void: finished[0] = true)
	tutorial.abort()
	assert_bool(finished[0]).is_false()
	assert_bool(tutorial.active).is_false()
