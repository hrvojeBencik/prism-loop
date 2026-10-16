extends GdUnitTestSuite


func test_each_mechanic_is_introduced_on_its_first_level() -> void:
	var levels := LevelLoader.all()
	assert_str(MechanicIntros.for_level(levels, 15)).is_equal("locked")
	assert_str(MechanicIntros.for_level(levels, 25)).is_equal("bomb")
	assert_str(MechanicIntros.for_level(levels, 35)).is_equal("mystery")
	assert_str(MechanicIntros.for_level(levels, 45)).is_equal("timed")


func test_levels_without_a_new_mechanic_have_no_intro() -> void:
	var levels := LevelLoader.all()
	for index in [0, 1, 14, 16, 26, 40, 46, 50, 59]:
		assert_str(MechanicIntros.for_level(levels, index)).is_empty()


func test_every_intro_has_a_title_a_sentence_and_a_hint() -> void:
	for kind in MechanicIntros.KINDS:
		var text: Dictionary = MechanicIntros.TEXTS[kind]
		assert_str(text["title"]).is_not_empty()
		assert_str(text["body"]).is_not_empty()
		assert_str(text["hint"]).is_not_empty()
