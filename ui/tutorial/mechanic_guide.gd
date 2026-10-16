class_name MechanicGuide
extends RefCounted
## After a mechanic's card: the first ball of that kind slows at the prism with a one-line hint.
## Timed levels have no special ball, so their hint shows at once for HINT_S.

signal hint_changed(text: String)
signal time_scale_requested(scale: float)

const APPROACH_SLOTS := 1.5
const SLOW_SCALE := 0.4
const HINT_S := 2.5
const UNLOCKED_HINT := "Open now: sort it next lap"

var active := false
var kind := ""
var watched_slot := -1

var _sim: GameSim
var _slowed := false
var _hint_left := -1.0


func start(sim: GameSim, p_kind: String) -> void:
	_sim = sim
	kind = p_kind
	active = true
	watched_slot = -1
	_slowed = false
	_hint_left = -1.0
	sim.item_sorted.connect(_on_item_done)
	sim.item_passed.connect(_on_item_done)
	sim.item_unlocked.connect(_on_item_unlocked)
	sim.item_revealed.connect(_on_item_revealed)
	if kind == "timed":
		_show_for(MechanicIntros.TEXTS[kind]["hint"])


func update(real_delta: float) -> void:
	if not active:
		return
	if _hint_left >= 0.0:
		_hint_left -= real_delta
		if _hint_left < 0.0:
			_finish()
		return
	if watched_slot >= 0 or (kind != "locked" and kind != "bomb"):
		return
	for slot in _sim.belt.slot_count:
		var item := _sim.belt.get_item(slot)
		if item == null or _sim.distance_to_prism(slot) > APPROACH_SLOTS:
			continue
		if (kind == "locked" and item.locked) or (kind == "bomb" and item.color == ItemState.TRASH):
			_watch(slot)
			return


## Stops the guide, e.g. when the level reloads.
func abort() -> void:
	if active:
		_finish()


func _watch(slot: int) -> void:
	watched_slot = slot
	_slowed = true
	time_scale_requested.emit(SLOW_SCALE)
	hint_changed.emit(MechanicIntros.TEXTS[kind]["hint"])


func _on_item_revealed(slot: int, _item: ItemState) -> void:
	if active and kind == "mystery" and watched_slot < 0:
		_watch(slot)


func _on_item_unlocked(slot: int, _item: ItemState) -> void:
	if active and kind == "locked" and slot == watched_slot:
		_normal_speed()
		_show_for(UNLOCKED_HINT)


func _on_item_done(slot: int, _item: ItemState) -> void:
	if active and slot == watched_slot and _hint_left < 0.0:
		_finish()


func _show_for(text: String) -> void:
	_hint_left = HINT_S
	hint_changed.emit(text)


func _normal_speed() -> void:
	if _slowed:
		_slowed = false
		time_scale_requested.emit(1.0)


func _finish() -> void:
	active = false
	watched_slot = -1
	_hint_left = -1.0
	_normal_speed()
	hint_changed.emit("")
	for pair in [[_sim.item_sorted, _on_item_done], [_sim.item_passed, _on_item_done],
			[_sim.item_unlocked, _on_item_unlocked], [_sim.item_revealed, _on_item_revealed]]:
		var sig: Signal = pair[0]
		if sig.is_connected(pair[1]):
			sig.disconnect(pair[1])
