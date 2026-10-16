extends Control
## The level map: 60 levels bottom to top in 4 worlds, best stars, the next level pulses.


var _scroll: ScrollContainer
var _content: Control
## Safe-area inset: the whole path moves down by it, so level 60 stays below the header bar.
var _inset := 0.0
var _width := 0.0
var _streak_chip: StreakChip
var _play_button: IconButton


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
	# A reset or a used freeze changes what the evening reminder should say.
	Save.reschedule_reminder()
	var top_inset := SafeArea.top_inset(DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(), get_viewport().get_visible_rect().size)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content = Control.new()
	# Drags and wheel turns must reach the ScrollContainer, so nothing inside it stops them.
	_content.mouse_filter = Control.MOUSE_FILTER_PASS
	var width := get_viewport().get_visible_rect().size.x
	_inset = top_inset
	_width = width
	_content.custom_minimum_size = Vector2(width, MapLayout.content_height(LevelCatalog.COUNT) + _inset)
	_content.draw.connect(_draw_path)
	_scroll.add_child(_content)
	var next := MapLayout.current_level(Save.store.highest_unlocked, LevelCatalog.COUNT)
	for n in range(1, LevelCatalog.COUNT + 1):
		var node := LevelNode.new()
		node.setup(n, Save.store.is_unlocked(n), n == next, Save.store.best_stars(n))
		node.position = _node_pos(n) - Vector2(node.size.x / 2.0, LevelNode.RADIUS + 10.0)
		var index := n - 1
		node.pressed.connect(func() -> void: Router.go_to_level(index))
		_content.add_child(node)
		if MapLayout.is_world_start(n):
			var world := LevelCatalog.world_of(n)
			var header := InkTheme.caps_label("World %d · %s" % [world, ResultFormat.WORLD_NAMES[world - 1]], Palette.TEXT_DIM)
			header.size = Vector2(width, 60.0)
			header.position = Vector2(0.0, _node_pos(n).y + LevelNode.RADIUS + 96.0)
			_content.add_child(header)
			var earned := InkTheme.body("★ %d / %d" % [_world_stars(world), LevelCatalog.LEVELS_PER_WORLD * 3], Palette.TEXT_DIM)
			earned.add_theme_font_size_override("font_size", 34)
			earned.size = Vector2(width, 50.0)
			earned.position = Vector2(0.0, _node_pos(n).y + LevelNode.RADIUS + 156.0)
			_content.add_child(earned)
	var bar := ColorRect.new()
	# Fully opaque: HDR 2D blends in linear light, so partial alpha lets nodes show through.
	bar.color = Palette.BACKGROUND
	bar.position = Vector2.ZERO
	bar.size = Vector2(width, MapLayout.BAR_HEIGHT + top_inset)
	add_child(bar)
	var stars := StarChip.make(Save.store.total_stars())
	stars.position = Vector2(width - MapLayout.SIDE - IconButton.ROUND - 24.0 - StarChip.SIZE.x, 60.0 + top_inset)
	add_child(stars)
	var today := Clock.today()
	var streak_sheet := StreakSheet.new()
	add_child(streak_sheet)
	streak_sheet.earn = func() -> void:
		Ads.show_rewarded(&"streak_freeze", func(granted: bool) -> void:
			if granted and Save.store.streak.grant_ad_freeze(today):
				Save.store.write()
			Router.go_to_map())
	var chip := StreakChip.make(Save.store.streak.count, Save.store.streak.freezes)
	chip.position = Vector2(MapLayout.SIDE, 60.0 + top_inset)
	chip.pressed.connect(func() -> void: streak_sheet.open(Save.store.streak, today))
	add_child(chip)
	_streak_chip = chip
	var gear := IconButton.make(&"gear")
	gear.position = Vector2(width - MapLayout.SIDE - IconButton.ROUND, 52.0 + top_inset)
	add_child(gear)
	var sheet := SettingsSheet.new()
	add_child(sheet)
	gear.pressed.connect(sheet.open)
	var daily: DailyCard
	if Save.store.daily_unlocked():
		daily = DailyCard.make(Save.store.daily_done_date == today, width - 2.0 * MapLayout.SIDE)
		daily.pressed.connect(Router.go_to_daily)
	else:
		daily = DailyCard.make_locked(width - 2.0 * MapLayout.SIDE)
	daily.position = Vector2(MapLayout.SIDE, 210.0 + top_inset)
	add_child(daily)
	if next > 0:
		# The next level is one thumb-reach tap away, not only a pulsing node on the path.
		var play := IconButton.make(&"play", "Play level %d" % next, &"", Vector2(840, 156))
		var screen := get_viewport().get_visible_rect().size
		play.position = Vector2((screen.x - 840.0) / 2.0, screen.y - MapLayout.PLAY_BOTTOM - 156.0)
		play.size = Vector2(840, 156)
		play.pressed.connect(func() -> void: Router.go_to_level(next - 1))
		add_child(play)
		_play_button = play
	var banner := Banner.new()
	add_child(banner)
	if bool(refreshed["reset"]):
		banner.show_text("Streak reset", MapLayout.BAR_HEIGHT + 30.0 + top_inset)
	elif int(refreshed["used"]) > 0:
		banner.show_text("Streak freeze used", MapLayout.BAR_HEIGHT + 30.0 + top_inset)
	if DebugArgs.show_debug_ui():
		var unlock := Button.new()
		unlock.text = "Unlock all"
		unlock.theme_type_variation = &"TextButton"
		unlock.add_theme_font_size_override("font_size", 36)
		unlock.position = Vector2(MapLayout.SIDE, MapLayout.BAR_HEIGHT + top_inset + 10.0)
		unlock.pressed.connect(func() -> void:
			Save.store.unlock_all(LevelCatalog.COUNT)
			Router.go_to_map())
		add_child(unlock)
	if OS.is_debug_build() and DebugArgs.get_args().has("--preview=settings"):
		sheet.open()
	if OS.is_debug_build() and DebugArgs.get_args().has("--preview=streak"):
		streak_sheet.open(Save.store.streak, today)
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var target := _node_pos(next if next > 0 else LevelCatalog.COUNT).y
	_scroll.scroll_vertical = int(target - get_viewport().get_visible_rect().size.y / 2.0)


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	for sheet in find_children("*", "SettingsSheet", false, false):
		if (sheet as SettingsSheet).is_open():
			(sheet as SettingsSheet).close()
			return
	for sheet in find_children("*", "StreakSheet", false, false):
		if (sheet as StreakSheet).is_open():
			(sheet as StreakSheet).close()
			return
	get_tree().quit()


func play_button() -> IconButton:
	return _play_button


func _world_stars(world: int) -> int:
	var total := 0
	var first := (world - 1) * LevelCatalog.LEVELS_PER_WORLD + 1
	for n in range(first, first + LevelCatalog.LEVELS_PER_WORLD):
		total += Save.store.best_stars(n)
	return total


func streak_chip() -> StreakChip:
	return _streak_chip


func _draw_path() -> void:
	var width := _content.size.x
	var done := Save.store.highest_unlocked
	for n in range(1, LevelCatalog.COUNT):
		var a := _node_pos(n)
		var b := _node_pos(n + 1)
		var color := Palette.TEXT_DIM if n + 1 <= done else Palette.LINE
		_content.draw_line(a, b, color, InkTheme.LINE, true)


func _node_pos(number: int) -> Vector2:
	return MapLayout.node_position(number, LevelCatalog.COUNT, _width) + Vector2(0.0, _inset)
