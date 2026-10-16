# Prism Loop Playtest Changes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the feel prototype into a game you can lose and learn: a pressure ramp with a visible free-space readout, full exits removed from the prism, a short level 1 with an action-gated tutorial, a Minimal Ink UI, and levels tuned by a human-like bot.

**Architecture:** Rules stay in pure `RefCounted` classes under `game/logic/` and gain the ramp, stats, the danger level, hold and continue. New pure helpers (`PrismLayout`, `TutorialController`, `Banners`, `ResultFormat`, `SafeArea`, `HumanBot`, `DifficultySim`) carry every decision that can be unit-tested. Views are restyled to Minimal Ink through one `InkTheme` and the updated `Palette`; views listen to `GameSim` signals as before.

**Tech Stack:** Godot 4.7.2 (Mobile renderer, 2D), typed GDScript, gdUnit4 v6.2.2 (headless), Inter font (OFL).

**Spec:** `docs/02-spec.md`, `docs/03-architecture.md`, `docs/04-design.md`, `docs/decisions/009` to `013`. Prior plan: `docs/superpowers/plans/2026-10-16-feel-prototype.md`.

## Global Constraints

- Engine is Godot 4.7.2 at `/Applications/Godot.app/Contents/MacOS/Godot`. Every script uses static types. Values read from untyped Arrays or Dictionaries get an explicit type (`var x: int = dict[key]`), because `:=` cannot infer from Variant.
- Base viewport is 1080 by 1920, `canvas_items` stretch, `expand` aspect, portrait.
- Game rules contain no calls to haptics, audio or effects.
- Colours, sizes and timings come from `docs/04-design.md` exactly.
- Pressure ramp: each correct sort multiplies belt speed by `ramp_per_sort` (default 1.03) up to `ramp_max` (default 1.8); the feed interval is the base interval divided by the same speed multiple.
- Danger levels: NORMAL at 50% free or more, WARNING below 50% free, DANGER at 2 free slots or fewer.
- The heartbeat haptic plays every 1000 ms in DANGER.
- Level 1 has 2 colours, 3 items per bin, cannot be lost, and runs the tutorial on first play.
- Every commit message ends with a blank line and `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Run all tests with `tools/run_tests.sh`; its last line is `SUMMARY: ... exit=N` and must show exit=0 before every commit.
- Shell snippets assume the project directory, `GODOT=/Applications/Godot.app/Contents/MacOS/Godot` and `SHOT="$PWD/build/shots"`.

## Review Focus

1. A bin fills while its exit is active, and the player taps during the 200 ms exit-removal animation: the prism picture must end with the model's active exit pointing down. Test: `test_close_then_tap_ends_on_active_exit` in Task 4.
2. The player restarts or switches level from the pause sheet while the tree is paused, or during tutorial slow motion: the game must resume unpaused at time scale 1.0. Tests: `test_sheet_actions_unpause_first` in Task 5 and `test_finish_now_restores_time_scale` in Task 6.
3. The player presses "Clear 3 spaces" twice, or before losing: only the first press after a loss continues. Test: `test_continue_only_once_and_only_after_loss` in Task 5.
4. The first item is missed during tutorial step 2: the hint must come back on its next approach, and the tutorial must never leave the belt held. Tests: `test_missed_item_repeats_step_two` and `test_tap_releases_hold` in Task 6.
5. A phone without a notch reports a full-screen safe area, or the window size is 0 during startup: the HUD top inset must be 0, not a crash or a negative value. Test: `test_no_notch_gives_zero_inset` in Task 5.

---

## File structure

```
game/logic/game_sim.gd          Ramp, stats, free_slots, next_item_slot, hold, continue (Tasks 1, 5, 6)
game/logic/danger.gd            Danger: free-slot thresholds (Task 1)
game/logic/prism_model.gd       open_exits, auto-advance on full, taps_to (Task 2)
game/prism_layout.gd            PrismLayout: wedge centres and rotation targets (Task 2)
data/level_data.gd              ramp_per_sort, ramp_max (Task 1)
data/prototype_levels.gd        Level 1 per spec, levels 2 and 3 tuned (Task 8)
ui/palette.gd                   Minimal Ink colours (Task 3)
ui/theme/ink_theme.gd           InkTheme: fonts, sizes, Control theme, label helpers (Task 3)
assets/fonts/                   Inter ExtraLight, Regular, SemiBold, licence (Task 3)
game/belt_view.gd               Track drawn once, sockets layer, danger edge layer (Task 4)
game/item_view.gd, bin_view.gd  Ink restyle; bins redraw only while animating (Task 4)
game/prism_view.gd              Open-exit ring with animated removal (Task 4)
game/free_counter.gd            FreeCounter: number, label, segment bar, combo (Task 4)
game/input_zone.gd              Top-only HUD zone with safe-area inset (Task 5)
ui/hud/hud.gd                   Top bar, pause sheet, win and lose screens (Task 5)
ui/hud/star_row.gd              StarRow (Task 5)
ui/hud/pause_icon.gd            PauseIcon button (Task 5)
ui/hud/result_format.gd         ResultFormat (Task 5)
ui/hud/safe_area.gd             SafeArea (Task 5)
ui/tutorial/tutorial_controller.gd  TutorialController (Task 6)
ui/tutorial/tutorial_overlay.gd     TutorialOverlay, TapRipple, Arrow drawing (Task 6)
ui/tutorial/spotlight.gdshader      Spotlight cutout (Task 6)
ui/tutorial/banner.gd               Banner view (Task 6)
ui/tutorial/banners.gd              Banners: which banner a level shows (Task 6)
game/progress_store.gd          ProgressStore: tutorial_done, seen_banners (Task 6)
tools/human_bot.gd              HumanBot (Task 7)
tools/difficulty_sim.gd         DifficultySim (Task 7)
tools/difficulty_report.gd      CLI report (Task 7)
game/level.gd                   Wiring for all of the above (Tasks 4, 5, 6)
```

---

### Task 1: Pressure ramp, stats and danger level

**Files:**
- Modify: `game/level.gd` (revert uncommitted diagnostics), `data/level_data.gd`, `game/logic/game_sim.gd`, `tools/autoplay_bot.gd`, `tests/helpers/test_levels.gd`, `docs/02-spec.md`
- Create: `game/logic/danger.gd`
- Test: `tests/logic/test_game_sim_ramp.gd`, `tests/logic/test_danger.gd`

**Interfaces:**
- Produces:
  - `LevelData.ramp_per_sort: float = 1.03`, `LevelData.ramp_max: float = 1.8`.
  - `GameSim.speed_multiplier: float`, `elapsed: float`, `best_combo: int`, `sorted_count: int`, `min_free: int`.
  - `GameSim.free_slots() -> int`, `total_items() -> int`, `current_belt_speed() -> float`, `current_feed_interval() -> float`, `next_item_slot() -> int` (-1 on empty belt), `distance_to_prism(slot: int) -> float` (in `(0, slot_count]`).
  - `Danger.Level { NORMAL, WARNING, DANGER }`, `Danger.DANGER_FREE := 2`, `Danger.level_for(free: int, slot_count: int) -> Danger.Level`.
  - `TestLevels.make` sets `ramp_per_sort = 1.0`, so older tests keep exact timing.

- [ ] **Step 1: Remove the temporary tap diagnostics**

```bash
git checkout -- game/level.gd
git status --short
```

Expected: no output.

- [ ] **Step 2: Write the failing tests**

`tests/logic/test_danger.gd`:

```gdscript
extends GdUnitTestSuite


func test_half_or_more_free_is_normal() -> void:
	assert_int(Danger.level_for(7, 14)).is_equal(Danger.Level.NORMAL)
	assert_int(Danger.level_for(14, 14)).is_equal(Danger.Level.NORMAL)


func test_below_half_free_is_warning() -> void:
	assert_int(Danger.level_for(6, 14)).is_equal(Danger.Level.WARNING)
	assert_int(Danger.level_for(3, 14)).is_equal(Danger.Level.WARNING)


func test_two_or_fewer_free_is_danger() -> void:
	assert_int(Danger.level_for(2, 14)).is_equal(Danger.Level.DANGER)
	assert_int(Danger.level_for(0, 14)).is_equal(Danger.Level.DANGER)
```

`tests/logic/test_game_sim_ramp.gd`:

```gdscript
extends GdUnitTestSuite


func _sim(ramp: float, ramp_max: float, sequence: Array[int], interval := 100.0) -> GameSim:
	var data := TestLevels.make([0, 1], 8, 6, sequence, interval)
	data.ramp_per_sort = ramp
	data.ramp_max = ramp_max
	return GameSim.new(data)


func test_sort_speeds_up_belt_and_feeder() -> void:
	var sim := _sim(1.03, 1.8, [0])
	TestLevels.run(sim, 5.0)
	assert_int(sim.sorted_count).is_equal(1)
	assert_float(sim.current_belt_speed()).is_equal_approx(1.03, 0.0001)
	assert_float(sim.feeder.interval).is_equal_approx(100.0 / 1.03, 0.001)


func test_ramp_stops_at_max() -> void:
	var sim := _sim(2.0, 1.8, [0])
	TestLevels.run(sim, 5.0)
	assert_float(sim.speed_multiplier).is_equal_approx(1.8, 0.0001)
	assert_float(sim.current_feed_interval()).is_equal_approx(100.0 / 1.8, 0.001)


func test_ramp_off_keeps_speed() -> void:
	var sim := _sim(1.0, 1.8, [0])
	TestLevels.run(sim, 5.0)
	assert_float(sim.current_belt_speed()).is_equal_approx(1.0, 0.0001)


func test_stats_track_combo_free_and_time() -> void:
	var sim := _sim(1.0, 1.8, [0, 0, 1], 1.0)
	TestLevels.run(sim, 7.0)
	assert_int(sim.best_combo).is_equal(2)
	assert_int(sim.sorted_count).is_equal(2)
	assert_int(sim.combo).is_equal(0)
	assert_float(sim.elapsed).is_equal_approx(7.0, 0.0001)
	# 3 items were on the 8-slot belt at once.
	assert_int(sim.min_free).is_equal(5)


func test_free_slots_and_total_items() -> void:
	var sim := _sim(1.0, 1.8, [0])
	sim.belt.set_item(2, ItemState.new(0))
	sim.belt.set_item(5, ItemState.new(1))
	assert_int(sim.free_slots()).is_equal(6)
	assert_int(sim.total_items()).is_equal(12)


func test_next_item_is_the_closest_to_the_prism() -> void:
	var sim := _sim(1.0, 1.8, [0])
	sim.belt.set_item(2, ItemState.new(0))
	sim.belt.set_item(6, ItemState.new(1))
	# Offset 0: slot 6 is 2 slots from the prism at 0, slot 2 is 6 slots away.
	assert_int(sim.next_item_slot()).is_equal(6)
	assert_float(sim.distance_to_prism(6)).is_equal_approx(2.0, 0.0001)


func test_item_sitting_on_the_prism_is_a_full_lap_away() -> void:
	var sim := _sim(1.0, 1.8, [0])
	sim.belt.set_item(0, ItemState.new(0))
	assert_float(sim.distance_to_prism(0)).is_equal_approx(8.0, 0.0001)


func test_next_item_on_empty_belt_is_none() -> void:
	var sim := _sim(1.0, 1.8, [0])
	assert_int(sim.next_item_slot()).is_equal(-1)
```

- [ ] **Step 3: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests/logic`
Expected: FAIL with parse errors naming `Danger`, `ramp_per_sort` and `sorted_count`.

- [ ] **Step 4: Write the implementation**

`game/logic/danger.gd`:

```gdscript
class_name Danger
extends RefCounted
## How close the belt is to full, from the free slot count. Thresholds from docs/02-spec.md.

enum Level { NORMAL, WARNING, DANGER }

const DANGER_FREE := 2


static func level_for(free: int, slot_count: int) -> Level:
	if free <= DANGER_FREE:
		return Level.DANGER
	if free * 2 < slot_count:
		return Level.WARNING
	return Level.NORMAL
```

Append to `data/level_data.gd`:

```gdscript
## Belt speed multiplier per correct sort. 1.0 turns the ramp off.
@export var ramp_per_sort: float = 1.03
## Highest belt speed multiple the ramp reaches.
@export var ramp_max: float = 1.8
```

In `tests/helpers/test_levels.gd`, in `make()`, add before `return data`:

```gdscript
	# Tests opt in to the ramp, so older timing tests stay exact.
	data.ramp_per_sort = 1.0
```

Replace `game/logic/game_sim.gd` with:

```gdscript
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
## Pressure ramp: belt speed multiple, raised by every correct sort.
var speed_multiplier := 1.0
## Stats for the result screens.
var elapsed := 0.0
var best_combo := 0
var sorted_count := 0
var min_free: int

var _feeder_point: float
var _last_pressure := -1.0


func _init(p_data: LevelData) -> void:
	data = p_data
	belt = BeltModel.new(data.slot_count)
	prism = PrismModel.new(data.colors)
	feeder = FeederModel.new(data.colors, data.bin_target, data.feed_interval, data.sequence, data.rng_seed)
	prism_point = data.prisms[0].position
	_feeder_point = data.feeder_position
	min_free = data.slot_count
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


func free_slots() -> int:
	return belt.slot_count - belt.occupied_count()


func total_items() -> int:
	return data.colors.size() * data.bin_target


func current_belt_speed() -> float:
	return data.belt_speed * speed_multiplier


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
	if state != State.PLAYING:
		return
	var dt := minf(delta, MAX_STEP)
	elapsed += dt
	feeder.tick(dt)
	var from := belt.offset
	var to := from + current_belt_speed() * dt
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
	best_combo = maxi(best_combo, combo)
	sorted_count += 1
	bin_counts[item.color] += 1
	_apply_ramp()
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


func _apply_ramp() -> void:
	speed_multiplier = minf(speed_multiplier * data.ramp_per_sort, data.ramp_max)
	feeder.interval = current_feed_interval()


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
```

Replace `tools/autoplay_bot.gd` with:

```gdscript
class_name AutoplayBot
extends RefCounted
## Plays perfectly enough for soak tests and screenshots.


static func wants_tap(sim: GameSim) -> bool:
	var slot := sim.next_item_slot()
	if slot < 0:
		return false
	return sim.belt.get_item(slot).color != sim.prism.active_color()
```

- [ ] **Step 5: Update the spec's ramp wording**

In `docs/02-spec.md`, section "Pressure ramp", replace the first two bullets with:

```markdown
- Each correct sort multiplies the belt speed by `ramp_per_sort` (1.03 by default).
- The feed interval is the base feed interval divided by the same speed multiple.
- The ramp stops at `ramp_max` (1.8 by default) times the base belt speed, which puts the feed interval at 0.56 times its base.
```

- [ ] **Step 6: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: `SUMMARY: ... 73 test cases | 0 errors | 0 failures ... exit=0`.

- [ ] **Step 7: Commit**

```bash
git add game/logic data tools/autoplay_bot.gd tests docs/02-spec.md
git commit -m "feat: add pressure ramp, level stats and danger level"
```

