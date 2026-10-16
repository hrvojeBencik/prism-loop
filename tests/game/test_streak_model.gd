extends GdUnitTestSuite

# 2026-10-12 is a Monday.


func test_date_helpers() -> void:
	assert_int(StreakModel.days_between("2026-10-12", "2026-10-15")).is_equal(3)
	assert_int(StreakModel.days_between("2026-10-15", "2026-10-12")).is_equal(-3)
	assert_str(StreakModel.add_days("2026-10-31", 1)).is_equal("2026-11-01")
	assert_str(StreakModel.monday_on_or_before("2026-10-16")).is_equal("2026-10-12")
	assert_str(StreakModel.monday_on_or_before("2026-10-12")).is_equal("2026-10-12")


func test_consecutive_days_grow_the_streak() -> void:
	var s := StreakModel.new()
	assert_int(s.record_win("2026-10-13")["count"]).is_equal(1)
	assert_int(s.record_win("2026-10-14")["count"]).is_equal(2)
	var r := s.record_win("2026-10-15")
	assert_int(r["count"]).is_equal(3)
	assert_int(r["milestone"]).is_equal(3)
	assert_int(s.best).is_equal(3)


func test_second_win_the_same_day_adds_nothing() -> void:
	var s := StreakModel.new()
	s.record_win("2026-10-13")
	var r := s.record_win("2026-10-13")
	assert_bool(r["increased"]).is_false()
	assert_int(s.count).is_equal(1)
	assert_bool(s.won_today("2026-10-13")).is_true()


func test_a_missed_day_uses_a_freeze() -> void:
	var s := StreakModel.new()
	s.record_win("2026-10-13")
	s.record_win("2026-10-14")
	assert_int(s.freezes).is_equal(1)
	var r := s.refresh("2026-10-16")
	assert_int(r["used"]).is_equal(1)
	assert_bool(r["reset"]).is_false()
	assert_int(s.record_win("2026-10-16")["count"]).is_equal(3)
	assert_int(s.freezes).is_equal(0)


func test_not_enough_freezes_resets() -> void:
	var s := StreakModel.new()
	s.record_win("2026-10-13")
	s.record_win("2026-10-14")
	s.freezes = 2
	var r := s.refresh("2026-10-18")
	assert_int(r["used"]).is_equal(2)
	assert_bool(r["reset"]).is_true()
	assert_int(s.count).is_equal(0)
	assert_int(s.record_win("2026-10-18")["count"]).is_equal(1)
	assert_int(s.best).is_equal(2)


func test_monday_grants_one_freeze_up_to_two() -> void:
	var s := StreakModel.new()
	assert_bool(s.refresh("2026-10-13")["granted"]).is_true()
	assert_bool(s.refresh("2026-10-14")["granted"]).is_false()
	assert_bool(s.refresh("2026-10-19")["granted"]).is_true()
	assert_int(s.freezes).is_equal(2)
	s.refresh("2026-10-26")
	assert_int(s.freezes).is_equal(2)


func test_clock_backwards_changes_nothing() -> void:
	var s := StreakModel.new()
	s.record_win("2026-10-13")
	s.record_win("2026-10-14")
	var r := s.record_win("2026-10-10")
	assert_bool(r["increased"]).is_false()
	assert_int(s.count).is_equal(2)
	assert_int(s.record_win("2026-10-15")["count"]).is_equal(3)


func test_ad_freeze_once_per_day_and_capped() -> void:
	var s := StreakModel.new()
	s.freezes = 0
	assert_bool(s.grant_ad_freeze("2026-10-13")).is_true()
	assert_bool(s.grant_ad_freeze("2026-10-13")).is_false()
	assert_bool(s.grant_ad_freeze("2026-10-14")).is_true()
	assert_bool(s.grant_ad_freeze("2026-10-15")).is_false()
	assert_int(s.freezes).is_equal(2)


func test_round_trip() -> void:
	var s := StreakModel.new()
	s.record_win("2026-10-13")
	var t := StreakModel.new()
	t.from_dict(s.to_dict())
	assert_int(t.count).is_equal(1)
	assert_str(t.last_win_date).is_equal("2026-10-13")
	assert_int(t.freezes).is_equal(s.freezes)


func test_damaged_values_load_as_defaults() -> void:
	var s := StreakModel.new()
	s.from_dict({"count": null, "best": "x", "last_win_date": null, "freezes": [1], "last_free_freeze_date": 5})
	assert_int(s.count).is_equal(0)
	assert_int(s.best).is_equal(0)
	assert_str(s.last_win_date).is_equal("")
	assert_int(s.freezes).is_equal(0)
	assert_str(s.last_free_freeze_date).is_equal("")


func test_ad_freeze_offer_rules() -> void:
	var s := StreakModel.new()
	s.freezes = 1
	assert_bool(s.can_earn_ad_freeze("2026-10-13")).is_true()
	s.grant_ad_freeze("2026-10-13")
	assert_bool(s.can_earn_ad_freeze("2026-10-13")).is_false()
	s.freezes = 0
	assert_bool(s.can_earn_ad_freeze("2026-10-13")).is_false()
	assert_bool(s.can_earn_ad_freeze("2026-10-14")).is_true()
	s.freezes = 2
	assert_bool(s.can_earn_ad_freeze("2026-10-14")).is_false()
