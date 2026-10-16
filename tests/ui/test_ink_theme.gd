extends GdUnitTestSuite


func test_fonts_load() -> void:
	assert_object(InkTheme.LIGHT).is_not_null()
	assert_object(InkTheme.REGULAR).is_not_null()
	assert_object(InkTheme.SEMIBOLD).is_not_null()


func test_theme_has_pill_and_button_variations() -> void:
	var theme := InkTheme.build()
	var normal := theme.get_stylebox("normal", "Button") as StyleBoxFlat
	assert_object(normal).is_not_null()
	assert_str(normal.bg_color.to_html(false)).is_equal("f5f5f7")
	assert_str(String(theme.get_type_variation_base(&"OutlineButton"))).is_equal("Button")
	assert_str(String(theme.get_type_variation_base(&"TextButton"))).is_equal("Button")


func test_caps_label_is_uppercase_and_spaced() -> void:
	var label: Label = auto_free(InkTheme.caps_label("free spaces", Palette.TEXT_DIM))
	assert_str(label.text).is_equal("FREE SPACES")
	var font := label.get_theme_font("font") as FontVariation
	assert_int(font.spacing_glyph).is_equal(InkTheme.LABEL_SPACING)