---

### Task 2: Full exits leave the prism (model and layout math)

**Files:**
- Modify: `game/logic/prism_model.gd`, `game/logic/game_sim.gd`
- Create: `game/prism_layout.gd`
- Test: `tests/logic/test_prism_model.gd` (append), `tests/logic/test_game_sim.gd` (append), `tests/game/test_prism_layout.gd`

**Interfaces:**
- Consumes: `GameSim` (Task 1).
- Produces:
  - `PrismModel.open_exits() -> Array[int]`; `mark_full(color)` moves an active full exit to the next open exit clockwise; `taps_to(color: int) -> int` (-1 when full or absent).
  - `GameSim` emits `prism_rotated(active_index)` right after `bin_filled(color)` when filling moved the active exit.
  - `PrismLayout.centers(weights: Array[float]) -> Array[float]` (screen angles, exit 0 at PI/2, later exits counter-clockwise), `PrismLayout.half_span(weights: Array[float], index: int) -> float`, `PrismLayout.forward_target(current: float, desired: float) -> float` (strictly clockwise, a full turn when already there), `PrismLayout.nearest_target(current: float, desired: float) -> float`.

- [ ] **Step 1: Write the failing tests**

Append to `tests/logic/test_prism_model.gd`:

```gdscript
func test_full_active_exit_hands_over_clockwise() -> void:
	var prism := PrismModel.new([0, 1, 2])
	prism.mark_full(0)
	assert_int(prism.active_color()).is_equal(1)


func test_open_exits_lists_only_open_colours_in_order() -> void:
	var prism := PrismModel.new([0, 1, 2, 3])
	prism.mark_full(2)
	assert_array(prism.open_exits()).contains_exactly([0, 1, 3])


func test_taps_to_counts_only_open_exits() -> void:
	var prism := PrismModel.new([0, 1, 2, 3])
	assert_int(prism.taps_to(0)).is_equal(0)
	assert_int(prism.taps_to(2)).is_equal(2)
	prism.mark_full(1)
	assert_int(prism.taps_to(2)).is_equal(1)
	assert_int(prism.taps_to(1)).is_equal(-1)
	assert_int(prism.taps_to(9)).is_equal(-1)
```

Append to `tests/logic/test_game_sim.gd`:

```gdscript
func test_filling_the_active_bin_rotates_to_next_open_exit() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1, 2], 8, 1, [0], 100.0))
	var rotations: Array[int] = []
	var order: Array[String] = []
	sim.bin_filled.connect(func(_c: int) -> void: order.append("filled"))
	sim.prism_rotated.connect(func(index: int) -> void:
		rotations.append(index)
		order.append("rotated"))
	TestLevels.run(sim, 5.0)
	assert_array(rotations).contains_exactly([1])
	assert_array(order).contains_exactly(["filled", "rotated"])
```

`tests/game/test_prism_layout.gd`:

```gdscript
extends GdUnitTestSuite


func test_equal_weights_space_exits_evenly_from_the_bottom() -> void:
	var centers := PrismLayout.centers([1.0, 1.0, 1.0])
	assert_float(centers[0]).is_equal_approx(PI / 2.0, 0.0001)
	assert_float(centers[1]).is_equal_approx(PI / 2.0 - TAU / 3.0, 0.0001)
	assert_float(centers[2]).is_equal_approx(PI / 2.0 - 2.0 * TAU / 3.0, 0.0001)


func test_closed_exit_takes_no_space() -> void:
	var centers := PrismLayout.centers([1.0, 0.0, 1.0])
	assert_float(centers[0]).is_equal_approx(PI / 2.0, 0.0001)
	assert_float(centers[2]).is_equal_approx(-PI / 2.0, 0.0001)
	assert_float(PrismLayout.half_span([1.0, 0.0, 1.0], 1)).is_equal_approx(0.0, 0.0001)
	assert_float(PrismLayout.half_span([1.0, 0.0, 1.0], 2)).is_equal_approx(PI / 2.0, 0.0001)


func test_all_closed_gives_zero_centres() -> void:
	assert_array(PrismLayout.centers([0.0, 0.0])).contains_exactly([0.0, 0.0])


func test_forward_target_always_turns_clockwise() -> void:
	assert_float(PrismLayout.forward_target(0.0, 1.0)).is_equal_approx(1.0, 0.0001)
	assert_float(PrismLayout.forward_target(1.0, 0.5)).is_equal_approx(0.5 + TAU, 0.0001)


func test_forward_target_makes_a_full_turn_when_already_there() -> void:
	assert_float(PrismLayout.forward_target(2.0, 2.0 + TAU)).is_equal_approx(2.0 + TAU, 0.0001)


func test_nearest_target_takes_the_short_way() -> void:
	assert_float(PrismLayout.nearest_target(0.1, TAU - 0.1)).is_equal_approx(-0.1, 0.0001)
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests`
Expected: FAIL; `PrismLayout` not declared, `open_exits` and `taps_to` not found, `test_full_active_exit_hands_over_clockwise` and `test_filling_the_active_bin_rotates_to_next_open_exit` fail.

- [ ] **Step 3: Write the implementation**

In `game/logic/prism_model.gd`, replace `mark_full` with:

```gdscript
## Marks a bin full. An active full exit hands over to the next open exit clockwise.
func mark_full(color: int) -> void:
	_full[color] = true
	if active_color() == color:
		rotate()
```

and append:

```gdscript
func open_exits() -> Array[int]:
	var result: Array[int] = []
	for color in exits:
		if not _full.has(color):
			result.append(color)
	return result


## How many taps make `color` active. -1 when the colour is full or not on this prism.
func taps_to(color: int) -> int:
	if _full.has(color) or not exits.has(color):
		return -1
	var probe := active_index
	var taps := 0
	while exits[probe] != color:
		probe = (probe + 1) % exits.size()
		if not _full.has(exits[probe]):
			taps += 1
	return taps
```

In `game/logic/game_sim.gd`, in `_on_slot_at_prism`, replace:

```gdscript
	if bin_counts[item.color] >= data.bin_target:
		prism.mark_full(item.color)
		bin_filled.emit(item.color)
```

with:

```gdscript
	if bin_counts[item.color] >= data.bin_target:
		var active_before := prism.active_index
		prism.mark_full(item.color)
		bin_filled.emit(item.color)
		if prism.active_index != active_before:
			prism_rotated.emit(prism.active_index)
```

`game/prism_layout.gd`:

```gdscript
class_name PrismLayout
extends RefCounted
## Angles for the prism ring. Screen angles (y down, clockwise positive).
## Exit 0 is centred at the bottom (PI/2); later exits follow counter-clockwise,
## so a clockwise turn brings the next exit to the bottom.


static func centers(weights: Array[float]) -> Array[float]:
	var total := _total(weights)
	var result: Array[float] = []
	if total <= 0.0:
		for w in weights:
			result.append(0.0)
		return result
	var first_half := PI * weights[0] / total
	var cursor := 0.0
	for w in weights:
		var span := TAU * w / total
		result.append(PI / 2.0 - (cursor + span / 2.0) + first_half)
		cursor += span
	return result


static func half_span(weights: Array[float], index: int) -> float:
	var total := _total(weights)
	return 0.0 if total <= 0.0 else PI * weights[index] / total


## Next rotation that reaches `desired` turning clockwise. A full turn when already there.
static func forward_target(current: float, desired: float) -> float:
	var diff := fposmod(desired - current, TAU)
	if diff < 0.0001:
		diff = TAU
	return current + diff


## Rotation equivalent to `desired` that is closest to `current`.
static func nearest_target(current: float, desired: float) -> float:
	return current + wrapf(desired - current, -PI, PI)


static func _total(weights: Array[float]) -> float:
	var total := 0.0
	for w in weights:
		total += w
	return total
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0. The existing test `test_accepts_only_matching_open_colour` still passes, because a full colour is never accepted.

- [ ] **Step 5: Commit**

```bash
git add game/logic game/prism_layout.gd tests
git commit -m "feat: remove full exits from the prism and add ring layout math"
```

---

### Task 3: Minimal Ink palette, Inter font and theme

**Files:**
- Create: `assets/fonts/Inter-ExtraLight.ttf`, `assets/fonts/Inter-Regular.ttf`, `assets/fonts/Inter-SemiBold.ttf`, `assets/fonts/Inter-LICENSE.txt`, `ui/theme/ink_theme.gd`
- Modify: `ui/palette.gd`, `game/bin_view.gd`, `ui/hud/hud.gd`, `docs/04-design.md`
- Test: `tests/ui/test_palette.gd` (update), `tests/ui/test_ink_theme.gd`

**Interfaces:**
- Produces:
  - `Palette`: `BACKGROUND`, `BELT`, `LINE`, `SOCKET`, `TEXT_DIM`, `TEXT`, `WARNING`, `DANGER`, `PRESSED`; `item_color(id)`, `glow(id, strength)`, `shape_for(id)`, `shape_points(shape, radius)` unchanged. `SURFACE` is removed.
  - `InkTheme`: fonts `LIGHT`, `REGULAR`, `SEMIBOLD`; sizes `SIZE_COUNTER := 288`, `SIZE_TITLE := 152`, `SIZE_BUTTON := 60`, `SIZE_BODY := 52`, `SIZE_LABEL := 40`; `LABEL_SPACING := 16`; `build() -> Theme` with Button variations `OutlineButton` and `TextButton`; `spaced(font: Font, spacing: int) -> FontVariation`; `caps_label(text: String, color: Color) -> Label`; `title(text: String) -> Label`; `body(text: String, color: Color) -> Label`.

- [ ] **Step 1: Download Inter**

```bash
DL=$(mktemp -d)
gh release download --repo rsms/inter --pattern "Inter-*.zip" --dir "$DL"
unzip -q "$DL"/Inter-*.zip -d "$DL/inter"
mkdir -p assets/fonts
for w in ExtraLight Regular SemiBold; do cp "$(find "$DL/inter" -name "Inter-$w.ttf" | head -1)" assets/fonts/; done
cp "$(find "$DL/inter" -iname 'LICENSE*' | head -1)" assets/fonts/Inter-LICENSE.txt
ls assets/fonts
```

Expected: the three `.ttf` files and `Inter-LICENSE.txt`.

- [ ] **Step 2: Write the failing tests**

Replace `test_colours_match_design_doc` in `tests/ui/test_palette.gd` with:

```gdscript
func test_colours_match_design_doc() -> void:
	assert_str(Palette.BACKGROUND.to_html(false)).is_equal("0b0b0d")
	assert_str(Palette.BELT.to_html(false)).is_equal("1d1d21")
	assert_str(Palette.LINE.to_html(false)).is_equal("3a3a40")
	assert_str(Palette.SOCKET.to_html(false)).is_equal("2c2c30")
	assert_str(Palette.TEXT_DIM.to_html(false)).is_equal("8e8e93")
	assert_str(Palette.TEXT.to_html(false)).is_equal("f5f5f7")
	assert_str(Palette.WARNING.to_html(false)).is_equal("ff9f0a")
	assert_str(Palette.DANGER.to_html(false)).is_equal("ff375f")
	assert_str(Palette.item_color(0).to_html(false)).is_equal("ff375f")
	assert_str(Palette.item_color(1).to_html(false)).is_equal("ffd60a")
	assert_str(Palette.item_color(2).to_html(false)).is_equal("30d158")
	assert_str(Palette.item_color(3).to_html(false)).is_equal("0a84ff")
```

`tests/ui/test_ink_theme.gd`:

```gdscript
extends GdUnitTestSuite


func test_fonts_load() -> void:
	assert_object(InkTheme.LIGHT).is_not_null()
	assert_object(InkTheme.REGULAR).is_not_null()
	assert_object(InkTheme.SEMIBOLD).is_not_null()


func test_theme_has_pill_and_button_variations() -> void:
	var theme := InkTheme.build()
	var normal := theme.get_stylebox("normal", "Button") as StyleBoxFlat
	assert_object(normal).is_not_null()
	assert_str(normal.bg_color.to_html(false)).is_equal("f5f5f7")
	assert_str(String(theme.get_type_variation_base(&"OutlineButton"))).is_equal("Button")
	assert_str(String(theme.get_type_variation_base(&"TextButton"))).is_equal("Button")


func test_caps_label_is_uppercase_and_spaced() -> void:
	var label: Label = auto_free(InkTheme.caps_label("free spaces", Palette.TEXT_DIM))
	assert_str(label.text).is_equal("FREE SPACES")
	var font := label.get_theme_font("font") as FontVariation
	assert_int(font.spacing_glyph).is_equal(InkTheme.LABEL_SPACING)
```

- [ ] **Step 3: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests/ui`
Expected: FAIL; `InkTheme` not declared; palette values differ.

- [ ] **Step 4: Write the implementation**

Replace the constants block of `ui/palette.gd` (from `const BACKGROUND` to `const ITEM_COLORS`) with:

```gdscript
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
```

Keep `ITEM_SHAPES` and all functions as they are.

`SURFACE` no longer exists, so update its two users:
- In `game/bin_view.gd`, replace `_style.bg_color = Palette.SURFACE` with `_style.bg_color = Palette.BELT`.
- In `ui/hud/hud.gd`, replace `bar_back.color = Palette.SURFACE` with `bar_back.color = Palette.BELT`.

`ui/theme/ink_theme.gd`:

