extends GdUnitTestSuite


func _hud() -> Hud:
	var hud: Hud = auto_free(Hud.new())
	add_child(hud)
	return hud


func test_stars_stop_landing_after_the_next_level_shows() -> void:
	var hud := _hud()
	var landed: Array[int] = []
	hud.star_landed.connect(func(i: int) -> void: landed.append(i))
	hud.show_win(3, {"best_combo": 9, "time_s": 72.0, "trails": [], "bounds": Rect2()})
	hud.show_level(2)
	await await_millis(1000)
	assert_array(landed).is_empty()


func test_win_lands_every_earned_star() -> void:
	var hud := _hud()
	var landed: Array[int] = []
	hud.star_landed.connect(func(i: int) -> void: landed.append(i))
	hud.show_win(2, {"best_combo": 9, "time_s": 72.0, "trails": [], "bounds": Rect2()})
	await await_millis(1200)
	assert_array(landed).contains_exactly([0, 1])


func test_sheet_actions_unpause_first() -> void:
	var hud := _hud()
	var order: Array[String] = []
	hud.paused_changed.connect(func(p: bool) -> void: order.append("paused=%s" % p))
	hud.restart_pressed.connect(func() -> void: order.append("restart"))
	hud.set_paused(true)
	hud.sheet_action(&"restart")
	assert_array(order).contains_exactly(["paused=true", "paused=false", "restart"])


func test_closing_the_overlay_unpauses() -> void:
	var hud := _hud()
	var paused: Array[bool] = []
	hud.paused_changed.connect(func(p: bool) -> void: paused.append(p))
	hud.set_paused(true)
	hud.show_lose(5, 24, true, [])
	hud.hide_overlay()
	assert_array(paused).contains_exactly([true, false])


func test_progress_text() -> void:
	var hud := _hud()
	hud.set_progress(14, 24)
	assert_str(hud.progress_text()).is_equal("14/24")


func test_win_screen_fits_on_a_16_by_9_phone() -> void:
	var hud := _hud()
	hud.show_win(3, {"best_combo": 9, "time_s": 72.0, "trails": [], "bounds": Rect2()})
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(hud.result_content_height()).is_less_equal(Hud.RESULT_HEIGHT)
	assert_float(Hud.RESULT_HEIGHT).is_less_equal(1920.0 - 2.0 * Hud.TOP)


func test_last_level_win_offers_the_map_instead_of_next() -> void:
	var hud := _hud()
	var maps := [0]
	hud.map_pressed.connect(func() -> void: maps[0] += 1)
	hud.show_win(3, {"best_combo": 9, "time_s": 72.0, "trails": [], "bounds": Rect2(), "last": true})
	var texts: Array[String] = []
	for button: Button in hud.find_children("*", "Button", true, false):
		if button.is_visible_in_tree():
			texts.append(button.text)
			if button.text == "Level map":
				button.pressed.emit()
	assert_bool(texts.has("Next level")).is_false()
	assert_int(maps[0]).is_equal(1)


func test_win_shows_the_streak_and_a_new_skin() -> void:
	var hud := _hud()
	hud.show_win(3, {"best_combo": 9, "time_s": 72.0, "trails": [], "bounds": Rect2(),
		"streak": {"count": 3, "increased": true, "skin": "ember"}, "misses": 1, "teaser": "Bombs arrive in 3 levels"})
	var texts: Array[String] = []
	for label: Label in hud.find_children("*", "Label", true, false):
		texts.append(label.text.to_upper())
	assert_bool(texts.has("3-DAY STREAK · NEW PRISM: EMBER")).is_true()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(hud.result_content_height()).is_less_equal(Hud.RESULT_HEIGHT)


func test_daily_challenge_is_named_on_the_win_screen() -> void:
	var hud := _hud()
	hud.show_level(0)
	hud.show_win(2, {"best_combo": 9, "time_s": 72.0, "trails": [], "bounds": Rect2()})
	var texts: Array[String] = []
	for label: Label in hud.find_children("*", "Label", true, false):
		texts.append(label.text.to_upper())
	assert_bool(texts.has("DAILY CHALLENGE")).is_true()
	assert_bool(texts.has("LEVEL 00")).is_false()


func test_back_pauses_play_resumes_from_pause_and_leaves_results() -> void:
	var hud := _hud()
	var maps := [0]
	hud.map_pressed.connect(func() -> void: maps[0] += 1)
	hud.handle_back()
	assert_bool(hud.is_paused()).is_true()
	hud.handle_back()
	assert_bool(hud.is_paused()).is_false()
	hud.show_lose(3, 10, false, [])
	hud.handle_back()
	assert_int(maps[0]).is_equal(1)


func test_win_with_a_suggestion_and_share_button_still_fits() -> void:
	var hud := _hud()
	var tapped: Array = []
	var shares := [0]
	var presented := [0]
	hud.promo_pressed.connect(func(game: Dictionary) -> void: tapped.append(game["id"]))
	hud.share_pressed.connect(func() -> void: shares[0] += 1)
	hud.win_presented.connect(func() -> void: presented[0] += 1)
	hud.show_win(1, {"best_combo": 9, "time_s": 72.0, "trails": [], "bounds": Rect2(), "misses": 1, "share": true,
		"streak": {"count": 3, "increased": true, "skin": "ember"}, "teaser": "Bombs arrive in 3 levels",
		"promo": {"id": "orbit-drift", "name": "Orbit Drift", "url": "https://apps.apple.com/app/id2"}})
	await await_millis(900)
	assert_int(presented[0]).is_equal(1)
	assert_float(hud.result_content_height()).is_less_equal(Hud.RESULT_HEIGHT)
	var texts: Array[String] = []
	for label: Label in hud.find_children("*", "Label", true, false):
		texts.append(label.text)
	# The suggestion takes the teaser's place.
	assert_bool(texts.has("Bombs arrive in 3 levels")).is_false()
	for button: Button in hud.find_children("*", "Button", true, false):
		if button.text.begins_with("More from us"):
			button.pressed.emit()
		elif button is IconButton and (button as IconButton).icon_kind == &"share":
			button.pressed.emit()
	assert_array(tapped).contains_exactly(["orbit-drift"])
	assert_int(shares[0]).is_equal(1)


func test_win_without_sharing_has_no_share_button() -> void:
	var hud := _hud()
	hud.show_win(1, {"best_combo": 9, "time_s": 72.0, "trails": [], "bounds": Rect2()})
	for button: Button in hud.find_children("*", "Button", true, false):
		assert_bool(button is IconButton and (button as IconButton).icon_kind == &"share").is_false()
