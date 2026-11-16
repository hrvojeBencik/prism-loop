extends Node
## Analytics events (architecture "External services"). Game code calls only this. Events are
## logged, kept in memory and, on Android and iOS, sent to GameAnalytics. Autoload name: Analytics.

const MAX_EVENTS := 200

var events: Array[Dictionary] = []
## Receives each GameAnalytics call as (method, args). Empty on desktop and in tests.
var sink := Callable()


## Starts GameAnalytics on Android and iOS. Ads calls it once the consent step is over, so the
## consent form always comes before any data leaves the device.
func start() -> void:
	if sink.is_valid():
		return
	var keys := GaEvents.keys_for(OS.get_name())
	if keys.is_empty() or not Engine.has_singleton("GameAnalytics"):
		return
	var ga := Engine.get_singleton("GameAnalytics")
	ga.setEnabledInfoLog(OS.is_debug_build())
	ga.configureBuild(str(ProjectSettings.get_setting("application/config/version", "0.1.0")))
	ga.init(keys[0], keys[1])
	sink = func(method: String, args: Array) -> void: ga.callv(method, args)


func level_start(number: int) -> void:
	_send({"name": "level_start", "level": number})


func level_complete(number: int, stars: int, seconds: float) -> void:
	_send({"name": "level_complete", "level": number, "stars": stars, "seconds": snappedf(seconds, 0.1)})


func level_fail(number: int, reason: StringName, sorted: int) -> void:
	_send({"name": "level_fail", "level": number, "reason": String(reason), "sorted": sorted})


func ad_event(kind: StringName, placement: StringName) -> void:
	_send({"name": "ad_shown" if kind == &"interstitial" else "ad_rewarded", "kind": String(kind), "placement": String(placement)})


func purchase(id: String) -> void:
	_send({"name": "purchase", "id": id})


func streak(count: int) -> void:
	_send({"name": "streak", "count": count})


func review_ask(level: int) -> void:
	_send({"name": "review_ask", "level": level})


func review_open() -> void:
	_send({"name": "review_open"})


## `kind` is win (the win picture) or app (the link from Settings).
func share(kind: StringName) -> void:
	_send({"name": "share", "kind": String(kind)})


## `action` is show or tap; `placement` is win or settings.
func promo(action: StringName, id: String, placement: StringName) -> void:
	_send({"name": "promo", "action": String(action), "id": id, "placement": String(placement)})


func _send(event: Dictionary) -> void:
	events.append(event)
	if events.size() > MAX_EVENTS:
		events.pop_front()
	print("analytics: %s" % JSON.stringify(event))
	if sink.is_valid():
		for call: Array in GaEvents.calls_for(event):
			sink.call(call[0], call[1])
