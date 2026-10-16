extends GdUnitTestSuite

const RouterScript := preload("res://autoload/router.gd")


func _router() -> Node:
	var router: Node = auto_free(RouterScript.new())
	add_child(router)
	return router


func test_one_scene_change_at_a_time_and_time_restored_after() -> void:
	var router := _router()
	var changes: Array[String] = []
	router.change_scene = func(scene: String) -> void: changes.append(scene)
	Engine.time_scale = 0.3
	router.go_to_map()
	router.go_to_level(4)
	assert_bool(router.is_busy()).is_true()
	assert_int(router.curtain_mouse_filter()).is_equal(Control.MOUSE_FILTER_STOP)
	await await_millis(500)
	assert_array(changes).contains_exactly([RouterScript.MAP])
	assert_int(router.level_index).is_equal(0)
	assert_bool(router.is_busy()).is_false()
	assert_float(Engine.time_scale).is_equal(1.0)
	assert_bool(get_tree().paused).is_false()
	assert_int(router.curtain_mouse_filter()).is_equal(Control.MOUSE_FILTER_IGNORE)
