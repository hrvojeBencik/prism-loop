class_name LevelCatalog
extends RefCounted
## The 60-level table (decision 020). Difficulty is a saw-tooth: each world and each new
## modifier starts easier than the level before it, then tightens.

const COUNT := 60
const LEVELS_PER_WORLD := 15
const INTRO_LEVELS := [16, 26, 36, 46]
## Speed bands: [first level, last level, start speed, end speed]. Speed rises within a band and
## drops at the next band, a saw-tooth (decision 020).
const SPEED_BANDS := [
	[2, 5, 1.5, 1.8],
	[6, 15, 1.5, 2.1],
	[16, 25, 1.6, 2.2],
	[26, 35, 1.6, 2.2],
	[36, 45, 1.7, 2.3],
	[46, 60, 1.8, 2.6],
]
const TUTORIAL_SPEED := 1.6
## Four-colour levels run at this share of their band speed: more exits mean more taps per ball.
const FOUR_COLOR_SPEED := 0.85


static func world_of(number: int) -> int:
	return int((number - 1) / LEVELS_PER_WORLD) + 1


static func entry(number: int) -> Dictionary:
	var e := {"colors": 3, "per_bin": 8, "slots": 14, "locked": 0.0, "mystery": 0.0, "bombs": 0, "timed": false}
	if number <= 5:
		e["colors"] = 2
		e["per_bin"] = 6 + mini(number - 2, 2)
		e["slots"] = 12
	elif number <= 15:
		e["per_bin"] = 6 + mini((number - 6) / 3, 3)
	elif number <= 25:
		e["locked"] = 0.15 + 0.015 * (number - 16)
	elif number <= 35:
		e["colors"] = 4
		e["per_bin"] = 7 if number < 31 else 8
		e["slots"] = 16
		e["bombs"] = 1 + (number - 26) / 4
	elif number <= 45:
		e["colors"] = 3 if number <= 40 else 4
		e["slots"] = 14 if number <= 40 else 16
		e["mystery"] = 0.2 + 0.015 * (number - 36)
	else:
		e["colors"] = 4
		e["slots"] = 16
		e["timed"] = true
		e["locked"] = 0.15 if number <= 50 or number > 55 else 0.0
		e["mystery"] = 0.0 if number <= 50 else 0.2
		e["bombs"] = 0 if number <= 50 else 2
	e["target_stars"] = target_stars(number)
	return e


## 2.8 stars at the start of a world, falling 0.08 per level; intro levels get +0.5, later worlds -0.15.
static func target_stars(number: int) -> float:
	var world := world_of(number)
	var in_world := (number - 1) % LEVELS_PER_WORLD
	var stars := 2.8 - 0.08 * in_world - 0.15 * (world - 1)
	if INTRO_LEVELS.has(number):
		stars += 0.5
	return clampf(stars, 1.1, 3.0)


static func make(number: int, belt_speed: float, feed_interval: float) -> LevelData:
	if number == 1:
		var tutorial := PrototypeLevels.all()[0]
		tutorial.number = 1
		return tutorial
	var e := entry(number)
	var colors: Array[int] = []
	for c in int(e["colors"]):
		colors.append(c)
	var data := LevelData.new()
	data.number = number
	data.track = TrackShapes.stadium(PrototypeLevels.TRACK_CENTER, PrototypeLevels.TRACK_SIZE, PrototypeLevels.TRACK_RADIUS)
	data.slot_count = e["slots"]
	data.belt_speed = belt_speed
	data.feed_interval = feed_interval
	data.colors = colors
	data.bin_target = e["per_bin"]
	var prism := PrismData.new()
	data.prisms = [prism]
	data.feeder_position = data.slot_count / 2.0
	data.rng_seed = 1000 + number
	data.ramp_per_sort = 1.02
	data.ramp_max = 1.4
	data.locked_share = e["locked"]
	data.mystery_share = e["mystery"]
	data.bomb_count = e["bombs"]
	data.target_stars = e["target_stars"]
	return data


## Designed belt speed in slots per second for `number`.
static func belt_speed(number: int) -> float:
	var speed := band_speed(number)
	if number > 1 and int(entry(number)["colors"]) >= 4:
		speed *= FOUR_COLOR_SPEED
	return speed


## Speed from the saw-tooth band alone, before the four-colour slow-down.
static func band_speed(number: int) -> float:
	for band: Array in SPEED_BANDS:
		var first: int = band[0]
		var last: int = band[1]
		if number >= first and number <= last:
			var from_speed: float = band[2]
			var to_speed: float = band[3]
			return lerpf(from_speed, to_speed, float(number - first) / maxf(last - first, 1))
	return TUTORIAL_SPEED
