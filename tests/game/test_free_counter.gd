extends GdUnitTestSuite


func test_set_state_stores_free_and_level() -> void:
	var counter: FreeCounter = auto_free(FreeCounter.new())
	add_child(counter)
	counter.setup(14)
	assert_int(counter.free).is_equal(14)
	counter.set_state(2, Danger.Level.DANGER)
	assert_int(counter.free).is_equal(2)
	assert_int(counter.level).is_equal(Danger.Level.DANGER)


func test_combo_below_two_is_not_shown() -> void:
	var counter: FreeCounter = auto_free(FreeCounter.new())
	add_child(counter)
	counter.setup(14)
	counter.set_combo(1)
	assert_str(counter.combo_text()).is_equal("")
	counter.set_combo(5)
	assert_str(counter.combo_text()).is_equal("×5")
