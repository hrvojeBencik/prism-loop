extends GdUnitTestSuite


func _level(colors: Array[int]) -> LevelData:
	var data := LevelData.new()
	data.colors = colors
	return data


func test_first_level_has_no_banner() -> void:
	var levels: Array[LevelData] = [_level([0, 1]), _level([0, 1, 2])]
	assert_array(Banners.for_level(levels, 0)).is_empty()


func test_new_colour_gets_a_banner() -> void:
	var levels: Array[LevelData] = [_level([0, 1]), _level([0, 1, 2]), _level([0, 1, 2, 3])]
	var banners := Banners.for_level(levels, 1)
	assert_int(banners.size()).is_equal(1)
	assert_str(banners[0]["id"]).is_equal("color_2")
	assert_str(banners[0]["text"]).is_equal("New colour: green ■")
	assert_str(Banners.for_level(levels, 2)[0]["id"]).is_equal("color_3")
