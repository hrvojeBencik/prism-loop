class_name Banners
extends RefCounted
## Which one-time banners a level shows: colours not used by any earlier level.

const COLOR_NAMES := ["red", "yellow", "green", "blue"]


static func for_level(levels: Array[LevelData], index: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if index <= 0:
		return result
	var seen := {}
	for i in index:
		for color in levels[i].colors:
			seen[color] = true
	for color in levels[index].colors:
		if not seen.has(color):
			var name: String = COLOR_NAMES[color]
			# Words only: Inter has no hexagon glyph for the blue ball.
			result.append({"id": "color_%d" % color, "text": "New colour: %s" % name})
	return result
