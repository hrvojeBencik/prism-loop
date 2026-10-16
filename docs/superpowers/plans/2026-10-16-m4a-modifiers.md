# Prism Loop M4a: Modifiers Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the four modifiers from the spec (locked, bomb with trash exit and debris, mystery, timed bins) to the rules, views, bots and result screens.

**Architecture:** `ItemState` gains flags and two special colours (`TRASH`, `DEBRIS`); `FeederModel` builds `ItemState` objects with seeded modifiers; `GameSim` applies the rules from decision 019 and emits `item_unlocked` and `item_revealed`. Views and bots read the flags. A sampler level (`--sampler`) shows every modifier for visual checks.

**Tech Stack:** Godot 4.7.2, typed GDScript, gdUnit4.

**Spec:** `docs/02-spec.md` (Modifiers, Level progression), decisions 018 and 019.

## Global Constraints

- Static types; values from untyped Arrays or Dictionaries get explicit types.
- Locked: first arrival at the prism passes, breaks the chain, keeps the combo, emits no `item_passed` and no near miss.
- Bomb: colour `ItemState.TRASH` (-1); sorts only into the trash exit; a passing bomb drops debris into the empty slot directly behind it (`slot - 1`); sorting the bomb removes its debris. Bomb sorts count for the combo, not for bins, the goal bar, the ramp or the light drawing.
- Debris: colour `ItemState.DEBRIS` (-2); occupies its slot; is silent at the prism.
- Mystery: revealed when `distance_to_prism <= slot_count * 0.25`; reveal flip 200 ms.
- Timed bin: when `elapsed >= seconds` and the bin is not full, the level is lost with reason `&"timed_bin"`; no continue for that reason.
- Haptics: bomb `[[40, 0.8, 0]]`, unlock `[[10, 0.5, 0]]`.
- Commit messages end with a blank line, `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01E2cTXfT7F3c24vWvXw19U8`.
- `tools/run_tests.sh` ends with `exit=0` before each commit.

## Review Focus

1. A continue clears a bomb's debris or the bomb itself: sorting the bomb later must not remove an unrelated item. Test: `test_bomb_sort_only_removes_its_own_debris` in Task 1.
2. A mystery item is given back to the feeder by a continue after it was revealed: it must re-enter hidden. Test: `test_given_back_mystery_is_hidden_again` in Task 1.
3. Debris fills the last free slot: the level must be lost, not left in a full-but-playing state. Test: `test_debris_filling_the_belt_loses` in Task 1.
4. A timed-bin loss must not offer "Clear 3 spaces". Handled in Task 3 wiring; reviewer checks `_on_level_lost`.
5. Bots must never react to a locked item, an unrevealed mystery item or debris. Test: `test_next_actionable_skips_locked_hidden_and_debris` in Task 1.

---

### Task 1: Rules

**Files:**
- Replace: `game/logic/item_state.gd`, `game/logic/feeder_model.gd`, `game/logic/game_sim.gd`
- Modify: `data/level_data.gd`, `tools/autoplay_bot.gd`, `tools/human_bot.gd`
- Test: `tests/logic/test_modifiers.gd`, `tests/logic/test_feeder_model.gd` (append)

**Interfaces:**
- Produces:
  - `ItemState.TRASH := -1`, `ItemState.DEBRIS := -2`; fields `locked`, `mystery`, `revealed`, `debris: ItemState`; `ItemState.new(color, locked := false, mystery := false)`.
  - `FeederModel.new(colors, per_color, interval, sequence, rng_seed, locked_share := 0.0, mystery_share := 0.0, bomb_count := 0)`; `take() -> ItemState`; `give_back(item: ItemState)`.
  - `LevelData.locked_share: float`, `mystery_share: float`, `bomb_count: int`, `timed_bins: Dictionary`.
  - `GameSim` signals `item_unlocked(slot, item)`, `item_revealed(slot, item)`; `next_actionable_slot() -> int`; `time_left(color: int) -> float` (-1 when not timed or full); `MYSTERY_REVEAL_SHARE := 0.25`.

- [ ] **Step 1: Write the failing tests**

`tests/logic/test_modifiers.gd`:

