extends GdUnitTestSuite


func test_time_is_minutes_and_seconds() -> void:
	assert_str(ResultFormat.time(72.4)).is_equal("1:12")
	assert_str(ResultFormat.time(9.0)).is_equal("0:09")


func test_combo() -> void:
	assert_str(ResultFormat.combo(9)).is_equal("×9")


func test_lose_title_rewards_being_close() -> void:
	assert_str(ResultFormat.lose_title(18, 24)).is_equal("So close")
	assert_str(ResultFormat.lose_title(17, 24)).is_equal("Belt full")


func test_sorts_left_is_singular_for_one() -> void:
	assert_str(ResultFormat.sorts_left(1)).is_equal("1 sort from clear")
	assert_str(ResultFormat.sorts_left(4)).is_equal("4 sorts from clear")


func test_timed_loss_title() -> void:
	assert_str(ResultFormat.lose_title(20, 24, &"timed_bin")).is_equal("Time's up")
	assert_str(ResultFormat.lose_title(20, 24)).is_equal("So close")


func test_teaser_explains_three_stars_first() -> void:
	assert_str(ResultFormat.teaser(4, 2)).is_equal("3 stars: miss at most 1 ball")


func test_teaser_names_the_next_mechanic_when_it_is_close() -> void:
	assert_str(ResultFormat.teaser(23, 3)).is_equal("Bombs arrive in 3 levels")
	assert_str(ResultFormat.teaser(25, 3)).is_equal("Bombs arrive next level")


func test_teaser_counts_down_to_the_next_world() -> void:
	assert_str(ResultFormat.teaser(28, 3)).is_equal("3 levels to World 3 · Hidden Colours")


func test_teaser_is_empty_far_from_anything_new() -> void:
	assert_str(ResultFormat.teaser(6, 3)).is_empty()
	assert_str(ResultFormat.teaser(60, 3)).is_empty()
