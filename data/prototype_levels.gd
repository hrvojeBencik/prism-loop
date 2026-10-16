class_name PrototypeLevels
extends RefCounted
## The 3 feel-prototype levels. Values are starting points for tuning on device.

const TRACK_CENTER := Vector2(540, 800)
const TRACK_SIZE := Vector2(860, 1060)
const TRACK_RADIUS := 260.0


static func all() -> Array[LevelData]:
	return [
		_make(1, [0, 1], 12, 1.6, 1.5, 8, 11),
		_make(2, [0, 1, 2], 14, 1.8, 1.1, 6, 22),
		_make(3, [0, 1, 2, 3], 16, 2.0, 0.9, 6, 33),
	]


static func _make(number: int, colors: Array[int], slot_count: int, belt_speed: float,
		feed_interval: float, bin_target: int, rng_seed: int) -> LevelData:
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
	return data
