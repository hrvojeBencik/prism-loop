class_name AdMobBackend
extends RefCounted
## Google Mobile Ads through the Poing Studios plugin (decision 024). Asks for consent (UMP) first,
## then keeps one interstitial and one rewarded ad loaded. Debug builds always use Google's test
## units, so testers never tap live ads on the account.

const TEST_UNITS := {
	"Android": {"interstitial": "ca-app-pub-3940256099942544/1033173712", "rewarded": "ca-app-pub-3940256099942544/5224354917"},
	"iOS": {"interstitial": "ca-app-pub-3940256099942544/4411468910", "rewarded": "ca-app-pub-3940256099942544/1712485313"},
}
const UNITS := {
	"Android": {"interstitial": "ca-app-pub-7471321356104495/9126257885", "rewarded": "ca-app-pub-7471321356104495/1491310440"},
	"iOS": {"interstitial": "ca-app-pub-7471321356104495/8136609843", "rewarded": "ca-app-pub-7471321356104495/2306443520"},
}

var _interstitial: InterstitialAd
var _rewarded: RewardedAd
var _interstitial_loader := InterstitialAdLoader.new()
var _rewarded_loader := RewardedAdLoader.new()
var _initialized := false
## Runs once the consent step is over (answered, refused or failed); Analytics starts then.
var consent_done := Callable()
## The ad on screen now; only its callbacks count.
var _showing: Object


## True on a device build that carries the native plugin.
static func available() -> bool:
	return Engine.has_singleton("PoingGodotAdMob")


func start() -> void:
	UserMessagingPlatform.consent_information.update(ConsentRequestParameters.new(), _on_consent_updated, _on_consent_failed)


func _on_consent_updated() -> void:
	var consent := UserMessagingPlatform.consent_information
	if consent.get_is_consent_form_available() and consent.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
		UserMessagingPlatform.load_consent_form(_on_consent_form_loaded, _on_consent_failed)
	else:
		_initialize()


func _on_consent_form_loaded(form: ConsentForm) -> void:
	form.show(_on_consent_failed)


## Ads start whether consent was given, refused or could not be asked; the SDK applies the answer.
func _on_consent_failed(_error: FormError = null) -> void:
	_initialize()


## No loaded ad means no interstitial (architecture); `done` runs either way.
func show_interstitial(done: Callable) -> void:
	if _interstitial == null:
		_load_interstitial()
		done.call_deferred()
		return
	var ad := _interstitial
	_interstitial = null
	_showing = ad
	var callbacks := FullScreenContentCallback.new()
	callbacks.on_ad_dismissed_full_screen_content = func() -> void: _closed(ad, done, [])
	callbacks.on_ad_failed_to_show_full_screen_content = func(error: AdError) -> void:
		print("ads: interstitial failed to show: %s" % error.message)
		_closed(ad, done, [])
	ad.full_screen_content_callback = callbacks
	ad.show()


## `done.call(watched)`; Ads grants the reward even when this reports false.
func show_rewarded(done: Callable) -> void:
	if _rewarded == null:
		_load_rewarded()
		done.call_deferred(false)
		return
	var ad := _rewarded
	_rewarded = null
	_showing = ad
	var earned := [false]
	var callbacks := FullScreenContentCallback.new()
	callbacks.on_ad_dismissed_full_screen_content = func() -> void: _closed(ad, done, [earned[0]])
	callbacks.on_ad_failed_to_show_full_screen_content = func(error: AdError) -> void:
		print("ads: rewarded failed to show: %s" % error.message)
		_closed(ad, done, [false])
	ad.full_screen_content_callback = callbacks
	var reward := OnUserEarnedRewardListener.new()
	reward.on_user_earned_reward = func(_item: RewardedItem) -> void: earned[0] = true
	ad.show(reward)


## Runs once per shown ad. Ads from one loader share a uid, so the plugin's signal reaches every
## old ad too; those are ignored. Replacing the callbacks breaks the ad <-> callback cycle so the
## old ad is freed.
func _closed(ad: Object, done: Callable, args: Array) -> void:
	if ad != _showing:
		return
	_showing = null
	ad.set("full_screen_content_callback", FullScreenContentCallback.new())
	ad.call("destroy")
	if ad is InterstitialAd:
		_load_interstitial()
	else:
		_load_rewarded()
	done.bindv(args).call_deferred()


func _initialize() -> void:
	if _initialized:
		return
	_initialized = true
	if consent_done.is_valid():
		consent_done.call()
	# The game is rated for everyone, so ads stay family-friendly.
	var config := RequestConfiguration.new()
	config.max_ad_content_rating = RequestConfiguration.MAX_AD_CONTENT_RATING_PG
	MobileAds.set_request_configuration(config)
	var listener := OnInitializationCompleteListener.new()
	listener.on_initialization_complete = func(_status: InitializationStatus) -> void:
		_load_interstitial()
		_load_rewarded()
	MobileAds.initialize(listener)


static func unit_for(platform: String, kind: String, debug: bool) -> String:
	var table: Dictionary = TEST_UNITS if debug else UNITS
	var units: Dictionary = table.get(platform, table["Android"])
	return units[kind]


## True when the consent SDK says the player must be able to change their choices (EEA, UK).
func privacy_options_required() -> bool:
	return UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() \
		== ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED


func show_privacy_options() -> void:
	UserMessagingPlatform.show_privacy_options_form(func(_error: FormError) -> void: pass)


func _unit(kind: String) -> String:
	return unit_for(OS.get_name(), kind, OS.is_debug_build())


func _load_interstitial() -> void:
	if not _initialized:
		return
	var callback := InterstitialAdLoadCallback.new()
	callback.on_ad_loaded = func(ad: InterstitialAd) -> void: _interstitial = ad
	callback.on_ad_failed_to_load = func(error: LoadAdError) -> void:
		print("ads: interstitial failed to load: %s" % error.message)
	# A new loader per load gives each ad its own uid.
	_interstitial_loader = InterstitialAdLoader.new()
	_interstitial_loader.load(_unit("interstitial"), AdRequest.new(), callback)


func _load_rewarded() -> void:
	if not _initialized:
		return
	var callback := RewardedAdLoadCallback.new()
	callback.on_ad_loaded = func(ad: RewardedAd) -> void: _rewarded = ad
	callback.on_ad_failed_to_load = func(error: LoadAdError) -> void:
		print("ads: rewarded failed to load: %s" % error.message)
	_rewarded_loader = RewardedAdLoader.new()
	_rewarded_loader.load(_unit("rewarded"), AdRequest.new(), callback)
