class_name GameSim
extends RefCounted
## The rules of one level. Views listen to these signals. Nothing here draws, plays sound or vibrates.

signal item_inserted(slot: int, item: ItemState)
signal item_sorted(slot: int, item: ItemState)
signal item_passed(slot: int, item: ItemState)
signal bin_filled(color: int)
signal prism_rotated(active_index: int)
signal combo_changed(step: int)
signal belt_pressure_changed(value: float)
signal level_won(stars: int)
signal level_lost(reason: StringName)

enum State { PLAYING, WON, LOST }

const MAX_STEP := 0.1
const MAX_COMBO_STEP := 8

var data: LevelData
var belt: BeltModel
var prism: PrismModel
var feeder: FeederModel
var state := State.PLAYING
var bin_counts := {}
var peak_pressure := 0.0
var combo := 0
var prism_point: float

var _feeder_point: float
var _last_pressure := -1.0


func _init(p_data: LevelData) -> void:
	data = p_data
	belt = BeltModel.new(data.slot_count)
	prism = PrismModel.new(data.colors)
	feeder = FeederModel.new(data.colors, data.bin_target, data.feed_interval, data.sequence, data.rng_seed)
	prism_point = data.prisms[0].position
	_feeder_point = data.feeder_position
	assert(not is_equal_approx(prism_point, _feeder_point), "Prism and feeder must differ")
	for color in data.colors:
		bin_counts[color] = 0


func tap() -> void:
	if state != State.PLAYING:
		return
	prism.rotate()
	prism_rotated.emit(prism.active_index)


func combo_step() -> int:
	return mini(combo, MAX_COMBO_STEP)


func step(delta: float) -> void:
	if state != State.PLAYING:
		return
	var dt := minf(delta, MAX_STEP)
	feeder.tick(dt)
	var from := belt.offset
	var to := from + data.belt_speed * dt
	belt.offset = to
	# Prism first: a sort frees its slot before the feeder can fill the belt.
	for slot in belt.crossings(from, to, prism_point):
		_on_slot_at_prism(slot)
		if state != State.PLAYING:
			return
	for slot in belt.crossings(from, to, _feeder_point):
		_on_slot_at_feeder(slot)
		if state != State.PLAYING:
			return
	if belt.offset >= data.slot_count:
		belt.offset -= data.slot_count


static func stars_for_peak(peak: float) -> int:
	if peak < 0.5:
		return 3
	if peak < 0.8:
		return 2
	return 1


func _on_slot_at_prism(slot: int) -> void:
	var item := belt.get_item(slot)
	if item == null:
		return
	if not prism.accepts(item):
		if combo > 0:
			combo = 0
			combo_changed.emit(0)
		item_passed.emit(slot, item)
		return
	belt.clear_slot(slot)
	combo += 1
	bin_counts[item.color] += 1
	item_sorted.emit(slot, item)
	combo_changed.emit(combo)
	_update_pressure()
	if bin_counts[item.color] >= data.bin_target:
		prism.mark_full(item.color)
		bin_filled.emit(item.color)
		if _all_bins_full():
			state = State.WON
			level_won.emit(stars_for_peak(peak_pressure))


func _on_slot_at_feeder(slot: int) -> void:
	if belt.get_item(slot) != null or not feeder.is_ready():
		return
	var item := feeder.take()
	belt.set_item(slot, item)
	item_inserted.emit(slot, item)
	_update_pressure()
	if belt.is_full():
		state = State.LOST
		level_lost.emit(&"belt_full")


func _update_pressure() -> void:
	var value := belt.pressure()
	peak_pressure = maxf(peak_pressure, value)
	if not is_equal_approx(value, _last_pressure):
		_last_pressure = value
		belt_pressure_changed.emit(value)


func _all_bins_full() -> bool:
	for color in bin_counts:
		if bin_counts[color] < data.bin_target:
			return false
	return true
