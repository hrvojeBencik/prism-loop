extends Node
## The only code that shows ads (architecture "Layers"). Autoload name: Ads.

var backend: Variant = FakeAdsBackend.new()
var rules := AdRules.new()
## Seconds since start; tests replace it.
var clock_s := func() -> float: return Time.get_ticks_msec() / 1000.0

var _rewarded_open := false


## Called when the player leaves a finished level. Shows an interstitial when the rules allow,
## then calls `then`.
func after_level(number: int, won: bool, then: Callable) -> void:
	var now: float = clock_s.call()
	if not rules.level_finished(number, won, now, Save.store.ads_removed):
		then.call()
		return
	rules.shown(now)
	Analytics.ad_event(&"interstitial", &"level_end")
	backend.show_interstitial(then)


## Shows a rewarded ad; `done.call(granted)`. A failed ad still grants (architecture).
func show_rewarded(placement: StringName, done: Callable) -> void:
	if _rewarded_open:
		return
	_rewarded_open = true
	backend.show_rewarded(func(watched: bool) -> void:
		_rewarded_open = false
		Analytics.ad_event(&"rewarded" if watched else &"rewarded_failed", placement)
		done.call(true))


func is_rewarded_open() -> bool:
	return _rewarded_open
