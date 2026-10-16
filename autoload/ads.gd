extends Node
## The only code that shows ads (architecture "Layers"). Autoload name: Ads.

## Set before the node enters the tree to inject one (tests); otherwise a fake is created.
var backend: Variant
## The save holding the interstitial counters; defaults to the shared one. Tests inject their own.
var store: SaveStore
var rules := AdRules.new()
## Unix seconds, so the 90 s gap holds across app restarts; tests replace it.
var clock_s := func() -> float: return Time.get_unix_time_from_system()

var _rewarded_open := false
var _leaving := false


func _ready() -> void:
	if store == null:
		store = Save.store
	rules.restore(store.levels_since_interstitial, store.last_interstitial_unix)
	if backend == null and AdMobBackend.available():
		var admob := AdMobBackend.new()
		admob.start()
		backend = admob
	if backend == null:
		var fake := FakeAdsBackend.new()
		fake.visible_curtain = OS.is_debug_build() and not OS.get_cmdline_user_args().has("--autoplay")
		backend = fake


## Called when the player leaves a finished level. Shows an interstitial when the rules allow,
## then calls `then`. Further calls while that ad is up are ignored.
func after_level(number: int, won: bool, then: Callable) -> void:
	if _leaving:
		return
	var now: float = clock_s.call()
	var show := rules.level_finished(number, won, now, store.ads_removed)
	if show:
		rules.shown(now)
	_save_counters()
	if not show:
		then.call()
		return
	_leaving = true
	Analytics.ad_event(&"interstitial", &"level_end")
	backend.show_interstitial(func() -> void:
		_leaving = false
		then.call())


## A lost level counts toward "every 2 levels" but never shows an ad.
func level_lost(number: int) -> void:
	rules.level_finished(number, false, clock_s.call(), store.ads_removed)
	_save_counters()


func is_leaving() -> bool:
	return _leaving


## Shows a rewarded ad; `done.call(granted)`. A failed ad still grants (architecture).
func show_rewarded(placement: StringName, done: Callable) -> void:
	if _rewarded_open:
		return
	_rewarded_open = true
	backend.show_rewarded(func(watched: bool) -> void:
		_rewarded_open = false
		Analytics.ad_event(&"rewarded" if watched else &"rewarded_failed", placement)
		done.call(true))


## The privacy options entry in Settings, required for players in the EEA and UK.
func privacy_options_required() -> bool:
	return backend.privacy_options_required()


func show_privacy_options() -> void:
	backend.show_privacy_options()


func is_rewarded_open() -> bool:
	return _rewarded_open


func _save_counters() -> void:
	store.set_interstitial_counters(rules.finished_since(), rules.last_shown_s())
