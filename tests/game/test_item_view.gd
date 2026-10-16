extends GdUnitTestSuite


func _view(item: ItemState) -> ItemView:
	var view: ItemView = auto_free(ItemView.new())
	add_child(view)
	view.setup_item(item)
	return view


func test_mystery_flips_to_its_colour() -> void:
	var view := _view(ItemState.new(2, false, true))
	assert_bool(view.is_hidden()).is_true()
	view.reveal()
	await await_millis(300)
	assert_bool(view.is_hidden()).is_false()
	assert_float(view.scale.x).is_equal_approx(1.0, 0.01)


func test_unlock_breaks_the_chain() -> void:
	var view := _view(ItemState.new(0, true))
	assert_bool(view.is_locked()).is_true()
	view.unlock()
	assert_bool(view.is_locked()).is_false()


func test_reused_view_resets_flags() -> void:
	var view := _view(ItemState.new(0, true, false))
	view.setup_item(ItemState.new(1))
	assert_bool(view.is_locked()).is_false()
	assert_bool(view.is_hidden()).is_false()
