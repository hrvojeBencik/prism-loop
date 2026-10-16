extends Node
## Analytics events (architecture "External services"). Game code calls only this. Until the
## GameAnalytics keys exist, events are logged and kept in memory. Autoload name: Analytics.

const MAX_EVENTS := 200

var events: Array[Dictionary] = []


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


func _send(event: Dictionary) -> void:
	events.append(event)
	if events.size() > MAX_EVENTS:
		events.pop_front()
	print("analytics: %s" % JSON.stringify(event))
