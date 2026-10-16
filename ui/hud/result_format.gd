class_name ResultFormat
extends RefCounted
## Text for the result screens.

const WORLD_NAMES := ["First Light", "Chain Reaction", "Hidden Colours", "Against the Clock"]
const MECHANICS := {16: "Locked balls", 26: "Bombs", 36: "Mystery balls", 46: "Clock bins"}
## A teaser names what is coming only when it is this close.
const TEASER_LEVELS := 3


static func time(seconds: float) -> String:
	var total := roundi(seconds)
	return "%d:%02d" % [floori(total / 60.0), total % 60]


static func combo(best: int) -> String:
	return "×%d" % best


static func lose_title(sorted: int, total: int, reason := &"belt_full") -> String:
	if reason == &"timed_bin":
		return "Time's up"
	return "So close" if sorted * 4 >= total * 3 else "Belt full"


static func sorts_left(count: int) -> String:
	return "1 sort from clear" if count == 1 else "%d sorts from clear" % count


## One line under the win stats that gives the player the next thing to aim for:
## how to get 3 stars, a mechanic that is about to arrive, or the next world.
static func teaser(number: int, stars: int) -> String:
	if stars < 3:
		return "3 stars: miss at most 1 ball"
	for level: int in MECHANICS:
		var away := level - number
		if away >= 1 and away <= TEASER_LEVELS:
			var name: String = MECHANICS[level]
			return "%s arrive next level" % name if away == 1 else "%s arrive in %d levels" % [name, away]
	var world := LevelCatalog.world_of(number)
	var next_world_start := world * LevelCatalog.LEVELS_PER_WORLD + 1
	var to_world := next_world_start - number
	if world < WORLD_NAMES.size() and to_world >= 1 and to_world <= TEASER_LEVELS:
		var levels := "1 level" if to_world == 1 else "%d levels" % to_world
		return "%s to World %d · %s" % [levels, world + 1, WORLD_NAMES[world]]
	return ""
