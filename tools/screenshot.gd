class_name Screenshot
extends RefCounted
## Desktop check helper: `-- --screenshot=<path> [--screenshot-at=<seconds>]` saves one sRGB screenshot
## and quits. Scheduled once per run, even when the map hands over to a level.

static var _scheduled := false


static func from_args(node: Node) -> void:
	var path := ""
	var at := 6.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			path = arg.trim_prefix("--screenshot=")
		elif arg.begins_with("--screenshot-at="):
			at = float(arg.trim_prefix("--screenshot-at="))
	if path != "" and not _scheduled:
		_scheduled = true
		_later(node.get_tree(), path, at)


static func _later(tree: SceneTree, path: String, seconds: float) -> void:
	await tree.create_timer(seconds, true, false, true).timeout
	await RenderingServer.frame_post_draw
	var viewport := tree.root
	var image := viewport.get_texture().get_image()
	# With HDR 2D the viewport holds linear colour; the screen gets an sRGB conversion, so match it.
	if viewport.use_hdr_2d:
		for y in image.get_height():
			for x in image.get_width():
				image.set_pixel(x, y, image.get_pixel(x, y).linear_to_srgb())
	image.save_png(path)
	print("screenshot saved %s" % path)
	tree.quit()
