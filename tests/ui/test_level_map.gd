extends GdUnitTestSuite

var _saved: SaveStore


func before_test() -> void:
	_saved = Save.store
	Save.store = SaveStore.new("user://test_map_save.json", "user://none.cfg")
	Save.store.reset()
	Save.store.mark_tutorial_done()


func after_test() -> void:
	Save.store = _saved


## Touch drags scroll a ScrollContainer only if the finger-down reaches it. Any control between
## a level node and the ScrollContainer that stops mouse input blocks dragging on phones.
func test_touch_on_a_level_node_reaches_the_scroll_container() -> void:
	var map: Control = auto_free(load("res://ui/level_map/level_map.tscn").instantiate())
	add_child(map)
	await get_tree().process_frame
	var scroll: ScrollContainer = map.get_child(0)
	var nodes := scroll.get_child(0).get_children().filter(func(c: Node) -> bool: return c is LevelNode)
	assert_int(nodes.size()).is_equal(LevelCatalog.COUNT)
	for node: Control in nodes:
		var at: Control = node
		while at != scroll:
			assert_int(at.mouse_filter).override_failure_message("%s stops touches" % at).is_not_equal(Control.MOUSE_FILTER_STOP)
			at = at.get_parent()


## Only the pulsing node redraws every frame; 60 redrawing nodes held the map near 30 fps.
func test_only_the_current_level_node_processes_each_frame() -> void:
	var map: Control = auto_free(load("res://ui/level_map/level_map.tscn").instantiate())
	add_child(map)
	await get_tree().process_frame
	var scroll: ScrollContainer = map.get_child(0)
	var processing: Array[int] = []
	for child in scroll.get_child(0).get_children():
		if child is LevelNode and child.is_processing():
			processing.append(child.number)
	assert_array(processing).contains_exactly([1])


func test_streak_chip_opens_the_streak_sheet() -> void:
	var map: Control = auto_free(load("res://ui/level_map/level_map.tscn").instantiate())
	add_child(map)
	await get_tree().process_frame
	var sheets := map.find_children("*", "StreakSheet", true, false)
	assert_int(sheets.size()).is_equal(1)
	map.streak_chip().pressed.emit()
	assert_bool((sheets[0] as StreakSheet).is_open()).is_true()


func test_play_button_starts_the_next_level() -> void:
	Save.store.record_win(1, 3)
	var map: Control = auto_free(load("res://ui/level_map/level_map.tscn").instantiate())
	add_child(map)
	await get_tree().process_frame
	assert_str(map.play_button().text).is_equal("Play level 2")


func test_daily_card_shows_locked_before_level_5() -> void:
	var map: Control = auto_free(load("res://ui/level_map/level_map.tscn").instantiate())
	add_child(map)
	await get_tree().process_frame
	var cards := map.find_children("*", "DailyCard", false, false)
	assert_int(cards.size()).is_equal(1)
	assert_bool((cards[0] as DailyCard).locked).is_true()
