class_name LightDrawing
extends Control
## The level's light trails, scaled to fit, as the win screen image.

const MARGIN := 24.0
const LINE := 6.0
const ALPHA := 0.7
## The drawing paints itself in sort order over this many seconds.
const REVEAL_S := 1.2

var _trails: Array = []
var _bounds := Rect2()
var _outline := PackedVector2Array()
var _elapsed := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(840, 340)
	material = BeltView.additive_material()
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `outline` is the belt loop, drawn faintly so the trails sit on a visible ring.
func set_drawing(trails: Array, bounds: Rect2, outline := PackedVector2Array()) -> void:
	_trails = trails
	_bounds = bounds
	_outline = outline
	_elapsed = 0.0
	set_process(true)
	queue_redraw()


## Shows the whole drawing at once, for a still picture.
func finish() -> void:
	_elapsed = REVEAL_S
	set_process(false)
	queue_redraw()


static func fit(bounds: Rect2, size: Vector2, margin: float) -> Transform2D:
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		return Transform2D.IDENTITY
	var inner := size - Vector2(margin, margin) * 2.0
	var s := minf(inner.x / bounds.size.x, inner.y / bounds.size.y)
	if s <= 0.0:
		return Transform2D.IDENTITY
	var offset := size / 2.0 - bounds.get_center() * s
	return Transform2D(0.0, Vector2(s, s), 0.0, offset)


func _draw() -> void:
	var xf := fit(_bounds, size, MARGIN)
	if xf == Transform2D.IDENTITY:
		return
	draw_set_transform_matrix(xf)
	var s := xf.get_scale().x
	if _outline.size() >= 2:
		draw_polyline(_outline, Palette.BELT, LINE * 4.0 / s, true)
	for i in visible_count(_elapsed, _trails.size()):
		var trail: Dictionary = _trails[i]
		var points: PackedVector2Array = trail["points"]
		var color: int = trail["color"]
		if points.size() >= 2:
			draw_polyline(points, Color(Palette.item_color(color), ALPHA), LINE / s, true)


static func visible_count(elapsed: float, total: int) -> int:
	if total <= 0:
		return 0
	return clampi(roundi(total * clampf(elapsed / REVEAL_S, 0.0, 1.0)), 0, total)


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
	if _elapsed >= REVEAL_S:
		set_process(false)
