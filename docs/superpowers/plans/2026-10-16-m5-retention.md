# Prism Loop M5: Retention Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the daily streak with freezes and skin rewards, the daily challenge, the evening reminder rule, prism skins and a Settings sheet.

**Architecture:** Pure, date-string based rule classes (`StreakModel`, `DailyGenerator`, `ReminderRule`, `Skins`) carry every decision and are unit-tested with fixed dates. `SaveStore` grows to save version 2 (streak, settings, daily). A `Clock` autoload gives "today" and can be fixed by a debug arg. Views read the save: map top bar (flame, daily, settings), win screen streak section, Settings sheet. Notifications get a logging backend now; the native plugin arrives with M6.

**Tech Stack:** Godot 4.7.2, typed GDScript, gdUnit4.

**Spec:** `docs/02-spec.md` (Daily streak, Daily challenge, Prism skins, Reminder notification, Settings, Data model StreakState and Settings), decisions 021 to 023.

## Global Constraints

- Dates are local calendar dates as `YYYY-MM-DD` strings; day arithmetic goes through `StreakModel.days_between` and `StreakModel.add_days`.
- Streak: a win on the day after the last counted win adds 1; a second win the same day adds nothing; each missed day uses one freeze; not enough freezes resets the streak (the next win makes it 1); a clock earlier than the last win changes nothing.
- Freezes: 1 free per week, granted on the first refresh on or after that week's Monday; at most 2 held; 1 extra per day from a rewarded ad (button arrives with ads in M6).
- Milestones 3, 7, 14, 30 unlock skins `ember`, `tide`, `aurora`, `gold`; the default skin is `ink`.
- Daily challenge: level number 0, generated from the date string; unlocks after level 5 is won; winning it counts as a streak win.
- Reminder: fires at 19:00 local; only when the reminder is on and the streak is 1 or more; skipped for today when the player already won today. Text: "Keep your %d-day streak alive".
- Settings: haptics, sound, reminder toggles and the skin picker. Music is hidden until a music loop exists; Restore purchases arrives with M6.
- Commit messages end with a blank line, `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01E2cTXfT7F3c24vWvXw19U8`.

## Review Focus

1. The player crosses midnight mid-level and wins after midnight: the win counts for the new day. `record_win` always uses `Clock.today()` at win time.
2. Three missed days with 2 freezes: both freezes are used and the streak resets. Test: `test_not_enough_freezes_resets`.
3. Save version 1 files load into version 2 with defaults for the new fields. Test: `test_version_one_save_upgrades`.
4. Clock moved backwards then forward again: no double counting and no reset. Test: `test_clock_backwards_changes_nothing`.
5. The daily challenge on two devices with the same date is identical. Test: `test_same_date_same_daily`.

---

### Task 1: Streak rules

**Files:**
- Create: `game/streak_model.gd`
- Test: `tests/game/test_streak_model.gd`

**Interfaces:**
- Produces `StreakModel`: fields `count`, `best`, `last_win_date`, `freezes`, `last_free_freeze_date`, `last_ad_freeze_date`; constants `MAX_FREEZES := 2`, `MILESTONES := [3, 7, 14, 30]`; static `days_between(from: String, to: String) -> int`, `add_days(date: String, days: int) -> String`, `monday_on_or_before(date: String) -> String`; methods `refresh(today: String) -> Dictionary` (keys `granted: bool`, `used: int`, `reset: bool`), `record_win(today: String) -> Dictionary` (keys `increased: bool`, `count: int`, `milestone: int`), `grant_ad_freeze(today: String) -> bool`, `won_today(today: String) -> bool`, `to_dict() -> Dictionary`, `from_dict(d: Dictionary)`.

- [ ] **Step 1: Write the failing tests**

`tests/game/test_streak_model.gd`:

