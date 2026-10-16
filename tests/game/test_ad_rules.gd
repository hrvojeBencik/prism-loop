extends GdUnitTestSuite


func test_nothing_before_level_eight() -> void:
	var rules := AdRules.new()
	for n in range(1, 8):
		assert_bool(rules.level_finished(n, true, n * 100.0, false)).is_false()
	assert_bool(rules.level_finished(8, true, 900.0, false)).is_true()


func test_every_two_levels_and_ninety_seconds() -> void:
	var rules := AdRules.new()
	assert_bool(rules.level_finished(8, true, 1000.0, false)).is_true()
	rules.shown(1000.0)
	assert_bool(rules.level_finished(9, true, 1200.0, false)).is_false()
	assert_bool(rules.level_finished(10, true, 1050.0, false)).is_false()
	assert_bool(rules.level_finished(11, true, 1300.0, false)).is_true()


func test_losses_count_but_never_show() -> void:
	var rules := AdRules.new()
	rules.level_finished(8, true, 1000.0, false)
	rules.shown(1000.0)
	assert_bool(rules.level_finished(9, false, 1200.0, false)).is_false()
	assert_bool(rules.level_finished(9, true, 1300.0, false)).is_true()


func test_removed_ads_never_show() -> void:
	var rules := AdRules.new()
	assert_bool(rules.level_finished(20, true, 5000.0, true)).is_false()


func test_daily_never_shows() -> void:
	var rules := AdRules.new()
	assert_bool(rules.level_finished(0, true, 5000.0, false)).is_false()


func test_counters_survive_a_restart() -> void:
	var rules := AdRules.new()
	rules.level_finished(8, true, 1000.0, false)
	rules.shown(1000.0)
	var again := AdRules.new()
	again.restore(rules.finished_since(), rules.last_shown_s())
	assert_bool(again.level_finished(9, true, 1300.0, false)).is_false()
	assert_bool(again.level_finished(10, true, 1050.0, false)).is_false()
