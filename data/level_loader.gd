class_name LevelLoader
extends RefCounted
## Reads the generated level files.


static func path(number: int) -> String:
	return "res://data/levels/level_%03d.tres" % number


static func load_level(number: int) -> LevelData:
	var data: LevelData = load(path(number))
	return data


static func all() -> Array[LevelData]:
	var levels: Array[LevelData] = []
	for n in range(1, LevelCatalog.COUNT + 1):
		levels.append(load_level(n))
	return levels


static func next_index(index: int) -> int:
	return mini(index + 1, LevelCatalog.COUNT - 1)
