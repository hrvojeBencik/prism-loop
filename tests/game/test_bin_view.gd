extends GdUnitTestSuite

const INNER := Rect2(-52, -85, 104, 170)


func test_liquid_polygon_is_valid_at_tiny_fill_with_full_wobble() -> void:
	for t in [0.0, 0.1, 0.25, 0.4]:
		var points := BinView.liquid_polygon(INNER, 0.002, 1.0, t)
		if points.is_empty():
			continue
		assert_bool(Geometry2D.triangulate_polygon(points).is_empty()).is_false()


func test_liquid_polygon_is_valid_when_full_and_wobbling() -> void:
	var points := BinView.liquid_polygon(INNER, 1.0, 1.0, 0.3)
	assert_bool(Geometry2D.triangulate_polygon(points).is_empty()).is_false()


func test_liquid_stays_inside_the_bin() -> void:
	var points := BinView.liquid_polygon(INNER, 0.05, 1.0, 0.2)
	for p in points:
		assert_float(p.y).is_less_equal(INNER.end.y)


func test_trash_bin_has_no_count() -> void:
	var bin: BinView = auto_free(BinView.new())
	add_child(bin)
	bin.setup(ItemState.TRASH, 0)
	assert_str(bin.count_text()).is_equal("")
	bin.setup(1, 6)
	assert_str(bin.count_text()).is_equal("0/6")


func test_timer_fraction() -> void:
	var bin: BinView = auto_free(BinView.new())
	add_child(bin)
	bin.setup(1, 6)
	assert_float(bin.time_fraction()).is_equal(-1.0)
	bin.set_time(15.0, 60.0)
	assert_float(bin.time_fraction()).is_equal_approx(0.25, 0.0001)
	bin.set_time(-1.0, 60.0)
	assert_float(bin.time_fraction()).is_equal(-1.0)


func test_burst_returns_to_the_base_scale() -> void:
	var bin: BinView = auto_free(BinView.new())
	add_child(bin)
	bin.setup(1, 6)
	bin.base_scale = 0.85
	bin.burst()
	await await_millis(400)
	assert_float(bin.scale.x).is_equal_approx(0.85, 0.001)