```gdscript
class_name InkTheme
extends RefCounted
## Minimal Ink fonts, sizes and the shared Control theme (docs/04-design.md).

const LIGHT: FontFile = preload("res://assets/fonts/Inter-ExtraLight.ttf")
const REGULAR: FontFile = preload("res://assets/fonts/Inter-Regular.ttf")
const SEMIBOLD: FontFile = preload("res://assets/fonts/Inter-SemiBold.ttf")

const SIZE_COUNTER := 288
const SIZE_TITLE := 152
const SIZE_BUTTON := 60
const SIZE_BODY := 52
const SIZE_LABEL := 40
## Letter spacing for uppercase labels, px at 1080 width.
const LABEL_SPACING := 16
const LINE := 4
const BUTTON_PADDING := Vector2(64, 36)


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = REGULAR
	theme.default_font_size = SIZE_BODY
	theme.set_color("font_color", "Label", Palette.TEXT)

	theme.set_font("font", "Button", SEMIBOLD)
	theme.set_font_size("font_size", "Button", SIZE_BUTTON)
	theme.set_stylebox("normal", "Button", _pill(Palette.TEXT, Color(0, 0, 0, 0)))
	theme.set_stylebox("hover", "Button", _pill(Palette.TEXT, Color(0, 0, 0, 0)))
	theme.set_stylebox("pressed", "Button", _pill(Palette.PRESSED, Color(0, 0, 0, 0)))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(state, "Button", Palette.BACKGROUND)

	theme.set_type_variation(&"OutlineButton", &"Button")
	theme.set_stylebox("normal", "OutlineButton", _pill(Color(0, 0, 0, 0), Palette.LINE))
	theme.set_stylebox("hover", "OutlineButton", _pill(Color(0, 0, 0, 0), Palette.LINE))
	theme.set_stylebox("pressed", "OutlineButton", _pill(Palette.BELT, Palette.LINE))
	theme.set_font("font", "OutlineButton", REGULAR)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(state, "OutlineButton", Palette.TEXT)

	theme.set_type_variation(&"TextButton", &"Button")
	for box in ["normal", "hover", "pressed"]:
		theme.set_stylebox(box, "TextButton", StyleBoxEmpty.new())
	theme.set_font_size("font_size", "TextButton", SIZE_BODY)
	for state in ["font_color", "font_hover_color", "font_focus_color"]:
		theme.set_color(state, "TextButton", Palette.TEXT_DIM)
	theme.set_color("font_pressed_color", "TextButton", Palette.TEXT)
	return theme


static func spaced(font: Font, spacing: int) -> FontVariation:
	var variation := FontVariation.new()
	variation.base_font = font
	variation.spacing_glyph = spacing
	return variation


static func caps_label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text.to_upper()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", spaced(SEMIBOLD, LABEL_SPACING))
	label.add_theme_font_size_override("font_size", SIZE_LABEL)
	label.add_theme_color_override("font_color", color)
	return label


static func title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", LIGHT)
	label.add_theme_font_size_override("font_size", SIZE_TITLE)
	label.add_theme_color_override("font_color", Palette.TEXT)
	return label


static func body(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", REGULAR)
	label.add_theme_font_size_override("font_size", SIZE_BODY)
	label.add_theme_color_override("font_color", color)
	return label


static func _pill(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(LINE if border.a > 0.0 else 0)
	box.set_corner_radius_all(999)
	box.content_margin_left = BUTTON_PADDING.x
	box.content_margin_right = BUTTON_PADDING.x
	box.content_margin_top = BUTTON_PADDING.y
	box.content_margin_bottom = BUTTON_PADDING.y
	return box
```

- [ ] **Step 5: Align the design doc with the approved mockup**

In `docs/04-design.md`, replace `- Labels: Inter SemiBold 600, uppercase, letter spacing 4 px at 1080 px width.` with `- Labels: Inter SemiBold 600, uppercase, letter spacing 16 px at 1080 px width.`

- [ ] **Step 6: Run tests, then run the game once**

```bash
tools/run_tests.sh
"$GODOT" --path . -- --autoplay --quit-after=40 2>&1 | grep -aE "level_won|level_lost|ERROR"
```

Expected: tests exit=0; `level_won`; no `ERROR`.

- [ ] **Step 7: Commit**

```bash
git add assets ui/palette.gd ui/theme game/bin_view.gd ui/hud/hud.gd tests docs/04-design.md
git commit -m "feat: add Minimal Ink palette, Inter font and theme"
```

---

### Task 4: Minimal Ink world views and free counter

**Files:**
- Modify: `game/item_view.gd`, `game/belt_view.gd`, `game/bin_view.gd`, `game/prism_view.gd`, `game/level.gd`
- Create: `game/free_counter.gd`
- Test: `tests/game/test_prism_view.gd` (replace), `tests/game/test_free_counter.gd`

**Interfaces:**
- Consumes: `Danger`, `GameSim.free_slots()`, `GameSim.bin_filled`, `prism_rotated` order (Tasks 1–2), `PrismLayout` (Task 2), `Palette`, `InkTheme` (Task 3).
- Produces:
  - `BeltView`: `bind(sim)`, `reset()`, `point_at(belt_position) -> Vector2`, `loop_center() -> Vector2`, `item_position(slot: int) -> Vector2`, `take(slot) -> ItemView`, `release(view)`, `set_danger(on: bool)`. The `pressure` field is removed.
  - `PrismView`: `setup(exits: Array[int])`, `set_active(index: int)`, `close_exit(color: int)`, `set_combo(step: int)`, `desired_rotation() -> float`. `set_full` is removed.
  - `FreeCounter`: `setup(slot_count: int)`, `set_state(free: int, level: Danger.Level)`, `set_combo(step: int)`, fields `free`, `level`, `combo`.
  - `BinView.SIZE := Vector2(160, 248)`.

- [ ] **Step 1: Write the failing tests**

Replace `tests/game/test_prism_view.gd` with:

```gdscript
extends GdUnitTestSuite


func _view(exits: Array[int]) -> PrismView:
	var view: PrismView = auto_free(PrismView.new())
	add_child(view)
	view.setup(exits)
	return view


func test_setup_during_rotation_resets_to_exit_zero() -> void:
	var view := _view([0, 1, 2])
	view.set_active(1)
	view.setup([0, 1])
	await await_millis(200)
	assert_float(view.rotation).is_equal_approx(0.0, 0.0001)


func test_set_active_turns_to_the_exit() -> void:
	var view := _view([0, 1, 2])
	view.set_active(1)
	await await_millis(200)
	assert_float(view.rotation).is_equal_approx(TAU / 3.0, 0.0001)


func test_close_then_tap_ends_on_active_exit() -> void:
	var view := _view([0, 1, 2])
	# Bin 0 fills while active: the model hands over to exit 1, then the player taps to exit 2.
	view.close_exit(0)
	view.set_active(1)
	await await_millis(50)
	view.set_active(2)
	await await_millis(400)
	assert_float(wrapf(view.rotation - view.desired_rotation(), -PI, PI)).is_equal_approx(0.0, 0.001)
	# With exit 0 closed, exits 1 and 2 share the ring; exit 2 is half a turn from exit 1.
	assert_float(fposmod(view.desired_rotation(), TAU)).is_equal_approx(fposmod(PI / 2.0 - PrismLayout.centers([0.0, 1.0, 1.0])[2], TAU), 0.001)
```

`tests/game/test_free_counter.gd`:

```gdscript
extends GdUnitTestSuite


func test_set_state_stores_free_and_level() -> void:
	var counter: FreeCounter = auto_free(FreeCounter.new())
	add_child(counter)
	counter.setup(14)
	assert_int(counter.free).is_equal(14)
	counter.set_state(2, Danger.Level.DANGER)
	assert_int(counter.free).is_equal(2)
	assert_int(counter.level).is_equal(Danger.Level.DANGER)


func test_combo_below_two_is_not_shown() -> void:
	var counter: FreeCounter = auto_free(FreeCounter.new())
	add_child(counter)
	counter.setup(14)
	counter.set_combo(1)
	assert_str(counter.combo_text()).is_equal("")
	counter.set_combo(5)
	assert_str(counter.combo_text()).is_equal("×5")
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests/game`
Expected: FAIL; `FreeCounter` not declared; `close_exit` and `desired_rotation` not found.

- [ ] **Step 3: Write the views**

`game/item_view.gd`: replace `_draw()` with:

```gdscript
func _draw() -> void:
	var base := Palette.item_color(color_id)
	for i in 2:
		draw_circle(Vector2.ZERO, RADIUS * (1.6 - i * 0.25), Color(base, 0.08))
	var points := Palette.shape_points(Palette.shape_for(color_id), RADIUS)
	draw_colored_polygon(points, Palette.glow(color_id, 1.3))
```

Replace `game/belt_view.gd` with:

```gdscript
class_name BeltView
extends Node2D
## Draws the track once, empty-slot sockets every frame, a pulsing danger edge,
## and moves pooled ItemViews along the belt.

const TRACK_WIDTH := 112.0
const HAIRLINE := 4.0
const DANGER_WIDTH := 132.0
const SOCKET_RADIUS := 22.0
const SOCKET_FADE_S := 0.12

var _sim: GameSim
var _curve: Curve2D
var _length := 0.0
var _points := PackedVector2Array()
var _views := {}
var _flying: Array[ItemView] = []
var _pool: Array[ItemView] = []
var _sockets: Node2D
var _socket_alpha := PackedFloat32Array()
var _danger_edge: Node2D
var _danger := false
var _pulse_time := 0.0


func _ready() -> void:
	_danger_edge = Node2D.new()
	_danger_edge.show_behind_parent = true
	_danger_edge.visible = false
	_danger_edge.draw.connect(_draw_danger_edge)
	add_child(_danger_edge)
	_sockets = Node2D.new()
	_sockets.draw.connect(_draw_sockets)
	add_child(_sockets)


func bind(sim: GameSim) -> void:
	reset()
	_sim = sim
	_curve = sim.data.track
	_length = _curve.get_baked_length()
	_points = _curve.get_baked_points()
	_socket_alpha = PackedFloat32Array()
	_socket_alpha.resize(sim.belt.slot_count)
	_socket_alpha.fill(1.0)
	set_danger(false)
	sim.item_inserted.connect(_on_item_inserted)
	sim.item_passed.connect(_on_item_passed)
	queue_redraw()
	_danger_edge.queue_redraw()


func reset() -> void:
	for slot in _views.keys():
		release(_views[slot])
	_views.clear()
	for view in _flying.duplicate():
		release(view)
	_flying.clear()


func point_at(belt_position: float) -> Vector2:
	var slots := float(_sim.belt.slot_count)
	return _curve.sample_baked(fposmod(belt_position, slots) / slots * _length)


func item_position(slot: int) -> Vector2:
	return point_at(_sim.belt.slot_position(slot))


func loop_center() -> Vector2:
	var bounds := Rect2(_points[0], Vector2.ZERO)
	for p in _points:
		bounds = bounds.expand(p)
	return bounds.get_center()


## Hands the item in `slot` to the caller, who must call release() when done.
func take(slot: int) -> ItemView:
	var view: ItemView = _views[slot]
	_views.erase(slot)
	_flying.append(view)
	return view


func release(view: ItemView) -> void:
	view.stop()
	view.visible = false
	_flying.erase(view)
	if not _pool.has(view):
		_pool.append(view)


func set_danger(on: bool) -> void:
	_danger = on
	_danger_edge.visible = on
	_pulse_time = 0.0


func _process(delta: float) -> void:
	if _sim == null:
		return
	for slot in _views:
		_views[slot].position = item_position(slot)
	for slot in _socket_alpha.size():
		var target := 0.0 if _sim.belt.get_item(slot) != null else 1.0
		_socket_alpha[slot] = move_toward(_socket_alpha[slot], target, delta / SOCKET_FADE_S)
	_sockets.queue_redraw()
	if _danger:
		_pulse_time += delta
		# Pulse through modulate, so the edge polyline is never rebuilt per frame.
		_danger_edge.modulate.a = 0.35 + 0.5 * (0.5 + 0.5 * sin(_pulse_time * TAU))


func _draw() -> void:
	if _points.size() < 2:
		return
	draw_polyline(_points, Palette.LINE, TRACK_WIDTH + 2.0 * HAIRLINE, true)
	draw_polyline(_points, Palette.BELT, TRACK_WIDTH, true)


func _draw_sockets() -> void:
	if _sim == null:
		return
	for slot in _socket_alpha.size():
		var alpha := _socket_alpha[slot]
		if alpha > 0.01:
			_sockets.draw_arc(item_position(slot), SOCKET_RADIUS, 0.0, TAU, 32, Color(Palette.SOCKET, alpha), HAIRLINE, true)


func _draw_danger_edge() -> void:
	if _points.size() >= 2:
		_danger_edge.draw_polyline(_points, Palette.DANGER, DANGER_WIDTH, true)


func _on_item_inserted(slot: int, item: ItemState) -> void:
	var view := _acquire()
	view.setup(item.color)
	view.position = item_position(slot)
	view.pop_in()
	_views[slot] = view


func _on_item_passed(slot: int, _item: ItemState) -> void:
	if _views.has(slot):
		_views[slot].wobble()


func _acquire() -> ItemView:
	if not _pool.is_empty():
		return _pool.pop_back()
	var view := ItemView.new()
	add_child(view)
	return view
```

Replace `game/bin_view.gd` with:

```gdscript
class_name BinView
extends Node2D
## A colour bin in Minimal Ink: hairline outline, wobbling liquid, shape marker below.
## Redraws only while the liquid is moving.

const SIZE := Vector2(160, 248)
const INSET := 16.0
const RADIUS := 24
const LINE := 4
const WAVE_SEGMENTS := 16
const WAVE_PX := 9.0
const MIN_LIQUID_PX := 2.0
const MARKER_RADIUS := 14.0
const MARKER_GAP := 48.0

var color_id := 0
var target := 6
var count := 0

var _fill := 0.0
var _wobble := 0.0
var _time := 0.0
var _fill_tween: Tween
var _style := StyleBoxFlat.new()


func _ready() -> void:
	set_process(false)


func setup(p_color: int, p_target: int) -> void:
	color_id = p_color
	target = p_target
	count = 0
	_fill = 0.0
	_wobble = 0.0
	scale = Vector2.ONE
	_style.draw_center = false
	_style.border_color = Color(Palette.item_color(color_id), 0.6)
	_style.set_border_width_all(LINE)
	_style.set_corner_radius_all(RADIUS)
	queue_redraw()


func is_full() -> bool:
	return count >= target


## Fill rises over 250 ms; the surface wobbles for 400 ms.
func add_one() -> void:
	count = mini(count + 1, target)
	_wobble = 1.0
	if _fill_tween and _fill_tween.is_valid():
		_fill_tween.kill()
	_fill_tween = create_tween().set_parallel(true)
	_fill_tween.tween_property(self, "_fill", float(count) / target, 0.25) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_fill_tween.tween_property(self, "_wobble", 0.0, 0.4)
	set_process(true)


## 300 ms scale burst when the bin is full.
func burst() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.15, 1.15), 0.12) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE, 0.18)


## Liquid surface polygon inside `inner`. Empty when there is nothing to draw.
static func liquid_polygon(inner: Rect2, fill: float, wobble: float, time: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var height := inner.size.y * fill
	if height < MIN_LIQUID_PX:
		return points
	var top := inner.end.y - height
	# Capping the wave at half the depth keeps it above the floor, so the polygon never self-intersects.
	var amplitude := minf(WAVE_PX * wobble, height * 0.5)
	for k in WAVE_SEGMENTS + 1:
		var x := lerpf(inner.position.x, inner.end.x, float(k) / WAVE_SEGMENTS)
		var y := top + sin(time * 18.0 + k * 0.9) * amplitude
		points.append(Vector2(x, y))
	points.append(inner.end)
	points.append(Vector2(inner.position.x, inner.end.y))
	return points


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	var filling := _fill_tween != null and _fill_tween.is_running()
	if _wobble <= 0.0 and not filling:
		set_process(false)


func _draw() -> void:
	var rect := Rect2(-SIZE / 2.0, SIZE)
	_style.draw(get_canvas_item(), rect)
	var liquid := liquid_polygon(rect.grow(-INSET), _fill, _wobble, _time)
	if not liquid.is_empty():
		var color := Palette.glow(color_id, 1.25) if is_full() else Palette.item_color(color_id)
		draw_colored_polygon(liquid, color)
	var marker := PackedVector2Array()
	for p in Palette.shape_points(Palette.shape_for(color_id), MARKER_RADIUS):
		marker.append(p + Vector2(0.0, SIZE.y / 2.0 + MARKER_GAP))
	draw_colored_polygon(marker, Palette.item_color(color_id))
```

