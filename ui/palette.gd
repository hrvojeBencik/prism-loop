class_name Palette
extends RefCounted
## Colours and shapes from docs/04-design.md.

enum Shape { CIRCLE, TRIANGLE, SQUARE, HEXAGON }

const BACKGROUND := Color("#0B0B0D")
const BELT := Color("#1D1D21")
const LINE := Color("#3A3A40")
const SOCKET := Color("#2C2C30")
const TEXT_DIM := Color("#8E8E93")
const TEXT := Color("#F5F5F7")
const PRESSED := Color("#D1D1D6")
const WARNING := Color("#FF9F0A")
const DANGER := Color("#FF375F")
const ITEM_COLORS := [Color("#FF375F"), Color("#FFD60A"), Color("#30D158"), Color("#0A84FF")]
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
