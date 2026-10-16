extends GdUnitTestSuite

const AnalyticsScript := preload("res://autoload/analytics.gd")


func test_events_are_recorded_and_capped() -> void:
	var analytics: Node = auto_free(AnalyticsScript.new())
	analytics.level_start(4)
	analytics.level_complete(4, 3, 61.5)
	analytics.level_fail(5, &"belt_full", 12)
	analytics.streak(3)
	var names: Array[String] = []
	for e: Dictionary in analytics.events:
		names.append(e["name"])
	assert_array(names).contains_exactly(["level_start", "level_complete", "level_fail", "streak"])
	assert_int(analytics.events[1]["stars"]).is_equal(3)
	for i in 300:
		analytics.level_start(1)
	assert_int(analytics.events.size()).is_equal(AnalyticsScript.MAX_EVENTS)