Replace `game/prism_view.gd` with:

```gdscript
class_name PrismView
extends Node2D
## The prism ring in Minimal Ink. Open exits share the ring; the active exit
## points down toward the bins. Full exits shrink away over 200 ms.

const OUTER := 112.0
const INNER := 68.0
const RIM := 150.0
const GAP := 0.06
const LINE := 4.0
## 8 degrees in radians.
const OVERSHOOT := 0.13962634
const CLOSE_S := 0.2

var exits: Array[int] = []
var active_index := 0

var _weights: Array[float] = []
var _from_weights: Array[float] = []
var _closed := {}
var _rotation_tween: Tween
var _weight_tween: Tween
var _combo := 0


func setup(p_exits: Array[int]) -> void:
	_kill(_rotation_tween)
	_kill(_weight_tween)
	exits = p_exits.duplicate()
	active_index = 0
	_combo = 0
	_closed.clear()
	_weights.clear()
	for e in exits:
		_weights.append(1.0)
	rotation = desired_rotation()
	queue_redraw()


## Rotation that puts the active exit at the bottom, using the final (post-animation) layout.
func desired_rotation() -> float:
	return PI / 2.0 - PrismLayout.centers(_final_weights())[active_index]


## Spins clockwise to `index`: 60 ms out to the overshoot, 30 ms back.
func set_active(index: int) -> void:
	active_index = index
	_kill(_rotation_tween)
	var target := PrismLayout.forward_target(rotation, desired_rotation())
	_rotation_tween = create_tween()
	_rotation_tween.tween_property(self, "rotation", target + OVERSHOOT, 0.06) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_rotation_tween.tween_property(self, "rotation", target, 0.03) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	queue_redraw()


func close_exit(color: int) -> void:
	var index := exits.find(color)
	if index < 0 or _closed.has(index):
		return
	_closed[index] = true
	_kill(_weight_tween)
	_from_weights = _weights.duplicate()
	_weight_tween = create_tween()
	_weight_tween.tween_method(_blend_weights, 0.0, 1.0, CLOSE_S)


func set_combo(step: int) -> void:
	_combo = step
	queue_redraw()


func _blend_weights(t: float) -> void:
	var finals := _final_weights()
	for i in _weights.size():
		_weights[i] = lerpf(_from_weights[i], finals[i], t)
	# Keep the active exit at the bottom while the ring re-shares, unless a tap is turning it.
	if _rotation_tween == null or not _rotation_tween.is_running():
		rotation = PrismLayout.nearest_target(rotation, PI / 2.0 - PrismLayout.centers(_weights)[active_index])
	queue_redraw()


func _final_weights() -> Array[float]:
	var finals: Array[float] = []
	for i in exits.size():
		finals.append(0.0 if _closed.has(i) else 1.0)
	return finals


func _draw() -> void:
	if exits.is_empty():
		return
	draw_arc(Vector2.ZERO, RIM, 0.0, TAU, 96, Palette.LINE, LINE, true)
	var centers := PrismLayout.centers(_weights)
	for i in exits.size():
		var half := PrismLayout.half_span(_weights, i)
		var from_angle := centers[i] - half + GAP
		var to_angle := centers[i] + half - GAP
		if to_angle <= from_angle:
			continue
		var points := _ring_segment(from_angle, to_angle)
		if i == active_index:
			draw_colored_polygon(points, Palette.glow(exits[i], 1.6))
		else:
			var outline := points.duplicate()
			outline.append(points[0])
			draw_polyline(outline, Color(Palette.item_color(exits[i]), 0.6), LINE, true)
	if _combo > 1:
		draw_arc(Vector2.ZERO, RIM + 16.0, 0.0, TAU, 96, Color(1, 1, 1, 0.05 * _combo), 6.0, true)


func _ring_segment(from_angle: float, to_angle: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in 17:
		var angle := lerpf(from_angle, to_angle, k / 16.0)
		points.append(Vector2(cos(angle), sin(angle)) * OUTER)
	for k in 17:
		var angle := lerpf(to_angle, from_angle, k / 16.0)
		points.append(Vector2(cos(angle), sin(angle)) * INNER)
	return points


static func _kill(tween: Tween) -> void:
	if tween and tween.is_valid():
		tween.kill()
```

`game/free_counter.gd`:

```gdscript
class_name FreeCounter
extends Node2D
## "FREE SPACES" counter, segment bar and combo, drawn in the centre of the belt loop.

const TEXT_WIDTH := 800.0
const NUMBER_BASELINE := 60.0
const LABEL_BASELINE := 150.0
const BAR_Y := 196.0
const COMBO_BASELINE := 300.0
const BAR_MAX_WIDTH := 560.0
const SEGMENT_MAX := 40.0
const SEGMENT_GAP := 8.0
const SEGMENT_HEIGHT := 12.0
const POP_SCALE := 1.15
const POP_S := 0.16

var free := 0
var slot_count := 1
var combo := 0
var level := Danger.Level.NORMAL

var _label_font: FontVariation
var _tween: Tween


func _ready() -> void:
	_label_font = InkTheme.spaced(InkTheme.SEMIBOLD, InkTheme.LABEL_SPACING)


func setup(p_slot_count: int) -> void:
	slot_count = p_slot_count
	free = p_slot_count
	combo = 0
	level = Danger.Level.NORMAL
	scale = Vector2.ONE
	queue_redraw()


func set_state(p_free: int, p_level: Danger.Level) -> void:
	var changed := p_free != free
	free = p_free
	level = p_level
	if changed:
		if _tween and _tween.is_valid():
			_tween.kill()
		scale = Vector2(POP_SCALE, POP_SCALE)
		_tween = create_tween()
		_tween.tween_property(self, "scale", Vector2.ONE, POP_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	queue_redraw()


func set_combo(step: int) -> void:
	combo = step
	queue_redraw()


func combo_text() -> String:
	return "×%d" % combo if combo >= 2 else ""


func _accent() -> Color:
	match level:
		Danger.Level.WARNING:
			return Palette.WARNING
		Danger.Level.DANGER:
			return Palette.DANGER
	return Palette.TEXT


func _draw() -> void:
	var left := -TEXT_WIDTH / 2.0
	var number_color := Palette.DANGER if level == Danger.Level.DANGER else Palette.TEXT
	draw_string(InkTheme.LIGHT, Vector2(left, NUMBER_BASELINE), str(free), HORIZONTAL_ALIGNMENT_CENTER, TEXT_WIDTH, InkTheme.SIZE_COUNTER, number_color)
	draw_string(_label_font, Vector2(left, LABEL_BASELINE), "FREE SPACES", HORIZONTAL_ALIGNMENT_CENTER, TEXT_WIDTH, InkTheme.SIZE_LABEL, Palette.TEXT_DIM)
	var segment := minf(SEGMENT_MAX, (BAR_MAX_WIDTH + SEGMENT_GAP) / slot_count - SEGMENT_GAP)
	var total := slot_count * (segment + SEGMENT_GAP) - SEGMENT_GAP
	for i in slot_count:
		var color := _accent() if i < free else Palette.SOCKET
		draw_rect(Rect2(-total / 2.0 + i * (segment + SEGMENT_GAP), BAR_Y, segment, SEGMENT_HEIGHT), color)
	var text := combo_text()
	if text != "":
		draw_string(_label_font, Vector2(left, COMBO_BASELINE), text, HORIZONTAL_ALIGNMENT_CENTER, TEXT_WIDTH, InkTheme.SIZE_LABEL, Palette.TEXT_DIM)
```

- [ ] **Step 4: Rewire `game/level.gd`**

Replace `game/level.gd` with:

```gdscript
extends Node2D
## Builds one level from data and wires GameSim signals to views, sound and haptics.
## User args (after `--`): --autoplay, --screenshot=<path>, --screenshot-at=<seconds, default 6>,
## --quit-after=<seconds>.

const BASE_SIZE := Vector2(1080, 1920)
const BIN_Y := 1650.0
const BIN_SPACING := 236.0
const FLIGHT_S := 0.18
const BOT_TAP_INTERVAL := 0.12
const HEARTBEAT_S := 1.0

var _levels: Array[LevelData] = []
var _index := 0
var _sim: GameSim
var _generation := 0
var _belt_view: BeltView
var _free_counter: FreeCounter
var _prism_view: PrismView
var _bins := {}
var _bins_root: Node2D
var _hud: Hud
var _juice: Juice
var _danger := Danger.Level.NORMAL
var _heartbeat := 0.0
var _paused := false
var _autoplay := false
var _bot_cooldown := 0.0


func _ready() -> void:
	RenderingServer.set_default_clear_color(Palette.BACKGROUND)
	_setup_glow()
	_belt_view = BeltView.new()
	add_child(_belt_view)
	_free_counter = FreeCounter.new()
	add_child(_free_counter)
	_prism_view = PrismView.new()
	add_child(_prism_view)
	_bins_root = Node2D.new()
	add_child(_bins_root)
	var camera := Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	# top_level keeps the camera at the viewport origin, so it does not undo vertical centering.
	camera.top_level = true
	add_child(camera)
	var effects := Node2D.new()
	add_child(effects)
	_juice = Juice.new()
	add_child(_juice)
	_juice.setup(camera, effects)
	_hud = Hud.new()
	add_child(_hud)
	_hud.restart_pressed.connect(func() -> void: load_level(_index))
	_hud.prev_pressed.connect(func() -> void: load_level(_index - 1))
	_hud.next_pressed.connect(func() -> void: load_level(_index + 1))
	_hud.star_landed.connect(func(_i: int) -> void: _juice.shake(6.0, 0.25))
	get_viewport().size_changed.connect(_center_vertically)
	_center_vertically()
	_levels = PrototypeLevels.all()
	_read_user_args()
	load_level(0)


func load_level(index: int) -> void:
	_generation += 1
	_juice.reset()
	_index = posmod(index, _levels.size())
	_sim = GameSim.new(_levels[_index])
	_sim.item_sorted.connect(_on_item_sorted)
	_sim.prism_rotated.connect(_on_prism_rotated)
	_sim.bin_filled.connect(_on_bin_filled)
	_sim.combo_changed.connect(_on_combo_changed)
	_sim.belt_pressure_changed.connect(_on_pressure_changed)
	_sim.level_won.connect(_on_level_won)
	_sim.level_lost.connect(_on_level_lost)
	_hud.show_level(_sim.data.number)
	_belt_view.bind(_sim)
	_free_counter.setup(_sim.data.slot_count)
	_free_counter.position = _belt_view.loop_center()
	_prism_view.setup(_sim.prism.exits)
	_prism_view.position = _belt_view.point_at(_sim.prism_point)
	for child in _bins_root.get_children():
		child.queue_free()
	_bins.clear()
	var colors := _sim.data.colors
	var start_x := BASE_SIZE.x / 2.0 - BIN_SPACING * (colors.size() - 1) / 2.0
	for i in colors.size():
		var bin := BinView.new()
		_bins_root.add_child(bin)
		bin.setup(colors[i], _sim.data.bin_target)
		bin.position = Vector2(start_x + BIN_SPACING * i, BIN_Y)
		_bins[colors[i]] = bin
	_heartbeat = 0.0
	_on_pressure_changed(0.0)


func _process(delta: float) -> void:
	if _paused:
		return
	_sim.step(delta)
	if _autoplay:
		_bot_cooldown -= delta
		if _bot_cooldown <= 0.0 and AutoplayBot.wants_tap(_sim):
			_bot_cooldown = BOT_TAP_INTERVAL
			_on_tap()
	if _sim.state == GameSim.State.PLAYING and _danger == Danger.Level.DANGER:
		_heartbeat += delta
		if _heartbeat >= HEARTBEAT_S:
			_heartbeat = 0.0
			Haptics.play(&"pressure")
	else:
		_heartbeat = 0.0


func _unhandled_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null or not touch.pressed:
		return
	var local := make_input_local(touch) as InputEventScreenTouch
	var visible_size := get_viewport_rect().size
	if InputZone.is_play_area(local.position + Vector2(0.0, position.y), visible_size):
		_on_tap()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_paused = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_paused = false


func _on_tap() -> void:
	if _sim.state != GameSim.State.PLAYING:
		return
	_sim.tap()
	Haptics.play(&"tap")
	Audio.play_click()


func _on_prism_rotated(index: int) -> void:
	_prism_view.set_active(index)


func _on_bin_filled(color: int) -> void:
	_prism_view.close_exit(color)


func _on_combo_changed(step: int) -> void:
	_prism_view.set_combo(step)
	_free_counter.set_combo(step)


func _on_pressure_changed(_value: float) -> void:
	var free := _sim.free_slots()
	_danger = Danger.level_for(free, _sim.data.slot_count)
	_free_counter.set_state(free, _danger)
	_belt_view.set_danger(_danger == Danger.Level.DANGER)
	_hud.set_pressure(_sim.belt.pressure())


func _on_item_sorted(slot: int, item: ItemState) -> void:
	var view := _belt_view.take(slot)
	var bin: BinView = _bins[item.color]
	var generation := _generation
	var combo_step := _sim.combo_step()
	var tween := view.animate().set_parallel(true)
	tween.tween_property(view, "position", bin.position + Vector2(0.0, 20.0), FLIGHT_S) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(view, "scale", Vector2(0.75, 1.3), FLIGHT_S * 0.66)
	tween.chain().tween_callback(func() -> void: _on_item_landed(view, bin, generation, combo_step))


func _on_item_landed(view: ItemView, bin: BinView, generation: int, combo_step: int) -> void:
	if generation != _generation:
		return
	_belt_view.release(view)
	bin.add_one()
	_juice.sparks(bin.position + Vector2(0.0, -40.0), bin.color_id)
	Audio.play_sort(bin.color_id, combo_step)
	Haptics.play(&"sort", combo_step)
	if bin.is_full():
		bin.burst()
		Audio.play_bin_full()
		Haptics.play(&"bin_full")


func _on_level_won(stars: int) -> void:
	var generation := _generation
	Haptics.play(&"win")
	Audio.play_win()
	_juice.slow_motion(0.3, 0.6)
	print("level_won stars=%d t=%.1f" % [stars, Time.get_ticks_msec() / 1000.0])
	await get_tree().create_timer(0.6, true, false, true).timeout
	if generation == _generation:
		_hud.show_win(stars)


func _on_level_lost(reason: StringName) -> void:
	var generation := _generation
	Haptics.play(&"lose")
	Audio.play_lose()
	_juice.shake(10.0, 0.3)
	print("level_lost reason=%s t=%.1f" % [reason, Time.get_ticks_msec() / 1000.0])
	await get_tree().create_timer(0.4, true, false, true).timeout
	if generation == _generation:
		_hud.show_lose()


func _center_vertically() -> void:
	position.y = (get_viewport_rect().size.y - BASE_SIZE.y) / 2.0


func _setup_glow() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	environment.glow_enabled = true
	environment.glow_intensity = 0.8
	environment.glow_bloom = 0.1
	environment.glow_hdr_threshold = 1.0
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _read_user_args() -> void:
	var screenshot_path := ""
	var screenshot_at := 6.0
	for arg in OS.get_cmdline_user_args():
		if arg == "--autoplay":
			_autoplay = true
		elif arg.begins_with("--screenshot="):
			screenshot_path = arg.trim_prefix("--screenshot=")
		elif arg.begins_with("--screenshot-at="):
			screenshot_at = float(arg.trim_prefix("--screenshot-at="))
		elif arg.begins_with("--quit-after="):
			_quit_later(float(arg.trim_prefix("--quit-after=")))
	if screenshot_path != "":
		_take_screenshot_later(screenshot_path, screenshot_at)


func _take_screenshot_later(path: String, seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	# With HDR 2D the viewport holds linear colour; the screen gets an sRGB conversion, so match it.
	if get_viewport().use_hdr_2d:
		for y in image.get_height():
			for x in image.get_width():
				image.set_pixel(x, y, image.get_pixel(x, y).linear_to_srgb())
	image.save_png(path)
	print("screenshot saved %s" % path)
	get_tree().quit()


func _quit_later(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
	get_tree().quit()
```