```gdscript
extends GdUnitTestSuite

# 2026-10-12 is a Monday.


func test_date_helpers() -> void:
	assert_int(StreakModel.days_between("2026-10-12", "2026-10-15")).is_equal(3)
	assert_int(StreakModel.days_between("2026-10-15", "2026-10-12")).is_equal(-3)
	assert_str(StreakModel.add_days("2026-10-31", 1)).is_equal("2026-11-01")
	assert_str(StreakModel.monday_on_or_before("2026-10-16")).is_equal("2026-10-12")
	assert_str(StreakModel.monday_on_or_before("2026-10-12")).is_equal("2026-10-12")


func test_consecutive_days_grow_the_streak() -> void:
	var s := StreakModel.new()
	assert_int(s.record_win("2026-10-13")["count"]).is_equal(1)
	assert_int(s.record_win("2026-10-14")["count"]).is_equal(2)
	var r := s.record_win("2026-10-15")
	assert_int(r["count"]).is_equal(3)
	assert_int(r["milestone"]).is_equal(3)
	assert_int(s.best).is_equal(3)


func test_second_win_the_same_day_adds_nothing() -> void:
	var s := StreakModel.new()
	s.record_win("2026-10-13")
	var r := s.record_win("2026-10-13")
	assert_bool(r["increased"]).is_false()
	assert_int(s.count).is_equal(1)
	assert_bool(s.won_today("2026-10-13")).is_true()


func test_a_missed_day_uses_a_freeze() -> void:
	var s := StreakModel.new()
	s.record_win("2026-10-13")
	s.record_win("2026-10-14")
	assert_int(s.freezes).is_equal(1)
	var r := s.refresh("2026-10-16")
	assert_int(r["used"]).is_equal(1)
	assert_bool(r["reset"]).is_false()
	assert_int(s.record_win("2026-10-16")["count"]).is_equal(3)
	assert_int(s.freezes).is_equal(0)


func test_not_enough_freezes_resets() -> void:
	var s := StreakModel.new()
	s.record_win("2026-10-13")
	s.record_win("2026-10-14")
	s.freezes = 2
	var r := s.refresh("2026-10-18")
	assert_int(r["used"]).is_equal(2)
	assert_bool(r["reset"]).is_true()
	assert_int(s.count).is_equal(0)
	assert_int(s.record_win("2026-10-18")["count"]).is_equal(1)
	assert_int(s.best).is_equal(2)


func test_monday_grants_one_freeze_up_to_two() -> void:
	var s := StreakModel.new()
	assert_bool(s.refresh("2026-10-13")["granted"]).is_true()
	assert_bool(s.refresh("2026-10-14")["granted"]).is_false()
	assert_bool(s.refresh("2026-10-19")["granted"]).is_true()
	assert_int(s.freezes).is_equal(2)
	s.refresh("2026-10-26")
	assert_int(s.freezes).is_equal(2)


func test_clock_backwards_changes_nothing() -> void:
	var s := StreakModel.new()
	s.record_win("2026-10-13")
	s.record_win("2026-10-14")
	var r := s.record_win("2026-10-10")
	assert_bool(r["increased"]).is_false()
	assert_int(s.count).is_equal(2)
	assert_int(s.record_win("2026-10-15")["count"]).is_equal(3)


func test_ad_freeze_once_per_day_and_capped() -> void:
	var s := StreakModel.new()
	s.freezes = 0
	assert_bool(s.grant_ad_freeze("2026-10-13")).is_true()
	assert_bool(s.grant_ad_freeze("2026-10-13")).is_false()
	assert_bool(s.grant_ad_freeze("2026-10-14")).is_true()
	assert_bool(s.grant_ad_freeze("2026-10-15")).is_false()
	assert_int(s.freezes).is_equal(2)


func test_round_trip() -> void:
	var s := StreakModel.new()
	s.record_win("2026-10-13")
	var t := StreakModel.new()
	t.from_dict(s.to_dict())
	assert_int(t.count).is_equal(1)
	assert_str(t.last_win_date).is_equal("2026-10-13")
	assert_int(t.freezes).is_equal(s.freezes)
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests/game/test_streak_model.gd`
Expected: FAIL, `StreakModel` not declared.

- [ ] **Step 3: Write the implementation**

`game/streak_model.gd`:

