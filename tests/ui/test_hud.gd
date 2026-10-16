extends GdUnitTestSuite


func test_stars_stop_landing_after_the_next_level_shows() -> void:
	var hud: Hud = auto_free(Hud.new())
	add_child(hud)
	var landed: Array[int] = []
	hud.star_landed.connect(func(i: int) -> void: landed.append(i))
	hud.show_win(3)
	# The player taps Next before the first star lands.
	hud.show_level(2)
	await await_millis(1000)
	assert_array(landed).is_empty()
