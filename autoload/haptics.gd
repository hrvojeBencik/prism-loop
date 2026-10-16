extends Node
## Maps game events to vibration patterns. Autoload name: Haptics.
## A pulse is [duration_ms, amplitude 0..1, gap_ms before the next pulse].

const PATTERNS := {
	&"tap": [[10, 0.3, 0]],
	&"bin_full": [[20, 0.7, 60], [20, 0.7, 0]],
	&"pressure": [[12, 0.4, 0]],
	&"win": [[15, 0.4, 50], [20, 0.6, 50], [30, 0.9, 0]],
	&"lose": [[250, 0.5, 0]],
	&"star": [[15, 0.6, 0]],
	&"bomb": [[40, 0.8, 0]],
	&"unlock": [[10, 0.5, 0]],
}
const SORT_DURATION_MS := 15
const SORT_BASE := 0.5
const SORT_PER_STEP := 0.05
const SORT_MAX := 0.9

var enabled := true
var backend: Callable


func _init() -> void:
	backend = _vibrate


func pattern_for(event: StringName, combo_step := 0) -> Array:
	if event == &"sort":
		var amplitude := minf(SORT_BASE + SORT_PER_STEP * combo_step, SORT_MAX)
		return [[SORT_DURATION_MS, amplitude, 0]]
	return PATTERNS.get(event, [])


func play(event: StringName, combo_step := 0) -> void:
	if not enabled:
		return
	var pulses := pattern_for(event, combo_step)
	for i in pulses.size():
		var pulse: Array = pulses[i]
		backend.call(pulse[0], pulse[1])
		if i < pulses.size() - 1:
			var wait_s: float = (pulse[0] + pulse[2]) / 1000.0
			# ignore_time_scale = true, so slow motion never stretches haptics.
			await get_tree().create_timer(wait_s, true, false, true).timeout


func _vibrate(duration_ms: int, amplitude: float) -> void:
	Input.vibrate_handheld(duration_ms, amplitude)
