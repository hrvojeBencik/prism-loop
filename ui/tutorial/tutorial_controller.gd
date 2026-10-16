class_name TutorialController
extends RefCounted
## The level 1 tutorial from docs/02-spec.md. Each step ends on the player's action.
## Steps: 0 idle, 1 tap, 2 match, 3 bins, 4 belt.

signal step_changed(step: int)
signal time_scale_requested(scale: float)
signal finished

const APPROACH_SLOTS := 1.5
const SLOW_SCALE := 0.4
const HINT_S := 2.0

var step := 0
var watched_slot := -1
var active := false

var _sim: GameSim
var _sorts_landed := 0
var _hint_left := 0.0


func start(sim: GameSim) -> void:
	_sim = sim
	active = true
	_sorts_landed = 0
	watched_slot = -1
	sim.hold = true
	sim.prism_rotated.connect(_on_prism_rotated)
	sim.item_sorted.connect(_on_item_sorted)
	sim.item_passed.connect(_on_item_passed)
	_set_step(1)


func update(real_delta: float) -> void:
	if not active:
		return
	if step == 0 and _sorts_landed == 0 and watched_slot < 0:
		var slot := _sim.next_item_slot()
		if slot >= 0 and _sim.distance_to_prism(slot) <= APPROACH_SLOTS:
			watched_slot = slot
			_set_step(2)
			time_scale_requested.emit(SLOW_SCALE)
	elif step == 3 or step == 4:
		_hint_left -= real_delta
		if _hint_left <= 0.0:
			if step == 4:
				finish_now()
			else:
				_set_step(0)


func on_sort_landed() -> void:
	if not active:
		return
	_sorts_landed += 1
	if _sorts_landed == 1:
		_hint_left = HINT_S
		_set_step(3)
	elif _sorts_landed == 3:
		_hint_left = HINT_S
		_set_step(4)


## Completes the tutorial at once, e.g. when level 1 is won before step 4 ends.
func finish_now() -> void:
	if not active:
		return
	abort()
	finished.emit()


## Stops the tutorial without completing it, e.g. when the level reloads.
func abort() -> void:
	if not active:
		return
	active = false
	_sim.hold = false
	time_scale_requested.emit(1.0)
	_set_step(0)


func _on_prism_rotated(_index: int) -> void:
	if active and step == 1:
		_sim.hold = false
		_set_step(0)


func _on_item_sorted(slot: int, _item: ItemState) -> void:
	if active and step == 2 and slot == watched_slot:
		time_scale_requested.emit(1.0)
		_set_step(0)


func _on_item_passed(slot: int, _item: ItemState) -> void:
	if active and step == 2 and slot == watched_slot:
		watched_slot = -1
		time_scale_requested.emit(1.0)
		_set_step(0)


func _set_step(value: int) -> void:
	step = value
	step_changed.emit(value)