- [ ] **Step 5: Run tests**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 6: Run the game, screenshot, soak**

```bash
mkdir -p "$SHOT"
"$GODOT" --path . -- --autoplay --screenshot="$SHOT/plan2-task4.png" --screenshot-at=12 2>&1 | grep -aE "ERROR|screenshot"
"$GODOT" --path . -- --autoplay --quit-after=60 2>&1 | grep -aE "level_won|level_lost|ERROR"
```

Open the screenshot with the Read tool. Expected: black background, dark track with hairline edges, sockets on empty slots, the FREE SPACES number in the loop with a segment bar, the prism ring with a filled active exit and outlined others, and thin-outlined bins. The soak prints `level_won` with no `ERROR` lines.

- [ ] **Step 7: Commit**

```bash
git add game tests
git commit -m "feat: restyle world views in Minimal Ink and add free counter"
```

---

### Task 5: HUD, pause sheet, result screens and continue

**Files:**
- Modify: `game/logic/game_sim.gd`, `game/input_zone.gd`, `game/belt_view.gd`, `autoload/haptics.gd`, `ui/hud/hud.gd` (replace), `game/level.gd`
- Create: `ui/hud/star_row.gd`, `ui/hud/pause_icon.gd`, `ui/hud/result_format.gd`, `ui/hud/safe_area.gd`
- Test: `tests/logic/test_game_sim_continue.gd`, `tests/game/test_input_zone.gd` (replace), `tests/ui/test_result_format.gd`, `tests/ui/test_safe_area.gd`, `tests/ui/test_hud.gd` (replace), `tests/autoload/test_haptics.gd` (update)

**Interfaces:**
- Consumes: `InkTheme`, `Palette` (Task 3), `GameSim` stats (Task 1).
- Produces:
  - `GameSim.continue_used: bool`, `GameSim.CONTINUE_CLEARS := 3`, `signal item_removed(slot: int)`, `continue_after_loss() -> bool`.
  - `InputZone.TOP_HUD := 220.0`, `InputZone.is_play_area(position: Vector2, top_inset: float) -> bool`.
  - `SafeArea.top_inset(safe: Rect2i, window: Vector2i, viewport: Vector2) -> float`.
  - `ResultFormat.time(seconds: float) -> String`, `closest_call(free: int) -> String`, `combo(best: int) -> String`, `progress(sorted: int, total: int) -> String`.
  - `Haptics` event `&"star"`: `[[15, 0.6, 0]]`.
  - `Hud` signals `restart_pressed`, `prev_pressed`, `next_pressed`, `continue_pressed`, `replay_tutorial_pressed`, `paused_changed(paused: bool)`, `star_landed(index: int)`; fields `top_inset: float`; methods `show_level(number: int)`, `show_win(stars: int, stats: Dictionary)` with keys `closest_call: int`, `best_combo: int`, `time_s: float`, `show_lose(sorted: int, total: int, can_continue: bool)`, `hide_overlay()`, `set_paused(paused: bool)`. `set_pressure` is removed.
  - `StarRow.land(index: int) -> Signal`, `StarRow.earned_count() -> int`.

- [ ] **Step 1: Write the failing tests**

`tests/logic/test_game_sim_continue.gd`:

```gdscript
extends GdUnitTestSuite


func _lost_sim() -> GameSim:
	var sequence: Array[int] = [1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0]
	var sim := GameSim.new(TestLevels.make([0, 1], 4, 6, sequence, 0.25))
	TestLevels.run(sim, 10.0)
	return sim


func test_continue_clears_three_and_resumes() -> void:
	var sim := _lost_sim()
	assert_int(sim.state).is_equal(GameSim.State.LOST)
	var removed: Array[int] = []
	sim.item_removed.connect(func(slot: int) -> void: removed.append(slot))
	assert_bool(sim.continue_after_loss()).is_true()
	assert_int(sim.state).is_equal(GameSim.State.PLAYING)
	assert_int(removed.size()).is_equal(3)
	assert_int(sim.free_slots()).is_equal(3)


func test_continue_only_once_and_only_after_loss() -> void:
	var playing := GameSim.new(TestLevels.make([0, 1], 8, 6, [0], 100.0))
	assert_bool(playing.continue_after_loss()).is_false()
	var sim := _lost_sim()
	assert_bool(sim.continue_after_loss()).is_true()
	TestLevels.run(sim, 10.0)
	assert_int(sim.state).is_equal(GameSim.State.LOST)
	assert_bool(sim.continue_after_loss()).is_false()
```

Replace `tests/game/test_input_zone.gd` with:

```gdscript
extends GdUnitTestSuite


func test_taps_below_the_top_bar_are_play_taps() -> void:
	assert_bool(InputZone.is_play_area(Vector2(540, 900), 0.0)).is_true()
	assert_bool(InputZone.is_play_area(Vector2(540, 1850), 0.0)).is_true()


func test_taps_in_hud_zones_are_ignored() -> void:
	assert_bool(InputZone.is_play_area(Vector2(540, 100), 0.0)).is_false()


func test_top_zone_grows_with_the_safe_area() -> void:
	assert_bool(InputZone.is_play_area(Vector2(540, 300), 120.0)).is_false()
	assert_bool(InputZone.is_play_area(Vector2(540, 400), 120.0)).is_true()
```

`tests/ui/test_result_format.gd`:

```gdscript
extends GdUnitTestSuite


func test_time_is_minutes_and_seconds() -> void:
	assert_str(ResultFormat.time(72.4)).is_equal("1:12")
	assert_str(ResultFormat.time(9.0)).is_equal("0:09")


func test_closest_call_combo_and_progress() -> void:
	assert_str(ResultFormat.closest_call(3)).is_equal("3 free")
	assert_str(ResultFormat.combo(9)).is_equal("×9")
	assert_str(ResultFormat.progress(18, 24)).is_equal("18 of 24 sorted")
```

`tests/ui/test_safe_area.gd`:

```gdscript
extends GdUnitTestSuite


func test_notch_inset_scales_to_viewport() -> void:
	# Phone 1080x2340 window, viewport 1080x2340, notch 120 px.
	var inset := SafeArea.top_inset(Rect2i(0, 120, 1080, 2220), Vector2i(1080, 2340), Vector2(1080, 2340))
	assert_float(inset).is_equal_approx(120.0, 0.001)
	# Same phone, viewport scaled to half the pixels.
	inset = SafeArea.top_inset(Rect2i(0, 120, 1080, 2220), Vector2i(1080, 2340), Vector2(540, 1170))
	assert_float(inset).is_equal_approx(60.0, 0.001)


func test_no_notch_gives_zero_inset() -> void:
	assert_float(SafeArea.top_inset(Rect2i(0, 0, 1080, 2340), Vector2i(1080, 2340), Vector2(1080, 2340))).is_equal(0.0)
	assert_float(SafeArea.top_inset(Rect2i(0, 50, 0, 0), Vector2i(0, 0), Vector2(1080, 1920))).is_equal(0.0)
```

Replace `tests/ui/test_hud.gd` with:

```gdscript
extends GdUnitTestSuite


func _hud() -> Hud:
	var hud: Hud = auto_free(Hud.new())
	add_child(hud)
	return hud


func test_stars_stop_landing_after_the_next_level_shows() -> void:
	var hud := _hud()
	var landed: Array[int] = []
	hud.star_landed.connect(func(i: int) -> void: landed.append(i))
	hud.show_win(3, {"closest_call": 3, "best_combo": 9, "time_s": 72.0})
	hud.show_level(2)
	await await_millis(1000)
	assert_array(landed).is_empty()


func test_win_lands_every_earned_star() -> void:
	var hud := _hud()
	var landed: Array[int] = []
	hud.star_landed.connect(func(i: int) -> void: landed.append(i))
	hud.show_win(2, {"closest_call": 3, "best_combo": 9, "time_s": 72.0})
	await await_millis(1200)
	assert_array(landed).contains_exactly([0, 1])


func test_sheet_actions_unpause_first() -> void:
	var hud := _hud()
	var order: Array[String] = []
	hud.paused_changed.connect(func(p: bool) -> void: order.append("paused=%s" % p))
	hud.restart_pressed.connect(func() -> void: order.append("restart"))
	hud.set_paused(true)
	hud.sheet_action(&"restart")
	assert_array(order).contains_exactly(["paused=true", "paused=false", "restart"])
```

In `tests/autoload/test_haptics.gd`, inside `test_patterns_match_design_doc`, add:

```gdscript
	assert_array(h.pattern_for(&"star")).is_equal([[15, 0.6, 0]])
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh`
Expected: FAIL; `ResultFormat`, `SafeArea` not declared; `continue_after_loss`, `sheet_action`, `set_paused` not found; `is_play_area` argument mismatch; `star` pattern empty.

- [ ] **Step 3: Write the logic and helpers**

In `game/logic/game_sim.gd`:
- Add `signal item_removed(slot: int)` after `signal level_lost(reason: StringName)`.
- Add `const CONTINUE_CLEARS := 3` after `const MAX_COMBO_STEP := 8`.
- Add `var continue_used := false` after `var min_free: int`.
- Append:

```gdscript
## Clears the items nearest the feeder and resumes play. Once per attempt, only after a loss.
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
		belt.clear_slot(slots[i])
		item_removed.emit(slots[i])
	state = State.PLAYING
	_update_pressure()
	return true


func _distance_to_feeder(slot: int) -> float:
	var d := fposmod(belt.slot_position(slot) - _feeder_point, belt.slot_count)
	return minf(d, belt.slot_count - d)
```

Replace `game/input_zone.gd` with:

```gdscript
class_name InputZone
extends RefCounted
## Taps in the top bar must not rotate the prism.

const TOP_HUD := 220.0


static func is_play_area(position: Vector2, top_inset: float) -> bool:
	return position.y > TOP_HUD + top_inset
```

In `game/belt_view.gd`, in `bind()`, after `sim.item_passed.connect(_on_item_passed)`, add:

```gdscript
	sim.item_removed.connect(_on_item_removed)
```

and append:

```gdscript
func _on_item_removed(slot: int) -> void:
	if not _views.has(slot):
		return
	var view: ItemView = _views[slot]
	_views.erase(slot)
	_flying.append(view)
	var tween := view.animate()
	tween.tween_property(view, "scale", Vector2.ZERO, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: release(view))
```

In `autoload/haptics.gd`, add to `PATTERNS`:

```gdscript
	&"star": [[15, 0.6, 0]],
```

`ui/hud/result_format.gd`:

```gdscript
class_name ResultFormat
extends RefCounted
## Text for the result screens.


static func time(seconds: float) -> String:
	var total := roundi(seconds)
	return "%d:%02d" % [floori(total / 60.0), total % 60]


static func closest_call(free: int) -> String:
	return "%d free" % free


static func combo(best: int) -> String:
	return "×%d" % best


static func progress(sorted: int, total: int) -> String:
	return "%d of %d sorted" % [sorted, total]
```

`ui/hud/safe_area.gd`:

```gdscript
class_name SafeArea
extends RefCounted
## Converts the display safe area (window pixels) into a top inset in viewport units.


static func top_inset(safe: Rect2i, window: Vector2i, viewport: Vector2) -> float:
	if window.y <= 0 or safe.position.y <= 0:
		return 0.0
	return safe.position.y * viewport.y / window.y
```

`ui/hud/star_row.gd`:

```gdscript
class_name StarRow
extends Control
## Three stars; earned stars land with a scale-in and glow.

const SIZE := Vector2(560, 200)
const RADIUS := 56.0
const BIG := 1.35
const SPACING := 190.0
const LAND_S := 0.25

var _scales: Array[float] = [1.0, 1.0, 1.0]
var _earned: Array[bool] = [false, false, false]


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func earned_count() -> int:
	return _earned.count(true)


func land(index: int) -> Signal:
	_earned[index] = true
	_scales[index] = 2.2
	var tween := create_tween()
	tween.tween_method(_set_star_scale.bind(index), 2.2, 1.0, LAND_S) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween.finished


func _set_star_scale(value: float, index: int) -> void:
	_scales[index] = value
	queue_redraw()


static func star_points(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		var r := radius if i % 2 == 0 else radius * 0.42
		var angle := -PI / 2.0 + i * PI / 5.0
		points.append(Vector2(cos(angle), sin(angle)) * r)
	return points


func _draw() -> void:
	var center := size / 2.0
	for i in 3:
		var base := RADIUS * (BIG if i == 1 else 1.0) * _scales[i]
		var offset := center + Vector2((i - 1) * SPACING, -12.0 if i == 1 else 0.0)
		var points := star_points(base)
		for k in points.size():
			points[k] += offset
		if _earned[i]:
			draw_colored_polygon(points, Palette.glow(1, 1.5))
		else:
			var outline := points.duplicate()
			outline.append(points[0])
			draw_polyline(outline, Palette.LINE, InkTheme.LINE, true)
```

`ui/hud/pause_icon.gd`:

```gdscript
class_name PauseIcon
extends Button
## Round pause button: hairline circle with two bars.

const RADIUS := 44.0


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(RADIUS * 2.0 + 24.0, RADIUS * 2.0 + 24.0)


func _draw() -> void:
	var c := size / 2.0
	draw_arc(c, RADIUS, 0.0, TAU, 64, Palette.LINE, InkTheme.LINE, true)
	draw_rect(Rect2(c + Vector2(-14, -18), Vector2(9, 36)), Palette.TEXT_DIM)
	draw_rect(Rect2(c + Vector2(5, -18), Vector2(9, 36)), Palette.TEXT_DIM)
```

- [ ] **Step 4: Write the HUD**

Replace `ui/hud/hud.gd` with:

```gdscript
class_name Hud
extends CanvasLayer
## Minimal Ink HUD: level number, pause button and sheet, win and lose screens,
## and an fps meter in debug builds.

signal restart_pressed
signal prev_pressed
signal next_pressed
signal continue_pressed
signal replay_tutorial_pressed
signal paused_changed(paused: bool)
signal star_landed(index: int)

const SIDE := 88.0
const TOP := 96.0
const RESULT_FADE_S := 0.3
const RESULT_RISE := 24.0
const BUTTON_SIZE := Vector2(760, 176)
const FRAME_WINDOW := 120

var top_inset := 0.0

var _root: Control
var _level_label: Label
var _fps_label: Label
var _sheet: ColorRect
var _result: ColorRect
var _result_box: VBoxContainer
var _overlay_generation := 0
var _frame_ms := PackedFloat32Array()
var _last_usec := 0
var _fps_refresh := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	top_inset = SafeArea.top_inset(DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(), get_viewport().get_visible_rect().size)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = InkTheme.build()
	add_child(_root)
	_build_top()
	_build_sheet()
	_build_result()
	_last_usec = Time.get_ticks_usec()


func show_level(number: int) -> void:
	_level_label.text = "%02d" % number
	hide_overlay()


func show_win(stars: int, stats: Dictionary) -> void:
	var generation := _open_result()
	var closest: int = stats["closest_call"]
	var best: int = stats["best_combo"]
	var seconds: float = stats["time_s"]
	_result_box.add_child(InkTheme.caps_label("Level %s" % _level_label.text, Palette.TEXT_DIM))
	_result_box.add_child(InkTheme.title("Cleared"))
	var star_row := StarRow.new()
	_result_box.add_child(star_row)
	_result_box.add_child(_hairline())
	_result_box.add_child(_stat_row("Closest call", ResultFormat.closest_call(closest)))
	_result_box.add_child(_stat_row("Best combo", ResultFormat.combo(best)))
	_result_box.add_child(_stat_row("Time", ResultFormat.time(seconds)))
	_result_box.add_child(_spacer(48))
	_result_box.add_child(_button("Next level", &"", next_pressed))
	_result_box.add_child(_button("Replay", &"TextButton", restart_pressed))
	await get_tree().process_frame
	for i in stars:
		if generation != _overlay_generation:
			return
		await star_row.land(i)
		if generation != _overlay_generation:
			return
		star_landed.emit(i)


func show_lose(sorted: int, total: int, can_continue: bool) -> void:
	_open_result()
	_result_box.add_child(InkTheme.caps_label("Level %s" % _level_label.text, Palette.TEXT_DIM))
	_result_box.add_child(InkTheme.title("Belt full"))
	_result_box.add_child(InkTheme.body(ResultFormat.progress(sorted, total), Palette.TEXT_DIM))
	_result_box.add_child(_progress_line(float(sorted) / maxi(total, 1)))
	_result_box.add_child(_spacer(96))
	_result_box.add_child(_button("Try again", &"", restart_pressed))
	if can_continue:
		_result_box.add_child(_button("▶  Clear 3 spaces", &"OutlineButton", continue_pressed))


func hide_overlay() -> void:
	_overlay_generation += 1
	_result.visible = false
	_sheet.visible = false


func set_paused(paused: bool) -> void:
	_sheet.visible = paused
	paused_changed.emit(paused)


## Runs a pause-sheet action: always unpauses first, then emits the action.
func sheet_action(action: StringName) -> void:
	set_paused(false)
	match action:
		&"restart":
			restart_pressed.emit()
		&"prev":
			prev_pressed.emit()
		&"next":
			next_pressed.emit()
		&"replay_tutorial":
			replay_tutorial_pressed.emit()


func _process(delta: float) -> void:
	if _fps_label == null:
		return
	var now := Time.get_ticks_usec()
	_frame_ms.append((now - _last_usec) / 1000.0)
	_last_usec = now
	if _frame_ms.size() > FRAME_WINDOW:
		_frame_ms.remove_at(0)
	_fps_refresh -= delta
	if _fps_refresh <= 0.0:
		_fps_refresh = 0.5
		var worst := 0.0
		for ms in _frame_ms:
			worst = maxf(worst, ms)
		_fps_label.text = "%d fps · %.1f ms" % [Engine.get_frames_per_second(), worst]


func _build_top() -> void:
	var y := TOP + top_inset
	_level_label = Label.new()
	_level_label.add_theme_font_override("font", InkTheme.SEMIBOLD)
	_level_label.add_theme_font_size_override("font_size", InkTheme.SIZE_BODY)
	_level_label.position = Vector2(SIDE, y - 36.0)
	_root.add_child(_level_label)
	var line := ColorRect.new()
	line.color = Palette.LINE
	line.position = Vector2(SIDE + 96.0, y)
	line.size = Vector2(300.0, InkTheme.LINE)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(line)
	var pause := PauseIcon.new()
	_root.add_child(pause)
	_anchor(pause, Vector2(1.0, 0.0), Rect2(-SIDE - 112.0, y - 56.0, 112.0, 112.0))
	pause.pressed.connect(func() -> void: set_paused(true))
	if OS.is_debug_build():
		_fps_label = Label.new()
		_fps_label.add_theme_font_size_override("font_size", 28)
		_fps_label.add_theme_color_override("font_color", Palette.TEXT_DIM)
		_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_root.add_child(_fps_label)
		_anchor(_fps_label, Vector2(1.0, 0.0), Rect2(-SIDE - 520.0, y + 70.0, 520.0, 40.0))


func _build_sheet() -> void:
	_sheet = _dim_layer(0.9)
	var box := _centered_box()
	_sheet.add_child(box)
	box.add_child(InkTheme.caps_label("Paused", Palette.TEXT_DIM))
	box.add_child(_spacer(48))
	box.add_child(_sheet_button("Resume", &"", &"resume"))
	box.add_child(_sheet_button("Restart", &"OutlineButton", &"restart"))
	box.add_child(_sheet_button("Previous level", &"TextButton", &"prev"))
	box.add_child(_sheet_button("Next level", &"TextButton", &"next"))
	if OS.is_debug_build():
		box.add_child(_sheet_button("Replay tutorial", &"TextButton", &"replay_tutorial"))


func _build_result() -> void:
	_result = _dim_layer(0.92)
	_result_box = _centered_box()
	_result.add_child(_result_box)


func _open_result() -> int:
	_overlay_generation += 1
	for child in _result_box.get_children():
		child.queue_free()
	_result.visible = true
	_result.modulate.a = 0.0
	# The whole layer rises from a fixed offset, so reopening mid-animation never drifts.
	_result.position.y = RESULT_RISE
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_result, "modulate:a", 1.0, RESULT_FADE_S)
	tween.tween_property(_result, "position:y", 0.0, RESULT_FADE_S) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return _overlay_generation


func _dim_layer(alpha: float) -> ColorRect:
	var layer := ColorRect.new()
	layer.color = Color(Palette.BACKGROUND, alpha)
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.visible = false
	_root.add_child(layer)
	return layer


func _centered_box() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 32)
	_anchor(box, Vector2(0.5, 0.5), Rect2(-420, -760, 840, 1520))
	return box


func _button(text: String, variation: StringName, pressed_signal: Signal) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.custom_minimum_size = BUTTON_SIZE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void: pressed_signal.emit())
	return button


func _sheet_button(text: String, variation: StringName, action: StringName) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.custom_minimum_size = BUTTON_SIZE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	if action == &"resume":
		button.pressed.connect(func() -> void: set_paused(false))
	else:
		button.pressed.connect(func() -> void: sheet_action(action))
	return button


func _stat_row(label: String, value: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(600, 0)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var left := InkTheme.caps_label(label, Palette.TEXT_DIM)
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var right := InkTheme.body(value, Palette.TEXT)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(right)
	return row


func _hairline() -> ColorRect:
	var line := ColorRect.new()
	line.color = Palette.LINE
	line.custom_minimum_size = Vector2(600, InkTheme.LINE)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return line


func _progress_line(share: float) -> Control:
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(480, 12)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.draw.connect(func() -> void:
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Palette.SOCKET)
		bar.draw_rect(Rect2(Vector2.ZERO, Vector2(bar.size.x * clampf(share, 0.0, 1.0), bar.size.y)), Palette.TEXT))
	return bar


func _spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	return spacer


## Pins `control` to one anchor point; `rect` is the offset box around that point.
static func _anchor(control: Control, anchor: Vector2, rect: Rect2) -> void:
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.end.x
	control.offset_bottom = rect.end.y
```

- [ ] **Step 5: Wire the HUD into `game/level.gd`**

In `_ready()`, replace the four `_hud...connect` lines with:

```gdscript
	_hud.restart_pressed.connect(func() -> void: load_level(_index))
	_hud.prev_pressed.connect(func() -> void: load_level(_index - 1))
	_hud.next_pressed.connect(func() -> void: load_level(_index + 1))
	_hud.continue_pressed.connect(_on_continue_pressed)
	_hud.paused_changed.connect(func(paused: bool) -> void: get_tree().paused = paused)
	_hud.star_landed.connect(func(_i: int) -> void:
		_juice.shake(6.0, 0.25)
		Haptics.play(&"star"))
```

In `_on_pressure_changed`, delete the line `_hud.set_pressure(_sim.belt.pressure())`.

Replace `_unhandled_input` with:

```gdscript
func _unhandled_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null or not touch.pressed:
		return
	if InputZone.is_play_area(touch.position, _hud.top_inset):
		_on_tap()
```

In `_on_level_won`, replace `_hud.show_win(stars)` with:

```gdscript
		_hud.show_win(stars, {"closest_call": _sim.min_free, "best_combo": _sim.best_combo, "time_s": _sim.elapsed})
```

In `_on_level_lost`, replace `_hud.show_lose()` with:

```gdscript
		_hud.show_lose(_sim.sorted_count, _sim.total_items(), not _sim.continue_used)
```

Append:

```gdscript
func _on_continue_pressed() -> void:
	if _sim.continue_after_loss():
		_hud.hide_overlay()
```

In `load_level()`, add as its first line:

```gdscript
	get_tree().paused = false
```

- [ ] **Step 6: Run tests**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 7: Screenshot the win and lose screens**

```bash
T=$("$GODOT" --path . -- --autoplay --quit-after=60 2>&1 | sed -n 's/.*level_won stars=[0-9] t=\([0-9.]*\).*/\1/p' | head -1)
"$GODOT" --path . -- --autoplay --screenshot="$SHOT/plan2-win.png" --screenshot-at=$(echo "$T + 2" | bc) 2>&1 | grep -aE "ERROR|screenshot"
```

Open `plan2-win.png` with the Read tool. Expected: "LEVEL 01", a thin "Cleared", stars, three stat rows, a white "Next level" pill and a grey "Replay".

- [ ] **Step 8: Commit**

```bash
git add game ui autoload tests
git commit -m "feat: add Minimal Ink HUD, pause sheet, result screens and continue"
```

---

### Task 6: Tutorial, progress store and new-element banners

**Files:**
- Modify: `game/logic/game_sim.gd`, `game/level.gd`
- Create: `ui/tutorial/tutorial_controller.gd`, `ui/tutorial/tutorial_overlay.gd`, `ui/tutorial/spotlight.gdshader`, `ui/tutorial/banner.gd`, `ui/tutorial/banners.gd`, `game/progress_store.gd`
- Test: `tests/ui/test_tutorial_controller.gd`, `tests/game/test_progress_store.gd`, `tests/ui/test_banners.gd`, `tests/logic/test_game_sim.gd` (append)

**Interfaces:**
- Consumes: `GameSim.next_item_slot()`, `distance_to_prism()` (Task 1), `InkTheme` (Task 3), `Hud.replay_tutorial_pressed` (Task 5).
- Produces:
  - `GameSim.hold: bool` (true freezes the belt, feeder and clock; taps still rotate).
  - `TutorialController`: signals `step_changed(step: int)`, `time_scale_requested(scale: float)`, `finished`; `const APPROACH_SLOTS := 1.5`, `SLOW_SCALE := 0.4`, `HINT_S := 2.0`; fields `step: int` (0 idle, 1 tap, 2 match, 3 bins, 4 belt), `watched_slot: int`, `active: bool`; methods `start(sim: GameSim)`, `update(real_delta: float)`, `on_sort_landed()`, `finish_now()` (completes; emits `finished`), `abort()` (stops without emitting `finished`, so a reload never marks the tutorial done).
  - `ProgressStore.new(path := ProgressStore.PATH)`; fields `tutorial_done: bool`, `seen_banners: Array[String]`; `write()`, `mark_tutorial_done()`, `has_seen(id: String) -> bool`, `mark_seen(id: String)`, `reset()`.
  - `Banners.for_level(levels: Array[LevelData], index: int) -> Array[Dictionary]` with keys `id: String`, `text: String`.
  - `TutorialOverlay`: `show_step(step: int)`, `set_spotlight(center: Vector2, radius: float)`, `set_text_y(y: float)`, `set_arrow(from: Vector2, to: Vector2)`, `set_ripple(at: Vector2)`.
  - `Banner`: `show_text(text: String, y: float)`.

- [ ] **Step 1: Write the failing tests**

Append to `tests/logic/test_game_sim.gd`:

```gdscript
func test_hold_freezes_belt_feeder_and_clock() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [0], 100.0))
	sim.hold = true
	TestLevels.run(sim, 3.0)
	assert_float(sim.belt.offset).is_equal(0.0)
	assert_float(sim.elapsed).is_equal(0.0)
	assert_int(sim.belt.occupied_count()).is_equal(0)
	sim.tap()
	assert_int(sim.prism.active_index).is_equal(1)
```

`tests/ui/test_tutorial_controller.gd`:

