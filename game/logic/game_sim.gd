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
signal item_removed(slot: int)
signal near_miss
signal speed_step(step: int)
signal item_unlocked(slot: int, item: ItemState)
signal item_revealed(slot: int, item: ItemState)

enum State { PLAYING, WON, LOST }

const MAX_STEP := 0.1
const MAX_COMBO_STEP := 8
const CONTINUE_CLEARS := 3
const NEAR_MISS_FREE := 1
## The brake changes by at most this much per second, so the belt never jerks.
const BRAKE_RATE := 0.4
const NEAR_MISS_COOLDOWN := 2.0
const SPEED_STEPS := [1.1, 1.2, 1.3, 1.4]
const MYSTERY_REVEAL_SHARE := 0.25
## Taps are ignored this long after a bin fills, while its exit leaves the ring (decision 026).
const FILL_TAP_GUARD_S := 0.2

var data: LevelData
var belt: BeltModel
var prism: PrismModel
var feeder: FeederModel
var state := State.PLAYING
var bin_counts := {}
var peak_pressure := 0.0
## Balls that reached the prism and went past it. Locked first passes and debris do not count.
var misses := 0
var combo := 0
var prism_point: float
## Pressure ramp: belt speed multiple, raised by every correct sort.
var speed_multiplier := 1.0
## Stats for the result screens.
var elapsed := 0.0
var best_combo := 0
var sorted_count := 0
var min_free: int
var continue_used := false
## True freezes the belt, the feeder and the clock (tutorial step 1). Taps still rotate.
var hold := false
## Direction of the last prism turn: 1 clockwise, -1 counter-clockwise.
var last_turn := 1
## Current danger brake, eased toward Danger.brake() for the free slots.
var brake := 1.0

var _last_near_miss := -INF
var _last_fill := -INF
var _speed_steps_passed := 0

var _feeder_point: float
var _last_pressure := -1.0


func _init(p_data: LevelData) -> void:
	data = p_data
	belt = BeltModel.new(data.slot_count)
	var exits: Array[int] = data.colors.duplicate()
	if data.bomb_count > 0:
		exits.append(ItemState.TRASH)
	prism = PrismModel.new(exits)
	feeder = FeederModel.new(data.colors, data.bin_target, data.feed_interval, data.sequence, data.rng_seed,
		data.locked_share, data.mystery_share, data.bomb_count)
	prism_point = data.prisms[0].position
	_feeder_point = data.feeder_position
	min_free = data.slot_count
	assert(not is_equal_approx(prism_point, _feeder_point), "Prism and feeder must differ")
	for color in data.colors:
		bin_counts[color] = 0


func tap(direction := 1) -> void:
	if state != State.PLAYING or elapsed - _last_fill < FILL_TAP_GUARD_S:
		return
	last_turn = direction
	prism.rotate(direction)
	prism_rotated.emit(prism.active_index)


func combo_step() -> int:
	return mini(combo, MAX_COMBO_STEP)


func free_slots() -> int:
	return belt.slot_count - belt.occupied_count()


func total_items() -> int:
	return data.colors.size() * data.bin_target


func current_belt_speed() -> float:
	return data.belt_speed * speed_multiplier * brake


func current_feed_interval() -> float:
	return data.feed_interval / speed_multiplier


## Slot of the item that reaches the prism next, or -1 on an empty belt.
func next_item_slot() -> int:
	var best_slot := -1
	var best_distance := INF
	for slot in belt.slot_count:
		if belt.get_item(slot) == null:
			continue
		var distance := distance_to_prism(slot)
		if distance < best_distance:
			best_distance = distance
			best_slot = slot
	return best_slot


## Slots left before `slot` reaches the prism. An item sitting on the prism was
## already decided, so it is a full lap away.
func distance_to_prism(slot: int) -> float:
	var distance := fposmod(prism_point - belt.slot_position(slot), belt.slot_count)
	return distance if distance > 0.0 else float(belt.slot_count)


func step(delta: float) -> void:
	if state != State.PLAYING or hold:
		return
	var dt := minf(delta, MAX_STEP)
	elapsed += dt
	brake = move_toward(brake, Danger.brake(free_slots(), belt.slot_count), BRAKE_RATE * dt)
	feeder.tick(dt)
	var from := belt.offset
	var to := from + current_belt_speed() * dt
	belt.offset = to
	_reveal_mysteries()
	# Prism first: a sort frees its slot before the feeder can fill the belt.
	for slot in belt.crossings(from, to, prism_point):
		_on_slot_at_prism(slot)
		if state != State.PLAYING:
			return
	for slot in belt.crossings(from, to, _feeder_point):
		_on_slot_at_feeder(slot)
		if state != State.PLAYING:
			return
	_check_timed_bins()
	if state != State.PLAYING:
		return
	if belt.offset >= data.slot_count:
		belt.offset -= data.slot_count


## Stars from misses (decision 025): at most 1 miss is 3 stars, up to a quarter of the balls is 2.
static func stars_for_misses(miss_count: int, items: int) -> int:
	if miss_count <= 1:
		return 3
	if miss_count <= items / 4:
		return 2
	return 1


