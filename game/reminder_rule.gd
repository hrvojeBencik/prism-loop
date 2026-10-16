class_name ReminderRule
extends RefCounted
## When the evening reminder fires (spec "Reminder notification", decision 023).

const HOUR := 19


## Date of the next reminder at HOUR local, or "" when there is none.
static func next_fire(today: String, hour_now: int, won_today: bool, streak: int, enabled: bool) -> String:
	if not enabled or streak < 1:
		return ""
	if won_today or hour_now >= HOUR:
		return StreakModel.add_days(today, 1)
	return today


static func text(streak: int) -> String:
	return "Keep your %d-day streak alive" % streak
