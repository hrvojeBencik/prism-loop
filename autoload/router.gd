extends CanvasLayer
## Switches between the level map and the game with a 200 ms fade. Autoload name: Router.

const MAP := "res://ui/level_map/level_map.tscn"
const LEVEL := "res://game/level.tscn"
const FADE_S := 0.2

## Index of the level the game scene should start (0 is level 1).
var level_index := 0
## Performs the scene swap; tests replace it.
var change_scene := func(scene: String) -> void: get_tree().change_scene_to_file(scene)

var _curtain: ColorRect
var _busy := false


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
	if _busy:
		return
	level_index = index
	_change(LEVEL)


## The level scene plays today's daily challenge when level_index is -1.
func go_to_daily() -> void:
	go_to_level(-1)


func go_to_map() -> void:
	if _busy:
		return
	_change(MAP)


func is_busy() -> bool:
	return _busy


func curtain_mouse_filter() -> Control.MouseFilter:
	return _curtain.mouse_filter


func _change(scene: String) -> void:
	_busy = true
	# The old scene stays frozen behind the curtain, and the curtain swallows taps.
	_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	get_tree().paused = true
	var out := create_tween()
	out.tween_property(_curtain, "modulate:a", 1.0, FADE_S / 2.0)
	await out.finished
	change_scene.call(scene)
	# The swap happens at the end of the frame; reset time only once the old scene is gone.
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().paused = false
	Engine.time_scale = 1.0
	var back := create_tween()
	back.tween_property(_curtain, "modulate:a", 0.0, FADE_S / 2.0)
	await back.finished
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
