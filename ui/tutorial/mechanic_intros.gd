class_name MechanicIntros
extends RefCounted
## Which new mechanic a level introduces, and the words for its card and hint (decision 027).

const KINDS := ["locked", "bomb", "mystery", "timed"]
const TEXTS := {
	"locked": {
		"title": "Locked balls",
		"body": "A chained ball rides past\nthe prism once. Then the chain\nbreaks: sort it on the next lap.",
		"hint": "Locked: let it pass once",
	},
	"bomb": {
		"title": "Bombs",
		"body": "Turn to the grey × exit\nto clear a bomb. A missed bomb\ndrops a shard that blocks a space.",
		"hint": "Turn to the grey × exit",
	},
	"mystery": {
		"title": "Mystery balls",
		"body": "Grey ? balls show their colour\njust before they reach the prism.",
		"hint": "Its colour shows now",
	},
	"timed": {
		"title": "Clock bins",
		"body": "A bin with a ring timer closes\nwhen its ring runs out.\nFill that bin first.",
		"hint": "Fill the bin with the ring first",
	},
}


## The mechanic first seen in levels[index], or "" when it brings nothing new.
static func for_level(levels: Array[LevelData], index: int) -> String:
	if index <= 0 or index >= levels.size():
		return ""
	for kind in KINDS:
		if not _has(levels[index], kind):
			continue
		var seen := false
		for i in index:
			if _has(levels[i], kind):
				seen = true
				break
		if not seen:
			return kind
	return ""


static func _has(level: LevelData, kind: String) -> bool:
	match kind:
		"locked":
			return level.locked_share > 0.0
		"bomb":
			return level.bomb_count > 0
		"mystery":
			return level.mystery_share > 0.0
		"timed":
			return not level.timed_bins.is_empty()
	return false
