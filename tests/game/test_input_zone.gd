extends GdUnitTestSuite

const SIZE := Vector2(1080, 1920)


func test_taps_in_the_middle_are_play_taps() -> void:
	assert_bool(InputZone.is_play_area(Vector2(540, 900), SIZE)).is_true()


func test_taps_in_hud_zones_are_ignored() -> void:
	assert_bool(InputZone.is_play_area(Vector2(540, 100), SIZE)).is_false()
	assert_bool(InputZone.is_play_area(Vector2(540, 1800), SIZE)).is_false()


func test_zones_follow_taller_screens() -> void:
	var tall := Vector2(1080, 2340)
	assert_bool(InputZone.is_play_area(Vector2(540, 2200), tall)).is_false()
	assert_bool(InputZone.is_play_area(Vector2(540, 1900), tall)).is_true()
