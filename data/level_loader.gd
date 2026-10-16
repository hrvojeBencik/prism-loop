class_name LevelLoader
extends RefCounted
## Reads the generated level files.


static var _cache: Array[LevelData] = []


static func path(number: int) -> String:
	return "res://data/levels/level_%03d.tres" % number


static func load_level(number: int) -> LevelData:
	var data: LevelData = load(path(number))
	return data


## The 60 levels, read from disk once per run. Nothing changes a LevelData after loading.
static func all() -> Array[LevelData]:
	if _cache.is_empty():
		for n in range(1, LevelCatalog.COUNT + 1):
			_cache.append(load_level(n))
	return _cache.duplicate()


static func next_index(index: int) -> int:
	return mini(index + 1, LevelCatalog.COUNT - 1)
