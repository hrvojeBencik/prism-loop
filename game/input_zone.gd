class_name InputZone
extends RefCounted
## Taps in the top bar must not rotate the prism.

const TOP_HUD := 220.0


static func is_play_area(position: Vector2, top_inset: float) -> bool:
	return position.y > TOP_HUD + top_inset