func _on_slot_at_prism(slot: int) -> void:
	var item := belt.get_item(slot)
	if item == null or item.color == ItemState.DEBRIS:
		return
	if item.locked:
		# The forced first pass breaks the chain and is not the player's miss (decision 019).
		item.locked = false
		item.laps += 1
		item_unlocked.emit(slot, item)
		return
	if not prism.accepts(item):
		if combo > 0:
			combo = 0
			combo_changed.emit(0)
		item.laps += 1
		misses += 1
		item_passed.emit(slot, item)
		if free_slots() <= NEAR_MISS_FREE and elapsed - _last_near_miss >= NEAR_MISS_COOLDOWN:
			_last_near_miss = elapsed
			near_miss.emit()
		if item.color == ItemState.TRASH and item.debris == null:
			_drop_debris(slot, item)
		return
	belt.clear_slot(slot)
	combo += 1
	best_combo = maxi(best_combo, combo)
	if item.color == ItemState.TRASH:
		item_sorted.emit(slot, item)
		combo_changed.emit(combo)
		_clear_debris(item)
		_update_pressure()
		return
	sorted_count += 1
	bin_counts[item.color] += 1
	_apply_ramp()
	item_sorted.emit(slot, item)
	combo_changed.emit(combo)
	_update_pressure()
	if bin_counts[item.color] >= data.bin_target:
		var active_before := prism.active_index
		prism.mark_full(item.color)
		_last_fill = elapsed
		_turn_to_next_ball()
		bin_filled.emit(item.color)
		if prism.active_index != active_before:
			prism_rotated.emit(prism.active_index)
		if _all_bins_full():
			state = State.WON
			level_won.emit(stars_for_misses(misses, total_items()))


## After a bin fills, the prism turns to the next ball's colour, so no tap is needed (decision 026).
## Without a ball the player can act on, mark_full's clockwise hand-over stands.
func _turn_to_next_ball() -> void:
	last_turn = 1
	var slot := next_actionable_slot()
	if slot < 0:
		return
	var color := belt.get_item(slot).color
	var steps := prism.steps_to(color)
	if prism.select(color) and steps != 0:
		last_turn = signi(steps)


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


func _apply_ramp() -> void:
	speed_multiplier = minf(speed_multiplier * data.ramp_per_sort, data.ramp_max)
	feeder.interval = current_feed_interval()
	while _speed_steps_passed < SPEED_STEPS.size():
		var threshold: float = SPEED_STEPS[_speed_steps_passed]
		if speed_multiplier < threshold - 0.000001:
			break
		_speed_steps_passed += 1
		speed_step.emit(_speed_steps_passed)


func _update_pressure() -> void:
	var value := belt.pressure()
	peak_pressure = maxf(peak_pressure, value)
	min_free = mini(min_free, free_slots())
	if not is_equal_approx(value, _last_pressure):
		_last_pressure = value
		belt_pressure_changed.emit(value)


func _all_bins_full() -> bool:
	for color in bin_counts:
		if bin_counts[color] < data.bin_target:
			return false
	return true


## Clears the items nearest the feeder and resumes play. Once per attempt, only after a loss.
## Cleared items go back to the feeder queue: the bins still need them to fill.
func continue_after_loss() -> bool:
	if state != State.LOST or continue_used:
		return false
	continue_used = true
	var slots: Array[int] = []
	for slot in belt.slot_count:
		if belt.get_item(slot) != null:
			slots.append(slot)
	slots.sort_custom(func(a: int, b: int) -> bool:
		return _distance_to_feeder(a) < _distance_to_feeder(b))
	for i in mini(CONTINUE_CLEARS, slots.size()):
		var cleared := belt.get_item(slots[i])
		if cleared.color != ItemState.DEBRIS:
			feeder.give_back(cleared)
		belt.clear_slot(slots[i])
		item_removed.emit(slots[i])
	state = State.PLAYING
	_update_pressure()
	return true


func _distance_to_feeder(slot: int) -> float:
	var d := fposmod(belt.slot_position(slot) - _feeder_point, belt.slot_count)
	return minf(d, belt.slot_count - d)


## Slot of the next item a player can act on: not locked, not hidden, not debris. -1 when none.
func next_actionable_slot() -> int:
	var best_slot := -1
	var best_distance := INF
	for slot in belt.slot_count:
		var item := belt.get_item(slot)
		if item == null or item.locked or not item.revealed or item.color == ItemState.DEBRIS:
			continue
		var distance := distance_to_prism(slot)
		if distance < best_distance:
			best_distance = distance
			best_slot = slot
	return best_slot


## Seconds before a timed bin closes, or -1 when the bin is not timed or already full.
func time_left(color: int) -> float:
	if not data.timed_bins.has(color) or bin_counts[color] >= data.bin_target:
		return -1.0
	var seconds: float = data.timed_bins[color]
	return maxf(seconds - elapsed, 0.0)


func _reveal_mysteries() -> void:
	var threshold := belt.slot_count * MYSTERY_REVEAL_SHARE
	for slot in belt.slot_count:
		var item := belt.get_item(slot)
		if item != null and item.mystery and not item.revealed and distance_to_prism(slot) <= threshold:
			item.revealed = true
			item_revealed.emit(slot, item)


func _check_timed_bins() -> void:
	for key in data.timed_bins:
		var color: int = key
		var seconds: float = data.timed_bins[key]
		if bin_counts.has(color) and bin_counts[color] < data.bin_target and elapsed >= seconds:
			state = State.LOST
			level_lost.emit(&"timed_bin")
			return


## A passing bomb leaves debris in the empty slot directly behind it (decision 019).
func _drop_debris(slot: int, bomb: ItemState) -> void:
	var behind := posmod(slot - 1, belt.slot_count)
	if belt.get_item(behind) != null:
		return
	var shard := ItemState.new(ItemState.DEBRIS)
	belt.set_item(behind, shard)
	bomb.debris = shard
	item_inserted.emit(behind, shard)
	_update_pressure()
	if belt.is_full():
		state = State.LOST
		level_lost.emit(&"belt_full")


func _clear_debris(bomb: ItemState) -> void:
	if bomb.debris == null:
		return
	for slot in belt.slot_count:
		if belt.get_item(slot) == bomb.debris:
			belt.clear_slot(slot)
			item_removed.emit(slot)
			break
	bomb.debris = null
