extends GdUnitTestSuite


func test_trails_are_recorded_for_the_win_screen() -> void:
	var data := TestLevels.make([0, 1], 14, 6, [0], 100.0)
	data.track = TrackShapes.stadium(Vector2(540, 800), Vector2(860, 1060), 260.0)
	var belt: BeltView = auto_free(BeltView.new())
	add_child(belt)
	belt.bind(GameSim.new(data))
	belt.add_trail(0, 0)
	belt.add_trail(1, 2)
	var trails := belt.trail_drawing()
	assert_int(trails.size()).is_equal(2)
	var second: Dictionary = trails[1]
	assert_int(second["color"]).is_equal(1)
