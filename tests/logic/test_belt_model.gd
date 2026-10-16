extends GdUnitTestSuite


func test_new_belt_is_empty() -> void:
	var belt := BeltModel.new(8)
	assert_int(belt.occupied_count()).is_equal(0)
	assert_bool(belt.is_full()).is_false()
	assert_float(belt.pressure()).is_equal(0.0)


func test_pressure_is_occupied_share() -> void:
	var belt := BeltModel.new(8)
	belt.set_item(0, ItemState.new(0))
	belt.set_item(5, ItemState.new(1))
	assert_float(belt.pressure()).is_equal(0.25)
	belt.clear_slot(0)
	assert_int(belt.occupied_count()).is_equal(1)


func test_full_when_every_slot_has_an_item() -> void:
	var belt := BeltModel.new(4)
	for slot in 4:
		belt.set_item(slot, ItemState.new(0))
	assert_bool(belt.is_full()).is_true()


func test_slot_position_wraps() -> void:
	var belt := BeltModel.new(8)
	belt.offset = 3.5
	assert_float(belt.slot_position(0)).is_equal(3.5)
	assert_float(belt.slot_position(6)).is_equal(1.5)


func test_no_crossing_inside_one_slot() -> void:
	var belt := BeltModel.new(8)
	assert_array(belt.crossings(0.0, 0.5, 0.0)).is_empty()


func test_crossing_reports_the_slot_that_arrives() -> void:
	var belt := BeltModel.new(8)
	# At offset 1.0 slot 7 sits at position 8, which wraps to point 0.
	assert_array(belt.crossings(0.5, 1.5, 0.0)).contains_exactly([7])


func test_crossing_at_exact_end_counts_once() -> void:
	var belt := BeltModel.new(8)
	assert_array(belt.crossings(0.9375, 1.0, 0.0)).contains_exactly([7])
	assert_array(belt.crossings(1.0, 1.0625, 0.0)).is_empty()


func test_large_move_reports_every_slot_in_order() -> void:
	var belt := BeltModel.new(8)
	# Point 4: offset 1 brings slot 3, offset 2 slot 2, offset 3 slot 1.
	assert_array(belt.crossings(0.0, 3.0, 4.0)).contains_exactly([3, 2, 1])
