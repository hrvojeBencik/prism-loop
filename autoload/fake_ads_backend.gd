class_name FakeAdsBackend
extends RefCounted
## Stands in for AdMob in the editor, tests and builds without the plugin. Logs every call.

var fail_rewarded := false
## A visible stand-in so a tester sees where ads appear. Off in unit tests and autoplay.
var visible_curtain := false
var calls: Array[String] = []


func privacy_options_required() -> bool:
	return false


func show_privacy_options() -> void:
	calls.append("privacy")


func show_interstitial(done: Callable) -> void:
	calls.append("interstitial")
	print("ads: interstitial (fake)")
	if visible_curtain:
		_curtain(func() -> void: done.call())
	else:
		done.call_deferred()


func show_rewarded(done: Callable) -> void:
	calls.append("rewarded")
	print("ads: rewarded (fake) %s" % ("failed" if fail_rewarded else "watched"))
	if visible_curtain:
		_curtain(func() -> void: done.call(not fail_rewarded))
	else:
		done.call_deferred(not fail_rewarded)


func _curtain(then: Callable) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var layer := CanvasLayer.new()
	layer.layer = 200
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var rect := ColorRect.new()
	rect.color = Color.BLACK
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	var label := InkTheme.title("Test ad")
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rect.add_child(label)
	tree.root.add_child(layer)
	await tree.create_timer(1.0, true, false, true).timeout
	layer.queue_free()
	then.call()