```gdscript
extends GdUnitTestSuite


func _sim(colors: Array[int], bombs := 0, timed := {}) -> GameSim:
	var data := TestLevels.make(colors, 8, 6, [0], 100.0)
	data.bomb_count = bombs
	data.timed_bins = timed
	var sim := GameSim.new(data)
	while sim.feeder.remaining() > 0:
		sim.feeder.take()
	return sim


func test_locked_item_passes_once_and_keeps_the_combo() -> void:
	var sim := _sim([0, 1])
	var item := ItemState.new(0, true)
	sim.belt.set_item(3, item)
	sim.combo = 3
	var unlocked := [0]
	var passed := [0]
	sim.item_unlocked.connect(func(_s: int, _i: ItemState) -> void: unlocked[0] += 1)
	sim.item_passed.connect(func(_s: int, _i: ItemState) -> void: passed[0] += 1)
	TestLevels.run(sim, 5.0)
	assert_int(unlocked[0]).is_equal(1)
	assert_int(passed[0]).is_equal(0)
	assert_bool(item.locked).is_false()
	assert_int(sim.combo).is_equal(3)
	assert_object(sim.belt.get_item(3)).is_same(item)
	TestLevels.run(sim, 8.0)
	assert_object(sim.belt.get_item(3)).is_null()
	assert_int(sim.bin_counts[0]).is_equal(1)


func test_mystery_reveals_at_a_quarter_of_the_belt() -> void:
	var sim := _sim([0, 1])
	var item := ItemState.new(1, false, true)
	sim.belt.set_item(3, item)
	var revealed := [0]
	sim.item_revealed.connect(func(_s: int, _i: ItemState) -> void: revealed[0] += 1)
	TestLevels.run(sim, 2.9375)
	assert_bool(item.revealed).is_false()
	TestLevels.run(sim, 0.0625)
	assert_bool(item.revealed).is_true()
	assert_int(revealed[0]).is_equal(1)


func test_bomb_level_adds_a_trash_exit() -> void:
	var sim := _sim([0, 1], 1)
	assert_array(sim.prism.exits).contains_exactly([0, 1, ItemState.TRASH])


func test_passing_bomb_drops_debris_and_sorting_it_clears_the_debris() -> void:
	var sim := _sim([0, 1], 1)
	var bomb := ItemState.new(ItemState.TRASH)
	sim.belt.set_item(3, bomb)
	var removed: Array[int] = []
	sim.item_removed.connect(func(s: int) -> void: removed.append(s))
	TestLevels.run(sim, 5.0)
	var debris := sim.belt.get_item(2)
	assert_object(debris).is_not_null()
	assert_int(debris.color).is_equal(ItemState.DEBRIS)
	sim.tap(-1)
	assert_int(sim.prism.active_color()).is_equal(ItemState.TRASH)
	TestLevels.run(sim, 8.0)
	assert_object(sim.belt.get_item(3)).is_null()
	assert_object(sim.belt.get_item(2)).is_null()
	assert_array(removed).contains_exactly([2])
	assert_int(sim.combo).is_equal(1)
	assert_int(sim.sorted_count).is_equal(0)


func test_debris_is_silent_at_the_prism() -> void:
	var sim := _sim([0, 1], 1)
	sim.belt.set_item(3, ItemState.new(ItemState.DEBRIS))
	sim.combo = 2
	var passed := [0]
	sim.item_passed.connect(func(_s: int, _i: ItemState) -> void: passed[0] += 1)
	TestLevels.run(sim, 5.0)
	assert_int(passed[0]).is_equal(0)
	assert_int(sim.combo).is_equal(2)


func test_bomb_sort_only_removes_its_own_debris() -> void:
	var sim := _sim([0, 1], 1)
	var bomb := ItemState.new(ItemState.TRASH)
	sim.belt.set_item(3, bomb)
	TestLevels.run(sim, 5.0)
	# A continue cleared the debris; an ordinary item now sits in that slot.
	sim.belt.clear_slot(2)
	var other := ItemState.new(1)
	sim.belt.set_item(2, other)
	sim.tap(-1)
	TestLevels.run(sim, 8.0)
	assert_object(sim.belt.get_item(2)).is_same(other)


func test_debris_filling_the_belt_loses() -> void:
	var data := TestLevels.make([0, 1], 4, 6, [0], 100.0, 1.0, 0.0, 2.0)
	data.bomb_count = 1
	var sim := GameSim.new(data)
	while sim.feeder.remaining() > 0:
		sim.feeder.take()
	sim.belt.offset = 0.95
	sim.belt.set_item(3, ItemState.new(ItemState.TRASH))
	sim.belt.set_item(0, ItemState.new(1))
	sim.belt.set_item(1, ItemState.new(1))
	var lost: Array[StringName] = []
	sim.level_lost.connect(func(r: StringName) -> void: lost.append(r))
	sim.step(0.0625)
	assert_array(lost).contains_exactly([&"belt_full"])


func test_timed_bin_loses_when_time_runs_out() -> void:
	var sim := _sim([0, 1], 0, {1: 3.0})
	var lost: Array[StringName] = []
	sim.level_lost.connect(func(r: StringName) -> void: lost.append(r))
	TestLevels.run(sim, 1.0)
	assert_float(sim.time_left(1)).is_equal_approx(2.0, 0.001)
	assert_float(sim.time_left(0)).is_equal(-1.0)
	TestLevels.run(sim, 2.0625)
	assert_array(lost).contains_exactly([&"timed_bin"])


func test_full_timed_bin_never_loses() -> void:
	var sim := _sim([0, 1], 0, {1: 1.0})
	sim.bin_counts[1] = 6
	TestLevels.run(sim, 2.0)
	assert_float(sim.time_left(1)).is_equal(-1.0)
	assert_int(sim.state).is_equal(GameSim.State.PLAYING)


func test_next_actionable_skips_locked_hidden_and_debris() -> void:
	var sim := _sim([0, 1])
	sim.belt.set_item(7, ItemState.new(0, true))
	sim.belt.set_item(6, ItemState.new(1, false, true))
	sim.belt.set_item(5, ItemState.new(ItemState.DEBRIS))
	sim.belt.set_item(2, ItemState.new(1))
	assert_int(sim.next_actionable_slot()).is_equal(2)
```

