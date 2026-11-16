class_name ShareCard
extends RefCounted
## The picture a player shares after a win: the level's light drawing, the stars and the game's
## name on the Minimal Ink background, 4:5 so it fills a chat bubble or a feed post (decision 031).

const SIZE := Vector2i(1080, 1350)
const DRAWING := Vector2(880, 440)


## `info`: heading ("Level 12"), stars, best_combo, time_s, trails, bounds, outline.
static func build(info: Dictionary) -> Control:
	var root := Control.new()
	root.size = Vector2(SIZE)
	root.theme = InkTheme.build()
	var background := ColorRect.new()
	background.color = Palette.BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 28)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(box)
	box.add_child(InkTheme.caps_label("Prism Loop", Palette.TEXT_DIM))
	var title := InkTheme.title(str(info.get("heading", "")))
	title.add_theme_font_size_override("font_size", 128)
	box.add_child(title)
	var drawing := LightDrawing.new()
	drawing.custom_minimum_size = DRAWING
	drawing.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	drawing.set_drawing(info.get("trails", []), info.get("bounds", Rect2()), info.get("outline", PackedVector2Array()))
	drawing.finish()
	box.add_child(drawing)
	var stars := StarRow.new()
	stars.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stars.set_earned(int(info.get("stars", 0)))
	box.add_child(stars)
	var stats := InkTheme.body("Best combo %s  ·  %s" % [ResultFormat.combo(int(info.get("best_combo", 0))),
		ResultFormat.time(float(info.get("time_s", 0.0)))], Palette.TEXT)
	stats.add_theme_font_size_override("font_size", 48)
	box.add_child(stats)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 24)
	box.add_child(gap)
	box.add_child(InkTheme.caps_label("Can you beat it?", Palette.item_color(1)))
	var stores := InkTheme.body("Free on the App Store and Google Play", Palette.TEXT_DIM)
	stores.add_theme_font_size_override("font_size", 38)
	box.add_child(stores)
	return root


## Draws the card off screen and returns it; null where nothing can be drawn (headless runs).
static func render(host: Node, info: Dictionary) -> Image:
	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.add_child(build(info))
	host.add_child(viewport)
	# One frame lays the card out, the next one draws it.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var texture := viewport.get_texture()
	var image: Image = texture.get_image() if texture != null else null
	viewport.queue_free()
	return image
