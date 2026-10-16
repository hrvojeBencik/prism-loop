class_name TestLevels
extends RefCounted
## Builders for tests. Step size 1/16 s is exact in binary, so crossings land on whole slots.

const STEP := 0.0625


static func make(colors: Array[int], slot_count: int, bin_target: int, sequence: Array[int],
		feed_interval := 1.0, belt_speed := 1.0, prism_position := 0.0,
		feeder_position := -1.0) -> LevelData:
	var data := LevelData.new()
	data.colors = colors
	data.slot_count = slot_count
	data.bin_target = bin_target
	data.sequence = sequence
	data.feed_interval = feed_interval
	data.belt_speed = belt_speed
	var prism := PrismData.new()
	prism.position = prism_position
	data.prisms = [prism]
	data.feeder_position = feeder_position if feeder_position >= 0.0 else slot_count / 2.0
	# Tests opt in to the ramp, so older timing tests stay exact.
	data.ramp_per_sort = 1.0
	return data


static func run(sim: GameSim, seconds: float) -> void:
	var steps := roundi(seconds / STEP)
	for i in steps:
		sim.step(STEP)
