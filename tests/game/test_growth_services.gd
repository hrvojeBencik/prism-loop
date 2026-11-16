extends GdUnitTestSuite
## The Review, Sharing and MoreGames autoloads, each with stand-ins for the store plugins.

const ReviewScript := preload("res://autoload/review.gd")
const SharingScript := preload("res://autoload/sharing.gd")
const MoreGamesScript := preload("res://autoload/more_games.gd")


class FakeReviewPlugin extends RefCounted:
	signal review_info_generated
	var generated := 0
	var launched := 0
	func generate_review_info() -> void:
		generated += 1
		review_info_generated.emit()
	func launch_review_flow() -> void:
		launched += 1


class FakeSharePlugin extends RefCounted:
	var shared: Array = []
	func share(data: Dictionary) -> void:
		shared.append(data)


func _store() -> SaveStore:
	var store := SaveStore.new("user://test_growth_save.json", "user://none.cfg")
	store.reset()
	return store


func _review(plugin: Object, now := [1000.0]) -> Node:
	var review: Node = auto_free(ReviewScript.new())
	review.store = _store()
	review.plugin = plugin
	review.clock_s = func() -> float: return now[0]
	# Not added to the tree: the sheet is then requested without the presentation delay.
	review._ready()
	return review


func test_a_strong_win_requests_the_rating_sheet_once() -> void:
	var plugin := FakeReviewPlugin.new()
	var review := _review(plugin)
	assert_bool(review.after_win(8, 3)).is_true()
	assert_int(plugin.generated).is_equal(1)
	assert_int(plugin.launched).is_equal(1)
	assert_int(review.store.review_asks).is_equal(1)
	# The next strong win, minutes later, does not ask again.
	assert_bool(review.after_win(9, 3)).is_false()
	assert_int(plugin.generated).is_equal(1)


func test_weak_wins_and_missing_plugins_never_ask() -> void:
	var plugin := FakeReviewPlugin.new()
	assert_bool(_review(plugin).after_win(8, 2)).is_false()
	assert_bool(_review(null).after_win(8, 3)).is_false()
	assert_int(plugin.generated).is_equal(0)


func test_asks_survive_a_restart() -> void:
	var review := _review(FakeReviewPlugin.new())
	review.after_win(8, 3)
	var again := SaveStore.new("user://test_growth_save.json", "user://none.cfg")
	assert_int(again.review_asks).is_equal(1)
	assert_float(again.review_last_ask_unix).is_equal(1000.0)


func test_the_settings_row_opens_the_store_page() -> void:
	var review := _review(null)
	var opened: Array[String] = []
	review.open_url = func(url: String) -> void: opened.append(url)
	review.open_store_page()
	assert_array(opened).contains_exactly([StoreLinks.review_url(OS.get_name())])


func test_store_links() -> void:
	assert_str(StoreLinks.review_url("iOS")).is_equal("https://apps.apple.com/app/id6825379464?action=write-review")
	assert_str(StoreLinks.review_url("Android")).is_equal("https://play.google.com/store/apps/details?id=dev.hrvojebencik.prismloop")
	assert_str(StoreLinks.page_url("iOS")).is_equal("https://apps.apple.com/app/id6825379464")


func test_sharing_a_win_sends_the_picture_text_and_link() -> void:
	var plugin := FakeSharePlugin.new()
	var sharing: Node = auto_free(SharingScript.new())
	sharing.plugin = plugin
	sharing.share_win(Image.create(4, 4, false, Image.FORMAT_RGB8), 12, 3)
	assert_int(plugin.shared.size()).is_equal(1)
	var data: Dictionary = plugin.shared[0]
	assert_str(data["mime_type"]).is_equal("image/*")
	assert_bool(FileAccess.file_exists(data["file_path"])).is_true()
	assert_str(data["content"]).is_equal("I cleared level 12 of Prism Loop with 3 stars. Can you?\nhttps://hrvojebencik.github.io/prism-loop/")


func test_sharing_without_a_picture_falls_back_to_text() -> void:
	var plugin := FakeSharePlugin.new()
	var sharing: Node = auto_free(SharingScript.new())
	sharing.plugin = plugin
	sharing.share_win(null, 0, 1)
	var data: Dictionary = plugin.shared[0]
	assert_str(data["mime_type"]).is_equal("text/plain")
	assert_bool(data.has("file_path")).is_false()
	assert_str(data["content"]).contains("today's daily challenge of Prism Loop with 1 star.")
	sharing.share_app()
	assert_str(plugin.shared[1]["content"]).contains(StoreLinks.SHARE_URL)


func _more_games(list: String) -> Node:
	var more: Node = auto_free(MoreGamesScript.new())
	more.store = _store()
	more.games = CrossPromo.parse(list, "iOS")
	return more


func test_a_suggestion_shows_on_every_fifth_win_from_level_ten() -> void:
	var more := _more_games(MoreGamesScript.DEMO)
	var shown: Array[String] = []
	for win in 12:
		var game: Dictionary = more.for_win(20, false)
		shown.append(game.get("id", ""))
	assert_array(shown).is_equal(["", "", "", "", "orbit-drift", "", "", "", "", "orbit-drift", "", ""])
	assert_int(more.store.promos_shown).is_equal(2)


func test_a_suggestion_waits_while_the_rating_sheet_has_the_win() -> void:
	var more := _more_games(MoreGamesScript.DEMO)
	for win in 4:
		more.for_win(20, false)
	assert_dict(more.for_win(20, true)).is_empty()
	assert_str(more.for_win(20, false)["id"]).is_equal("orbit-drift")


func test_no_games_listed_means_no_suggestions() -> void:
	var more := _more_games('{"games":[]}')
	for win in 10:
		assert_dict(more.for_win(30, false)).is_empty()


func test_opening_a_game_goes_to_its_store_page() -> void:
	var more := _more_games(MoreGamesScript.DEMO)
	var opened: Array[String] = []
	more.open_url = func(url: String) -> void: opened.append(url)
	more.open(more.games[0], &"settings")
	assert_array(opened).contains_exactly(["https://apps.apple.com/app/id6825671284"])