Append to `tests/logic/test_feeder_model.gd`:

```gdscript
func test_modifier_shares_and_bombs() -> void:
	var feeder := FeederModel.new([0, 1, 2], 4, 0.0, [], 7, 1.0, 0.0, 2)
	var bombs := 0
	var position := 0
	while feeder.remaining() > 0:
		var item := feeder.take()
		if item.color == ItemState.TRASH:
			bombs += 1
			assert_int(position).is_greater_equal(3)
		else:
			assert_bool(item.locked).is_true()
		position += 1
	assert_int(bombs).is_equal(2)


func test_mystery_items_start_hidden() -> void:
	var feeder := FeederModel.new([0, 1], 3, 0.0, [], 7, 0.0, 1.0, 0)
	var item := feeder.take()
	assert_bool(item.mystery).is_true()
	assert_bool(item.revealed).is_false()


func test_given_back_mystery_is_hidden_again() -> void:
	var feeder := FeederModel.new([0], 1, 0.0, [], 7, 0.0, 1.0, 0)
	var item := feeder.take()
	item.revealed = true
	feeder.give_back(item)
	assert_bool(feeder.take().revealed).is_false()


func test_same_seed_same_modifiers() -> void:
	var a := FeederModel.new([0, 1, 2], 4, 0.0, [], 99, 0.3, 0.3, 2)
	var b := FeederModel.new([0, 1, 2], 4, 0.0, [], 99, 0.3, 0.3, 2)
	while a.remaining() > 0:
		var x := a.take()
		var y := b.take()
		assert_int(x.color).is_equal(y.color)
		assert_bool(x.locked).is_equal(y.locked)
		assert_bool(x.mystery).is_equal(y.mystery)
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh`
Expected: FAIL; `TRASH`, `bomb_count`, `item_unlocked`, `next_actionable_slot` not found.

- [ ] **Step 3: Write the implementation**

`game/logic/item_state.gd`:

```gdscript
class_name ItemState
extends RefCounted
## One item on the belt.

## Colour of a bomb: sorts only into the trash exit.
const TRASH := -1
## Colour of debris a passing bomb leaves behind: occupies a slot, never sorts.
const DEBRIS := -2

var color: int
## How many times the item passed the prism before it was sorted.
var laps := 0
## A locked item passes the prism once, which breaks its chain.
var locked := false
## A mystery item hides its colour until it is near the prism.
var mystery := false
var revealed := true
## For a bomb: the debris it left on the belt, if any.
var debris: ItemState


func _init(p_color: int, p_locked := false, p_mystery := false) -> void:
	color = p_color
	locked = p_locked
	mystery = p_mystery
	revealed = not p_mystery
```

`game/logic/feeder_model.gd`:

```gdscript
class_name FeederModel
extends RefCounted
## The queue of items still to enter the belt, and the insert timer.

const FIRST_BOMB_AT := 3

var interval: float

var _queue: Array[ItemState] = []
var _timer: float


func _init(colors: Array[int], per_color: int, p_interval: float, sequence: Array[int], rng_seed: int,
		locked_share := 0.0, mystery_share := 0.0, bomb_count := 0) -> void:
	interval = p_interval
	_timer = interval
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var order: Array[int] = []
	if not sequence.is_empty():
		order = sequence.duplicate()
	else:
		for color in colors:
			for i in per_color:
				order.append(color)
		# Fisher-Yates with our own RNG, so the order depends only on the seed.
		for i in range(order.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var swap := order[i]
			order[i] = order[j]
			order[j] = swap
	for color in order:
		var locked := rng.randf() < locked_share
		var mystery := not locked and rng.randf() < mystery_share
		_queue.append(ItemState.new(color, locked, mystery))
	for i in bomb_count:
		var at := rng.randi_range(mini(FIRST_BOMB_AT, _queue.size()), _queue.size())
		_queue.insert(at, ItemState.new(ItemState.TRASH))


func tick(delta: float) -> void:
	_timer = minf(_timer + delta, interval)


func is_ready() -> bool:
	return not _queue.is_empty() and _timer >= interval


func take() -> ItemState:
	_timer = 0.0
	return _queue.pop_front()


func remaining() -> int:
	return _queue.size()


## Puts an item back at the end of the queue, e.g. when a continue clears it from the belt.
## A mystery item re-enters hidden.
func give_back(item: ItemState) -> void:
	item.revealed = not item.mystery
	_queue.append(item)
```