```gdscript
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


func grant_ad_freeze(today: String) -> bool:
	if last_ad_freeze_date == today or freezes >= MAX_FREEZES:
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
	count = maxi(int(d.get("count", 0)), 0)
	best = maxi(int(d.get("best", 0)), count)
	last_win_date = str(d.get("last_win_date", ""))
	freezes = clampi(int(d.get("freezes", 0)), 0, MAX_FREEZES)
	last_free_freeze_date = str(d.get("last_free_freeze_date", ""))
	last_ad_freeze_date = str(d.get("last_ad_freeze_date", ""))
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 5: Commit**

```bash
git add game/streak_model.gd tests/game/test_streak_model.gd
git commit -m "feat: daily streak rules with freezes and milestones"
```

---

### Task 2: Save version 2, clock, daily, reminder rule and skins

**Files:**
- Modify: `game/save_store.gd`
- Create: `autoload/clock.gd`, `data/daily_generator.gd`, `game/reminder_rule.gd`, `data/skins.gd`
- Modify: `project.godot` (Clock autoload, before Save)
- Test: `tests/game/test_save_store.gd` (append), `tests/data/test_daily_generator.gd`, `tests/game/test_reminder_rule.gd`, `tests/data/test_skins.gd`

**Interfaces:**
- Produces:
  - `SaveStore` version 2: fields `streak: StreakModel`, `settings: Dictionary` (keys `haptics`, `sound`, `reminder`: bool; `skin_id`: String), `unlocked_skins: Array[String]`, `daily_done_date: String`; methods `record_streak_win(today) -> Dictionary` (adds `skin` to the result on a milestone), `set_setting(key: String, value: Variant)`, `daily_unlocked() -> bool` (level 5 won), `mark_daily_done(today)`.
  - Autoload `Clock`: `today() -> String`; user arg `--today=YYYY-MM-DD` fixes it.
  - `DailyGenerator.level_for(date: String) -> LevelData` (number 0).
  - `ReminderRule.next_fire(today: String, hour_now: int, won_today: bool, streak: int, enabled: bool) -> String` ("" when none, else "YYYY-MM-DD"; the hour is always `ReminderRule.HOUR`), `ReminderRule.text(streak: int) -> String`.
  - `Skins.ALL` (array of dictionaries with `id`, `name`, `days`, `rim`: Color, `glow`: float, `sparks`: int), `Skins.get_skin(id: String) -> Dictionary`, `Skins.for_milestone(days: int) -> String`.

- [ ] **Step 1: Write the failing tests**

Append to `tests/game/test_save_store.gd`:

```gdscript
func test_version_one_save_upgrades() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 1, "highest_unlocked": 4, "stars": {"1": 3}, "tutorial_done": true, "seen_banners": []}))
	file.close()
	var store := _store()
	assert_int(store.highest_unlocked).is_equal(4)
	assert_int(store.streak.count).is_equal(0)
	assert_bool(store.settings["haptics"]).is_true()
	assert_str(store.settings["skin_id"]).is_equal("ink")
	assert_array(store.unlocked_skins).contains_exactly(["ink"])


func test_streak_milestone_unlocks_a_skin_and_persists() -> void:
	var store := _store()
	store.record_streak_win("2026-10-13")
	store.record_streak_win("2026-10-14")
	var r := store.record_streak_win("2026-10-15")
	assert_str(r["skin"]).is_equal("ember")
	var again := _store()
	assert_int(again.streak.count).is_equal(3)
	assert_bool(again.unlocked_skins.has("ember")).is_true()


func test_settings_and_daily_persist() -> void:
	var store := _store()
	store.set_setting("sound", false)
	store.mark_daily_done("2026-10-16")
	var again := _store()
	assert_bool(again.settings["sound"]).is_false()
	assert_str(again.daily_done_date).is_equal("2026-10-16")
	assert_bool(again.daily_unlocked()).is_false()
	again.record_win(5, 1)
	assert_bool(again.daily_unlocked()).is_true()
```

`tests/data/test_daily_generator.gd`:

```gdscript
extends GdUnitTestSuite


func test_same_date_same_daily() -> void:
	var a := DailyGenerator.level_for("2026-10-16")
	var b := DailyGenerator.level_for("2026-10-16")
	assert_int(a.number).is_equal(0)
	assert_int(a.rng_seed).is_equal(b.rng_seed)
	assert_float(a.belt_speed).is_equal(b.belt_speed)
	assert_array(a.colors).is_equal(b.colors)
	assert_int(a.bomb_count).is_equal(b.bomb_count)


func test_dates_differ() -> void:
	var seeds := {}
	for day in 7:
		seeds[DailyGenerator.level_for(StreakModel.add_days("2026-10-16", day)).rng_seed] = true
	assert_int(seeds.size()).is_equal(7)


func test_daily_is_winnable() -> void:
	var r := DifficultySim.evaluate(DailyGenerator.level_for("2026-10-16"), 20, 7)
	assert_float(r["win_rate"]).is_greater_equal(0.6)
```

`tests/game/test_reminder_rule.gd`:

```gdscript
extends GdUnitTestSuite


