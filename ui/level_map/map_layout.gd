class_name MapLayout
extends RefCounted
## Positions on the level map: level 1 at the bottom, a gentle snake upward, a gap before each world.

const ROW := 220.0
const WORLD_GAP := 200.0
## Space above the top level, so it clears the header bar.
const TOP := 520.0
## Height of the opaque header bar on the map, without the safe-area inset.
const BAR_HEIGHT := 400.0
## Room under level 1 for the world header and the Play button.
const BOTTOM := 560.0
## Gap between the Play button and the bottom of the screen.
const PLAY_BOTTOM := 96.0
## Left and right margin of the header controls.
const SIDE := 64.0
const MARGIN := 140.0
const SWING := 300.0


static func is_world_start(number: int) -> bool:
	return (number - 1) % LevelCatalog.LEVELS_PER_WORLD == 0


static func content_height(count: int) -> float:
	var worlds := ceili(float(count) / LevelCatalog.LEVELS_PER_WORLD)
	return TOP + BOTTOM + (count - 1) * ROW + worlds * WORLD_GAP


static func node_position(number: int, count: int, width: float) -> Vector2:
	var world := LevelCatalog.world_of(number)
	var y := content_height(count) - BOTTOM - (number - 1) * ROW - world * WORLD_GAP
	var swing := minf(SWING, width / 2.0 - MARGIN)
	var x := width / 2.0 + sin((number - 1) * 0.75) * swing
	return Vector2(x, y)


## The level that pulses on the map: the highest unlocked one, or 0 once every level is won.
static func current_level(highest_unlocked: int, count: int) -> int:
	return highest_unlocked if highest_unlocked <= count else 0
