extends GdUnitTestSuite


func _counter() -> FreeCounter:
	var counter: FreeCounter = auto_free(FreeCounter.new())
	add_child(counter)
	counter.setup(14)
	return counter


func test_set_state_stores_free_and_level() -> void:
	var counter := _counter()
	assert_int(counter.free).is_equal(14)
	counter.set_state(2, Danger.Level.DANGER)
	assert_int(counter.free).is_equal(2)
	assert_int(counter.level).is_equal(Danger.Level.DANGER)


func test_label_is_singular_at_one() -> void:
	var counter := _counter()
	counter.set_state(1, Danger.Level.DANGER)
	assert_str(counter.label_text()).is_equal("FREE SPACE")
	counter.set_state(3, Danger.Level.WARNING)
	assert_str(counter.label_text()).is_equal("FREE SPACES")


func test_calm_counter_is_dim_and_danger_is_white() -> void:
	assert_float(FreeCounter.opacity_for(Danger.Level.NORMAL)).is_equal_approx(0.38, 0.001)
	assert_float(FreeCounter.opacity_for(Danger.Level.WARNING)).is_equal(1.0)
	assert_float(FreeCounter.opacity_for(Danger.Level.DANGER)).is_equal(1.0)


func test_opacity_follows_the_level() -> void:
	var counter := _counter()
	counter.set_state(10, Danger.Level.NORMAL)
	await await_millis(300)
	assert_float(counter.opacity).is_equal_approx(0.38, 0.01)
	counter.set_state(2, Danger.Level.DANGER)
	await await_millis(300)
	assert_float(counter.opacity).is_equal_approx(1.0, 0.01)


func test_moments_show_at_full_strength_even_when_calm() -> void:
	var counter := _counter()
	counter.show_faster()
	assert_float(counter.moment_alpha()).is_equal(1.0)
	assert_float(counter.opacity).is_equal_approx(0.38, 0.01)


func test_setup_clears_a_running_moment_and_fade() -> void:
	var counter := _counter()
	counter.set_state(2, Danger.Level.DANGER)
	counter.show_near_miss()
	counter.setup(16)
	await await_millis(300)
	assert_float(counter.moment_alpha()).is_equal(0.0)
	assert_float(counter.opacity).is_equal_approx(0.38, 0.01)