func test_tonight_when_no_win_yet() -> void:
	assert_str(ReminderRule.next_fire("2026-10-16", 10, false, 3, true)).is_equal("2026-10-16")


func test_tomorrow_after_a_win_or_after_seven() -> void:
	assert_str(ReminderRule.next_fire("2026-10-16", 10, true, 3, true)).is_equal("2026-10-17")
	assert_str(ReminderRule.next_fire("2026-10-16", 20, false, 3, true)).is_equal("2026-10-17")


func test_none_without_streak_or_when_off() -> void:
	assert_str(ReminderRule.next_fire("2026-10-16", 10, false, 0, true)).is_equal("")
	assert_str(ReminderRule.next_fire("2026-10-16", 10, false, 3, false)).is_equal("")


func test_text_names_the_streak() -> void:
	assert_str(ReminderRule.text(5)).is_equal("Keep your 5-day streak alive")
```

`tests/data/test_skins.gd`:

```gdscript
extends GdUnitTestSuite


func test_five_skins_with_milestones() -> void:
	assert_int(Skins.ALL.size()).is_equal(5)
	assert_str(Skins.for_milestone(3)).is_equal("ember")
	assert_str(Skins.for_milestone(7)).is_equal("tide")
	assert_str(Skins.for_milestone(14)).is_equal("aurora")
	assert_str(Skins.for_milestone(30)).is_equal("gold")
	assert_str(Skins.for_milestone(4)).is_equal("")


func test_unknown_skin_falls_back_to_ink() -> void:
	assert_str(Skins.get_skin("nope")["id"]).is_equal("ink")
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh`
Expected: FAIL; `DailyGenerator`, `ReminderRule`, `Skins` not declared; `streak` not found on `SaveStore`.

- [ ] **Step 3: Write the implementation**

`data/skins.gd`:

```gdscript
class_name Skins
extends RefCounted
## Prism skins (decision 022): rim colour, glow strength and spark amount. No gameplay effect.

const ALL := [
	{"id": "ink", "name": "Ink", "days": 0, "rim": Color("#3A3A40"), "glow": 1.6, "sparks": 18},
	{"id": "ember", "name": "Ember", "days": 3, "rim": Color("#FF6B3D"), "glow": 1.8, "sparks": 24},
	{"id": "tide", "name": "Tide", "days": 7, "rim": Color("#3DC8FF"), "glow": 1.8, "sparks": 24},
	{"id": "aurora", "name": "Aurora", "days": 14, "rim": Color("#9D7BFF"), "glow": 2.0, "sparks": 30},
	{"id": "gold", "name": "Gold", "days": 30, "rim": Color("#FFD60A"), "glow": 2.2, "sparks": 36},
]


static func get_skin(id: String) -> Dictionary:
	for skin: Dictionary in ALL:
		if skin["id"] == id:
			return skin
	return ALL[0]


static func for_milestone(days: int) -> String:
	for skin: Dictionary in ALL:
		if int(skin["days"]) == days and days > 0:
			return skin["id"]
	return ""
```

`game/reminder_rule.gd`:

```gdscript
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
```

`data/daily_generator.gd`:

```gdscript
class_name DailyGenerator
extends RefCounted
## One daily challenge per date (spec "Daily challenge"). The date string seeds everything, so
## every device builds the same level.

const MODIFIERS := ["none", "locked", "mystery", "bombs"]


static func level_for(date: String) -> LevelData:
	var rng := RandomNumberGenerator.new()
	rng.seed = date.hash()
	var colors := 3 + rng.randi_range(0, 1)
	var data := LevelCatalog.make(26 if colors == 4 else 6, 1.8 + rng.randf() * 0.3, 0.4)
	data.number = 0
	data.rng_seed = date.hash()
	data.locked_share = 0.0
	data.mystery_share = 0.0
	data.bomb_count = 0
	var kind: String = MODIFIERS[rng.randi_range(0, MODIFIERS.size() - 1)]
	match kind:
		"locked":
			data.locked_share = 0.2
		"mystery":
			data.mystery_share = 0.25
		"bombs":
			data.bomb_count = 2
	return data
```

`autoload/clock.gd`:

```gdscript
extends Node
## Today's local date as "YYYY-MM-DD". `-- --today=YYYY-MM-DD` fixes it for testing. Autoload name: Clock.

var _fixed := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--today="):
			_fixed = arg.trim_prefix("--today=")


func today() -> String:
	if _fixed != "":
		return _fixed
	return Time.get_date_string_from_system()


