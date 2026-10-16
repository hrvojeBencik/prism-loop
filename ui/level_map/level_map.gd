extends Control
## The level map: 60 levels bottom to top in 4 worlds, best stars, the next level pulses.

const WORLD_NAMES := ["World 1", "World 2", "World 3", "World 4"]

var _scroll: ScrollContainer
var _content: Control


func _ready() -> void:
	RenderingServer.set_default_clear_color(Palette.BACKGROUND)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = InkTheme.build()
	if not Save.store.tutorial_done:
		Router.go_to_level.call_deferred(0)
		return
	var top_inset := SafeArea.top_inset(DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(), get_viewport().get_visible_rect().size)
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_content = Control.new()
	var width := get_viewport().get_visible_rect().size.x
	_content.custom_minimum_size = Vector2(width, MapLayout.content_height(LevelCatalog.COUNT))
	_content.draw.connect(_draw_path)
	_scroll.add_child(_content)
	var next := mini(Save.store.highest_unlocked, LevelCatalog.COUNT)
	for n in range(1, LevelCatalog.COUNT + 1):
		var node := LevelNode.new()
		node.setup(n, Save.store.is_unlocked(n), n == next, Save.store.best_stars(n))
		node.position = MapLayout.node_position(n, LevelCatalog.COUNT, width) - Vector2(node.size.x / 2.0, LevelNode.RADIUS + 10.0)
		var index := n - 1
		node.pressed.connect(func() -> void: Router.go_to_level(index))
		_content.add_child(node)
		if MapLayout.is_world_start(n):
			var header := InkTheme.caps_label(WORLD_NAMES[LevelCatalog.world_of(n) - 1], Palette.TEXT_DIM)
			header.size = Vector2(width, 60.0)
			header.position = Vector2(0.0, MapLayout.node_position(n, LevelCatalog.COUNT, width).y + LevelNode.RADIUS + 110.0)
			_content.add_child(header)
	var bar := ColorRect.new()
	bar.color = Color(Palette.BACKGROUND, 0.92)
	bar.position = Vector2.ZERO
	bar.size = Vector2(width, 200.0 + top_inset)
	add_child(bar)
	var title := InkTheme.caps_label("Prism Loop", Palette.TEXT)
	title.size = Vector2(width, 60.0)
	title.position = Vector2(0.0, 70.0 + top_inset)
	add_child(title)
	var total := InkTheme.body("★ %d" % Save.store.total_stars(), Palette.TEXT_DIM)
	total.size = Vector2(width, 60.0)
	total.position = Vector2(0.0, 120.0 + top_inset)
	add_child(total)
	if OS.is_debug_build():
		var unlock := Button.new()
		unlock.text = "Unlock all"
		unlock.theme_type_variation = &"TextButton"
		unlock.position = Vector2(width - 360.0, 60.0 + top_inset)
		unlock.pressed.connect(func() -> void:
			Save.store.unlock_all(LevelCatalog.COUNT)
			Router.go_to_map())
		add_child(unlock)
	await get_tree().process_frame
	var target := MapLayout.node_position(next, LevelCatalog.COUNT, width).y
	_scroll.scroll_vertical = int(target - get_viewport().get_visible_rect().size.y / 2.0)


func _draw_path() -> void:
	var width := _content.size.x
	var done := Save.store.highest_unlocked
	for n in range(1, LevelCatalog.COUNT):
		var a := MapLayout.node_position(n, LevelCatalog.COUNT, width)
		var b := MapLayout.node_position(n + 1, LevelCatalog.COUNT, width)
		var color := Palette.TEXT_DIM if n + 1 <= done else Palette.LINE
		_content.draw_line(a, b, color, InkTheme.LINE, true)
