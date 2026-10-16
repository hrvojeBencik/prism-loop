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
	data.daily_date = date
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