func hour_now() -> int:
	return int(Time.get_datetime_dict_from_system()["hour"])
```

In `game/save_store.gd`:
- Set `const VERSION := 2`.
- Add fields after `var seen_banners`:

```gdscript
var streak := StreakModel.new()
var settings := {"haptics": true, "sound": true, "reminder": true, "skin_id": "ink"}
var unlocked_skins: Array[String] = ["ink"]
var daily_done_date := ""
```

- Add methods:

```gdscript
## Records a streak win for `today`; on a milestone the result gains `skin` (the unlocked skin id).
func record_streak_win(today: String) -> Dictionary:
	var result := streak.record_win(today)
	result["skin"] = ""
	var milestone: int = result["milestone"]
	if milestone > 0:
		var skin := Skins.for_milestone(milestone)
		if skin != "" and not unlocked_skins.has(skin):
			unlocked_skins.append(skin)
			result["skin"] = skin
	write()
	return result


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	write()


func daily_unlocked() -> bool:
	return best_stars(5) > 0


func mark_daily_done(today: String) -> void:
	daily_done_date = today
	write()
```

- In `reset()`, also reset `streak = StreakModel.new()`, `settings` to the defaults, `unlocked_skins = ["ink"]` (typed) and `daily_done_date = ""`.
- In `write()`, add to the JSON dictionary: `"streak": streak.to_dict()`, `"settings": settings`, `"unlocked_skins": unlocked_skins`, `"daily_done_date": daily_done_date`.
- At the end of `_read()` (before `return true`), add:

```gdscript
	var streak_in: Variant = data.get("streak", {})
	streak = StreakModel.new()
	if streak_in is Dictionary:
		streak.from_dict(streak_in)
	var settings_in: Variant = data.get("settings", {})
	if settings_in is Dictionary:
		var given: Dictionary = settings_in
		for key in settings:
			if given.has(key) and typeof(given[key]) == typeof(settings[key]):
				settings[key] = given[key]
	var skins_in: Variant = data.get("unlocked_skins", ["ink"])
	unlocked_skins.assign(["ink"])
	if skins_in is Array:
		var skins_list: Array = skins_in
		for id in skins_list:
			if not unlocked_skins.has(str(id)):
				unlocked_skins.append(str(id))
	daily_done_date = str(data.get("daily_done_date", ""))
```

In `project.godot` under `[autoload]`, add `Clock="*res://autoload/clock.gd"` before the `Save=` line.

- [ ] **Step 4: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 5: Commit**

```bash
git add game data autoload project.godot tests
git commit -m "feat: save v2 with streak and settings; daily challenge, reminder rule and skins"
```

---

### Task 3: Settings sheet, skins in the prism, settings applied

**Files:**
- Create: `ui/settings/settings_sheet.gd`, `autoload/notifications.gd`
- Modify: `autoload/save.gd`, `game/prism_view.gd`, `game/juice.gd`, `ui/hud/hud.gd`, `game/level.gd`, `project.godot`
- Test: `tests/ui/test_settings_sheet.gd`

**Interfaces:**
- Produces:
  - `SettingsSheet` (CanvasLayer): `open()`, `close()`, signal `closed`; toggles for haptics, sound and reminder; skin picker with locked skins dim and labelled "N-day streak".
  - `Save.apply_settings()` sets `Haptics.enabled`, `Audio.enabled` and reschedules the reminder.
  - Autoload `Notifications`: `schedule(date: String, hour: int, text: String)`, `cancel_all()`, field `last_scheduled: Dictionary`; logs instead of calling a native plugin (M6 replaces the backend).
  - `PrismView.set_skin(skin: Dictionary)`; `Juice.set_spark_amount(amount: int)`.
  - `Hud` signal `settings_pressed`; pause sheet "Settings".

- [ ] **Step 1: Write the failing test**

`tests/ui/test_settings_sheet.gd`:

```gdscript
extends GdUnitTestSuite


func test_toggle_changes_the_setting_and_skin_rows_show_locks() -> void:
	var store := SaveStore.new("user://test_settings_save.json", "user://none.cfg")
	store.reset()
	var sheet: SettingsSheet = auto_free(SettingsSheet.new())
	sheet.store = store
	add_child(sheet)
	sheet.open()
	sheet.toggle(&"sound")
	assert_bool(store.settings["sound"]).is_false()
	assert_bool(sheet.is_skin_selectable("ink")).is_true()
	assert_bool(sheet.is_skin_selectable("ember")).is_false()
	sheet.select_skin("ember")
	assert_str(store.settings["skin_id"]).is_equal("ink")
	store.unlocked_skins.append("ember")
	sheet.select_skin("ember")
	assert_str(store.settings["skin_id"]).is_equal("ember")
