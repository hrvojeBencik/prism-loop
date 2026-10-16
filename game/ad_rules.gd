class_name AdRules
extends RefCounted
## When an interstitial may show (spec "Ads").

const FIRST_LEVEL := 8
const EVERY_LEVELS := 2
const MIN_GAP_S := 90.0

var _finished_since := EVERY_LEVELS
var _last_shown_s := -INF


## Records a finished level and returns whether an interstitial may show now. Level 0 is the daily.
func level_finished(number: int, won: bool, now_s: float, ads_removed: bool) -> bool:
	_finished_since += 1
	if not won or ads_removed or number < FIRST_LEVEL:
		return false
	return _finished_since >= EVERY_LEVELS and now_s - _last_shown_s >= MIN_GAP_S


func shown(now_s: float) -> void:
	_last_shown_s = now_s
	_finished_since = 0
