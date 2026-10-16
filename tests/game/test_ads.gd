extends GdUnitTestSuite

const AdsScript := preload("res://autoload/ads.gd")

var _now := 1000.0


func _ads() -> Node:
	var ads: Node = auto_free(AdsScript.new())
	ads.backend = FakeAdsBackend.new()
	ads.clock_s = func() -> float: return _now
	var store := SaveStore.new("user://test_ads_save.json", "user://none.cfg")
	store.reset()
	ads.store = store
	add_child(ads)
	return ads


func test_after_level_shows_then_continues() -> void:
	var ads := _ads()
	var went := [0]
	ads.after_level(8, true, func() -> void: went[0] += 1)
	await await_millis(100)
	assert_int(went[0]).is_equal(1)
	assert_array(ads.backend.calls).contains_exactly(["interstitial"])


func test_after_level_without_ad_continues_at_once() -> void:
	var ads := _ads()
	var went := [0]
	ads.after_level(3, true, func() -> void: went[0] += 1)
	assert_int(went[0]).is_equal(1)
	assert_array(ads.backend.calls).is_empty()


func test_failed_rewarded_still_grants() -> void:
	var ads := _ads()
	ads.backend.fail_rewarded = true
	var got: Array[bool] = []
	ads.show_rewarded(&"continue", func(granted: bool) -> void: got.append(granted))
	await await_millis(100)
	assert_array(got).contains_exactly([true])


func test_rewarded_ignores_a_second_request_while_open() -> void:
	var ads := _ads()
	var got: Array[bool] = []
	ads.show_rewarded(&"continue", func(granted: bool) -> void: got.append(granted))
	ads.show_rewarded(&"continue", func(granted: bool) -> void: got.append(granted))
	assert_bool(ads.is_rewarded_open()).is_true()
	await await_millis(100)
	assert_array(got).contains_exactly([true])
	assert_bool(ads.is_rewarded_open()).is_false()


func test_desktop_without_the_native_plugin_uses_the_fake() -> void:
	var ads: Node = auto_free(AdsScript.new())
	add_child(ads)
	assert_bool(AdMobBackend.available()).is_false()
	assert_bool(ads.backend is FakeAdsBackend).is_true()


func test_leaving_twice_while_an_ad_shows_goes_once() -> void:
	var ads := _ads()
	var went := [0]
	ads.after_level(8, true, func() -> void: went[0] += 1)
	ads.after_level(8, true, func() -> void: went[0] += 1)
	assert_bool(ads.is_leaving()).is_true()
	await await_millis(100)
	assert_int(went[0]).is_equal(1)
	assert_bool(ads.is_leaving()).is_false()


## A backend whose ads never report back, like an activity killed mid-ad.
class SilentBackend:
	extends RefCounted
	var pending: Array[Callable] = []

	func show_interstitial(done: Callable) -> void:
		pending.append(done)

	func show_rewarded(done: Callable) -> void:
		pending.append(done)

	func privacy_options_required() -> bool:
		return false


func test_interstitial_that_never_closes_still_continues_once() -> void:
	var ads := _ads()
	ads.backend = SilentBackend.new()
	ads.callback_timeout_s = 0.1
	var went := [0]
	ads.after_level(8, true, func() -> void: went[0] += 1)
	assert_bool(ads.is_leaving()).is_true()
	await await_millis(300)
	assert_int(went[0]).is_equal(1)
	assert_bool(ads.is_leaving()).is_false()
	# A late callback must not navigate a second time.
	ads.backend.pending[0].call()
	assert_int(went[0]).is_equal(1)


func test_rewarded_that_never_closes_frees_the_button_and_a_late_close_still_grants_once() -> void:
	var ads := _ads()
	ads.backend = SilentBackend.new()
	ads.callback_timeout_s = 0.1
	var got: Array[bool] = []
	ads.show_rewarded(&"continue", func(granted: bool) -> void: got.append(granted))
	await await_millis(300)
	assert_array(got).is_empty()
	assert_bool(ads.is_rewarded_open()).is_false()
	ads.backend.pending[0].call(true)
	ads.backend.pending[0].call(true)
	assert_array(got).contains_exactly([true])
