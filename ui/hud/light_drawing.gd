class_name LightDrawing
extends Control
## The level's light trails, scaled to fit, as the win screen image.

const MARGIN := 24.0
const LINE := 4.0
const ALPHA := 0.55

var _trails: Array = []
var _bounds := Rect2()
var _outline := PackedVector2Array()


func _init() -> void:
	custom_minimum_size = Vector2(560, 440)
	material = BeltView.additive_material()
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `outline` is the belt loop, drawn faintly so the trails sit on a visible ring.
func set_drawing(trails: Array, bounds: Rect2, outline := PackedVector2Array()) -> void:
	_trails = trails
	_bounds = bounds
	_outline = outline
	queue_redraw()


static func fit(bounds: Rect2, size: Vector2, margin: float) -> Transform2D:
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		return Transform2D.IDENTITY
	var inner := size - Vector2(margin, margin) * 2.0
	var s := minf(inner.x / bounds.size.x, inner.y / bounds.size.y)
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
	for trail: Dictionary in _trails:
		var points: PackedVector2Array = trail["points"]
		var color: int = trail["color"]
		if points.size() >= 2:
			draw_polyline(points, Color(Palette.item_color(color), ALPHA), LINE / s, true)
