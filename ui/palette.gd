class_name Palette
extends RefCounted
## Colours and shapes from docs/04-design.md.

enum Shape { CIRCLE, TRIANGLE, SQUARE, HEXAGON, CROSS, SHARD }

const BACKGROUND := Color("#0B0B0D")
const BELT := Color("#1D1D21")
const LINE := Color("#3A3A40")
const SOCKET := Color("#2C2C30")
const TEXT_DIM := Color("#8E8E93")
const TEXT := Color("#F5F5F7")
const PRESSED := Color("#D1D1D6")
## Raised surfaces (cards, sheets) and their hairline edge (decision 028).
const SURFACE := Color("#151518")
const SURFACE_PRESSED := Color("#1F1F23")
const SURFACE_LINE := Color("#26262B")
## The streak flame: orange outside, ball yellow inside.
const FLAME := Color("#FF9F0A")
const FROST := Color("#8FD3FF")
const WARNING := Color("#FF9F0A")
const DANGER := Color("#FF375F")
const ITEM_COLORS := [Color("#FF375F"), Color("#FFD60A"), Color("#30D158"), Color("#0A84FF")]
const ITEM_SHAPES := [Shape.CIRCLE, Shape.TRIANGLE, Shape.SQUARE, Shape.HEXAGON]


static func item_color(id: int) -> Color:
	if id == ItemState.TRASH:
		return TEXT_DIM
	if id == ItemState.DEBRIS:
		return LINE
	return ITEM_COLORS[id]


## HDR colour above 1.0 for ball colours, picked up by 2D glow. Bombs and debris do not glow.
static func glow(id: int, strength := 1.6) -> Color:
	var c := item_color(id)
	if id < 0:
		return c
	return Color(c.r * strength, c.g * strength, c.b * strength, 1.0)


static func shape_for(id: int) -> Shape:
	if id == ItemState.TRASH:
		return Shape.CROSS
	if id == ItemState.DEBRIS:
		return Shape.SHARD
	var shape: Shape = ITEM_SHAPES[id]
	return shape


static func shape_points(shape: Shape, radius: float) -> PackedVector2Array:
	if shape == Shape.CROSS:
		return _cross(radius)
	if shape == Shape.SHARD:
		var shard := PackedVector2Array()
		for p: Vector2 in [Vector2(-0.7, -0.5), Vector2(0.6, -0.8), Vector2(0.8, 0.5), Vector2(-0.4, 0.7)]:
			shard.append(p * radius)
		return shard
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


## An X: a plus sign of arm half-width 0.3 r, turned 45 degrees.
static func _cross(radius: float) -> PackedVector2Array:
	var w := 0.3
	var plus := [Vector2(w, 1), Vector2(w, w), Vector2(1, w), Vector2(1, -w), Vector2(w, -w), Vector2(w, -1),
		Vector2(-w, -1), Vector2(-w, -w), Vector2(-1, -w), Vector2(-1, w), Vector2(-w, w), Vector2(-w, 1)]
	var points := PackedVector2Array()
	for p: Vector2 in plus:
		points.append(p.rotated(PI / 4.0) * radius)
	return points
