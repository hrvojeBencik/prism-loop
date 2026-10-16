extends SceneTree
## Renders the app icon: the prism ring in the four ball colours, a ball dropping in, the belt behind.
## Run: Godot --path . -s tools/render_icon.gd -- --out=<png> [--size=1024] [--round]

var _out := "build/store/icon.png"
var _size := 1024


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--size="):
			_size = int(arg.trim_prefix("--size="))
	var viewport := SubViewport.new()
	viewport.size = Vector2i(_size, _size)
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var canvas := IconCanvas.new()
	canvas.side = float(_size)
	viewport.add_child(canvas)
	root.add_child(viewport)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	image.save_png(_out)
	print("icon saved %s" % _out)
	quit()


class IconCanvas:
	extends Node2D
	var side := 1024.0

	func _draw() -> void:
		var s := side / 1024.0
		draw_rect(Rect2(0, 0, side, side), Palette.BACKGROUND)
		# The belt: a faint rounded loop behind the prism.
		var belt := Rect2(Vector2(150, 120) * s, Vector2(724, 784) * s)
		_rounded_outline(belt, 250.0 * s, Color(Palette.LINE, 0.9), 64.0 * s)
		_rounded_outline(belt, 250.0 * s, Color("#1C1C21"), 52.0 * s)
		var center := Vector2(512, 560) * s
		var radius := 200.0 * s
		var width := 74.0 * s
		var gap := 0.06
		for i in 4:
			var color: Color = Palette.ITEM_COLORS[i]
			var from := -PI / 2.0 + i * TAU / 4.0 + gap
			var to := from + TAU / 4.0 - 2.0 * gap
			# Soft glow first, then the solid segment.
			# The glow spans the gaps too, so the seams stay lit and only the solid ring is split.
			for g in 16:
				draw_arc(center, radius, from - gap, to + gap, 64, Color(color, 0.022), width + (g + 1) * 9.0 * s, true)
		for i in 4:
			var color: Color = Palette.ITEM_COLORS[i]
			var from := -PI / 2.0 + i * TAU / 4.0 + gap
			var to := from + TAU / 4.0 - 2.0 * gap
			draw_arc(center, radius, from, to, 64, color, width, true)
		# A pink ball dropping into the top gap of the ring.
		var ball := Vector2(512, 300) * s
		var pink: Color = Palette.ITEM_COLORS[0]
		for g in 16:
			draw_circle(ball, (48.0 + g * 5.0) * s, Color(pink, 0.03))
		draw_circle(ball, 48.0 * s, pink)

	func _rounded_outline(rect: Rect2, r: float, color: Color, width: float) -> void:
		var points := PackedVector2Array()
		var corners := [rect.position + Vector2(rect.size.x - r, r), rect.position + rect.size - Vector2(r, r), rect.position + Vector2(r, rect.size.y - r), rect.position + Vector2(r, r)]
		for c in 4:
			for k in 13:
				var a := -PI / 2.0 + c * PI / 2.0 + k * (PI / 2.0) / 12.0
				points.append(corners[c] + Vector2(cos(a), sin(a)) * r)
		points.append(points[0])
		draw_polyline(points, color, width, true)
