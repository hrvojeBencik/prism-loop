extends GdUnitTestSuite

const PATH := "user://test_save.json"
const LEGACY := "user://test_progress.cfg"


func before_test() -> void:
	for p in [PATH, PATH + ".bak", PATH + ".tmp", LEGACY]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _store() -> SaveStore:
	return SaveStore.new(PATH, LEGACY)


func test_defaults() -> void:
	var store := _store()
	assert_int(store.highest_unlocked).is_equal(1)
	assert_bool(store.is_unlocked(1)).is_true()
	assert_bool(store.is_unlocked(2)).is_false()
	assert_int(store.total_stars()).is_equal(0)
	assert_bool(store.tutorial_done).is_false()


func test_win_unlocks_the_next_level_and_keeps_stars() -> void:
	var store := _store()
	store.record_win(1, 2)
	assert_int(store.highest_unlocked).is_equal(2)
	assert_int(store.best_stars(1)).is_equal(2)
	var again := _store()
	assert_int(again.highest_unlocked).is_equal(2)
	assert_int(again.best_stars(1)).is_equal(2)


func test_replay_never_lowers_progress() -> void:
	var store := _store()
	store.record_win(1, 3)
	store.record_win(2, 2)
	store.record_win(1, 1)
	assert_int(store.best_stars(1)).is_equal(3)
	assert_int(store.highest_unlocked).is_equal(3)
	assert_int(store.total_stars()).is_equal(5)


func test_corrupt_file_falls_back_to_backup_then_defaults() -> void:
	var store := _store()
	store.record_win(1, 3)
	store.record_win(2, 3)
	# The second write moved the first good file to .bak; now break the main file.
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("{not json")
	file.close()
	var recovered := _store()
	assert_int(recovered.best_stars(1)).is_equal(3)
	file = FileAccess.open(PATH + ".bak", FileAccess.WRITE)
	file.store_string("[]")
	file.close()
	file = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("{\"stars\": 7}")
	file.close()
	var fresh := _store()
	assert_int(fresh.highest_unlocked).is_equal(1)
	assert_int(fresh.total_stars()).is_equal(0)


func test_migrates_the_old_progress_file() -> void:
	var config := ConfigFile.new()
	config.set_value("tutorial", "done", true)
	config.set_value("banners", "seen", ["color_2"])
	config.save(LEGACY)
	var store := _store()
	assert_bool(store.tutorial_done).is_true()
	assert_bool(store.has_seen("color_2")).is_true()


func test_unlock_all_and_reset() -> void:
	var store := _store()
	store.unlock_all(60)
	assert_bool(store.is_unlocked(60)).is_true()
	store.reset()
	assert_bool(store.is_unlocked(2)).is_false()


func test_wins_outside_the_catalog_are_not_recorded() -> void:
	var store := _store()
	store.record_win(99, 3)
	store.record_win(0, 3)
	assert_int(store.highest_unlocked).is_equal(1)
	assert_int(store.total_stars()).is_equal(0)


func test_bad_values_are_skipped_without_partial_state() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string('{"version":1,"highest_unlocked":1e300,"stars":{"1":null,"x":9,"2":2,"3":{"a":1}},"tutorial_done":true,"seen_banners":[]}')
	file.close()
	var store := _store()
	assert_int(store.highest_unlocked).is_equal(LevelCatalog.COUNT + 1)
	assert_int(store.total_stars()).is_equal(2)
	assert_int(store.best_stars(2)).is_equal(2)
	assert_bool(store.tutorial_done).is_true()
