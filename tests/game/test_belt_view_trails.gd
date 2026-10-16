extends GdUnitTestSuite


func _belt() -> BeltView:
	var data := TestLevels.make([0, 1], 14, 6, [0], 100.0)
	data.track = TrackShapes.stadium(Vector2(540, 800), Vector2(860, 1060), 260.0)
	var belt: BeltView = auto_free(BeltView.new())
	add_child(belt)
	belt.bind(GameSim.new(data))
	return belt


func test_only_the_newest_trail_animates() -> void:
	var belt := _belt()
	belt.add_trail(0, 0)
	belt.add_trail(1, 0)
	belt.add_trail(0, 1)
	# Finished trails sit on the static layer; the newest fades in on its own node.
	assert_int(belt.static_trail_count()).is_equal(2)
	assert_float(belt.fading_trail_alpha()).is_less(0.5)
	await await_millis(300)
	assert_int(belt.static_trail_count()).is_equal(3)
	assert_float(belt.fading_trail_alpha()).is_equal(-1.0)
