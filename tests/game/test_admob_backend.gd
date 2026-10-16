extends GdUnitTestSuite
## Drives AdMobBackend with the plugin's own ad objects; calling an ad's dismissal handler with its
## uid is what the native plugin's signal does for every connected ad with that uid.


func test_an_old_interstitial_never_reports_again() -> void:
	var backend := AdMobBackend.new()
	var first := [0]
	var second := [0]
	var a := InterstitialAd.new(7)
	backend._interstitial = a
	backend.show_interstitial(func() -> void: first[0] += 1)
	a._on_interstitial_ad_dismissed_full_screen_content(7)
	await await_millis(50)
	var b := InterstitialAd.new(7)
	backend._interstitial = b
	backend.show_interstitial(func() -> void: second[0] += 1)
	a._on_interstitial_ad_dismissed_full_screen_content(7)
	b._on_interstitial_ad_dismissed_full_screen_content(7)
	await await_millis(50)
	assert_int(first[0]).is_equal(1)
	assert_int(second[0]).is_equal(1)


func test_an_old_rewarded_never_reports_again() -> void:
	var backend := AdMobBackend.new()
	var first := [0]
	var second := [0]
	var a := RewardedAd.new(9)
	backend._rewarded = a
	backend.show_rewarded(func(_w: bool) -> void: first[0] += 1)
	a._on_rewarded_ad_dismissed_full_screen_content(9)
	await await_millis(50)
	var b := RewardedAd.new(9)
	backend._rewarded = b
	backend.show_rewarded(func(_w: bool) -> void: second[0] += 1)
	a._on_rewarded_ad_dismissed_full_screen_content(9)
	b._on_rewarded_ad_dismissed_full_screen_content(9)
	await await_millis(50)
	assert_int(first[0]).is_equal(1)
	assert_int(second[0]).is_equal(1)
