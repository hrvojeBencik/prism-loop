extends GdUnitTestSuite


func _view(exits: Array[int]) -> PrismView:
	var view: PrismView = auto_free(PrismView.new())
	add_child(view)
	view.setup(exits)
	return view


func test_setup_during_rotation_resets_to_exit_zero() -> void:
	var view := _view([0, 1, 2])
	view.set_active(1)
	view.setup([0, 1])
	await await_millis(200)
	assert_float(view.rotation).is_equal_approx(0.0, 0.0001)


func test_set_active_turns_to_the_exit() -> void:
	var view := _view([0, 1, 2])
	view.set_active(1)
	await await_millis(200)
	assert_float(view.rotation).is_equal_approx(TAU / 3.0, 0.0001)


func test_close_then_tap_ends_on_active_exit() -> void:
	var view := _view([0, 1, 2])
	# Bin 0 fills while active: the model hands over to exit 1, then the player taps to exit 2.
	view.close_exit(0)
	view.set_active(1)
	await await_millis(50)
	view.set_active(2)
	await await_millis(400)
	assert_float(wrapf(view.rotation - view.desired_rotation(), -PI, PI)).is_equal_approx(0.0, 0.001)
	# With exit 0 closed, exits 1 and 2 share the ring; exit 2 is half a turn from exit 1.
	assert_float(fposmod(view.desired_rotation(), TAU)).is_equal_approx(fposmod(PI / 2.0 - PrismLayout.centers([0.0, 1.0, 1.0])[2], TAU), 0.001)


func test_no_jump_after_the_spin_when_an_exit_closes() -> void:
	var view := _view([0, 1, 2])
	view.close_exit(0)
	view.set_active(1)
	# Once the tap spin has finished, the ring only settles toward its final angle; the old bug
	# snapped away from it. This holds at any frame rate.
	var start := Time.get_ticks_msec()
	var previous := INF
	var worst_increase := 0.0
	while Time.get_ticks_msec() - start < 400:
		await get_tree().process_frame
		if view.is_spinning():
			continue
		var distance := absf(wrapf(view.rotation - view.desired_rotation(), -PI, PI))
		if previous < INF:
			worst_increase = maxf(worst_increase, distance - previous)
		previous = distance
	assert_float(worst_increase).is_less_equal(0.0001)
	assert_float(previous).is_equal_approx(0.0, 0.001)


func test_counter_clockwise_tap_spins_backwards() -> void:
	var view := _view([0, 1, 2, 3])
	view.set_active(3, -1)
	await await_millis(200)
	assert_float(view.rotation).is_equal_approx(-TAU / 4.0, 0.0001)