Append to `data/level_data.gd`:

```gdscript
## Share of items that start locked, 0 to 1.
@export var locked_share: float = 0.0
## Share of items that start as mystery items, 0 to 1.
@export var mystery_share: float = 0.0
## Bombs mixed into the item sequence.
@export var bomb_count: int = 0
## Colour to seconds of play before that bin closes.
@export var timed_bins: Dictionary = {}
```

In `game/logic/game_sim.gd`:
- After `signal speed_step(step: int)`, add `signal item_unlocked(slot: int, item: ItemState)` and `signal item_revealed(slot: int, item: ItemState)`.
- After `const SPEED_STEPS := [1.1, 1.2, 1.3, 1.4]`, add `const MYSTERY_REVEAL_SHARE := 0.25`.
- In `_init`, replace the `prism = ...` and `feeder = ...` lines with:

```gdscript
	var exits: Array[int] = data.colors.duplicate()
	if data.bomb_count > 0:
		exits.append(ItemState.TRASH)
	prism = PrismModel.new(exits)
	feeder = FeederModel.new(data.colors, data.bin_target, data.feed_interval, data.sequence, data.rng_seed,
		data.locked_share, data.mystery_share, data.bomb_count)
```

- In `step()`, after `belt.offset = to`, add `_reveal_mysteries()`; after the feeder crossing loop (before the offset wrap), add:

```gdscript
	_check_timed_bins()
	if state != State.PLAYING:
		return
```

- Replace the start of `_on_slot_at_prism` (from `var item := belt.get_item(slot)` through the end of the `if not prism.accepts(item):` block, and the four lines after it up to `bin_counts[item.color] += 1`) with:

```gdscript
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
```

- In `continue_after_loss`, replace `feeder.give_back(belt.get_item(slots[i]).color)` with:

```gdscript
		var cleared := belt.get_item(slots[i])
		if cleared.color != ItemState.DEBRIS:
			feeder.give_back(cleared)
```

- Append:

```gdscript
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
```

In `tools/autoplay_bot.gd`, replace `var slot := sim.next_item_slot()` with `var slot := sim.next_actionable_slot()`.
In `tools/human_bot.gd`, replace `var slot := sim.next_item_slot()` with `var slot := sim.next_actionable_slot()`.

- [ ] **Step 4: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 5: Commit**

```bash
git add game/logic data tools tests
git commit -m "feat: add locked, bomb, mystery and timed-bin rules"
```

---

### Task 2: Look and feel of the modifiers

**Files:**
- Replace: `ui/palette.gd`, `game/item_view.gd`
- Modify: `game/bin_view.gd`, `game/belt_view.gd`, `autoload/haptics.gd`, `autoload/audio.gd`, `ui/hud/result_format.gd`
- Test: `tests/ui/test_palette.gd` (append), `tests/game/test_item_view.gd`, `tests/game/test_bin_view.gd` (append), `tests/autoload/test_haptics.gd` (append), `tests/ui/test_result_format.gd` (append)

**Interfaces:**
- Produces:
  - `Palette.Shape.CROSS`, `Palette.Shape.SHARD`; `item_color(ItemState.TRASH)` = `TEXT_DIM`, `item_color(ItemState.DEBRIS)` = `LINE`.
  - `ItemView.setup_item(item: ItemState)`, `unlock()`, `reveal()`, `is_hidden() -> bool`, `is_locked() -> bool`.
  - `BinView.count_text() -> String` ("" for trash), `set_time(left: float, total: float)`, `time_fraction() -> float`.
  - `BeltView` listens to `item_unlocked` and `item_revealed`.
  - `ResultFormat.lose_title(sorted, total, reason := &"belt_full")` returns "Time's up" for `&"timed_bin"`.
  - `Audio.play_bomb()`, `Audio.play_unlock()`; Haptics `&"bomb"`, `&"unlock"`.

- [ ] **Step 1: Write the failing tests**

Append to `tests/ui/test_palette.gd`:

```gdscript
func test_bomb_and_debris_have_their_own_look() -> void:
	assert_int(Palette.shape_for(ItemState.TRASH)).is_equal(Palette.Shape.CROSS)
	assert_int(Palette.shape_for(ItemState.DEBRIS)).is_equal(Palette.Shape.SHARD)
	assert_int(Palette.shape_points(Palette.Shape.CROSS, 30.0).size()).is_equal(12)
	assert_int(Palette.shape_points(Palette.Shape.SHARD, 30.0).size()).is_equal(4)
	assert_str(Palette.item_color(ItemState.TRASH).to_html(false)).is_equal("8e8e93")
	assert_str(Palette.item_color(ItemState.DEBRIS).to_html(false)).is_equal("3a3a40")
```

`tests/game/test_item_view.gd`:

```gdscript
extends GdUnitTestSuite


func _view(item: ItemState) -> ItemView:
	var view: ItemView = auto_free(ItemView.new())
	add_child(view)
	view.setup_item(item)
	return view


func test_mystery_flips_to_its_colour() -> void:
	var view := _view(ItemState.new(2, false, true))
	assert_bool(view.is_hidden()).is_true()
	view.reveal()
	await await_millis(300)
	assert_bool(view.is_hidden()).is_false()
	assert_float(view.scale.x).is_equal_approx(1.0, 0.01)


func test_unlock_breaks_the_chain() -> void:
	var view := _view(ItemState.new(0, true))
	assert_bool(view.is_locked()).is_true()
	view.unlock()
	assert_bool(view.is_locked()).is_false()


func test_reused_view_resets_flags() -> void:
	var view := _view(ItemState.new(0, true, false))
	view.setup_item(ItemState.new(1))
	assert_bool(view.is_locked()).is_false()
	assert_bool(view.is_hidden()).is_false()
```

Append to `tests/game/test_bin_view.gd`:

```gdscript
func test_trash_bin_has_no_count() -> void:
	var bin: BinView = auto_free(BinView.new())
	add_child(bin)
	bin.setup(ItemState.TRASH, 0)
	assert_str(bin.count_text()).is_equal("")
	bin.setup(1, 6)
	assert_str(bin.count_text()).is_equal("0/6")


func test_timer_fraction() -> void:
	var bin: BinView = auto_free(BinView.new())
	add_child(bin)
	bin.setup(1, 6)
	assert_float(bin.time_fraction()).is_equal(-1.0)
	bin.set_time(15.0, 60.0)
	assert_float(bin.time_fraction()).is_equal_approx(0.25, 0.0001)
	bin.set_time(-1.0, 60.0)
	assert_float(bin.time_fraction()).is_equal(-1.0)
```

Append to `tests/autoload/test_haptics.gd`:

```gdscript
func test_modifier_patterns() -> void:
	var h := _make()
	assert_array(h.pattern_for(&"bomb")).is_equal([[40, 0.8, 0]])
	assert_array(h.pattern_for(&"unlock")).is_equal([[10, 0.5, 0]])
```

Append to `tests/ui/test_result_format.gd`:

```gdscript
func test_timed_loss_title() -> void:
	assert_str(ResultFormat.lose_title(20, 24, &"timed_bin")).is_equal("Time's up")
	assert_str(ResultFormat.lose_title(20, 24)).is_equal("So close")
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh`
Expected: FAIL; `CROSS`, `setup_item`, `count_text`, `set_time` not found; patterns empty; title wrong.

- [ ] **Step 3: Write the implementation**

`ui/palette.gd`:

