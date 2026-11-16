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


func test_version_one_save_upgrades() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 1, "highest_unlocked": 4, "stars": {"1": 3}, "tutorial_done": true, "seen_banners": []}))
	file.close()
	var store := _store()
	assert_int(store.highest_unlocked).is_equal(4)
	assert_int(store.streak.count).is_equal(0)
	assert_bool(store.settings["haptics"]).is_true()
	assert_str(store.settings["skin_id"]).is_equal("ink")
	assert_array(store.unlocked_skins).contains_exactly(["ink"])


func test_streak_milestone_unlocks_a_skin_and_persists() -> void:
	var store := _store()
	store.record_streak_win("2026-10-13")
	store.record_streak_win("2026-10-14")
	var r := store.record_streak_win("2026-10-15")
	assert_str(r["skin"]).is_equal("ember")
	var again := _store()
	assert_int(again.streak.count).is_equal(3)
	assert_bool(again.unlocked_skins.has("ember")).is_true()


func test_settings_and_daily_persist() -> void:
	var store := _store()
	store.set_setting("sound", false)
	store.mark_daily_done("2026-10-16")
	var again := _store()
	assert_bool(again.settings["sound"]).is_false()
	assert_str(again.daily_done_date).is_equal("2026-10-16")
	assert_bool(again.daily_unlocked()).is_false()
	again.record_win(5, 1)
	assert_bool(again.daily_unlocked()).is_true()


func test_ads_removed_persists() -> void:
	var store := _store()
	store.set_ads_removed(true)
	assert_bool(_store().ads_removed).is_true()


func test_interstitial_counters_persist() -> void:
	var store := _store()
	store.set_interstitial_counters(1, 1792170000.0)
	var again := _store()
	assert_int(again.levels_since_interstitial).is_equal(1)
	assert_float(again.last_interstitial_unix).is_equal(1792170000.0)


func test_a_damaged_save_never_replaces_the_backup() -> void:
	var path := "user://test_backup_save.json"
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	var store := SaveStore.new(path, "user://none.cfg")
	store.record_win(1, 3)
	store.write()
	store.record_win(2, 2)
	store.write()
	# save.json is damaged (an earlier write was cut short); .bak still holds the level 1 win.
	var damaged := FileAccess.open(path, FileAccess.WRITE)
	damaged.store_string("{\"highest_unl")
	damaged.close()
	store.write()
	var backup := SaveStore.new(path + ".bak", "user://none.cfg")
	assert_int(backup.best_stars(1)).is_equal(3)


func test_review_and_promo_counters_round_trip_and_default_to_zero() -> void:
	var store := _store()
	assert_int(store.review_asks).is_equal(0)
	store.record_review_ask(1234.0)
	for i in 3:
		store.count_win_for_promo()
	store.record_promo_shown()
	store.count_win_for_promo()
	var again := _store()
	assert_int(again.review_asks).is_equal(1)
	assert_float(again.review_last_ask_unix).is_equal(1234.0)
	assert_int(again.wins_since_promo).is_equal(1)
	assert_int(again.promos_shown).is_equal(1)
	again.reset()
	assert_int(_store().review_asks).is_equal(0)
