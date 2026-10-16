extends GdUnitTestSuite


func test_card_blocks_taps_until_got_it() -> void:
	var card: MechanicCard = auto_free(MechanicCard.new())
	add_child(card)
	var dismissed := [0]
	card.dismissed.connect(func() -> void: dismissed[0] += 1)
	card.show_kind("bomb")
	assert_bool(card.is_open()).is_true()
	assert_str(card.title_text()).is_equal(MechanicIntros.TEXTS["bomb"]["title"])
	assert_int(card.blocker_filter()).is_equal(Control.MOUSE_FILTER_STOP)
	card.press_got_it()
	assert_bool(card.is_open()).is_false()
	assert_int(dismissed[0]).is_equal(1)
	card.press_got_it()
	assert_int(dismissed[0]).is_equal(1)