```gdscript
class_name Palette
extends RefCounted
## Colours and shapes from docs/04-design.md.

enum Shape { CIRCLE, TRIANGLE, SQUARE, HEXAGON, CROSS, SHARD }

const BACKGROUND := Color("#0B0B0D")
const BELT := Color("#1D1D21")
const LINE := Color("#3A3A40")
const SOCKET := Color("#2C2C30")
const TEXT_DIM := Color("#8E8E93")
const TEXT := Color("#F5F5F7")
const PRESSED := Color("#D1D1D6")
const WARNING := Color("#FF9F0A")
const DANGER := Color("#FF375F")
const ITEM_COLORS := [Color("#FF375F"), Color("#FFD60A"), Color("#30D158"), Color("#0A84FF")]
const ITEM_SHAPES := [Shape.CIRCLE, Shape.TRIANGLE, Shape.SQUARE, Shape.HEXAGON]


static func item_color(id: int) -> Color:
	if id == ItemState.TRASH:
		return TEXT_DIM
	if id == ItemState.DEBRIS:
		return LINE
	return ITEM_COLORS[id]


## HDR colour above 1.0 for ball colours, picked up by 2D glow. Bombs and debris do not glow.
static func glow(id: int, strength := 1.6) -> Color:
	var c := item_color(id)
	if id < 0:
		return c
	return Color(c.r * strength, c.g * strength, c.b * strength, 1.0)


static func shape_for(id: int) -> Shape:
	if id == ItemState.TRASH:
		return Shape.CROSS
	if id == ItemState.DEBRIS:
		return Shape.SHARD
	var shape: Shape = ITEM_SHAPES[id]
	return shape


static func shape_points(shape: Shape, radius: float) -> PackedVector2Array:
	if shape == Shape.CROSS:
		return _cross(radius)
	if shape == Shape.SHARD:
		return PackedVector2Array([Vector2(-0.7, -0.5), Vector2(0.6, -0.8), Vector2(0.8, 0.5), Vector2(-0.4, 0.7)]) * radius
	var sides := 32
	var start := 0.0
	var r := radius
	match shape:
		Shape.TRIANGLE:
			sides = 3
			start = -PI / 2.0
			r = radius * 1.2
		Shape.SQUARE:
			sides = 4
			start = PI / 4.0
			r = radius * 1.1
		Shape.HEXAGON:
			sides = 6
	var points := PackedVector2Array()
	for i in sides:
		var angle := start + TAU * i / sides
		points.append(Vector2(cos(angle), sin(angle)) * r)
	return points


## An X: a plus sign of arm half-width 0.3 r, turned 45 degrees.
static func _cross(radius: float) -> PackedVector2Array:
	var w := 0.3
	var plus := [Vector2(w, 1), Vector2(w, w), Vector2(1, w), Vector2(1, -w), Vector2(w, -w), Vector2(w, -1),
		Vector2(-w, -1), Vector2(-w, -w), Vector2(-1, -w), Vector2(-1, w), Vector2(-w, w), Vector2(-w, 1)]
	var points := PackedVector2Array()
	for p: Vector2 in plus:
		points.append(p.rotated(PI / 4.0) * radius)
	return points
```

`game/item_view.gd`:

```gdscript
class_name ItemView
extends Node2D
## One item's visuals: colour shape, chain for locked items, grey "?" for hidden mystery items.
## Pooled by BeltView.

const RADIUS := 40.0
const CHAIN_RADIUS := 54.0
const CHAIN_LINE := 4.0
const LINK := Vector2(10, 18)
const MYSTERY := Color("#4A4A52")
const MARK_SIZE := 48
const FLIP_S := 0.2
const UNLOCK_S := 0.2

var color_id := 0

var _locked := false
var _hidden := false
var _chain_alpha := 0.0
var _tween: Tween
var _chain_tween: Tween


func setup(p_color: int) -> void:
	setup_item(ItemState.new(p_color))


func setup_item(item: ItemState) -> void:
	stop()
	if _chain_tween and _chain_tween.is_valid():
		_chain_tween.kill()
	color_id = item.color
	_locked = item.locked
	_hidden = item.mystery and not item.revealed
	_chain_alpha = 1.0 if _locked else 0.0
	scale = Vector2.ONE
	rotation = 0.0
	visible = true
	queue_redraw()


func is_locked() -> bool:
	return _locked


func is_hidden() -> bool:
	return _hidden


func animate() -> Tween:
	stop()
	_tween = create_tween()
	return _tween


func stop() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = null


func pop_in() -> void:
	scale = Vector2.ZERO
	animate().tween_property(self, "scale", Vector2.ONE, 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func wobble() -> void:
	var tween := animate()
	tween.tween_property(self, "scale", Vector2(1.15, 0.88), 0.05)
	tween.tween_property(self, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_SINE)


## The chain snaps off: it grows and fades over 200 ms.
func unlock() -> void:
	_locked = false
	_chain_tween = create_tween()
	_chain_tween.tween_method(_set_chain_alpha, 1.0, 0.0, UNLOCK_S)


## Flips from grey "?" to the real colour over 200 ms.
func reveal() -> void:
	var tween := animate()
	tween.tween_property(self, "scale:x", 0.0, FLIP_S / 2.0)
	tween.tween_callback(func() -> void:
		_hidden = false
		queue_redraw())
	tween.tween_property(self, "scale:x", 1.0, FLIP_S / 2.0)


func _set_chain_alpha(value: float) -> void:
	_chain_alpha = value
	queue_redraw()


func _draw() -> void:
	if _hidden:
		draw_circle(Vector2.ZERO, RADIUS, MYSTERY)
		draw_string(InkTheme.SEMIBOLD, Vector2(-RADIUS, MARK_SIZE * 0.36), "?", HORIZONTAL_ALIGNMENT_CENTER, RADIUS * 2.0, MARK_SIZE, Palette.TEXT)
	else:
		draw_colored_polygon(Palette.shape_points(Palette.shape_for(color_id), RADIUS), Palette.glow(color_id, 1.3))
	if _chain_alpha > 0.01:
		var grow := 1.0 + (1.0 - _chain_alpha) * 0.3
		var color := Color(Palette.TEXT, 0.75 * _chain_alpha)
		draw_arc(Vector2.ZERO, CHAIN_RADIUS * grow, 0.0, TAU, 48, color, CHAIN_LINE, true)
		for side in [-1.0, 1.0]:
			var at := Vector2(side * CHAIN_RADIUS * grow, 0.0)
			draw_rect(Rect2(at - LINK / 2.0, LINK), color, false, CHAIN_LINE)
```

