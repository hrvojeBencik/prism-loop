extends Node
## Every Button in the game gets the same press feel: a quick squeeze, the click and a light tap
## of haptics. Hooks buttons as they enter the tree, so screens need no extra code.
## Autoload name: ButtonFeel.

const SQUEEZE := 0.96
const SQUEEZE_S := 0.08


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button == null or button.has_meta(&"feel"):
		return
	button.set_meta(&"feel", true)
	# Sound and haptics confirm a real press, so a map scroll that starts on a node stays silent.
	button.pressed.connect(_confirm.bind(button))
	if button is LevelNode:
		return
	button.button_down.connect(_press.bind(button))
	button.button_up.connect(_release.bind(button))
	button.visibility_changed.connect(_release.bind(button))


func _confirm(_button: BaseButton) -> void:
	Audio.play_click()
	Haptics.play(&"tap")


func _press(button: BaseButton) -> void:
	if button.disabled:
		return
	button.pivot_offset = button.size / 2.0
	button.create_tween().tween_property(button, "scale", Vector2.ONE * SQUEEZE, SQUEEZE_S)


func _release(button: BaseButton) -> void:
	if is_instance_valid(button):
		button.create_tween().tween_property(button, "scale", Vector2.ONE, SQUEEZE_S)
