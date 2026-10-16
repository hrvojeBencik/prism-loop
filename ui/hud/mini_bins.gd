class_name MiniBins
extends Control
## One small bar per bin on the lose screen, filled by how close each colour got.

const BAR := Vector2(48, 112)
const GAP := 28.0
const LINE := 4.0

var _bins: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func set_bins(bins: Array) -> void:
	_bins = bins
	custom_minimum_size = Vector2(maxf(bins.size() * (BAR.x + GAP) - GAP, 0.0), BAR.y)
	queue_redraw()


static func share(bin: Dictionary) -> float:
	var target: int = bin["target"]
	var count: int = bin["count"]
	return 0.0 if target <= 0 else clampf(float(count) / target, 0.0, 1.0)


func _draw() -> void:
	for i in _bins.size():
		var bin: Dictionary = _bins[i]
		var color: int = bin["color"]
		var rect := Rect2(Vector2(i * (BAR.x + GAP), 0.0), BAR)
		draw_rect(rect, Color(Palette.item_color(color), 0.6), false, LINE)
		var fill := (BAR.y - 12.0) * share(bin)
		draw_rect(Rect2(rect.position + Vector2(6.0, BAR.y - 6.0 - fill), Vector2(BAR.x - 12.0, fill)), Palette.item_color(color))
