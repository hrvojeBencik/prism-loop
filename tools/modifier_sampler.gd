class_name ModifierSampler
extends RefCounted
## One level with every modifier, for screenshots and manual checks (`-- --sampler`).


static func level() -> LevelData:
	var data := PrototypeLevels.all()[1]
	data.number = 99
	data.locked_share = 0.25
	data.mystery_share = 0.25
	data.bomb_count = 3
	data.timed_bins = {2: 90.0}
	return data
