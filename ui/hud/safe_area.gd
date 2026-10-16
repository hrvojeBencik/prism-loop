class_name SafeArea
extends RefCounted
## Converts the display safe area (window pixels) into a top inset in viewport units.


static func top_inset(safe: Rect2i, window: Vector2i, viewport: Vector2) -> float:
	if window.y <= 0 or safe.position.y <= 0:
		return 0.0
	return safe.position.y * viewport.y / window.y
