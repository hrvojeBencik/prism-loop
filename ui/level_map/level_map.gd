extends Control
## The level map: 60 levels bottom to top in 4 worlds, best stars, the next level pulses.

const WORLD_NAMES := ["World 1", "World 2", "World 3", "World 4"]

var _scroll: ScrollContainer
var _content: Control


func _ready() -> void:
	RenderingServer.set_default_clear_color(Palette.BACKGROUND)
	# A scene's root Control needs its offsets reset too, or it keeps a zero size.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = InkTheme.build()
	Screenshot.from_args(self)
	if not Save.store.tutorial_done:
		Router.go_to_level.call_deferred(0)
		return
	var refreshed := Save.store.streak.refresh(Clock.today())
	Save.store.write()
	var top_inset := SafeArea.top_inset(DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(), get_viewport().get_visible_rect().size)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content = Control.new()
	var width := get_viewport().get_visible_rect().size.x
	_content.custom_minimum_size = Vector2(width, MapLayout.content_height(LevelCatalog.COUNT))
	_content.draw.connect(_draw_path)
	_scroll.add_child(_content)
	var next := MapLayout.current_level(Save.store.highest_unlocked, LevelCatalog.COUNT)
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
	# Fully opaque: HDR 2D blends in linear light, so partial alpha lets nodes show through.
	bar.color = Palette.BACKGROUND
	bar.position = Vector2.ZERO
	bar.size = Vector2(width, 330.0 + top_inset)
	add_child(bar)
	var title := InkTheme.caps_label("Prism Loop", Palette.TEXT)
	title.size = Vector2(width, 60.0)
	title.position = Vector2(0.0, 70.0 + top_inset)
	add_child(title)
	var total := InkTheme.body("★ %d" % Save.store.total_stars(), Palette.TEXT_DIM)
	total.size = Vector2(width, 60.0)
	total.position = Vector2(0.0, 120.0 + top_inset)
	add_child(total)
	var flame := Flame.new()
	flame.setup(Save.store.streak.count)
	flame.position = Vector2(48.0, 70.0 + top_inset)
	add_child(flame)
	var gear := Button.new()
	gear.text = "Settings"
	gear.theme_type_variation = &"TextButton"
	gear.focus_mode = Control.FOCUS_NONE
	gear.position = Vector2(width - 300.0, 70.0 + top_inset)
	add_child(gear)
	var sheet := SettingsSheet.new()
	add_child(sheet)
	gear.pressed.connect(sheet.open)
	if Save.store.daily_unlocked():
		var daily := Button.new()
		var done := Save.store.daily_done_date == Clock.today()
		daily.text = "Daily  ✓" if done else "Daily challenge"
		daily.theme_type_variation = &"OutlineButton"
		daily.focus_mode = Control.FOCUS_NONE
		daily.custom_minimum_size = Vector2(520, 110)
		daily.position = Vector2(width / 2.0 - 260.0, 200.0 + top_inset)
		daily.disabled = done
		daily.pressed.connect(Router.go_to_daily)
		add_child(daily)
	var banner := Banner.new()
	add_child(banner)
	if bool(refreshed["reset"]):
		banner.show_text("Streak reset", 360.0 + top_inset)
	elif int(refreshed["used"]) > 0:
		banner.show_text("Streak freeze used", 360.0 + top_inset)
	if OS.is_debug_build():
		var unlock := Button.new()
		unlock.text = "Unlock all"
		unlock.theme_type_variation = &"TextButton"
		unlock.position = Vector2(width - 380.0, get_viewport().get_visible_rect().size.y - 160.0)
		unlock.pressed.connect(func() -> void:
			Save.store.unlock_all(LevelCatalog.COUNT)
			Router.go_to_map())
		add_child(unlock)
	await get_tree().process_frame
	var target := MapLayout.node_position(next if next > 0 else LevelCatalog.COUNT, LevelCatalog.COUNT, width).y
	_scroll.scroll_vertical = int(target - get_viewport().get_visible_rect().size.y / 2.0)


func _draw_path() -> void:
	var width := _content.size.x
	var done := Save.store.highest_unlocked
	for n in range(1, LevelCatalog.COUNT):
		var a := MapLayout.node_position(n, LevelCatalog.COUNT, width)
		var b := MapLayout.node_position(n + 1, LevelCatalog.COUNT, width)
		var color := Palette.TEXT_DIM if n + 1 <= done else Palette.LINE
		_content.draw_line(a, b, color, InkTheme.LINE, true)