```

- [ ] **Step 2: Run test to verify it fails**

Run: `tools/run_tests.sh res://tests/ui/test_settings_sheet.gd`
Expected: FAIL, `SettingsSheet` not declared.

- [ ] **Step 3: Write the implementation**

`ui/settings/settings_sheet.gd`:

```gdscript
class_name SettingsSheet
extends CanvasLayer
## Settings: haptics, sound, reminder, prism skin. Music and Restore purchases arrive later.

signal closed

const ROW_SIZE := Vector2(760, 120)

## The save to edit; defaults to the shared one.
var store: SaveStore

var _root: ColorRect
var _box: VBoxContainer


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	if store == null:
		store = Save.store
	_root = ColorRect.new()
	_root.color = Palette.BACKGROUND
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = InkTheme.build()
	_root.visible = false
	add_child(_root)
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 24)
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.anchor_top = 0.5
	_box.anchor_bottom = 0.5
	_box.offset_left = -400.0
	_box.offset_right = 400.0
	_box.offset_top = -800.0
	_box.offset_bottom = 800.0
	_root.add_child(_box)


func open() -> void:
	_rebuild()
	_root.visible = true


func close() -> void:
	_root.visible = false
	closed.emit()


func toggle(key: StringName) -> void:
	var name := String(key)
	var value: bool = store.settings[name]
	store.set_setting(name, not value)
	_apply()
	_rebuild()


func is_skin_selectable(id: String) -> bool:
	return store.unlocked_skins.has(id)


func select_skin(id: String) -> void:
	if not is_skin_selectable(id):
		return
	store.set_setting("skin_id", id)
	_apply()
	_rebuild()


func _apply() -> void:
	if store == Save.store:
		Save.apply_settings()


func _rebuild() -> void:
	for child in _box.get_children():
		child.queue_free()
	_box.add_child(InkTheme.caps_label("Settings", Palette.TEXT_DIM))
	for key: StringName in [&"haptics", &"sound", &"reminder"]:
		var on: bool = store.settings[String(key)]
		var button := Button.new()
		button.text = "%s   %s" % [String(key).capitalize(), "On" if on else "Off"]
		button.theme_type_variation = &"OutlineButton"
		button.custom_minimum_size = ROW_SIZE
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(toggle.bind(key))
		_box.add_child(button)
	_box.add_child(InkTheme.caps_label("Prism", Palette.TEXT_DIM))
	for skin: Dictionary in Skins.ALL:
		var id: String = skin["id"]
		var button := Button.new()
		var selected: bool = store.settings["skin_id"] == id
		if is_skin_selectable(id):
			button.text = ("● " if selected else "") + str(skin["name"])
		else:
			button.text = "%s   %d-day streak" % [skin["name"], int(skin["days"])]
			button.disabled = true
		button.theme_type_variation = &"TextButton"
		button.custom_minimum_size = Vector2(ROW_SIZE.x, 96)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(select_skin.bind(id))
		_box.add_child(button)
	var done := Button.new()
	done.text = "Done"
	done.custom_minimum_size = ROW_SIZE
	done.focus_mode = Control.FOCUS_NONE
	done.pressed.connect(close)
	_box.add_child(done)
```

`autoload/notifications.gd`:

```gdscript
extends Node
## Local notifications. This backend only records and logs; M6 adds the native plugin.
## Autoload name: Notifications.

var last_scheduled := {}


func schedule(date: String, hour: int, text: String) -> void:
	last_scheduled = {"date": date, "hour": hour, "text": text}
	print("notification scheduled %s %02d:00 \"%s\"" % [date, hour, text])


func cancel_all() -> void:
	last_scheduled = {}
```

Replace `autoload/save.gd` with:

```gdscript
extends Node
## Shares one SaveStore between the level map and the game, and applies settings. Autoload name: Save.

var store := SaveStore.new()


func _ready() -> void:
	apply_settings.call_deferred()


func apply_settings() -> void:
	Haptics.enabled = store.settings["haptics"]
	Audio.enabled = store.settings["sound"]
	reschedule_reminder()


func reschedule_reminder() -> void:
	Notifications.cancel_all()
	var today := Clock.today()
	var date := ReminderRule.next_fire(today, Clock.hour_now(), store.streak.won_today(today), store.streak.count, store.settings["reminder"])
	if date != "":
		Notifications.schedule(date, ReminderRule.HOUR, ReminderRule.text(store.streak.count))
```

