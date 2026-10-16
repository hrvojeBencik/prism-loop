extends CanvasLayer
## Switches between the level map and the game with a 200 ms fade. Autoload name: Router.

const MAP := "res://ui/level_map/level_map.tscn"
const LEVEL := "res://game/level.tscn"
const FADE_S := 0.2

## Index of the level the game scene should start (0 is level 1).
var level_index := 0

var _curtain: ColorRect


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_curtain = ColorRect.new()
	_curtain.color = Palette.BACKGROUND
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.modulate.a = 0.0
	add_child(_curtain)


func go_to_level(index: int) -> void:
	level_index = index
	_change(LEVEL)


func go_to_map() -> void:
	_change(MAP)


func _change(scene: String) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	var out := create_tween()
	out.tween_property(_curtain, "modulate:a", 1.0, FADE_S / 2.0)
	await out.finished
	get_tree().change_scene_to_file(scene)
	var back := create_tween()
	back.tween_property(_curtain, "modulate:a", 0.0, FADE_S / 2.0)
