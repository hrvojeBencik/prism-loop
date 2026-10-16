class_name TutorialOverlay
extends CanvasLayer
## Spotlight, one line of text, tap ripple, arrow and step dots. Never blocks input.

## 0.94 in linear light reads as about 72% dim on screen (HDR 2D blends linearly).
const DIM := 0.94
## Step dots sit just under the instruction text, clear of the bins.
const DOTS_BELOW_TEXT := 250.0
const FADE_S := 0.25
const TEXT_SIZE := 80
const RIPPLE_S := 0.9
const DOT_RADIUS := 10.0
const DOT_GAP := 40.0
const TEXTS := {
	1: "Tap left or right\nto turn the prism",
	2: "Match the bottom colour\nto the ball",
	3: "Fill every bin to win",
	4: "Don't let the belt fill up",
}

var _root: Control
var _dim: ColorRect
var _material: ShaderMaterial
var _text: Label
var _marks: Node2D
var _step := 0
var _ripples: Array[Vector2] = []
var _arrow_from := Vector2.ZERO
var _arrow_to := Vector2.ZERO


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = ShaderMaterial.new()
	_material.shader = preload("res://ui/tutorial/spotlight.gdshader")
	_dim.material = _material
	_root.add_child(_dim)
	_marks = Node2D.new()
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	_text = Label.new()
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.add_theme_font_override("font", InkTheme.LIGHT)
	_text.add_theme_font_size_override("font_size", TEXT_SIZE)
	_text.add_theme_color_override("font_color", Palette.TEXT)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_text)
	visible = false


func show_step(step: int) -> void:
	_step = step
	visible = step != 0
	if step == 0:
		return
	var text: String = TEXTS[step]
	_text.text = text
	_material.set_shader_parameter("dim", DIM if step <= 2 else 0.0)
	_material.set_shader_parameter("rect_size", _dim.size)
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, FADE_S)


func set_spotlight(center: Vector2, radius: float) -> void:
	_material.set_shader_parameter("center", center)
	_material.set_shader_parameter("radius", radius)
	_material.set_shader_parameter("rect_size", _dim.size)


func set_text_y(y: float) -> void:
	_text.position = Vector2(0.0, y)
	_text.size = Vector2(_root.size.x, 240.0)


func set_arrow(from: Vector2, to: Vector2) -> void:
	_arrow_from = from
	_arrow_to = to


func set_ripples(points: Array[Vector2]) -> void:
	_ripples = points


func _process(_delta: float) -> void:
	if visible:
		_marks.queue_redraw()


func _draw_marks() -> void:
	if _step == 1:
		var phase := fmod(Time.get_ticks_msec() / 1000.0 / RIPPLE_S, 1.0)
		for at in _ripples:
			for k in 3:
				var t := fmod(phase + k / 3.0, 1.0)
				_marks.draw_arc(at, 40.0 + 100.0 * t, 0.0, TAU, 48, Color(Palette.TEXT, 0.9 * (1.0 - t)), InkTheme.LINE, true)
	if _step == 3 or _step == 4:
		_marks.draw_line(_arrow_from, _arrow_to, Palette.TEXT, InkTheme.LINE, true)
		var direction := (_arrow_to - _arrow_from).normalized()
		var side := Vector2(-direction.y, direction.x)
		_marks.draw_colored_polygon(PackedVector2Array([
			_arrow_to,
			_arrow_to - direction * 36.0 + side * 18.0,
			_arrow_to - direction * 36.0 - side * 18.0,
		]), Palette.TEXT)
	var size := _root.size
	var left := size.x / 2.0 - DOT_GAP * 1.5
	for i in 4:
		var color := Palette.TEXT if i + 1 == _step else Palette.LINE
		_marks.draw_circle(Vector2(left + i * DOT_GAP, _text.position.y + DOTS_BELOW_TEXT), DOT_RADIUS, color)
