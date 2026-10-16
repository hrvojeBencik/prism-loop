extends GdUnitTestSuite


func test_debug_builds_always_use_google_test_units() -> void:
	for platform in ["Android", "iOS"]:
		for kind in ["interstitial", "rewarded"]:
			assert_str(AdMobBackend.unit_for(platform, kind, true)).starts_with("ca-app-pub-3940256099942544/")


func test_release_builds_use_the_real_units() -> void:
	assert_str(AdMobBackend.unit_for("Android", "interstitial", false)).is_equal("ca-app-pub-7471321356104495/9126257885")
	assert_str(AdMobBackend.unit_for("Android", "rewarded", false)).is_equal("ca-app-pub-7471321356104495/1491310440")
	assert_str(AdMobBackend.unit_for("iOS", "interstitial", false)).is_equal("ca-app-pub-7471321356104495/8136609843")
	assert_str(AdMobBackend.unit_for("iOS", "rewarded", false)).is_equal("ca-app-pub-7471321356104495/2306443520")


func test_project_carries_the_real_admob_app_ids() -> void:
	assert_str(ProjectSettings.get_setting("admob/general/android/app_id", "")).is_equal("ca-app-pub-7471321356104495~5430555452")
	assert_str(ProjectSettings.get_setting("admob/general/ios/app_id", "")).is_equal("ca-app-pub-7471321356104495~7705365006")


func test_gameanalytics_keys_per_platform() -> void:
	assert_str(GaEvents.keys_for("Android")[0]).is_equal("2c053bc64694dc6f5793f18c96d3c98a")
	assert_str(GaEvents.keys_for("iOS")[0]).is_equal("bb4804c0e1cba6727a21dd5114ac4321")
	assert_array(GaEvents.keys_for("macOS")).is_empty()


func test_project_has_a_version_for_the_analytics_build() -> void:
	var version := str(ProjectSettings.get_setting("application/config/version", ""))
	assert_str(version).is_not_empty()
	assert_int(version.length()).is_less_equal(32)
