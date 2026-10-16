extends GdUnitTestSuite


func test_taps_below_the_top_bar_are_play_taps() -> void:
	assert_bool(InputZone.is_play_area(Vector2(540, 900), 0.0)).is_true()
	assert_bool(InputZone.is_play_area(Vector2(540, 1850), 0.0)).is_true()


func test_taps_in_hud_zones_are_ignored() -> void:
	assert_bool(InputZone.is_play_area(Vector2(540, 100), 0.0)).is_false()


func test_top_zone_grows_with_the_safe_area() -> void:
	assert_bool(InputZone.is_play_area(Vector2(540, 300), 120.0)).is_false()
	assert_bool(InputZone.is_play_area(Vector2(540, 400), 120.0)).is_true()
