class_name StreakModel
extends RefCounted
## The daily streak (spec "Daily streak", decision 021). Dates are local "YYYY-MM-DD" strings.

const MAX_FREEZES := 2
const MILESTONES := [3, 7, 14, 30]

var count := 0
var best := 0
var last_win_date := ""
var freezes := 0
var last_free_freeze_date := ""
var last_ad_freeze_date := ""


static func _unix(date: String) -> int:
	return Time.get_unix_time_from_datetime_string(date + "T12:00:00")


static func days_between(from: String, to: String) -> int:
	return roundi((_unix(to) - _unix(from)) / 86400.0)


static func add_days(date: String, days: int) -> String:
	return Time.get_date_string_from_unix_time(_unix(date) + days * 86400)


static func monday_on_or_before(date: String) -> String:
	var weekday: int = Time.get_datetime_dict_from_unix_time(_unix(date))["weekday"]
	return add_days(date, -posmod(weekday - 1, 7))


## Applies the weekly free freeze and covers missed days with freezes. Changes nothing when
## `today` is before the last counted win (clock moved backwards).
func refresh(today: String) -> Dictionary:
	var result := {"granted": false, "used": 0, "reset": false}
	if last_win_date != "" and days_between(last_win_date, today) < 0:
		return result
	var monday := monday_on_or_before(today)
	if last_free_freeze_date == "" or days_between(last_free_freeze_date, monday) > 0:
		last_free_freeze_date = monday
		if freezes < MAX_FREEZES:
			freezes += 1
			result["granted"] = true
	if count > 0 and last_win_date != "":
		var missed := days_between(last_win_date, today) - 1
		if missed > 0:
			var used := mini(missed, freezes)
			freezes -= used
			result["used"] = used
			if used < missed:
				count = 0
				result["reset"] = true
			else:
				# Frozen days keep the streak but do not add to it.
				last_win_date = add_days(today, -1)
	return result


func record_win(today: String) -> Dictionary:
	var result := {"increased": false, "count": count, "milestone": 0}
	if last_win_date != "" and days_between(last_win_date, today) < 0:
		return result
	refresh(today)
	if last_win_date == today:
		return result
	if count > 0 and days_between(last_win_date, today) == 1:
		count += 1
	else:
		count = 1
	last_win_date = today
	best = maxi(best, count)
	result["increased"] = true
	result["count"] = count
	if MILESTONES.has(count):
		result["milestone"] = count
	return result


func can_earn_ad_freeze(today: String) -> bool:
	return last_ad_freeze_date != today and freezes < MAX_FREEZES


func grant_ad_freeze(today: String) -> bool:
	if not can_earn_ad_freeze(today):
		return false
	freezes += 1
	last_ad_freeze_date = today
	return true


func won_today(today: String) -> bool:
	return last_win_date == today


func to_dict() -> Dictionary:
	return {
		"count": count, "best": best, "last_win_date": last_win_date, "freezes": freezes,
		"last_free_freeze_date": last_free_freeze_date, "last_ad_freeze_date": last_ad_freeze_date,
	}


func from_dict(d: Dictionary) -> void:
	count = maxi(_int(d.get("count")), 0)
	best = maxi(_int(d.get("best")), count)
	last_win_date = _date(d.get("last_win_date"))
	freezes = clampi(_int(d.get("freezes")), 0, MAX_FREEZES)
	last_free_freeze_date = _date(d.get("last_free_freeze_date"))
	last_ad_freeze_date = _date(d.get("last_ad_freeze_date"))


## Damaged or unknown values load as 0 or "" instead of stopping the read.
static func _int(value: Variant) -> int:
	if value is int or value is float:
		var number: float = value
		return int(clampf(number, -1e9, 1e9))
	return 0


static func _date(value: Variant) -> String:
	if value is String:
		var text: String = value
		if text.length() == 10 and text[4] == "-" and text[7] == "-":
			return text
	return ""
