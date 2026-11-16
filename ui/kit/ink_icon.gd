class_name InkIcon
extends RefCounted
## Hairline vector icons for Minimal Ink, drawn with CanvasItem calls so they stay sharp at any size.
## `size` is the icon's box edge in px; lines are InkTheme.LINE wide.

const KINDS := [&"gear", &"flame", &"frost", &"close", &"play", &"restart", &"map", &"sound", &"sound_off",
	&"haptics", &"bell", &"chevron", &"lock", &"check", &"calendar", &"star", &"bag", &"shield", &"next", &"pause", &"noads", &"share"]


static func draw(canvas: CanvasItem, kind: StringName, center: Vector2, size: float, color: Color) -> void:
	var s := size / 2.0
	var w := maxf(InkTheme.LINE * size / 64.0, 3.0)
	match kind:
		&"gear":
			for i in 8:
				var a := TAU * i / 8.0
				var dir := Vector2.from_angle(a)
				canvas.draw_line(center + dir * s * 0.62, center + dir * s * 0.92, color, w * 2.2, true)
			canvas.draw_arc(center, s * 0.62, 0.0, TAU, 40, color, w, true)
			canvas.draw_arc(center, s * 0.24, 0.0, TAU, 24, color, w, true)
		&"flame":
			# Palette.TEXT asks for the full-colour flame; any other colour draws it in that colour.
			var lit := color == Palette.TEXT
			canvas.draw_colored_polygon(_flame(center, s), Palette.FLAME if lit else color)
			canvas.draw_colored_polygon(_flame(center + Vector2(0, s * 0.38), s * 0.5), Palette.item_color(1) if lit else Palette.BACKGROUND)
		&"frost":
			for i in 3:
				var dir := Vector2.from_angle(PI / 2.0 + PI * i / 3.0)
				canvas.draw_line(center - dir * s * 0.9, center + dir * s * 0.9, color, w, true)
				for sign in [-1.0, 1.0]:
					var tip: Vector2 = center + dir * s * 0.55 * sign
					canvas.draw_line(tip, tip + (dir * sign).rotated(0.8) * s * 0.3, color, w, true)
					canvas.draw_line(tip, tip + (dir * sign).rotated(-0.8) * s * 0.3, color, w, true)
		&"pause":
			for x in [-0.28, 0.28]:
				canvas.draw_line(center + Vector2(x, -0.5) * s, center + Vector2(x, 0.5) * s, color, w * 1.6, true)
		&"close":
			canvas.draw_line(center + Vector2(-s, -s) * 0.6, center + Vector2(s, s) * 0.6, color, w, true)
			canvas.draw_line(center + Vector2(s, -s) * 0.6, center + Vector2(-s, s) * 0.6, color, w, true)
		&"play":
			canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(-0.45, -0.6) * s,
				center + Vector2(0.65, 0.0) * s, center + Vector2(-0.45, 0.6) * s]), color)
		&"next":
			canvas.draw_line(center + Vector2(-0.7, 0) * s, center + Vector2(0.6, 0) * s, color, w, true)
			canvas.draw_polyline(PackedVector2Array([center + Vector2(0.15, -0.5) * s, center + Vector2(0.65, 0) * s,
				center + Vector2(0.15, 0.5) * s]), color, w, true)
		&"restart":
			canvas.draw_arc(center, s * 0.7, -PI * 0.35, PI * 1.45, 40, color, w, true)
			var tip := center + Vector2.from_angle(-PI * 0.35) * s * 0.7
			canvas.draw_colored_polygon(PackedVector2Array([tip + Vector2(-0.05, -0.38) * s,
				tip + Vector2(0.42, 0.06) * s, tip + Vector2(-0.12, 0.3) * s]), color)
		&"map":
			var fold := [Vector2(-0.85, -0.55), Vector2(-0.3, -0.75), Vector2(0.3, -0.55), Vector2(0.85, -0.75),
				Vector2(0.85, 0.55), Vector2(0.3, 0.75), Vector2(-0.3, 0.55), Vector2(-0.85, 0.75), Vector2(-0.85, -0.55)]
			var line := PackedVector2Array()
			for p: Vector2 in fold:
				line.append(center + p * s)
			canvas.draw_polyline(line, color, w, true)
			canvas.draw_line(center + Vector2(-0.3, -0.75) * s, center + Vector2(-0.3, 0.55) * s, color, w, true)
			canvas.draw_line(center + Vector2(0.3, -0.55) * s, center + Vector2(0.3, 0.75) * s, color, w, true)
		&"sound", &"sound_off":
			canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(-0.8, -0.25) * s, center + Vector2(-0.45, -0.25) * s,
				center + Vector2(-0.05, -0.65) * s, center + Vector2(-0.05, 0.65) * s, center + Vector2(-0.45, 0.25) * s,
				center + Vector2(-0.8, 0.25) * s]), color)
			if kind == &"sound":
				canvas.draw_arc(center + Vector2(-0.05, 0) * s, s * 0.4, -0.8, 0.8, 16, color, w, true)
				canvas.draw_arc(center + Vector2(-0.05, 0) * s, s * 0.75, -0.8, 0.8, 16, color, w, true)
			else:
				canvas.draw_line(center + Vector2(0.25, -0.3) * s, center + Vector2(0.85, 0.3) * s, color, w, true)
				canvas.draw_line(center + Vector2(0.85, -0.3) * s, center + Vector2(0.25, 0.3) * s, color, w, true)
		&"haptics":
			_rounded_rect(canvas, Rect2(center + Vector2(-0.3, -0.75) * s, Vector2(0.6, 1.5) * s), color, w)
			for sign in [-1.0, 1.0]:
				canvas.draw_line(center + Vector2(0.55 * sign, -0.35) * s, center + Vector2(0.55 * sign, 0.35) * s, color, w, true)
				canvas.draw_line(center + Vector2(0.8 * sign, -0.2) * s, center + Vector2(0.8 * sign, 0.2) * s, color, w, true)
		&"bell":
			canvas.draw_arc(center + Vector2(0, -0.1) * s, s * 0.5, PI, TAU, 24, color, w, true)
			canvas.draw_line(center + Vector2(-0.5, -0.1) * s, center + Vector2(-0.6, 0.45) * s, color, w, true)
			canvas.draw_line(center + Vector2(0.5, -0.1) * s, center + Vector2(0.6, 0.45) * s, color, w, true)
			canvas.draw_line(center + Vector2(-0.75, 0.45) * s, center + Vector2(0.75, 0.45) * s, color, w, true)
			canvas.draw_circle(center + Vector2(0, 0.7) * s, s * 0.13, color)
		&"chevron":
			canvas.draw_polyline(PackedVector2Array([center + Vector2(-0.2, -0.5) * s, center + Vector2(0.3, 0) * s,
				center + Vector2(-0.2, 0.5) * s]), color, w, true)
		&"lock":
			_rounded_rect(canvas, Rect2(center + Vector2(-0.55, -0.1) * s, Vector2(1.1, 0.85) * s), color, w)
			canvas.draw_arc(center + Vector2(0, -0.1) * s, s * 0.35, PI, TAU, 16, color, w, true)
		&"check":
			canvas.draw_polyline(PackedVector2Array([center + Vector2(-0.55, 0.0) * s, center + Vector2(-0.15, 0.4) * s,
				center + Vector2(0.6, -0.45) * s]), color, w * 1.3, true)
		&"calendar":
			_rounded_rect(canvas, Rect2(center + Vector2(-0.7, -0.55) * s, Vector2(1.4, 1.3) * s), color, w)
			canvas.draw_line(center + Vector2(-0.7, -0.15) * s, center + Vector2(0.7, -0.15) * s, color, w, true)
			for x in [-0.35, 0.35]:
				canvas.draw_line(center + Vector2(x, -0.8) * s, center + Vector2(x, -0.4) * s, color, w, true)
			canvas.draw_circle(center + Vector2(0.2, 0.3) * s, s * 0.14, color)
		&"star":
			var star := StarRow.star_points(s * 0.9)
			var moved := PackedVector2Array()
			for p in star:
				moved.append(p + center)
			canvas.draw_colored_polygon(moved, color)
		&"bag":
			_rounded_rect(canvas, Rect2(center + Vector2(-0.6, -0.3) * s, Vector2(1.2, 1.05) * s), color, w)
			canvas.draw_arc(center + Vector2(0, -0.3) * s, s * 0.3, PI, TAU, 16, color, w, true)
		&"noads":
			_rounded_rect(canvas, Rect2(center + Vector2(-0.8, -0.55) * s, Vector2(1.6, 1.1) * s), color, w)
			canvas.draw_string(InkTheme.SEMIBOLD, center + Vector2(-0.8, 0.22) * s, "AD", HORIZONTAL_ALIGNMENT_CENTER, 1.6 * s, int(s * 0.62), color)
			canvas.draw_line(center + Vector2(-0.95, 0.8) * s, center + Vector2(0.95, -0.8) * s, color, w, true)
		&"share":
			# An open tray with an arrow leaving it upwards.
			canvas.draw_polyline(PackedVector2Array([center + Vector2(-0.3, -0.1) * s, center + Vector2(-0.65, -0.1) * s,
				center + Vector2(-0.65, 0.8) * s, center + Vector2(0.65, 0.8) * s, center + Vector2(0.65, -0.1) * s,
				center + Vector2(0.3, -0.1) * s]), color, w, true)
			canvas.draw_line(center + Vector2(0, 0.35) * s, center + Vector2(0, -0.85) * s, color, w, true)
			canvas.draw_polyline(PackedVector2Array([center + Vector2(-0.35, -0.5) * s, center + Vector2(0, -0.85) * s,
				center + Vector2(0.35, -0.5) * s]), color, w, true)
		&"shield":
			canvas.draw_polyline(PackedVector2Array([center + Vector2(0, -0.8) * s, center + Vector2(0.65, -0.5) * s,
				center + Vector2(0.55, 0.25) * s, center + Vector2(0, 0.8) * s, center + Vector2(-0.55, 0.25) * s,
				center + Vector2(-0.65, -0.5) * s, center + Vector2(0, -0.8) * s]), color, w, true)


## A flame: round bottom, a leaning tip and a small tongue on the left.
const FLAME_POINTS := [Vector2(0.08, -1.0), Vector2(0.32, -0.62), Vector2(0.54, -0.3), Vector2(0.64, 0.06),
	Vector2(0.6, 0.42), Vector2(0.42, 0.72), Vector2(0.15, 0.88), Vector2(-0.15, 0.88), Vector2(-0.42, 0.72),
	Vector2(-0.6, 0.42), Vector2(-0.64, 0.06), Vector2(-0.52, -0.3), Vector2(-0.4, -0.08), Vector2(-0.3, -0.38),
	Vector2(-0.12, -0.66)]


static func _flame(center: Vector2, s: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for p: Vector2 in FLAME_POINTS:
		points.append(center + p * s)
	return points


static func _rounded_rect(canvas: CanvasItem, rect: Rect2, color: Color, w: float) -> void:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = color
	box.set_border_width_all(int(w))
	box.set_corner_radius_all(int(minf(rect.size.x, rect.size.y) * 0.22))
	box.anti_aliasing = true
	canvas.draw_style_box(box, rect)
