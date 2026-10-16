class_name InputZone
extends RefCounted
## Taps in the HUD strips must not rotate the prism.

const TOP_HUD := 200.0
const BOTTOM_HUD := 240.0


static func is_play_area(local_position: Vector2, visible_size: Vector2) -> bool:
	return local_position.y > TOP_HUD and local_position.y < visible_size.y - BOTTOM_HUD
