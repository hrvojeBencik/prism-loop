class_name ComboPop
extends Node2D
## "×n" that pops above the prism in the sorted colour: rises 40 px, scales 0.6 → 1.0, fades. 600 ms.

const RISE := 40.0
const SHOW_S := 0.6
const SIZE := 64
const WIDTH := 400.0

var _text := ""
var _color := 0
var _tween: Tween


func pop(text: String, color: int, at: Vector2) -> void:
	_text = text
	_color = color
	position = at
	scale = Vector2(0.6, 0.6)
	modulate.a = 1.0
	visible = true
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "position:y", at.y - RISE, SHOW_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE, SHOW_S * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 0.0, SHOW_S * 0.5).set_delay(SHOW_S * 0.5)
	_tween.chain().tween_callback(func() -> void: visible = false)
	queue_redraw()


func _draw() -> void:
	draw_string(InkTheme.LIGHT, Vector2(-WIDTH / 2.0, 0.0), _text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, SIZE, Palette.glow(_color, 1.3))
