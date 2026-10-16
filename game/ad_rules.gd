class_name AdRules
extends RefCounted
## When an interstitial may show (spec "Ads").

const FIRST_LEVEL := 8
const EVERY_LEVELS := 2
const MIN_GAP_S := 90.0

var _finished_since := EVERY_LEVELS
var _last_shown_s := 0.0


## Records a finished level and returns whether an interstitial may show now. Level 0 is the daily.
func level_finished(number: int, won: bool, now_s: float, ads_removed: bool) -> bool:
	_finished_since += 1
	if not won or ads_removed or number < FIRST_LEVEL:
		return false
	return _finished_since >= EVERY_LEVELS and now_s - _last_shown_s >= MIN_GAP_S


func shown(now_s: float) -> void:
	_last_shown_s = now_s
	_finished_since = 0


func finished_since() -> int:
	return _finished_since


func last_shown_s() -> float:
	return _last_shown_s


## Restores saved counters (spec SaveData levels_since_interstitial, last_interstitial_unix).
func restore(finished_since_count: int, last_shown: float) -> void:
	_finished_since = finished_since_count
	_last_shown_s = last_shown
