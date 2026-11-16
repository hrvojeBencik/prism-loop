class_name GaEvents
extends RefCounted
## Turns Analytics events into GameAnalytics SDK calls (decision 024). Pure, so tests can check it.

## [game key, secret key] per platform. These ship inside the app, as GameAnalytics intends.
const KEYS := {
	"Android": ["2c053bc64694dc6f5793f18c96d3c98a", "bf0f7e77fa008428f5973ebdadea2f11e1560bf9"],
	"iOS": ["bb4804c0e1cba6727a21dd5114ac4321", "a0c1babd9a811d0f7d646d52e6e531c57a60a6ca"],
}


## Keys for `platform` (an OS.get_name() value), or [] where the game sends nothing (desktop).
static func keys_for(platform: String) -> Array:
	return KEYS.get(platform, [])


## A list of [method, args] calls on the GameAnalytics singleton for one event.
static func calls_for(event: Dictionary) -> Array:
	match String(event["name"]):
		"level_start":
			return [["addProgressionEvent", ["start", _level(event), "", "", {}]]]
		"level_complete":
			return [["addProgressionEventWithScore", ["complete", _level(event), "", "", int(event["stars"])]]]
		"level_fail":
			return [["addProgressionEvent", ["fail", _level(event), "", "", {}]],
				["addDesignEventWithValue", ["level_fail:%s" % event["reason"], float(event["sorted"])]]]
		"ad_shown":
			return [["addAdEvent", ["show", "interstitial", "admob", String(event["placement"]), {}]]]
		"ad_rewarded":
			var action := "failed_show" if event["kind"] == "rewarded_failed" else "reward_received"
			return [["addAdEvent", [action, "rewarded_video", "admob", String(event["placement"]), {}]]]
		"streak":
			return [["addDesignEventWithValue", ["streak:days", float(event["count"])]]]
		"purchase":
			return [["addDesignEvent", ["purchase:%s" % event["id"], {}]]]
		"review_ask":
			return [["addDesignEventWithValue", ["review:ask", float(event["level"])]]]
		"review_open":
			return [["addDesignEvent", ["review:open", {}]]]
		"share":
			return [["addDesignEvent", ["share:%s" % event["kind"], {}]]]
		"promo":
			return [["addDesignEvent", ["promo:%s:%s:%s" % [event["action"], event["placement"], event["id"]], {}]]]
	return []


static func _level(event: Dictionary) -> String:
	return "level_%03d" % int(event["level"])
