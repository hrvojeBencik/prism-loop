class_name InputZone
extends RefCounted
## Taps in the top bar must not rotate the prism.

const TOP_HUD := 220.0


static func is_play_area(position: Vector2, top_inset: float) -> bool:
	return position.y > TOP_HUD + top_inset


## Left half turns the prism counter-clockwise, right half clockwise (decision 017).
static func direction_for(x: float, width: float) -> int:
	return -1 if x < width / 2.0 else 1
