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
