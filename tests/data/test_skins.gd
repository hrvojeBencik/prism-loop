extends GdUnitTestSuite


func test_five_skins_with_milestones() -> void:
	assert_int(Skins.ALL.size()).is_equal(5)
	assert_str(Skins.for_milestone(3)).is_equal("ember")
	assert_str(Skins.for_milestone(7)).is_equal("tide")
	assert_str(Skins.for_milestone(14)).is_equal("aurora")
	assert_str(Skins.for_milestone(30)).is_equal("gold")
	assert_str(Skins.for_milestone(4)).is_equal("")


func test_unknown_skin_falls_back_to_ink() -> void:
	assert_str(Skins.get_skin("nope")["id"]).is_equal("ink")
