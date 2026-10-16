extends Node
## Pooled sound effect playback. Autoload name: Audio.

const POOL_SIZE := 8

var enabled := true

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _sort_tones: Array[AudioStreamWAV] = []
var _click: AudioStreamWAV
var _bin_full: AudioStreamWAV
var _win: Array[AudioStreamWAV] = []
var _lose: AudioStreamWAV
var _bomb: AudioStreamWAV
var _unlock: AudioStreamWAV


func _ready() -> void:
	# Clicks on the pause sheet must sound while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	for note: float in ToneSynth.COLOR_NOTES:
		_sort_tones.append(ToneSynth.make_tone(note, 0.16, 0.55, 0.08))
	_click = ToneSynth.make_tone(1800.0, 0.025, 0.25)
	_bin_full = ToneSynth.make_tone(1046.5, 0.3, 0.5)
	for note: float in [523.25, 659.25, 783.99]:
		_win.append(ToneSynth.make_tone(note, 0.35, 0.5))
	_lose = ToneSynth.make_tone(196.0, 0.45, 0.5, 0.4)
	_bomb = ToneSynth.make_tone(130.0, 0.25, 0.6, 0.3)
	_unlock = ToneSynth.make_tone(2400.0, 0.03, 0.3)


func play_sort(color: int, combo_step: int) -> void:
	if color < 0:
		return
	_play(_sort_tones[color], ToneSynth.combo_pitch(combo_step))


func play_click() -> void:
	_play(_click, 1.0)


func play_bin_full() -> void:
	_play(_bin_full, 1.0)


func play_win() -> void:
	for i in _win.size():
		_play(_win[i], 1.0)
		await get_tree().create_timer(0.09, true, false, true).timeout


## One rising note per landed star: C5, E5, G5.
func play_star(index: int) -> void:
	_play(_win[clampi(index, 0, _win.size() - 1)], 1.0)


func play_lose() -> void:
	_play(_lose, 1.0)


func _play(stream: AudioStreamWAV, pitch: float) -> void:
	if not enabled:
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = stream
	player.pitch_scale = pitch
	player.play()


func play_bomb() -> void:
	_play(_bomb, 1.0)


func play_unlock() -> void:
	_play(_unlock, 1.0)
