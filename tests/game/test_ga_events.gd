extends GdUnitTestSuite

const AnalyticsScript := preload("res://autoload/analytics.gd")


func test_level_events_become_progression_events() -> void:
	assert_array(GaEvents.calls_for({"name": "level_start", "level": 4})).is_equal(
		[["addProgressionEvent", ["start", "level_004", "", "", {}]]])
	assert_array(GaEvents.calls_for({"name": "level_complete", "level": 4, "stars": 3, "seconds": 61.5})).is_equal(
		[["addProgressionEventWithScore", ["complete", "level_004", "", "", 3]]])
	assert_array(GaEvents.calls_for({"name": "level_fail", "level": 5, "reason": "belt_full", "sorted": 12})).is_equal(
		[["addProgressionEvent", ["fail", "level_005", "", "", {}]], ["addDesignEventWithValue", ["level_fail:belt_full", 12.0]]])


func test_ads_streak_and_purchase_events() -> void:
	assert_array(GaEvents.calls_for({"name": "ad_shown", "kind": "interstitial", "placement": "level_end"})).is_equal(
		[["addAdEvent", ["show", "interstitial", "admob", "level_end", {}]]])
	assert_array(GaEvents.calls_for({"name": "ad_rewarded", "kind": "rewarded", "placement": "continue"})).is_equal(
		[["addAdEvent", ["reward_received", "rewarded_video", "admob", "continue", {}]]])
	assert_array(GaEvents.calls_for({"name": "ad_rewarded", "kind": "rewarded_failed", "placement": "continue"})).is_equal(
		[["addAdEvent", ["failed_show", "rewarded_video", "admob", "continue", {}]]])
	assert_array(GaEvents.calls_for({"name": "streak", "count": 3})).is_equal(
		[["addDesignEventWithValue", ["streak:days", 3.0]]])
	assert_array(GaEvents.calls_for({"name": "purchase", "id": "remove_ads"})).is_equal(
		[["addDesignEvent", ["purchase:remove_ads", {}]]])


func test_analytics_forwards_every_event_to_its_sink() -> void:
	var analytics: Node = auto_free(AnalyticsScript.new())
	var sent: Array = []
	analytics.sink = func(method: String, args: Array) -> void: sent.append([method, args])
	analytics.level_start(7)
	analytics.streak(2)
	assert_array(sent).is_equal([["addProgressionEvent", ["start", "level_007", "", "", {}]], ["addDesignEventWithValue", ["streak:days", 2.0]]])


func test_review_share_and_promo_events() -> void:
	assert_array(GaEvents.calls_for({"name": "review_ask", "level": 8})).is_equal(
		[["addDesignEventWithValue", ["review:ask", 8.0]]])
	assert_array(GaEvents.calls_for({"name": "review_open"})).is_equal([["addDesignEvent", ["review:open", {}]]])
	assert_array(GaEvents.calls_for({"name": "share", "kind": "win"})).is_equal([["addDesignEvent", ["share:win", {}]]])
	assert_array(GaEvents.calls_for({"name": "promo", "action": "tap", "id": "orbit-drift", "placement": "settings"})).is_equal(
		[["addDesignEvent", ["promo:tap:settings:orbit-drift", {}]]])
