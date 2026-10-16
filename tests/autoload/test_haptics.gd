extends GdUnitTestSuite

const HapticsScript := preload("res://autoload/haptics.gd")

var _calls: Array = []


func _make() -> Node:
	_calls = []
	var haptics: Node = auto_free(HapticsScript.new())
	haptics.backend = func(ms: int, amp: float) -> void: _calls.append([ms, amp])
	add_child(haptics)
	return haptics


func test_patterns_match_design_doc() -> void:
	var h := _make()
	assert_array(h.pattern_for(&"tap")).is_equal([[10, 0.3, 0]])
	assert_array(h.pattern_for(&"bin_full")).is_equal([[20, 0.7, 60], [20, 0.7, 0]])
	assert_array(h.pattern_for(&"pressure")).is_equal([[12, 0.4, 0]])
	assert_array(h.pattern_for(&"win")).is_equal([[15, 0.4, 50], [20, 0.6, 50], [30, 0.9, 0]])
	assert_array(h.pattern_for(&"lose")).is_equal([[250, 0.5, 0]])
	assert_array(h.pattern_for(&"star")).is_equal([[15, 0.6, 0]])


func test_sort_strength_rises_with_combo_and_caps() -> void:
	var h := _make()
	assert_float(h.pattern_for(&"sort", 0)[0][1]).is_equal_approx(0.5, 0.001)
	assert_float(h.pattern_for(&"sort", 4)[0][1]).is_equal_approx(0.7, 0.001)
	assert_float(h.pattern_for(&"sort", 8)[0][1]).is_equal_approx(0.9, 0.001)
	assert_float(h.pattern_for(&"sort", 20)[0][1]).is_equal_approx(0.9, 0.001)


func test_play_fires_first_pulse_immediately() -> void:
	var h := _make()
	h.play(&"tap")
	assert_array(_calls).is_equal([[10, 0.3]])


func test_play_fires_every_pulse_of_a_pattern() -> void:
	var h := _make()
	h.play(&"bin_full")
	await await_millis(200)
	assert_array(_calls).is_equal([[20, 0.7], [20, 0.7]])


func test_disabled_plays_nothing() -> void:
	var h := _make()
	h.enabled = false
	h.play(&"win")
	assert_array(_calls).is_empty()


func test_unknown_event_plays_nothing() -> void:
	var h := _make()
	h.play(&"nonsense")
	assert_array(_calls).is_empty()


func test_modifier_patterns() -> void:
	var h := _make()
	assert_array(h.pattern_for(&"bomb")).is_equal([[40, 0.8, 0]])
	assert_array(h.pattern_for(&"unlock")).is_equal([[10, 0.5, 0]])
