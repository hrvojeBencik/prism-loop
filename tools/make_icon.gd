extends SceneTree
## Writes res://icon.png: a placeholder prism ring icon. Run: godot --headless -s tools/make_icon.gd


func _init() -> void:
	const SIZE := 1024
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Palette.BACKGROUND)
	var center := Vector2(SIZE, SIZE) / 2.0
	for y in SIZE:
		for x in SIZE:
			var offset := Vector2(x + 0.5, y + 0.5) - center
			var radius := offset.length()
			if radius < 230.0 or radius > 400.0:
				continue
			# Four wedges, red at the bottom like the active exit in game.
			var angle := fposmod(offset.angle() - PI / 4.0, TAU)
			var wedge := int(angle / (TAU / 4.0))
			var gap := fposmod(angle, TAU / 4.0)
			if gap < 0.06 or gap > TAU / 4.0 - 0.06:
				continue
			image.set_pixel(x, y, Palette.item_color(wedge))
	image.save_png("res://icon.png")
	print("icon written")
	quit()
