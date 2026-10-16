extends GdUnitTestSuite


func test_setup_during_rotation_resets_to_exit_zero() -> void:
	var view: PrismView = auto_free(PrismView.new())
	add_child(view)
	view.setup([0, 1, 2])
	view.set_active(1)
	# A restart arrives while the 90 ms rotation tween is still running.
	view.setup([0, 1])
	await await_millis(200)
	assert_float(view.rotation).is_equal_approx(0.0, 0.0001)
