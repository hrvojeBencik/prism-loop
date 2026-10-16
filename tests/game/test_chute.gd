extends GdUnitTestSuite


func test_chute_draws_for_the_trash_exit() -> void:
	var chute: Chute = auto_free(Chute.new())
	add_child(chute)
	chute.point_to(Vector2.ZERO, Vector2(0, 100), ItemState.TRASH)
	assert_bool(chute.is_showing()).is_true()
	chute.clear()
	assert_bool(chute.is_showing()).is_false()