```gdscript
extends GdUnitTestSuite

var _scales: Array[float] = []
var _steps: Array[int] = []


func _start(sequence: Array[int], interval := 1.0) -> Array:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 3, sequence, interval))
	var tutorial := TutorialController.new()
	_scales = []
	_steps = []
	tutorial.time_scale_requested.connect(func(s: float) -> void: _scales.append(s))
	tutorial.step_changed.connect(func(s: int) -> void: _steps.append(s))
	tutorial.start(sim)
	return [sim, tutorial]


func _run(sim: GameSim, tutorial: TutorialController, seconds: float) -> void:
	var steps := roundi(seconds / TestLevels.STEP)
	for i in steps:
		sim.step(TestLevels.STEP)
		tutorial.update(TestLevels.STEP)


func test_starts_on_step_one_with_the_belt_held() -> void:
	var pair := _start([0, 0, 0, 1, 1, 1])
	var sim: GameSim = pair[0]
	var tutorial: TutorialController = pair[1]
	assert_int(tutorial.step).is_equal(1)
	assert_bool(sim.hold).is_true()


func test_tap_releases_hold() -> void:
	var pair := _start([0, 0, 0, 1, 1, 1])
	var sim: GameSim = pair[0]
	var tutorial: TutorialController = pair[1]
	sim.tap()
	assert_bool(sim.hold).is_false()
	assert_int(tutorial.step).is_equal(0)


func test_full_happy_path() -> void:
	var pair := _start([0, 0, 0, 1, 1, 1])
	var sim: GameSim = pair[0]
	var tutorial: TutorialController = pair[1]
	sim.tap()
	sim.tap()
	# First item: inserted at t=1 into slot 3, 1.5 slots from the prism at t=3.5, sorted at t=5.
	_run(sim, tutorial, 3.5)
	assert_int(tutorial.step).is_equal(2)
	assert_array(_scales).contains_exactly([0.4])
	_run(sim, tutorial, 1.5)
	assert_int(tutorial.step).is_equal(0)
	assert_array(_scales).contains_exactly([0.4, 1.0])
	tutorial.on_sort_landed()
	assert_int(tutorial.step).is_equal(3)
	tutorial.update(2.0)
	assert_int(tutorial.step).is_equal(0)
	tutorial.on_sort_landed()
	tutorial.on_sort_landed()
	assert_int(tutorial.step).is_equal(4)
	var finished := [false]
	tutorial.finished.connect(func() -> void: finished[0] = true)
	tutorial.update(2.0)
	assert_bool(finished[0]).is_true()
	assert_bool(tutorial.active).is_false()


func test_missed_item_repeats_step_two() -> void:
	# A 100 s feed interval keeps a single item on the belt.
	var pair := _start([0, 0, 0, 1, 1, 1], 100.0)
	var sim: GameSim = pair[0]
	var tutorial: TutorialController = pair[1]
	# One tap leaves the prism on colour 1, so the colour-0 item passes at t=5.
	sim.tap()
	_run(sim, tutorial, 5.0)
	assert_int(tutorial.step).is_equal(0)
	assert_array(_scales).contains_exactly([0.4, 1.0])
	# One lap later (8 s at 1 slot/s) the same item approaches again.
	_run(sim, tutorial, 6.5)
	assert_int(tutorial.step).is_equal(2)


func test_finish_now_restores_time_scale() -> void:
	var pair := _start([0, 0, 0, 1, 1, 1])
	var sim: GameSim = pair[0]
	var tutorial: TutorialController = pair[1]
	sim.tap()
	sim.tap()
	_run(sim, tutorial, 3.5)
	tutorial.finish_now()
	assert_float(_scales[-1]).is_equal(1.0)
	assert_bool(sim.hold).is_false()
	assert_bool(tutorial.active).is_false()


func test_abort_does_not_finish() -> void:
	var pair := _start([0, 0, 0, 1, 1, 1])
	var tutorial: TutorialController = pair[1]
	var finished := [false]
	tutorial.finished.connect(func() -> void: finished[0] = true)
	tutorial.abort()
	assert_bool(finished[0]).is_false()
	assert_bool(tutorial.active).is_false()
```

`tests/game/test_progress_store.gd`:

```gdscript
extends GdUnitTestSuite

const PATH := "user://test_progress.cfg"


func before_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_missing_file_gives_defaults() -> void:
	var store := ProgressStore.new(PATH)
	assert_bool(store.tutorial_done).is_false()
	assert_array(store.seen_banners).is_empty()


func test_round_trip() -> void:
	var store := ProgressStore.new(PATH)
	store.mark_tutorial_done()
	store.mark_seen("color_2")
	var again := ProgressStore.new(PATH)
	assert_bool(again.tutorial_done).is_true()
	assert_bool(again.has_seen("color_2")).is_true()
	assert_bool(again.has_seen("color_3")).is_false()


func test_reset_clears_everything() -> void:
	var store := ProgressStore.new(PATH)
	store.mark_tutorial_done()
	store.mark_seen("color_2")
	store.reset()
	var again := ProgressStore.new(PATH)
	assert_bool(again.tutorial_done).is_false()
	assert_array(again.seen_banners).is_empty()
```

`tests/ui/test_banners.gd`:

```gdscript
extends GdUnitTestSuite


func _level(colors: Array[int]) -> LevelData:
	var data := LevelData.new()
	data.colors = colors
	return data


func test_first_level_has_no_banner() -> void:
	var levels: Array[LevelData] = [_level([0, 1]), _level([0, 1, 2])]
	assert_array(Banners.for_level(levels, 0)).is_empty()


func test_new_colour_gets_a_banner() -> void:
	var levels: Array[LevelData] = [_level([0, 1]), _level([0, 1, 2]), _level([0, 1, 2, 3])]
	var banners := Banners.for_level(levels, 1)
	assert_int(banners.size()).is_equal(1)
	assert_str(banners[0]["id"]).is_equal("color_2")
	assert_str(banners[0]["text"]).is_equal("New colour: green ■")
	assert_str(Banners.for_level(levels, 2)[0]["id"]).is_equal("color_3")
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh`
Expected: FAIL; `TutorialController`, `ProgressStore`, `Banners` not declared; `hold` not found.

- [ ] **Step 3: Write the logic**

In `game/logic/game_sim.gd`, add after `var continue_used := false`:

```gdscript
## True freezes the belt, the feeder and the clock (tutorial step 1). Taps still rotate.
var hold := false
```

and in `step()`, replace the first two lines (`if state != State.PLAYING:` and its `return`) with:

```gdscript
	if state != State.PLAYING or hold:
		return
```

`ui/tutorial/tutorial_controller.gd`:

```gdscript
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
```

`game/progress_store.gd`:

```gdscript
class_name ProgressStore
extends RefCounted
## Device-local tutorial and banner progress. The full Save service replaces this later.

const PATH := "user://progress.cfg"

var path: String
var tutorial_done := false
var seen_banners: Array[String] = []


func _init(p_path := PATH) -> void:
	path = p_path
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	tutorial_done = config.get_value("tutorial", "done", false)
	var seen: Array = config.get_value("banners", "seen", [])
	for id in seen:
		seen_banners.append(str(id))


func write() -> void:
	var config := ConfigFile.new()
	config.set_value("tutorial", "done", tutorial_done)
	config.set_value("banners", "seen", seen_banners)
	config.save(path)


func mark_tutorial_done() -> void:
	tutorial_done = true
	write()


func has_seen(id: String) -> bool:
	return seen_banners.has(id)


func mark_seen(id: String) -> void:
	if not seen_banners.has(id):
		seen_banners.append(id)
		write()


func reset() -> void:
	tutorial_done = false
	seen_banners.clear()
	write()
```

`ui/tutorial/banners.gd`:

```gdscript
class_name Banners
extends RefCounted
## Which one-time banners a level shows: colours not used by any earlier level.

const COLOR_NAMES := ["red", "yellow", "green", "blue"]
const GLYPHS := ["●", "▲", "■", "⬢"]


static func for_level(levels: Array[LevelData], index: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if index <= 0:
		return result
	var seen := {}
	for i in index:
		for color in levels[i].colors:
			seen[color] = true
	for color in levels[index].colors:
		if not seen.has(color):
			var name: String = COLOR_NAMES[color]
			var glyph: String = GLYPHS[color]
			result.append({"id": "color_%d" % color, "text": "New colour: %s %s" % [name, glyph]})
	return result
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 5: Write the tutorial views**

`ui/tutorial/spotlight.gdshader`:

```glsl
shader_type canvas_item;
// Dims everything except a soft circle. Coordinates are viewport units, matching the canvas.

uniform vec2 center = vec2(540.0, 1330.0);
uniform float radius = 220.0;
uniform float softness = 16.0;
uniform float dim = 0.72;
uniform vec2 rect_size = vec2(1080.0, 1920.0);

void fragment() {
	vec2 p = UV * rect_size;
	float inside = 1.0 - smoothstep(radius - softness, radius, distance(p, center));
	COLOR = vec4(0.0, 0.0, 0.0, dim * (1.0 - inside));
}
```

`ui/tutorial/tutorial_overlay.gd`:

```gdscript
class_name TutorialOverlay
extends CanvasLayer
## Spotlight, one line of text, tap ripple, arrow and step dots. Never blocks input.

const DIM := 0.72
const FADE_S := 0.25
const TEXT_SIZE := 80
const RIPPLE_S := 0.9
const DOT_RADIUS := 10.0
const DOT_GAP := 40.0
const TEXTS := {
	1: "Tap anywhere\nto turn the prism",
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
var _ripple_at := Vector2.ZERO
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


func set_ripple(at: Vector2) -> void:
	_ripple_at = at


func _process(_delta: float) -> void:
	if visible:
		_marks.queue_redraw()


func _draw_marks() -> void:
	if _step == 1:
		var phase := fmod(Time.get_ticks_msec() / 1000.0 / RIPPLE_S, 1.0)
		for k in 3:
			var t := fmod(phase + k / 3.0, 1.0)
			_marks.draw_arc(_ripple_at, 40.0 + 100.0 * t, 0.0, TAU, 48, Color(Palette.TEXT, 0.9 * (1.0 - t)), InkTheme.LINE, true)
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
		_marks.draw_circle(Vector2(left + i * DOT_GAP, size.y - 120.0), DOT_RADIUS, color)
```

`ui/tutorial/banner.gd`:

```gdscript
class_name Banner
extends CanvasLayer
## One-line banner: slides down, holds, fades. 2500 ms in total. Never blocks input.

const TOTAL_S := 2.5
const FADE_S := 0.25
const SLIDE := 24.0

var _label: Label
var _tween: Tween


func _ready() -> void:
	layer = 4
	_label = InkTheme.caps_label("", Palette.TEXT)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.visible = false
	add_child(_label)


func show_text(text: String, y: float) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_label.text = text.to_upper()
	_label.size = Vector2(get_viewport().get_visible_rect().size.x, 80.0)
	_label.position = Vector2(0.0, y - SLIDE)
	_label.modulate.a = 0.0
	_label.visible = true
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_label, "position:y", y, FADE_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_label, "modulate:a", 1.0, FADE_S)
	_tween.chain().tween_interval(TOTAL_S - 2.0 * FADE_S)
	_tween.chain().tween_property(_label, "modulate:a", 0.0, FADE_S)
	_tween.chain().tween_callback(func() -> void: _label.visible = false)
```

- [ ] **Step 6: Wire the tutorial and banners into `game/level.gd`**

Add fields after `var _bot_cooldown := 0.0`:

```gdscript
var _progress := ProgressStore.new()
var _tutorial := TutorialController.new()
var _overlay: TutorialOverlay
var _banner: Banner
```

In `_ready()`, after `add_child(_hud)`, add:

```gdscript
	_overlay = TutorialOverlay.new()
	add_child(_overlay)
	_banner = Banner.new()
	add_child(_banner)
	_hud.replay_tutorial_pressed.connect(func() -> void:
		_progress.reset()
		load_level(0))
```

In `_read_user_args()`, inside the loop, add a branch:

```gdscript
		elif arg == "--reset-progress":
			_progress.reset()
```

In `load_level()`, after `get_tree().paused = false`, add:

```gdscript
	_tutorial.abort()
	Engine.time_scale = 1.0
```

At the end of `load_level()`, add:

```gdscript
	_overlay.show_step(0)
	if _index == 0 and not _progress.tutorial_done:
		_tutorial = TutorialController.new()
		_tutorial.step_changed.connect(_on_tutorial_step)
		_tutorial.time_scale_requested.connect(func(s: float) -> void: Engine.time_scale = s)
		_tutorial.finished.connect(func() -> void:
			_progress.mark_tutorial_done()
			_overlay.show_step(0))
		_tutorial.start(_sim)
	for banner in Banners.for_level(_levels, _index):
		var id: String = banner["id"]
		if not _progress.has_seen(id):
			var text: String = banner["text"]
			_banner.show_text(text, InputZone.TOP_HUD + _hud.top_inset + 40.0)
			_progress.mark_seen(id)
			break
```

In `_process(delta)`, after `_sim.step(delta)`, add:

```gdscript
	if _tutorial.active:
		_tutorial.update(delta / maxf(Engine.time_scale, 0.01))
		if _tutorial.step == 2 and _tutorial.watched_slot >= 0:
			var item_pos := _to_screen(_belt_view.item_position(_tutorial.watched_slot))
			var prism_pos := _to_screen(_prism_view.position)
			_overlay.set_spotlight((item_pos + prism_pos) / 2.0, item_pos.distance_to(prism_pos) / 2.0 + 140.0)
```

and replace the autoplay block with:

```gdscript
	if _autoplay:
		_bot_cooldown -= delta
		var needs_tap := _sim.hold or AutoplayBot.wants_tap(_sim)
		if _bot_cooldown <= 0.0 and needs_tap:
			_bot_cooldown = BOT_TAP_INTERVAL
			_on_tap()
```

In `_on_item_landed`, after `bin.add_one()`, add:

```gdscript
	_tutorial.on_sort_landed()
```

In `_on_level_won`, as the first line, add:

```gdscript
	_tutorial.finish_now()
```

Append:

```gdscript
func _on_tutorial_step(step: int) -> void:
	_overlay.show_step(step)
	var prism_pos := _to_screen(_prism_view.position)
	match step:
		1:
			_overlay.set_spotlight(prism_pos, 220.0)
			_overlay.set_ripple(_to_screen(_belt_view.loop_center() + Vector2(240.0, 0.0)))
			_overlay.set_text_y(_to_screen(_belt_view.loop_center()).y - 160.0)
		2:
			_overlay.set_text_y(_to_screen(_belt_view.loop_center()).y - 160.0)
		3:
			var bins_pos := _to_screen(Vector2(BASE_SIZE.x / 2.0, BIN_Y - BinView.SIZE.y / 2.0))
			_overlay.set_text_y(bins_pos.y - 520.0)
			_overlay.set_arrow(bins_pos + Vector2(0.0, -360.0), bins_pos + Vector2(0.0, -40.0))
		4:
			var counter_pos := _to_screen(_free_counter.position)
			_overlay.set_text_y(counter_pos.y + 260.0)
			_overlay.set_arrow(counter_pos + Vector2(0.0, 250.0), counter_pos + Vector2(0.0, 120.0))


func _to_screen(local: Vector2) -> Vector2:
	return get_global_transform_with_canvas() * local