In `game/bin_view.gd`:
- Add fields `var _time_left := -1.0` and `var _time_total := 0.0` after `var count := 0`, and constants `const RING_RADIUS := 32.0` and `const PULSE_BELOW_S := 5.0` after `const COUNT_GAP := 56.0`.
- Add functions:

```gdscript
func count_text() -> String:
	return "" if color_id == ItemState.TRASH else "%d/%d" % [count, target]


## Seconds left before a timed bin closes; -1 hides the ring.
func set_time(left: float, total: float) -> void:
	if is_equal_approx(left, _time_left) and is_equal_approx(total, _time_total):
		return
	_time_left = left
	_time_total = total
	queue_redraw()


func time_fraction() -> float:
	if _time_left < 0.0 or _time_total <= 0.0:
		return -1.0
	return clampf(_time_left / _time_total, 0.0, 1.0)
```

- In `add_one()`, add at the start:

```gdscript
	if color_id == ItemState.TRASH:
		burst()
		return
```

- Replace the last block of `_draw()` (from `var shape := PackedVector2Array()` to the end) with:

```gdscript
	var icon_at := Vector2(0.0, -SIZE.y / 2.0 + SHAPE_TOP)
	var radius := SHAPE_RADIUS * (2.0 if color_id == ItemState.TRASH else 1.0)
	if color_id == ItemState.TRASH:
		icon_at = Vector2.ZERO
	var shape := PackedVector2Array()
	for p in Palette.shape_points(Palette.shape_for(color_id), radius):
		shape.append(p + icon_at)
	draw_colored_polygon(shape, Color(Palette.item_color(color_id), 0.35))
	var fraction := time_fraction()
	if fraction >= 0.0:
		var alpha := 0.8
		if _time_left < PULSE_BELOW_S:
			alpha = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 2.0)
		draw_arc(icon_at, RING_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * fraction, 48, Color(Palette.TEXT, alpha), LINE, true)
	var text := count_text()
	if text != "":
		draw_string(InkTheme.SEMIBOLD, Vector2(-SIZE.x / 2.0, SIZE.y / 2.0 + COUNT_GAP), text,
			HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, InkTheme.SIZE_LABEL, Palette.TEXT_DIM)
```

- In `setup()`, add `_time_left = -1.0` and `_time_total = 0.0` before `queue_redraw()`.

In `game/belt_view.gd`:
- In `bind()`, after `sim.item_removed.connect(_on_item_removed)`, add:

```gdscript
	sim.item_unlocked.connect(func(slot: int, _item: ItemState) -> void:
		if _views.has(slot):
			_views[slot].unlock())
	sim.item_revealed.connect(func(slot: int, _item: ItemState) -> void:
		if _views.has(slot):
			_views[slot].reveal())
```

- In `_on_item_inserted`, replace `view.setup(item.color)` with `view.setup_item(item)`.

In `autoload/haptics.gd`, add to `PATTERNS`:

```gdscript
	&"bomb": [[40, 0.8, 0]],
	&"unlock": [[10, 0.5, 0]],
```

In `autoload/audio.gd`:
- Add fields `var _bomb: AudioStreamWAV` and `var _unlock: AudioStreamWAV`.
- In `_ready()`, add:

```gdscript
	_bomb = ToneSynth.make_tone(130.0, 0.25, 0.6, 0.3)
	_unlock = ToneSynth.make_tone(2400.0, 0.03, 0.3)
```

- Add:

```gdscript
func play_bomb() -> void:
	_play(_bomb, 1.0)


func play_unlock() -> void:
	_play(_unlock, 1.0)
```

- In `play_sort`, add as the first line `if color < 0: return`.

In `ui/hud/result_format.gd`, replace `lose_title` with:

```gdscript
static func lose_title(sorted: int, total: int, reason := &"belt_full") -> String:
	if reason == &"timed_bin":
		return "Time's up"
	return "So close" if sorted * 4 >= total * 3 else "Belt full"
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 5: Commit**

```bash
git add ui game autoload tests
git commit -m "feat: add the look, sound and haptics of locked, bomb, mystery and timed bins"
```

---

### Task 3: Wiring, trash bin, timers and a sampler level

**Files:**
- Modify: `game/level.gd`, `ui/hud/hud.gd`
- Create: `tools/modifier_sampler.gd`

**Interfaces:**
- Consumes: everything from Tasks 1 and 2.
- Produces: `ModifierSampler.level() -> LevelData`; level user arg `--sampler`; `Hud.show_lose(sorted, total, can_continue, bins, reason := &"belt_full")`.

- [ ] **Step 1: Write the sampler**

`tools/modifier_sampler.gd`:

```gdscript
class_name ModifierSampler
extends RefCounted
## One level with every modifier, for screenshots and manual checks (`-- --sampler`).


static func level() -> LevelData:
	var data := PrototypeLevels.all()[1]
	data.number = 99
	data.locked_share = 0.25
	data.mystery_share = 0.25
	data.bomb_count = 3
	data.timed_bins = {2: 90.0}
	return data
```

- [ ] **Step 2: Wire the level**

In `game/level.gd`:
- In `_read_user_args()`, add a branch: `elif arg == "--sampler": _levels = [ModifierSampler.level()]` and move `_levels = PrototypeLevels.all()` in `_ready()` before `_read_user_args()`.
- In `load_level()`, after `_sim.speed_step.connect(_on_speed_step)`, add:

```gdscript
	_sim.item_unlocked.connect(func(_s: int, _i: ItemState) -> void:
		Audio.play_unlock()
		Haptics.play(&"unlock"))
```

- In `load_level()`, replace `var colors := _sim.data.colors` with:

```gdscript
	var colors: Array[int] = _sim.data.colors.duplicate()
	if _sim.data.bomb_count > 0:
		colors.append(ItemState.TRASH)
```

  and replace `bin.setup(colors[i], _sim.data.bin_target)` with `bin.setup(colors[i], 0 if colors[i] == ItemState.TRASH else _sim.data.bin_target)`.

- In `_process`, after `_sim.step(delta)`, add:

```gdscript
	for key in _sim.data.timed_bins:
		var color: int = key
		var total: float = _sim.data.timed_bins[key]
		if _bins.has(color):
			var bin: BinView = _bins[color]
			bin.set_time(_sim.time_left(color), total)
```

- In `_on_item_sorted`, wrap the trail and goal-bar lines so they run only for ball colours:

```gdscript
	if item.color >= 0:
		_belt_view.add_trail(item.color, item.laps)
		_hud.set_progress(_sim.sorted_count, _sim.total_items())
```

- In `_on_item_landed`, replace the block from `bin.add_one()` to the end with:

```gdscript
	bin.add_one()
	_tutorial.on_sort_landed()
	if bin.color_id == ItemState.TRASH:
		Audio.play_bomb()
		Haptics.play(&"bomb")
		_juice.shake(4.0, 0.15)
		return
	_juice.sparks(bin.position + Vector2(0.0, -40.0), bin.color_id)
	Audio.play_sort(bin.color_id, combo_step)
	Haptics.play(&"sort", combo_step)
	if bin.is_full():
		bin.burst()
		Audio.play_bin_full()
		Haptics.play(&"bin_full")
```

- In `_on_level_lost`, replace the `_hud.show_lose(...)` call with:

```gdscript
		var can_continue := not _sim.continue_used and reason == &"belt_full"
		_hud.show_lose(_sim.sorted_count, _sim.total_items(), can_continue, bins, reason)
```

In `ui/hud/hud.gd`, change `show_lose`'s signature to `func show_lose(sorted: int, total: int, can_continue: bool, bins: Array, reason := &"belt_full") -> void:` and its title line to `_result_box.add_child(InkTheme.title(ResultFormat.lose_title(sorted, total, reason)))`.

- [ ] **Step 3: Run tests, soak and screenshot the sampler**

```bash
tools/run_tests.sh
"$GODOT" --path . -- --autoplay --quit-after=40 2>&1 | grep -aE "level_won|level_lost|ERROR|SCRIPT"
"$GODOT" --path . -- --sampler --autoplay --screenshot="$SHOT/m4a-sampler.png" --screenshot-at=14 2>&1 | grep -aE "ERROR|SCRIPT|screenshot"
"$GODOT" --path . -- --sampler --autoplay --quit-after=120 2>&1 | grep -aE "level_won|level_lost|ERROR|SCRIPT"
```

Expected: tests exit=0; level 1 `level_won`; sampler screenshot shows locked chains, grey "?" balls, a grey X bomb, a trash bin and a timer ring on the green bin; the sampler ends in `level_won` or `level_lost` with no `ERROR`.

- [ ] **Step 4: Commit**

```bash
git add game ui tools
git commit -m "feat: wire modifiers into the level, trash bin, timers and sampler level"
```
