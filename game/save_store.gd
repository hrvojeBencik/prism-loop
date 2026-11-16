class_name SaveStore
extends RefCounted
## Player progress in user://save.json. Writes go to a temporary file, the old file becomes the
## backup, then the temporary file replaces it. A bad file falls back to the backup, then defaults.

const PATH := "user://save.json"
const LEGACY_PATH := "user://progress.cfg"
const VERSION := 2
const DEFAULT_SETTINGS := {"haptics": true, "sound": true, "reminder": true, "skin_id": "ink"}

var path: String
var legacy_path: String
var version := VERSION
var highest_unlocked := 1
var stars := {}
var tutorial_done := false
var seen_banners: Array[String] = []
var streak := StreakModel.new()
var settings := DEFAULT_SETTINGS.duplicate()
var unlocked_skins: Array[String] = ["ink"]
var daily_done_date := ""
var ads_removed := false
var levels_since_interstitial := AdRules.EVERY_LEVELS
var last_interstitial_unix := 0.0
## How often the rating sheet was requested, and when last (ReviewRule).
var review_asks := 0
var review_last_ask_unix := 0.0
## Wins since another game was last suggested on the win screen, and how many were shown (CrossPromo).
var wins_since_promo := 0
var promos_shown := 0


func _init(p_path := PATH, p_legacy_path := LEGACY_PATH) -> void:
	path = p_path
	legacy_path = p_legacy_path
	if _read(path) or _read(path + ".bak"):
		return
	_read_legacy()


func record_win(level: int, earned: int) -> void:
	# Only catalog levels count; debug levels (the sampler is 99) never touch progress.
	if level < 1 or level > LevelCatalog.COUNT:
		return
	stars[level] = maxi(best_stars(level), earned)
	highest_unlocked = maxi(highest_unlocked, level + 1)
	write()


func best_stars(level: int) -> int:
	return int(stars.get(level, 0))


func is_unlocked(level: int) -> bool:
	return level <= highest_unlocked


func total_stars() -> int:
	var total := 0
	for level in stars:
		total += int(stars[level])
	return total


func unlock_all(count: int) -> void:
	highest_unlocked = maxi(highest_unlocked, count)
	write()


func mark_tutorial_done() -> void:
	tutorial_done = true
	write()


func has_seen(id: String) -> bool:
	return seen_banners.has(id)


func mark_seen(id: String) -> void:
	if not seen_banners.has(id):
		seen_banners.append(id)
		write()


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


func set_interstitial_counters(levels: int, unix: float) -> void:
	levels_since_interstitial = levels
	last_interstitial_unix = unix
	write()


func set_ads_removed(value: bool) -> void:
	ads_removed = value
	write()


func record_review_ask(unix: float) -> void:
	review_asks += 1
	review_last_ask_unix = unix
	write()


func count_win_for_promo() -> void:
	wins_since_promo += 1
	write()


func record_promo_shown() -> void:
	wins_since_promo = 0
	promos_shown += 1
	write()


func daily_unlocked() -> bool:
	return best_stars(5) > 0


func mark_daily_done(today: String) -> void:
	daily_done_date = today
	write()


func reset() -> void:
	highest_unlocked = 1
	stars = {}
	tutorial_done = false
	seen_banners.clear()
	streak = StreakModel.new()
	settings = DEFAULT_SETTINGS.duplicate()
	unlocked_skins.assign(["ink"])
	daily_done_date = ""
	ads_removed = false
	levels_since_interstitial = AdRules.EVERY_LEVELS
	last_interstitial_unix = 0.0
	review_asks = 0
	review_last_ask_unix = 0.0
	wins_since_promo = 0
	promos_shown = 0
	write()


func write() -> void:
	var stars_out := {}
	for level in stars:
		stars_out[str(level)] = stars[level]
	var text := JSON.stringify({
		"version": version,
		"highest_unlocked": highest_unlocked,
		"stars": stars_out,
		"tutorial_done": tutorial_done,
		"seen_banners": seen_banners,
		"streak": streak.to_dict(),
		"settings": settings,
		"unlocked_skins": unlocked_skins,
		"daily_done_date": daily_done_date,
		"ads_removed": ads_removed,
		"levels_since_interstitial": levels_since_interstitial,
		"last_interstitial_unix": last_interstitial_unix,
		"review_asks": review_asks,
		"review_last_ask_unix": review_last_ask_unix,
		"wins_since_promo": wins_since_promo,
		"promos_shown": promos_shown,
	})
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(text)
	file.close()
	# A write cut short (full disk) leaves a partial file: never let it replace the save.
	if FileAccess.get_file_as_string(tmp) != text:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return
	var abs := ProjectSettings.globalize_path(path)
	# Only a save that still parses becomes the backup, so one bad write cannot reach both files.
	if _parses(path):
		DirAccess.copy_absolute(abs, abs + ".bak")
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs)


