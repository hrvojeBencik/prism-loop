extends GdUnitTestSuite


func test_tone_has_expected_format_and_length() -> void:
	var wav := ToneSynth.make_tone(440.0, 0.1)
	assert_int(wav.format).is_equal(AudioStreamWAV.FORMAT_16_BITS)
	assert_int(wav.mix_rate).is_equal(44100)
	assert_bool(wav.stereo).is_false()
	assert_int(wav.data.size()).is_equal(4410 * 2)


func test_tone_is_not_silent_and_ends_quiet() -> void:
	var wav := ToneSynth.make_tone(440.0, 0.1)
	var peak := 0
	for i in range(0, 2000, 2):
		peak = maxi(peak, absi(wav.data.decode_s16(i)))
	assert_int(peak).is_greater(5000)
	var tail := absi(wav.data.decode_s16(wav.data.size() - 2))
	assert_int(tail).is_less(300)


func test_combo_pitch_follows_major_scale() -> void:
	assert_float(ToneSynth.combo_pitch(0)).is_equal_approx(1.0, 0.0001)
	assert_float(ToneSynth.combo_pitch(1)).is_equal_approx(1.0, 0.0001)
	assert_float(ToneSynth.combo_pitch(3)).is_equal_approx(pow(2.0, 4.0 / 12.0), 0.0001)
	assert_float(ToneSynth.combo_pitch(8)).is_equal_approx(2.0, 0.0001)
	assert_float(ToneSynth.combo_pitch(12)).is_equal_approx(2.0, 0.0001)


func test_every_colour_has_a_note() -> void:
	assert_int(ToneSynth.COLOR_NOTES.size()).is_equal(4)
