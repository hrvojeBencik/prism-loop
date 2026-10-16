extends GdUnitTestSuite

const PATH := "user://test_progress.cfg"


func before_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_missing_file_gives_defaults() -> void:
	var store := ProgressStore.new(PATH)
	assert_bool(store.tutorial_done).is_false()
	assert_array(store.seen_banners).is_empty()


func test_round_trip() -> void:
	var store := ProgressStore.new(PATH)
	store.mark_tutorial_done()
	store.mark_seen("color_2")
	var again := ProgressStore.new(PATH)
	assert_bool(again.tutorial_done).is_true()
	assert_bool(again.has_seen("color_2")).is_true()
	assert_bool(again.has_seen("color_3")).is_false()


func test_reset_clears_everything() -> void:
	var store := ProgressStore.new(PATH)
	store.mark_tutorial_done()
	store.mark_seen("color_2")
	store.reset()
	var again := ProgressStore.new(PATH)
	assert_bool(again.tutorial_done).is_false()
	assert_array(again.seen_banners).is_empty()


func test_wrong_types_fall_back_to_defaults() -> void:
	var config := ConfigFile.new()
	config.set_value("tutorial", "done", "x")
	config.set_value("banners", "seen", 7)
	config.save(PATH)
	var store := ProgressStore.new(PATH)
	assert_bool(store.tutorial_done).is_false()
	assert_array(store.seen_banners).is_empty()