static func _parses(file_path: String) -> bool:
	if not FileAccess.file_exists(file_path):
		return false
	var json := JSON.new()
	return json.parse(FileAccess.get_file_as_string(file_path)) == OK and json.data is Dictionary


## Reads one file. Returns false and changes nothing when it is missing or malformed.
func _read(file_path: String) -> bool:
	if not FileAccess.file_exists(file_path):
		return false
	# JSON.parse() reports failure quietly; JSON.parse_string() would log an engine error.
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file_path)) != OK or not json.data is Dictionary:
		return false
	var data: Dictionary = json.data
	var unlocked: Variant = data.get("highest_unlocked")
	var stars_in: Variant = data.get("stars")
	var done: Variant = data.get("tutorial_done")
	var seen: Variant = data.get("seen_banners")
	if not (unlocked is float or unlocked is int) or not stars_in is Dictionary or not done is bool or not seen is Array:
		return false
	var unlocked_value: float = unlocked
	highest_unlocked = int(clampf(unlocked_value, 1.0, LevelCatalog.COUNT + 1.0))
	stars = {}
	var stars_dict: Dictionary = stars_in
	for key in stars_dict:
		var value: Variant = stars_dict[key]
		var level_text := str(key)
		# Skip anything a newer or damaged file might hold instead of a level number and a count.
		if not level_text.is_valid_int() or not (value is float or value is int):
			continue
		var level := level_text.to_int()
		if level >= 1 and level <= LevelCatalog.COUNT:
			var count: float = value
			stars[level] = clampi(int(count), 0, 3)
	tutorial_done = done
	seen_banners.clear()
	var seen_list: Array = seen
	for id in seen_list:
		seen_banners.append(str(id))
	var streak_in: Variant = data.get("streak", {})
	streak = StreakModel.new()
	if streak_in is Dictionary:
		streak.from_dict(streak_in)
	settings = DEFAULT_SETTINGS.duplicate()
	var settings_in: Variant = data.get("settings", {})
	if settings_in is Dictionary:
		var given: Dictionary = settings_in
		for key: String in DEFAULT_SETTINGS:
			if given.has(key) and typeof(given[key]) == typeof(DEFAULT_SETTINGS[key]):
				settings[key] = given[key]
	unlocked_skins.assign(["ink"])
	var skins_in: Variant = data.get("unlocked_skins", [])
	if skins_in is Array:
		var skins_list: Array = skins_in
		for id in skins_list:
			if not unlocked_skins.has(str(id)):
				unlocked_skins.append(str(id))
	daily_done_date = str(data.get("daily_done_date", ""))
	var removed: Variant = data.get("ads_removed", false)
	ads_removed = removed if removed is bool else false
	var since: Variant = data.get("levels_since_interstitial", AdRules.EVERY_LEVELS)
	levels_since_interstitial = clampi(int(since), 0, 1000) if (since is int or since is float) else AdRules.EVERY_LEVELS
	var last: Variant = data.get("last_interstitial_unix", 0.0)
	last_interstitial_unix = float(last) if (last is int or last is float) else 0.0
	review_asks = clampi(int(_number(data, "review_asks")), 0, 1000)
	review_last_ask_unix = _number(data, "review_last_ask_unix")
	wins_since_promo = clampi(int(_number(data, "wins_since_promo")), 0, 100000)
	promos_shown = clampi(int(_number(data, "promos_shown")), 0, 100000)
	return true


## A numeric field added after version 2 shipped: 0 when missing or not a number.
static func _number(data: Dictionary, key: String) -> float:
	var value: Variant = data.get(key, 0.0)
	return float(value) if (value is int or value is float) else 0.0


func _read_legacy() -> void:
	var config := ConfigFile.new()
	if config.load(legacy_path) != OK:
		return
	var done: Variant = config.get_value("tutorial", "done", false)
	tutorial_done = done if done is bool else false
	var seen: Variant = config.get_value("banners", "seen", [])
	if seen is Array:
		var seen_list: Array = seen
		for id in seen_list:
			seen_banners.append(str(id))
	write()
