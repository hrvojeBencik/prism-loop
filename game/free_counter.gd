class_name FreeCounter
extends Node2D
## Free-space counter in the loop centre. Dim when calm, white near danger, throbs on the heartbeat.
## Also shows the "SO CLOSE" and "FASTER" moments.

const TEXT_WIDTH := 800.0
const NUMBER_BASELINE := 60.0
const LABEL_BASELINE := 150.0
const MOMENT_BASELINE := 240.0
const CALM_OPACITY := 0.38
const FADE_S := 0.2
const POP_SCALE := 1.15
const POP_S := 0.16
const THROB_SCALE := 1.08
const THROB_S := 0.5
const NEAR_MISS_S := 1.0
const FASTER_S := 0.6

var free := 0
var slot_count := 1
var level := Danger.Level.NORMAL
## Opacity of the number and label; moments ("SO CLOSE", "FASTER") always draw at full strength.
var opacity := CALM_OPACITY

var _label_font: FontVariation
var _scale_tween: Tween
var _fade_tween: Tween
var _moment := ""
var _moment_alpha := 0.0
var _moment_tween: Tween


func _ready() -> void:
	_label_font = InkTheme.spaced(InkTheme.SEMIBOLD, InkTheme.LABEL_SPACING)


static func opacity_for(p_level: Danger.Level) -> float:
	return CALM_OPACITY if p_level == Danger.Level.NORMAL else 1.0


func setup(p_slot_count: int) -> void:
	slot_count = p_slot_count
	free = p_slot_count
	level = Danger.Level.NORMAL
	_kill(_scale_tween)
	_kill(_fade_tween)
	_kill(_moment_tween)
	scale = Vector2.ONE
	opacity = CALM_OPACITY
	_moment_alpha = 0.0
	queue_redraw()


func set_state(p_free: int, p_level: Danger.Level) -> void:
	var changed := p_free != free
	free = p_free
	if p_level != level or changed:
		_kill(_fade_tween)
		_fade_tween = create_tween()
		_fade_tween.tween_method(_set_opacity, opacity, opacity_for(p_level), FADE_S)
	level = p_level
	if changed:
		_pulse(POP_SCALE, POP_S)
	queue_redraw()


func throb() -> void:
	_pulse(THROB_SCALE, THROB_S)


func show_near_miss() -> void:
	_show_moment("SO CLOSE", NEAR_MISS_S)


func show_faster() -> void:
	_show_moment("FASTER", FASTER_S)


func label_text() -> String:
	return "FREE SPACE" if free == 1 else "FREE SPACES"


func _pulse(peak: float, duration: float) -> void:
	_kill(_scale_tween)
	scale = Vector2(peak, peak)
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _show_moment(text: String, duration: float) -> void:
	_moment = text
	_moment_alpha = 1.0
	queue_redraw()
	_kill(_moment_tween)
	_moment_tween = create_tween()
	_moment_tween.tween_method(_set_moment_alpha, 1.0, 0.0, duration).set_ease(Tween.EASE_IN)


func moment_alpha() -> float:
	return _moment_alpha


func _set_opacity(value: float) -> void:
	opacity = value
	queue_redraw()


func _set_moment_alpha(value: float) -> void:
	_moment_alpha = value
	queue_redraw()


func _draw() -> void:
	var left := -TEXT_WIDTH / 2.0
	draw_string(InkTheme.LIGHT, Vector2(left, NUMBER_BASELINE), str(free), HORIZONTAL_ALIGNMENT_CENTER, TEXT_WIDTH, InkTheme.SIZE_COUNTER, Color(Palette.TEXT, opacity))
	# The label never drops below 60% so it stays readable in the calm state.
	draw_string(_label_font, Vector2(left, LABEL_BASELINE), label_text(), HORIZONTAL_ALIGNMENT_CENTER, TEXT_WIDTH, InkTheme.SIZE_LABEL, Color(Palette.TEXT_DIM, maxf(opacity, 0.6)))
	if _moment_alpha > 0.01:
		draw_string(_label_font, Vector2(left, MOMENT_BASELINE), _moment, HORIZONTAL_ALIGNMENT_CENTER, TEXT_WIDTH, InkTheme.SIZE_LABEL, Color(Palette.TEXT, _moment_alpha))


static func _kill(tween: Tween) -> void:
	if tween and tween.is_valid():
		tween.kill()
