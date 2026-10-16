class_name Palette
extends RefCounted
## Colours and shapes from docs/04-design.md.

enum Shape { CIRCLE, TRIANGLE, SQUARE, HEXAGON }

const BACKGROUND := Color("#0E0F1A")
const SURFACE := Color("#1A1C2E")
const BELT := Color("#2A2D45")
const TEXT := Color("#F4F5FA")
const TEXT_DIM := Color("#9A9DB8")
const DANGER := Color("#FF3B5C")
const ITEM_COLORS := [Color("#FF4D6D"), Color("#FFC23D"), Color("#3DDC97"), Color("#4D9DFF")]
const ITEM_SHAPES := [Shape.CIRCLE, Shape.TRIANGLE, Shape.SQUARE, Shape.HEXAGON]


static func item_color(id: int) -> Color:
	return ITEM_COLORS[id]


## HDR colour above 1.0, picked up by 2D glow.
static func glow(id: int, strength := 1.6) -> Color:
	var c := item_color(id)
	return Color(c.r * strength, c.g * strength, c.b * strength, 1.0)


static func shape_for(id: int) -> Shape:
	var shape: Shape = ITEM_SHAPES[id]
	return shape


static func shape_points(shape: Shape, radius: float) -> PackedVector2Array:
	var sides := 32
	var start := 0.0
	var r := radius
	match shape:
		Shape.TRIANGLE:
			sides = 3
			start = -PI / 2.0
			r = radius * 1.2
		Shape.SQUARE:
			sides = 4
			start = PI / 4.0
			r = radius * 1.1
		Shape.HEXAGON:
			sides = 6
	var points := PackedVector2Array()
	for i in sides:
		var angle := start + TAU * i / sides
		points.append(Vector2(cos(angle), sin(angle)) * r)
	return points
