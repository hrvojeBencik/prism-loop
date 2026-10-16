class_name FreeCounter
extends Node2D
## "FREE SPACES" counter, segment bar and combo, drawn in the centre of the belt loop.

const TEXT_WIDTH := 800.0
const NUMBER_BASELINE := 60.0
const LABEL_BASELINE := 150.0
const BAR_Y := 196.0
const COMBO_BASELINE := 300.0
const BAR_MAX_WIDTH := 560.0
const SEGMENT_MAX := 40.0
const SEGMENT_GAP := 8.0
const SEGMENT_HEIGHT := 12.0
const POP_SCALE := 1.15
const POP_S := 0.16

var free := 0
var slot_count := 1
var combo := 0
var level := Danger.Level.NORMAL

var _label_font: FontVariation
var _tween: Tween


func _ready() -> void:
	_label_font = InkTheme.spaced(InkTheme.SEMIBOLD, InkTheme.LABEL_SPACING)


func setup(p_slot_count: int) -> void:
	slot_count = p_slot_count
	free = p_slot_count
	combo = 0
	level = Danger.Level.NORMAL
	scale = Vector2.ONE
	queue_redraw()


func set_state(p_free: int, p_level: Danger.Level) -> void:
	var changed := p_free != free
	free = p_free
	level = p_level
	if changed:
		if _tween and _tween.is_valid():
			_tween.kill()
		scale = Vector2(POP_SCALE, POP_SCALE)
		_tween = create_tween()
		_tween.tween_property(self, "scale", Vector2.ONE, POP_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	queue_redraw()


func set_combo(step: int) -> void:
	combo = step
	queue_redraw()


func combo_text() -> String:
	return "×%d" % combo if combo >= 2 else ""


func _accent() -> Color:
	match level:
		Danger.Level.WARNING:
			return Palette.WARNING
		Danger.Level.DANGER:
			return Palette.DANGER
	return Palette.TEXT


func _draw() -> void:
	var left := -TEXT_WIDTH / 2.0
	var number_color := Palette.DANGER if level == Danger.Level.DANGER else Palette.TEXT
	draw_string(InkTheme.LIGHT, Vector2(left, NUMBER_BASELINE), str(free), HORIZONTAL_ALIGNMENT_CENTER, TEXT_WIDTH, InkTheme.SIZE_COUNTER, number_color)
	draw_string(_label_font, Vector2(left, LABEL_BASELINE), "FREE SPACES", HORIZONTAL_ALIGNMENT_CENTER, TEXT_WIDTH, InkTheme.SIZE_LABEL, Palette.TEXT_DIM)
	var segment := minf(SEGMENT_MAX, (BAR_MAX_WIDTH + SEGMENT_GAP) / slot_count - SEGMENT_GAP)
	var total := slot_count * (segment + SEGMENT_GAP) - SEGMENT_GAP
	for i in slot_count:
		var color := _accent() if i < free else Palette.SOCKET
		draw_rect(Rect2(-total / 2.0 + i * (segment + SEGMENT_GAP), BAR_Y, segment, SEGMENT_HEIGHT), color)
	var text := combo_text()
	if text != "":
		draw_string(_label_font, Vector2(left, COMBO_BASELINE), text, HORIZONTAL_ALIGNMENT_CENTER, TEXT_WIDTH, InkTheme.SIZE_LABEL, Palette.TEXT_DIM)


const CALM_OPACITY := 0.38


static func opacity_for(p_level: Danger.Level) -> float:
	return CALM_OPACITY if p_level == Danger.Level.NORMAL else 1.0
