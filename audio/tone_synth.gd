class_name ToneSynth
extends RefCounted
## Generates short sound effects in code, so the prototype needs no audio files.

const MIX_RATE := 44100
## C5, E5, G5, A5: a pentatonic set, so any two colours sound good together.
const COLOR_NOTES := [523.25, 659.25, 783.99, 880.0]
## Semitone offsets for combo steps 1 to 8.
const MAJOR_SCALE := [0, 2, 4, 5, 7, 9, 11, 12]


static func make_tone(frequency: float, duration_s: float, volume := 0.6, pitch_drop := 0.0) -> AudioStreamWAV:
	var count := int(MIX_RATE * duration_s)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var attack := int(MIX_RATE * 0.004)
	for i in count:
		var t := float(i) / count
		var envelope := minf(1.0, float(i) / maxi(attack, 1)) * pow(1.0 - t, 3.0)
		var freq := frequency * (1.0 - pitch_drop * t)
		phase += TAU * freq / MIX_RATE
		# Fundamental plus a soft octave gives a rounder "pop".
		var sample := (sin(phase) + 0.3 * sin(phase * 2.0)) / 1.3
		data.encode_s16(i * 2, int(clampf(sample * envelope * volume, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav


static func combo_pitch(step: int) -> float:
	if step <= 1:
		return 1.0
	var index := mini(step, MAJOR_SCALE.size()) - 1
	var semitones: int = MAJOR_SCALE[index]
	return pow(2.0, semitones / 12.0)