```

- [ ] **Step 7: Run tests, then play the tutorial headless and screenshot step 1**

```bash
tools/run_tests.sh
"$GODOT" --path . -- --reset-progress --screenshot="$SHOT/plan2-tutorial.png" --screenshot-at=2 2>&1 | grep -aE "ERROR|screenshot"
"$GODOT" --path . -- --reset-progress --autoplay --quit-after=40 2>&1 | grep -aE "level_won|level_lost|ERROR"
```

Expected: tests exit=0. Open `plan2-tutorial.png` with the Read tool: dimmed screen with the prism in a clear circle, "Tap anywhere to turn the prism", ripple rings and 4 dots with the first lit. The autoplay run prints `level_won` with no `ERROR` lines.

- [ ] **Step 8: Commit**

```bash
git add game ui tests
git commit -m "feat: add level 1 tutorial, progress store and new-colour banners"
```

---

### Task 7: Human-like bot and difficulty simulator

**Files:**
- Create: `tools/human_bot.gd`, `tools/difficulty_sim.gd`, `tools/difficulty_report.gd`
- Test: `tests/tools/test_difficulty_sim.gd`

**Interfaces:**
- Consumes: `GameSim.next_item_slot()` (Task 1), `PrismModel.taps_to()` (Task 2), `PrototypeLevels.all()`.
- Produces:
  - `HumanBot.new(seed: int, reaction_s := 0.25, mistap_chance := 0.10, hesitate_chance := 0.10)`; `HumanBot.update(sim: GameSim, now: float) -> int` (taps to perform now).
  - `DifficultySim.play_once(data: LevelData, bot: HumanBot) -> Dictionary` with keys `won: bool`, `stars: int`, `min_free: int`, `time_s: float`.
  - `DifficultySim.evaluate(data: LevelData, runs: int, seed: int, reaction_s := 0.25, mistap_chance := 0.10, hesitate_chance := 0.10) -> Dictionary` with keys `runs: int`, `win_rate: float`, `stars: Array[int]` (counts for 0 to 3), `mean_stars: float`, `mean_min_free: float`, `mean_time_s: float`.

- [ ] **Step 1: Write the failing tests**

`tests/tools/test_difficulty_sim.gd`:

```gdscript
extends GdUnitTestSuite


func test_perfect_bot_wins_every_prototype_level() -> void:
	for level in PrototypeLevels.all():
		var result := DifficultySim.evaluate(level, 3, 1, 0.0, 0.0, 0.0)
		assert_float(result["win_rate"]).is_equal(1.0)


func test_same_seed_gives_same_result() -> void:
	var level := PrototypeLevels.all()[1]
	var a := DifficultySim.evaluate(level, 5, 42)
	var b := DifficultySim.evaluate(level, 5, 42)
	assert_dict(a).is_equal(b)


func test_bot_taps_the_needed_number_of_times() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1, 2], 8, 6, [], 100.0))
	sim.belt.set_item(6, ItemState.new(2))
	var bot := HumanBot.new(1, 0.0, 0.0, 0.0)
	var taps := 0
	for t in [0.0, 0.2, 0.4]:
		var now: float = t
		for i in bot.update(sim, now):
			sim.tap()
			taps += 1
	assert_int(taps).is_equal(2)
	assert_int(sim.prism.active_color()).is_equal(2)
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests/tools`
Expected: FAIL; `DifficultySim` and `HumanBot` not declared.

- [ ] **Step 3: Write the implementation**

`tools/human_bot.gd`:

```gdscript
class_name HumanBot
extends RefCounted
## Plays like an average person: reacts late, sometimes taps once too often,
## sometimes hesitates. Used only by the difficulty simulator.

const REACTION_JITTER_S := 0.08
const TAP_GAP_S := 0.12
const HESITATE_S := 0.3

var reaction_s: float
var mistap_chance: float
var hesitate_chance: float

var _rng := RandomNumberGenerator.new()
var _planned: Array[float] = []


func _init(seed: int, p_reaction_s := 0.25, p_mistap_chance := 0.10, p_hesitate_chance := 0.10) -> void:
	_rng.seed = seed
	reaction_s = p_reaction_s
	mistap_chance = p_mistap_chance
	hesitate_chance = p_hesitate_chance


## Number of taps the bot performs at time `now`.
func update(sim: GameSim, now: float) -> int:
	var taps := 0
	while not _planned.is_empty() and _planned[0] <= now:
		_planned.pop_front()
		taps += 1
	if taps > 0 or not _planned.is_empty():
		return taps
	var slot := sim.next_item_slot()
	if slot < 0:
		return 0
	var needed := sim.prism.taps_to(sim.belt.get_item(slot).color)
	if needed <= 0:
		return 0
	if _rng.randf() < mistap_chance:
		needed += 1
	var start := now + maxf(0.0, reaction_s + _rng.randf_range(-REACTION_JITTER_S, REACTION_JITTER_S) * signf(reaction_s))
	if _rng.randf() < hesitate_chance:
		start += HESITATE_S
	for i in needed:
		_planned.append(start + i * TAP_GAP_S * signf(reaction_s))
	# A perfect bot (reaction 0) taps everything at once.
	while not _planned.is_empty() and _planned[0] <= now:
		_planned.pop_front()
		taps += 1
	return taps
```

`tools/difficulty_sim.gd`:

```gdscript
class_name DifficultySim
extends RefCounted
## Plays a level headless with HumanBot and reports how hard it is.

const DT := 1.0 / 60.0
const MAX_S := 300.0


static func play_once(data: LevelData, bot: HumanBot) -> Dictionary:
	var sim := GameSim.new(data)
	var now := 0.0
	while sim.state == GameSim.State.PLAYING and now < MAX_S:
		for i in bot.update(sim, now):
			sim.tap()
		sim.step(DT)
		now += DT
	var won := sim.state == GameSim.State.WON
	return {
		"won": won,
		"stars": GameSim.stars_for_peak(sim.peak_pressure) if won else 0,
		"min_free": sim.min_free,
		"time_s": now,
	}


static func evaluate(data: LevelData, runs: int, seed: int, reaction_s := 0.25,
		mistap_chance := 0.10, hesitate_chance := 0.10) -> Dictionary:
	var wins := 0
	var stars: Array[int] = [0, 0, 0, 0]
	var star_sum := 0
	var free_sum := 0
	var time_sum := 0.0
	for i in runs:
		var bot := HumanBot.new(seed + i, reaction_s, mistap_chance, hesitate_chance)
		var result := play_once(data, bot)
		var won: bool = result["won"]
		var run_stars: int = result["stars"]
		var run_free: int = result["min_free"]
		var run_time: float = result["time_s"]
		if won:
			wins += 1
		stars[run_stars] += 1
		star_sum += run_stars
		free_sum += run_free
		time_sum += run_time
	return {
		"runs": runs,
		"win_rate": float(wins) / runs,
		"stars": stars,
		"mean_stars": float(star_sum) / runs,
		"mean_min_free": float(free_sum) / runs,
		"mean_time_s": time_sum / runs,
	}
```

`tools/difficulty_report.gd`:

```gdscript
extends SceneTree
## Prints how hard each prototype level is for an average player.
## Run: godot --headless --path . -s tools/difficulty_report.gd -- [runs]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 200
	print("level  win%%  stars0/1/2/3      mean★  minFree  time")
	for level in PrototypeLevels.all():
		var r := DifficultySim.evaluate(level, runs, 1000)
		var stars: Array[int] = r["stars"]
		print("%5d  %4.0f  %3d/%3d/%3d/%3d  %5.2f  %7.1f  %5.1f" % [
			level.number, float(r["win_rate"]) * 100.0, stars[0], stars[1], stars[2], stars[3],
			float(r["mean_stars"]), float(r["mean_min_free"]), float(r["mean_time_s"])])
	quit()
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 5: Run the report once**

```bash
"$GODOT" --headless --path . -s tools/difficulty_report.gd -- 200
```

Expected: a table with one row per prototype level. The current levels show win rates near 100%, which is the bug Task 8 fixes.

- [ ] **Step 6: Commit**

```bash
git add tools tests
git commit -m "feat: add human-like bot and difficulty simulator"
```

---

### Task 8: Level 1 per spec, levels 2 and 3 tuned by simulation

**Files:**
- Modify: `data/prototype_levels.gd`, `tests/data/test_prototype_levels.gd`
- Test: `tests/tools/test_level_difficulty.gd`

**Interfaces:**
- Consumes: `DifficultySim.evaluate` (Task 7), `LevelData.ramp_per_sort` (Task 1).
- Produces: `PrototypeLevels.all()` with level 1 per spec and levels 2 and 3 inside the difficulty bands below.

Difficulty bands (from Section 1 of the brainstorm, average-player bot, 200 runs, seed 1000):

| Level | Win rate | Mean stars |
|---|---|---|
| 1 | 100% | 3.0 |
| 2 | 85% to 95% | 1.3 to 2.5 |
| 3 | 65% to 75% | 1.0 to 2.0 |

- [ ] **Step 1: Write the failing tests**

Replace `test_every_level_can_be_lost` in `tests/data/test_prototype_levels.gd` with:

```gdscript
func test_level_one_cannot_be_lost() -> void:
	var level := PrototypeLevels.all()[0]
	assert_int(level.colors.size()).is_equal(2)
	assert_int(level.bin_target).is_equal(3)
	assert_int(level.colors.size() * level.bin_target).is_less(level.slot_count)
	assert_float(level.ramp_per_sort).is_equal(1.0)


func test_later_levels_hold_two_to_three_belts_of_items() -> void:
	for level in PrototypeLevels.all().slice(1):
		var items := level.colors.size() * level.bin_target
		assert_int(items).is_greater_equal(level.slot_count * 2)
		assert_int(items).is_less_equal(level.slot_count * 3)


func test_first_item_reaches_the_prism_within_two_seconds() -> void:
	var level := PrototypeLevels.all()[0]
	var sim := GameSim.new(level)
	var reached := [-1.0]
	sim.item_passed.connect(func(_s: int, _i: ItemState) -> void:
		if reached[0] < 0.0:
			reached[0] = sim.elapsed)
	sim.item_sorted.connect(func(_s: int, _i: ItemState) -> void:
		if reached[0] < 0.0:
			reached[0] = sim.elapsed)
	TestLevels.run(sim, 3.0)
	assert_float(reached[0]).is_between(0.0, 2.0)
```

`tests/tools/test_level_difficulty.gd`:

```gdscript
extends GdUnitTestSuite

const RUNS := 60


func test_level_one_always_wins() -> void:
	var r := DifficultySim.evaluate(PrototypeLevels.all()[0], RUNS, 1000)
	assert_float(r["win_rate"]).is_equal(1.0)


func test_level_two_is_mostly_won() -> void:
	var r := DifficultySim.evaluate(PrototypeLevels.all()[1], RUNS, 1000)
	assert_float(r["win_rate"]).is_between(0.8, 0.97)
	assert_float(r["mean_stars"]).is_between(1.2, 2.6)


func test_level_three_is_lost_about_a_third_of_the_time() -> void:
	var r := DifficultySim.evaluate(PrototypeLevels.all()[2], RUNS, 1000)
	assert_float(r["win_rate"]).is_between(0.6, 0.8)
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests`
Expected: FAIL on the level-one, item-count, two-second and difficulty tests.

- [ ] **Step 3: Write level 1 and starting values for levels 2 and 3**

Replace `data/prototype_levels.gd` with:

```gdscript
class_name PrototypeLevels
extends RefCounted
## The 3 prototype levels. Level 1 follows docs/02-spec.md; levels 2 and 3 are tuned with
## tools/difficulty_report.gd against the bands in the playtest-changes plan.

const TRACK_CENTER := Vector2(540, 800)
const TRACK_SIZE := Vector2(860, 1060)
const TRACK_RADIUS := 260.0


static func all() -> Array[LevelData]:
	var level_1 := _make(1, [0, 1], 10, 1.6, 0.9, 3, 11, 1.0)
	# 2.5 slots before the prism: the first item arrives about 1.9 s after the belt starts.
	level_1.feeder_position = level_1.slot_count - 2.5
	return [
		level_1,
		_make(2, [0, 1, 2], 14, 1.8, 0.75, 10, 22, 1.03),
		_make(3, [0, 1, 2, 3], 16, 2.0, 0.6, 10, 33, 1.03),
	]


static func _make(number: int, colors: Array[int], slot_count: int, belt_speed: float,
		feed_interval: float, bin_target: int, rng_seed: int, ramp_per_sort: float) -> LevelData:
	var data := LevelData.new()
	data.number = number
	data.track = TrackShapes.stadium(TRACK_CENTER, TRACK_SIZE, TRACK_RADIUS)
	data.slot_count = slot_count
	data.belt_speed = belt_speed
	data.feed_interval = feed_interval
	data.colors = colors
	data.bin_target = bin_target
	var prism := PrismData.new()
	prism.position = 0.0
	data.prisms = [prism]
	data.feeder_position = slot_count / 2.0
	data.rng_seed = rng_seed
	data.ramp_per_sort = ramp_per_sort
	return data
```

- [ ] **Step 4: Tune levels 2 and 3 against the bands**

```bash
"$GODOT" --headless --path . -s tools/difficulty_report.gd -- 200
```

Change only `belt_speed` and `feed_interval` of levels 2 and 3 in `all()`:
- Win rate too high: lower `feed_interval` by 0.05.
- Win rate too low: raise `feed_interval` by 0.05.
- Mean stars too high at the right win rate: raise `belt_speed` by 0.1, since faster belts leave less reaction time.

Re-run the report after each change. Stop when both levels sit inside the bands table above. Write the final values and the report table into the commit message body.

- [ ] **Step 5: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 6: Commit**

```bash
git add data tests
git commit -m "feat: short level 1 and simulation-tuned levels 2 and 3"
```

---

### Task 9: Device build and playtest round 2

**Files:**
- Modify: `docs/decisions/007-haptics-builtin-first.md`, `docs/decisions/009-feel-prototype-go-no-go.md` (Consequences)

- [ ] **Step 1: Build and install on Android**

```bash
"$GODOT" --headless --path . --export-debug "Android" build/prism-loop.apk 2>&1 | grep -aE "ERROR" | grep -v "project icon"
adb shell run-as com.hrvojebencik.prismloop rm -f files/progress.cfg
adb install -r build/prism-loop.apk
adb shell monkey -p com.hrvojebencik.prismloop -c android.intent.category.LAUNCHER 1
```

Expected: no `ERROR` lines; `Success`; the game opens on the tutorial.

- [ ] **Step 2: Build the iOS project if an iPhone is connected**

```bash
rm -rf build/ios && mkdir -p build/ios
"$GODOT" --headless --path . --export-debug "iOS" build/ios/prism-loop.ipa 2>&1 | grep -aE "ERROR"
```

Expected: `build/ios/prism-loop.xcodeproj` exists. Hrvoje opens it in Xcode and runs it on the iPhone.

- [ ] **Step 3: Hrvoje plays and answers this checklist**

| # | Check | Pass when |
|---|---|---|
| 1 | Level 1 | Finished in about 20 seconds; the tutorial made the prism, bins and belt clear |
| 2 | Exit order | With 3 or 4 colours, every tap moves to the exit drawn next to the active one |
| 3 | Pressure | Level 3 can be lost; the free counter and its colours make the danger obvious |
| 4 | Closeness | Hrvoje always knows how many spaces are left without looking away from the belt |
| 5 | Look | The UI feels premium and modern |
| 6 | Feel | Sorting, haptics and stars still feel as good as in round 1 |
| 7 | Frame rate | The fps label stays at 60 fps or above, worst frame under 25 ms |
| 8 | iPhone haptics | Taps feel crisp (only with an iPhone) |

- [ ] **Step 4: Record the results**

Update decision 009's Consequences with the round 2 result. If the iPhone was tested, update decision 007 with whether a native Core Haptics plugin is needed. Commit:

```bash
git add docs
git commit -m "docs: record playtest round 2 results"
```
