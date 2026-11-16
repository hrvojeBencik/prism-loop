extends GdUnitTestSuite

const LIST := '{"games":[' \
	+ '{"id":"prism-loop","name":"Prism Loop","ios":"https://apps.apple.com/app/id1","android":"https://play.google.com/store/apps/details?id=a"},' \
	+ '{"id":"orbit-drift","name":"Orbit Drift","tagline":"Sling through gravity","icon":"https://hrvojebencik.github.io/orbit-drift/icon-256.png","ios":"https://apps.apple.com/app/id2","android":"https://play.google.com/store/apps/details?id=b"},' \
	+ '{"id":"echo-path","name":"Echo Path","ios":"https://apps.apple.com/app/id3"}]}'


func test_the_game_itself_is_left_out() -> void:
	var games := CrossPromo.parse(LIST, "iOS")
	assert_array(games.map(func(g: Dictionary) -> String: return g["id"])).contains_exactly(["orbit-drift", "echo-path"])
	assert_str(games[0]["url"]).is_equal("https://apps.apple.com/app/id2")
	assert_str(games[0]["tagline"]).is_equal("Sling through gravity")


func test_a_game_without_a_link_for_this_store_is_left_out() -> void:
	var games := CrossPromo.parse(LIST, "Android")
	assert_array(games.map(func(g: Dictionary) -> String: return g["id"])).contains_exactly(["orbit-drift"])
	assert_str(games[0]["url"]).is_equal("https://play.google.com/store/apps/details?id=b")


func test_desktop_takes_either_store_link() -> void:
	assert_int(CrossPromo.parse(LIST, "macOS").size()).is_equal(2)


func test_links_outside_the_stores_and_the_website_are_refused() -> void:
	var bad := '{"games":[{"id":"x","name":"X","ios":"https://evil.example/app","android":"http://play.google.com/store/apps/details?id=x"},' \
		+ '{"id":"../y","name":"Y","ios":"https://apps.apple.com/app/id9"},' \
		+ '{"id":"z","name":"Z","icon":"https://evil.example/i.png","ios":"https://apps.apple.com/app/id8"}]}'
	var games := CrossPromo.parse(bad, "iOS")
	assert_int(games.size()).is_equal(1)
	assert_str(games[0]["id"]).is_equal("z")
	assert_str(games[0]["icon"]).is_equal("")


func test_broken_files_give_no_games() -> void:
	for text: String in ["", "not json", "[]", '{"games":5}', '{"games":[1,"a",null]}']:
		assert_int(CrossPromo.parse(text, "iOS").size()).is_equal(0)


func test_long_text_is_cut_and_the_list_is_capped() -> void:
	var entries: Array[String] = []
	for i in 10:
		entries.append('{"id":"g%d","name":"%s","ios":"https://apps.apple.com/app/id%d"}' % [i, "N".repeat(60), i])
	var games := CrossPromo.parse('{"games":[%s]}' % ",".join(entries), "iOS")
	assert_int(games.size()).is_equal(CrossPromo.MAX_GAMES)
	assert_int((games[0]["name"] as String).length()).is_equal(CrossPromo.MAX_NAME)


func test_suggestions_wait_for_level_ten_and_five_wins() -> void:
	assert_bool(CrossPromo.due(10, 5, 1)).is_true()
	assert_bool(CrossPromo.due(9, 5, 1)).is_false()
	assert_bool(CrossPromo.due(10, 4, 1)).is_false()
	assert_bool(CrossPromo.due(10, 5, 0)).is_false()
	assert_bool(CrossPromo.due(0, 50, 1)).is_false()


func test_games_take_turns() -> void:
	var games := CrossPromo.parse(LIST, "iOS")
	assert_str(CrossPromo.pick(games, 0)["id"]).is_equal("orbit-drift")
	assert_str(CrossPromo.pick(games, 1)["id"]).is_equal("echo-path")
	assert_str(CrossPromo.pick(games, 2)["id"]).is_equal("orbit-drift")
	assert_dict(CrossPromo.pick([] as Array[Dictionary], 3)).is_empty()
