class_name Banner
extends CanvasLayer
## One-line banner: slides down, holds, fades. 2500 ms in total. Never blocks input.

const TOTAL_S := 2.5
const FADE_S := 0.25
const SLIDE := 24.0

var _label: Label
var _tween: Tween


func _ready() -> void:
	layer = 4
	_label = InkTheme.caps_label("", Palette.TEXT)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.visible = false
	add_child(_label)


func show_text(text: String, y: float) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_label.text = text.to_upper()
	_label.size = Vector2(get_viewport().get_visible_rect().size.x, 80.0)
	_label.position = Vector2(0.0, y - SLIDE)
	_label.modulate.a = 0.0
	_label.visible = true
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_label, "position:y", y, FADE_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_label, "modulate:a", 1.0, FADE_S)
	_tween.chain().tween_interval(TOTAL_S - 2.0 * FADE_S)
	_tween.chain().tween_property(_label, "modulate:a", 0.0, FADE_S)
	_tween.chain().tween_callback(func() -> void: _label.visible = false)