In `project.godot` under `[autoload]`, add `Notifications="*res://autoload/notifications.gd"` before `Save=`.

In `game/prism_view.gd`:
- Add `var _skin := Skins.get_skin("ink")` after `var _combo := 0`, and:

```gdscript
func set_skin(skin: Dictionary) -> void:
	_skin = skin
	queue_redraw()
```

- In `_draw()`, replace `draw_arc(Vector2.ZERO, RIM, 0.0, TAU, 96, Palette.LINE, LINE, true)` with `draw_arc(Vector2.ZERO, RIM, 0.0, TAU, 96, _skin["rim"], LINE, true)` and `draw_colored_polygon(_ring_segment(from_angle, to_angle), Palette.glow(exits[i], 1.6))` with `draw_colored_polygon(_ring_segment(from_angle, to_angle), Palette.glow(exits[i], float(_skin["glow"])))`.

In `game/juice.gd`, add:

```gdscript
func set_spark_amount(amount: int) -> void:
	for particles in _sparks:
		particles.amount = amount
```

In `ui/hud/hud.gd`: add `signal settings_pressed`; in `_build_sheet()` add `box.add_child(_sheet_button("Settings", &"TextButton", &"settings"))` after the "Level map" line; in `sheet_action` add `&"settings": settings_pressed.emit()`.

In `game/level.gd`:
- Add `var _settings: SettingsSheet` after `var _banner: Banner`; in `_ready()` after `add_child(_banner)`:

```gdscript
	_settings = SettingsSheet.new()
	add_child(_settings)
	_settings.closed.connect(_apply_skin)
	_hud.settings_pressed.connect(func() -> void:
		_hud.set_paused(true)
		_settings.open())
```

- At the end of `load_level()`, add `_apply_skin()`, and append:

```gdscript
func _apply_skin() -> void:
	var skin := Skins.get_skin(Save.store.settings["skin_id"])
	_prism_view.set_skin(skin)
	_juice.set_spark_amount(skin["sparks"])
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 5: Commit**

```bash
git add ui game autoload project.godot tests
git commit -m "feat: settings sheet, prism skins, settings applied, reminder scheduling"
```

---

### Task 4: Streak on the win screen and map; the daily challenge

**Files:**
- Modify: `ui/hud/hud.gd`, `game/level.gd`, `ui/level_map/level_map.gd`, `autoload/router.gd`
- Create: `ui/level_map/flame.gd`

**Interfaces:**
- Consumes: Tasks 1 to 3.
- Produces: `Router.go_to_daily()` (sets `level_index = -1`); `Hud.show_win(stars, stats)` reads optional `stats["streak"]` (`count: int`, `increased: bool`, `skin: String`); `Flame` (Control) `setup(count: int)`.

- [ ] **Step 1: Router and level**

In `autoload/router.gd`, add:

```gdscript
## The level scene plays today's daily challenge when level_index is -1.
func go_to_daily() -> void:
	go_to_level(-1)
```

In `game/level.gd`:
- Add `var _daily := false` after `var _index := 0`.
- In `_ready()`, after `_index = Router.level_index`, add:

```gdscript
	if _index < 0:
		_daily = true
		_levels = [DailyGenerator.level_for(Clock.today())]
		_index = 0
```

- In `_on_level_won`, replace `Save.store.record_win(_sim.data.number, stars)` with:

```gdscript
	if _daily:
		Save.store.mark_daily_done(Clock.today())
	else:
		Save.store.record_win(_sim.data.number, stars)
	var streak := Save.store.record_streak_win(Clock.today())
	Save.reschedule_reminder()
```

  and pass `"streak": streak` in the `show_win` stats dictionary.
- Replace `_hud.next_pressed.connect(func() -> void: load_level(LevelLoader.next_index(_index)))` with:

```gdscript
	_hud.next_pressed.connect(func() -> void:
		if _daily:
			Router.go_to_map()
		else:
			load_level(LevelLoader.next_index(_index)))
