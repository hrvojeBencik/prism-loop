class_name SaveStore
extends RefCounted
## Player progress in user://save.json. Writes go to a temporary file, the old file becomes the
## backup, then the temporary file replaces it. A bad file falls back to the backup, then defaults.

const PATH := "user://save.json"
const LEGACY_PATH := "user://progress.cfg"
const VERSION := 1

var path: String
var legacy_path: String
var version := VERSION
var highest_unlocked := 1
var stars := {}
var tutorial_done := false
var seen_banners: Array[String] = []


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


func reset() -> void:
	highest_unlocked = 1
	stars = {}
	tutorial_done = false
	seen_banners.clear()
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
	})
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(text)
	file.close()
	var abs := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(abs, abs + ".bak")
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs)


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
	return true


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
