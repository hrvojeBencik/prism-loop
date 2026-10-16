extends GdUnitTestSuite


func test_engine_version_is_4_7() -> void:
	var info := Engine.get_version_info()
	assert_int(info.major).is_equal(4)
	assert_int(info.minor).is_equal(7)
