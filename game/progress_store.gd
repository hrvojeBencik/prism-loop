class_name ProgressStore
extends RefCounted
## Device-local tutorial and banner progress. The full Save service replaces this later.

const PATH := "user://progress.cfg"

var path: String
var tutorial_done := false
var seen_banners: Array[String] = []


func _init(p_path := PATH) -> void:
	path = p_path
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	# A readable file with the wrong value types falls back to defaults instead of crashing.
	var done: Variant = config.get_value("tutorial", "done", false)
	tutorial_done = done if done is bool else false
	var seen: Variant = config.get_value("banners", "seen", [])
	if seen is Array:
		for id in seen:
			seen_banners.append(str(id))


func write() -> void:
	var config := ConfigFile.new()
	config.set_value("tutorial", "done", tutorial_done)
	config.set_value("banners", "seen", seen_banners)
	config.save(path)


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
	tutorial_done = false
	seen_banners.clear()
	write()
