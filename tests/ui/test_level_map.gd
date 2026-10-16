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
