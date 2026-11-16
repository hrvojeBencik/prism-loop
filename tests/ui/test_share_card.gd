extends GdUnitTestSuite


func test_card_names_the_game_the_level_and_the_result() -> void:
	var card: Control = auto_free(ShareCard.build({"heading": "Level 12", "stars": 2, "best_combo": 14, "time_s": 48.2,
		"trails": [], "bounds": Rect2()}))
	add_child(card)
	var texts: Array[String] = []
	for label: Label in card.find_children("*", "Label", true, false):
		texts.append(label.text)
	assert_bool(texts.has("PRISM LOOP")).is_true()
	assert_bool(texts.has("Level 12")).is_true()
	assert_bool(texts.has("Best combo ×14  ·  0:48")).is_true()
	var rows := card.find_children("*", "StarRow", true, false)
	assert_int((rows[0] as StarRow).earned_count()).is_equal(2)
	assert_vector(card.size).is_equal(Vector2(ShareCard.SIZE))
	await get_tree().process_frame
	var box := card.get_child(1) as Control
	assert_float(box.get_combined_minimum_size().y).is_less_equal(float(ShareCard.SIZE.y))
