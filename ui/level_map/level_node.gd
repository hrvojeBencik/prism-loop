class_name LevelNode
extends Button
## One level on the map: number in a circle, best stars underneath, pulse when it is next.

const RADIUS := 64.0
const STAR := 16.0

var number := 0
var unlocked := false
var current := false
var stars := 0


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	# Pass, not stop: a drag that starts on a node still scrolls the map.
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(RADIUS * 2.0 + 40.0, RADIUS * 2.0 + 60.0)
	size = custom_minimum_size


func setup(p_number: int, p_unlocked: bool, p_current: bool, p_stars: int) -> void:
	number = p_number
	unlocked = p_unlocked
	current = p_current
	stars = p_stars
	disabled = not unlocked
	set_process(current)
	queue_redraw()


func _ready() -> void:
	# Godot turns processing on at ready for any node with _process; only the pulsing node needs it.
	set_process(current)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var c := Vector2(size.x / 2.0, RADIUS + 10.0)
	var text_color := Palette.TEXT
	# A solid disc keeps the path line from showing through the node.
	draw_circle(c, RADIUS, Palette.BACKGROUND)
	if current:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 0.8)
		draw_circle(c, RADIUS + 10.0 + 8.0 * pulse, Color(Palette.TEXT, 0.15 * (1.0 - pulse)))
		draw_circle(c, RADIUS, Palette.TEXT)
		text_color = Palette.BACKGROUND
	elif unlocked:
		draw_arc(c, RADIUS, 0.0, TAU, 64, Palette.TEXT, InkTheme.LINE, true)
	else:
		draw_arc(c, RADIUS, 0.0, TAU, 64, Palette.LINE, InkTheme.LINE, true)
		text_color = Palette.LINE
	draw_string(InkTheme.LIGHT, Vector2(c.x - RADIUS, c.y + 20.0), str(number), HORIZONTAL_ALIGNMENT_CENTER, RADIUS * 2.0, 56, text_color)
	if unlocked and not current:
		for i in 3:
			var at := Vector2(c.x + (i - 1) * STAR * 2.4, c.y + RADIUS + STAR + 8.0)
			var points := StarRow.star_points(STAR)
			var moved := PackedVector2Array()
			for p in points:
				moved.append(p + at)
			if i < stars:
				draw_colored_polygon(moved, Palette.item_color(1))
			else:
				moved.append(moved[0])
				draw_polyline(moved, Palette.LINE, 2.0, true)
