extends Node
## The only code that shows ads (architecture "Layers"). Autoload name: Ads.

## Set before the node enters the tree to inject one (tests); otherwise a fake is created.
var backend: Variant
## The save holding the interstitial counters; defaults to the shared one. Tests inject their own.
var store: SaveStore
var rules := AdRules.new()
## Unix seconds, so the 90 s gap holds across app restarts; tests replace it.
var clock_s := func() -> float: return Time.get_unix_time_from_system()
## An ad that never reports back (activity killed, plugin fault) is treated as closed after this.
var callback_timeout_s := 90.0

var _rewarded_open := false
var _leaving := false


func _ready() -> void:
	if store == null:
		store = Save.store
	rules.restore(store.levels_since_interstitial, store.last_interstitial_unix)
	if backend == null and AdMobBackend.available():
		var admob := AdMobBackend.new()
		admob.consent_done = Analytics.start
		admob.start()
		backend = admob
	if backend == null:
		# No ad SDK means no consent step to wait for.
		Analytics.start.call_deferred()
		var fake := FakeAdsBackend.new()
		fake.visible_curtain = OS.is_debug_build() and not DebugArgs.get_args().has("--autoplay")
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
	var finish := _once(func(_unused: Variant) -> void:
		_leaving = false
		then.call())
	_watchdog(finish, null)
	backend.show_interstitial(func() -> void: finish.call(null))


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
	var finish := _once(func(watched: Variant) -> void:
		_rewarded_open = false
		Analytics.ad_event(&"rewarded" if watched else &"rewarded_failed", placement)
		done.call(true))
	# The watchdog only frees the button: on iOS a long ad keeps the game running, so granting
	# here could restart play behind the ad. The real callback still grants when it arrives.
	if is_inside_tree():
		get_tree().create_timer(callback_timeout_s, true, false, true).timeout.connect(func() -> void: _rewarded_open = false)
	backend.show_rewarded(func(watched: bool) -> void: finish.call(watched))


## The privacy options entry in Settings, required for players in the EEA and UK.
func privacy_options_required() -> bool:
	return backend.privacy_options_required()


func show_privacy_options() -> void:
	backend.show_privacy_options()


func is_rewarded_open() -> bool:
	return _rewarded_open


## Wraps `action` so only its first call runs: the backend callback or the watchdog, whichever is first.
static func _once(action: Callable) -> Callable:
	var fired := [false]
	return func(value: Variant) -> void:
		if fired[0]:
			return
		fired[0] = true
		action.call(value)


func _watchdog(finish: Callable, value: Variant) -> void:
	if not is_inside_tree():
		return
	get_tree().create_timer(callback_timeout_s, true, false, true).timeout.connect(func() -> void: finish.call(value))


func _save_counters() -> void:
	store.set_interstitial_counters(rules.finished_since(), rules.last_shown_s())