```

- In `load_level()`, skip banners and the tutorial when `_daily` is true (guard both blocks with `if not _daily`).

- [ ] **Step 2: Win screen streak section**

In `ui/hud/hud.gd`, in `show_win` after the caption line, add:

```gdscript
	var streak: Dictionary = stats.get("streak", {})
	if not streak.is_empty():
		var count: int = streak["count"]
		var line := InkTheme.caps_label("%d-day streak" % count, Palette.TEXT if bool(streak["increased"]) else Palette.TEXT_DIM)
		_result_box.add_child(line)
		var skin: String = streak["skin"]
		if skin != "":
			_result_box.add_child(InkTheme.caps_label("New prism: %s" % Skins.get_skin(skin)["name"], Palette.item_color(1)))
```

Reduce `LightDrawing` height if the fit test fails (keep `test_win_screen_fits_on_a_16_by_9_phone` green; drop the drawing to 320 px tall if needed).

- [ ] **Step 3: Map top bar: flame, daily, settings**

`ui/level_map/flame.gd`:

```gdscript
class_name Flame
extends Control
## Streak flame with the day count. The flame grows at 3, 7, 14 and 30 days.

var count := 0


func _init() -> void:
	custom_minimum_size = Vector2(200, 96)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_count: int) -> void:
	count = p_count
	queue_redraw()


func _draw() -> void:
	var tier := 0
	for milestone: int in StreakModel.MILESTONES:
		if count >= milestone:
			tier += 1
	var r := 22.0 + tier * 4.0
	var c := Vector2(40, 52)
	var points := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		var p := Vector2(sin(t) * r, -cos(t) * r)
		if p.y < 0.0:
			p.x *= 1.0 + p.y / (r * 1.6)
			p.y *= 1.5
		points.append(c + p)
	var color := Palette.item_color(1) if count > 0 else Palette.LINE
	draw_colored_polygon(points, color)
	draw_string(InkTheme.SEMIBOLD, Vector2(80, 68), str(count), HORIZONTAL_ALIGNMENT_LEFT, 120, 48, Palette.TEXT if count > 0 else Palette.TEXT_DIM)
```

In `ui/level_map/level_map.gd`, in `_ready()` after the tutorial redirect, add:

```gdscript
	var refreshed := Save.store.streak.refresh(Clock.today())
	Save.store.write()
```

and after adding the total-stars label, add:

```gdscript
	var flame := Flame.new()
	flame.setup(Save.store.streak.count)
	flame.position = Vector2(48.0, 70.0 + top_inset)
	add_child(flame)
	var gear := Button.new()
	gear.text = "Settings"
	gear.theme_type_variation = &"TextButton"
	gear.position = Vector2(width - 300.0, 70.0 + top_inset)
	add_child(gear)
	var sheet := SettingsSheet.new()
	add_child(sheet)
	gear.pressed.connect(sheet.open)
	if Save.store.daily_unlocked():
		var daily := Button.new()
		var done := Save.store.daily_done_date == Clock.today()
		daily.text = "Daily  ✓" if done else "Daily challenge"
		daily.theme_type_variation = &"OutlineButton"
		daily.custom_minimum_size = Vector2(520, 110)
		daily.position = Vector2(width / 2.0 - 260.0, 200.0 + top_inset)
		daily.disabled = done
		daily.pressed.connect(Router.go_to_daily)
		add_child(daily)
	var banner := Banner.new()
	add_child(banner)
	if bool(refreshed["reset"]):
		banner.show_text("Streak reset", 330.0 + top_inset)
	elif int(refreshed["used"]) > 0:
		banner.show_text("Streak freeze used", 330.0 + top_inset)
```

Increase the top bar height from `200.0 + top_inset` to `330.0 + top_inset` so the daily button sits inside it.

- [ ] **Step 4: Run tests, soak, screenshots**

```bash
tools/run_tests.sh
"$GODOT" --path . res://game/level.tscn -- --autoplay --quit-after=40 2>&1 | grep -aE "level_won|notification|ERROR|SCRIPT"
"$GODOT" --path . -- --screenshot="$SHOT/m5-map.png" --screenshot-at=2 2>&1 | grep -aE "ERROR|SCRIPT|screenshot"
```

Expected: tests exit=0; `level_won` followed by a `notification scheduled` line; the map screenshot shows the flame with a count, "Settings" and (once level 5 is won) the daily button.

- [ ] **Step 5: Commit**

```bash
git add ui game autoload
git commit -m "feat: streak on the win screen and map, daily challenge, settings from the map"
```
