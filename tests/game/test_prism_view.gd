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
	# The fastest legitimate motion is the spin: 128 degrees in 60 ms. A frame may move that fast
	# for its real duration plus the overshoot; a snap on a short frame moves much more.
	var max_speed := deg_to_rad(128.0) / 0.06
	var start := Time.get_ticks_msec()
	var previous := view.rotation
	var last_usec := Time.get_ticks_usec()
	var worst_excess := 0.0
	while Time.get_ticks_msec() - start < 400:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var allowed := max_speed * (now - last_usec) / 1000000.0 + deg_to_rad(8.0)
		worst_excess = maxf(worst_excess, absf(wrapf(view.rotation - previous, -PI, PI)) - allowed)
		previous = view.rotation
		last_usec = now
	assert_float(worst_excess).is_less_equal(0.0)
	assert_float(wrapf(view.rotation - view.desired_rotation(), -PI, PI)).is_equal_approx(0.0, 0.001)


func test_counter_clockwise_tap_spins_backwards() -> void:
	var view := _view([0, 1, 2, 3])
	view.set_active(3, -1)
	await await_millis(200)
	assert_float(view.rotation).is_equal_approx(-TAU / 4.0, 0.0001)
