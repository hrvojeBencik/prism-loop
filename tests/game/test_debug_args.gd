extends GdUnitTestSuite


func test_release_builds_ignore_command_line_options() -> void:
	var args := PackedStringArray(["--level=60", "--reset-progress", "--today=2030-01-01"])
	assert_array(Array(DebugArgs.filter(args, false))).is_empty()
	assert_array(Array(DebugArgs.filter(args, true))).contains_exactly(Array(args))


func test_game_code_reads_options_only_through_debug_args() -> void:
	for path in ["res://game/level.gd", "res://autoload/clock.gd", "res://autoload/ads.gd",
			"res://ui/level_map/level_map.gd", "res://tools/screenshot.gd"]:
		assert_str(FileAccess.get_file_as_string(path)).not_contains("get_cmdline_user_args")
