class_name PrototypeLevels
extends RefCounted
## The 3 prototype levels. Level 1 follows docs/02-spec.md; levels 2 and 3 are tuned with
## tools/difficulty_report.gd against the bands in the playtest-changes plan.

const TRACK_CENTER := Vector2(540, 800)
const TRACK_SIZE := Vector2(860, 1060)
const TRACK_RADIUS := 260.0


static func all() -> Array[LevelData]:
	var level_1 := _make(1, [0, 1], 10, 1.6, 0.9, 3, 11, 1.0)
	# 2.5 slots before the prism: the first item arrives about 1.9 s after the belt starts.
	level_1.feeder_position = level_1.slot_count - 2.5
	return [
		level_1,
		_make(2, [0, 1, 2], 14, 1.5, 0.62, 10, 22, 1.02),
		_make(3, [0, 1, 2, 3], 16, 1.7, 0.56, 10, 33, 1.02),
	]


static func _make(number: int, colors: Array[int], slot_count: int, belt_speed: float,
		feed_interval: float, bin_target: int, rng_seed: int, ramp_per_sort: float) -> LevelData:
	var data := LevelData.new()
	data.number = number
	data.track = TrackShapes.stadium(TRACK_CENTER, TRACK_SIZE, TRACK_RADIUS)
	data.slot_count = slot_count
	data.belt_speed = belt_speed
	data.feed_interval = feed_interval
	data.colors = colors
	data.bin_target = bin_target
	var prism := PrismData.new()
	prism.position = 0.0
	data.prisms = [prism]
	data.feeder_position = slot_count / 2.0
	data.rng_seed = rng_seed
	data.ramp_per_sort = ramp_per_sort
	# Playtest round 2: the 1.8x ramp felt too fast after level 1.
	data.ramp_max = 1.4
	return data
