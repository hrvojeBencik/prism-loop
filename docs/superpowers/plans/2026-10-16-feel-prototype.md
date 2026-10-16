# Prism Loop Feel Prototype Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a playable prototype of the core mechanic (looping belt, tap-to-rotate prism, colour bins) with full animation juice, sound and haptics, running on a real iPhone and Android phone, to make a go/no-go decision on the game's feel.

**Architecture:** All game rules live in pure `RefCounted` classes (`BeltModel`, `PrismModel`, `FeederModel`, `GameSim`) that are unit-tested headless with gdUnit4. Views (`BeltView`, `PrismView`, `BinView`, `ItemView`), effects (`Juice`) and the `Haptics` and `Audio` autoloads only listen to `GameSim` signals; the rules never call them. Every node tree is built in GDScript, so `.tscn` files stay minimal.

**Tech Stack:** Godot 4.7.2 (Mobile renderer, 2D), typed GDScript, gdUnit4 (headless), Android debug APK export, iOS Xcode project export.

**Spec:** `docs/02-spec.md`, `docs/03-architecture.md`, `docs/04-design.md`, `docs/decisions/001` to `008`.

**Out of scope for this plan (later plans):** modifiers (locked, bomb, mystery, timed bins), two-prism levels, the 60 levels as `.tres` files, level map, save, streak, daily challenge, ads, purchases, analytics, notifications, music, Nunito font, Settings screen. The prototype has 3 levels built in code (2, 3 and 4 colours) and a level switcher in the HUD.

## Global Constraints

- Engine is Godot 4.7.2 at `/Applications/Godot.app/Contents/MacOS/Godot`. Every script uses static types.
- Renderer is Mobile. Base viewport is 1080 by 1920, stretch mode `canvas_items`, aspect `expand`, portrait only.
- Minimum platforms are iOS 15 and Android 7 (API 24).
- Frame rate is a steady 60 fps on the reference Android device. No frame takes longer than 25 ms during play.
- A tap changes the prism on the same frame as the touch-down event. The rotation animation lasts 90 ms with an 8 degree overshoot. Taps during a rotation never drop.
- Game rules contain no calls to haptics, audio or effects. Views and services subscribe to `GameSim` signals.
- Names follow the spec: `item_sorted`, `item_passed`, `bin_filled`, `belt_pressure_changed`, `combo_changed`, `level_won`, `level_lost`, `LevelData`, `PrismData`, `Haptics`, `Audio`, `Juice`.
- Colours and timings come from `docs/04-design.md` exactly.
- Every commit message ends with the line `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` after a blank line.
- Run all tests with `tools/run_tests.sh`. It must exit 0 before every commit.
- Shell snippets from Task 8 on assume `GODOT=/Applications/Godot.app/Contents/MacOS/Godot` and `SHOT="$PWD/build/shots"`, run from the project directory.

## Review Focus

1. A frame hitch or app resume delivers a delta of several seconds: the belt must advance at most `GameSim.MAX_STEP` (0.1 s) per frame and never skip a prism decision. Test: `test_step_clamps_large_delta` in Task 5.
2. The player spams 5 taps inside one 90 ms rotation: every tap counts and the prism ends on the right exit. Test: `test_tap_spam_counts_every_tap` in Task 5.
3. The active exit points at a full bin, or only one bin is not full: rotation skips full exits and never gets stuck. Test: `test_rotate_skips_full_exits` and `test_rotate_with_one_open_exit_stays_there` in Task 4.
4. In one frame the prism sorts an item and the feeder inserts an item while the belt is one slot from full: the player must not lose. Test: `test_sort_before_insert_in_same_frame` in Task 5.
5. Tapping a HUD button (restart, level switch) must not rotate the prism. Test: `test_taps_in_hud_zones_are_ignored` in Task 8.

---

## File structure

```
prism-loop/
  project.godot                 Project settings and autoloads (Task 1)
  export_presets.cfg            Android and iOS debug presets (Task 11)
  .gitignore                    Adds reports/ (Task 1)
  addons/gdUnit4/               Test framework, vendored (Task 1)
  tools/run_tests.sh            Headless test runner (Task 1)
  tools/autoplay_bot.gd         AutoplayBot: decides taps for soak tests and screenshots (Task 8)
  data/level_data.gd            LevelData resource (Task 2)
  data/prism_data.gd            PrismData resource (Task 2)
  data/track_shapes.gd          TrackShapes: builds belt curves (Task 2)
  data/prototype_levels.gd      PrototypeLevels: the 3 prototype levels (Task 2)
  game/logic/item_state.gd      ItemState: one item's colour (Task 3)
  game/logic/belt_model.gd      BeltModel: slots, offset, crossings (Task 3)
  game/logic/prism_model.gd     PrismModel: exits, rotation, accept rule (Task 4)
  game/logic/feeder_model.gd    FeederModel: item queue and timer (Task 4)
  game/logic/game_sim.gd        GameSim: the rules of one level (Task 5)
  autoload/haptics.gd           Haptics service (Task 6)
  audio/tone_synth.gd           ToneSynth: generated sound effects (Task 7)
  autoload/audio.gd             Audio service (Task 7)
  ui/palette.gd                 Palette: colours and item shapes (Task 8)
  game/item_view.gd             ItemView (Task 8)
  game/belt_view.gd             BeltView (Task 8)
  game/prism_view.gd            PrismView (Task 8)
  game/bin_view.gd              BinView (Task 8)
  game/input_zone.gd            InputZone: play-area tap filter (Task 8)
  ui/hud/hud.gd                 Hud: level label, pressure bar, fps, overlay (Task 9)
  game/juice.gd                 Juice: sparks, shake, slow motion (Task 10)
  game/level.gd, level.tscn     Level controller that wires everything (Tasks 8 to 10)
  tests/helpers/test_levels.gd  TestLevels: LevelData builders for tests (Task 2)
  tests/...                     One test suite per logic class
```

---

### Task 1: Project skeleton and test runner

**Files:**
- Create: `project.godot`, `tools/run_tests.sh`, `tests/test_smoke.gd`, `addons/gdUnit4/` (vendored)
- Modify: `.gitignore`

**Interfaces:**
- Produces: `tools/run_tests.sh [res://path]` runs gdUnit4 headless and exits non-zero on failure.

- [ ] **Step 1: Write `project.godot`**

```ini
config_version=5

[application]

config/name="Prism Loop"
run/main_scene="res://game/level.tscn"
config/features=PackedStringArray("4.7", "Mobile")
run/max_fps=0

[display]

window/size/viewport_width=1080
window/size/viewport_height=1920
window/size/window_width_override=540
window/size/window_height_override=960
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
window/handheld/orientation=1
window/vsync/vsync_mode=1

[editor_plugins]

enabled=PackedStringArray("res://addons/gdUnit4/plugin.cfg")

[input_devices]

pointing/emulate_touch_from_mouse=true

[rendering]

renderer/rendering_method="mobile"
renderer/rendering_method.mobile="mobile"
viewport/hdr_2d=true
```

The `[autoload]` section is added in Tasks 6 and 7. `run/main_scene` points at a scene created in Task 8; the editor shows a warning until then.

- [ ] **Step 2: Vendor gdUnit4**

```bash
cd ~/Projects/prism-loop
TAG=$(gh release view --repo MikeSchulze/gdUnit4 --json tagName -q .tagName)
echo "gdUnit4 $TAG"
SRC=$(mktemp -d)
git clone -q --depth 1 --branch "$TAG" https://github.com/MikeSchulze/gdUnit4.git "$SRC/gdUnit4"
mkdir -p addons && cp -R "$SRC/gdUnit4/addons/gdUnit4" addons/
find addons/gdUnit4 -name GdUnitCmdTool.gd
```

Expected: one path printed, e.g. `addons/gdUnit4/bin/GdUnitCmdTool.gd`. Check the release notes for the tag say it supports Godot 4.7; if they name a lower maximum, pick the newest tag that names 4.7 and repeat.

- [ ] **Step 3: Write `tools/run_tests.sh`**

```bash
#!/bin/bash
# Runs gdUnit4 tests headless. Usage: tools/run_tests.sh [res://tests/path]
set -euo pipefail
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.."
CMD_TOOL=$(find addons/gdUnit4 -name GdUnitCmdTool.gd | head -1)
# Import first so class_name scripts are registered in the global class cache.
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -s "res://$CMD_TOOL" --ignoreHeadlessMode -a "${1:-res://tests}"
```

```bash
chmod +x tools/run_tests.sh
printf 'reports/\n' >> .gitignore
```

- [ ] **Step 4: Write a smoke test**

`tests/test_smoke.gd`:

```gdscript
extends GdUnitTestSuite


func test_engine_version_is_4_7() -> void:
	var info := Engine.get_version_info()
	assert_int(info.major).is_equal(4)
	assert_int(info.minor).is_equal(7)
```

- [ ] **Step 5: Run the tests**

Run: `tools/run_tests.sh`
Expected: 1 test passed, exit code 0.

- [ ] **Step 6: Commit**

```bash
git add project.godot .gitignore tools/run_tests.sh tests/test_smoke.gd addons/gdUnit4
git commit -m "chore: add Godot project skeleton and gdUnit4 test runner"
```

---

### Task 2: Level data, track shapes and prototype levels

**Files:**
- Create: `data/level_data.gd`, `data/prism_data.gd`, `data/track_shapes.gd`, `data/prototype_levels.gd`, `tests/helpers/test_levels.gd`
- Test: `tests/data/test_track_shapes.gd`, `tests/data/test_prototype_levels.gd`
- Modify: `docs/02-spec.md` (LevelData table)

**Interfaces:**
- Produces:
  - `LevelData` (Resource): `number: int`, `track: Curve2D`, `slot_count: int`, `belt_speed: float` (slots per second), `feed_interval: float` (seconds), `colors: Array[int]`, `bin_target: int`, `prisms: Array[PrismData]`, `feeder_position: float` (slot units), `sequence: Array[int]` (colour order, empty means random), `rng_seed: int`.
  - `PrismData` (Resource): `position: float` (slot units along the belt).
  - `TrackShapes.stadium(center: Vector2, size: Vector2, radius: float) -> Curve2D`: closed loop starting at bottom centre, running clockwise on screen.
  - `PrototypeLevels.all() -> Array[LevelData]`: 3 levels.
  - `TestLevels.make(colors: Array[int], slot_count: int, bin_target: int, sequence: Array[int], feed_interval := 1.0, belt_speed := 1.0, prism_position := 0.0, feeder_position := -1.0) -> LevelData` (feeder defaults to `slot_count / 2.0`).
  - `TestLevels.run(sim: GameSim, seconds: float) -> void`: steps in exact 1/16 s increments.

- [ ] **Step 1: Write the failing tests**

`tests/data/test_track_shapes.gd`:

```gdscript
extends GdUnitTestSuite


func test_stadium_starts_and_ends_at_bottom_center() -> void:
	var curve := TrackShapes.stadium(Vector2(540, 800), Vector2(860, 1060), 260.0)
	var start := curve.get_point_position(0)
	var end := curve.get_point_position(curve.point_count - 1)
	assert_vector(start).is_equal(Vector2(540, 1330))
	assert_vector(end).is_equal(Vector2(540, 1330))


func test_stadium_length_matches_geometry() -> void:
	var curve := TrackShapes.stadium(Vector2(540, 800), Vector2(860, 1060), 260.0)
	var expected := 2.0 * (860 - 520) + 2.0 * (1060 - 520) + TAU * 260.0
	assert_float(curve.get_baked_length()).is_equal_approx(expected, expected * 0.01)


func test_stadium_runs_clockwise_from_bottom_center() -> void:
	var curve := TrackShapes.stadium(Vector2(540, 800), Vector2(860, 1060), 260.0)
	var length := curve.get_baked_length()
	# A quarter of the way along, the point is on the left half of the screen.
	assert_float(curve.sample_baked(length * 0.25).x).is_less(540.0)
	# Half way along, the point is the top centre.
	var top := curve.sample_baked(length * 0.5)
	assert_float(top.x).is_equal_approx(540.0, 2.0)
	assert_float(top.y).is_equal_approx(270.0, 2.0)
```

`tests/data/test_prototype_levels.gd`:

```gdscript
extends GdUnitTestSuite


func test_there_are_three_levels_with_two_three_and_four_colors() -> void:
	var levels := PrototypeLevels.all()
	assert_int(levels.size()).is_equal(3)
	assert_int(levels[0].colors.size()).is_equal(2)
	assert_int(levels[1].colors.size()).is_equal(3)
	assert_int(levels[2].colors.size()).is_equal(4)


func test_every_level_can_be_lost() -> void:
	# The belt can only fill up when more items exist than slots.
	for level in PrototypeLevels.all():
		assert_int(level.slot_count).is_less(level.colors.size() * level.bin_target)


func test_every_level_has_one_prism_away_from_the_feeder() -> void:
	for level in PrototypeLevels.all():
		assert_int(level.prisms.size()).is_equal(1)
		assert_float(level.prisms[0].position).is_not_equal(level.feeder_position)
		assert_object(level.track).is_not_null()
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests/data`
Expected: FAIL with parse errors naming `TrackShapes` and `PrototypeLevels`.

- [ ] **Step 3: Write the implementation**

`data/prism_data.gd`:

```gdscript
class_name PrismData
extends Resource
## One prism on the belt.

## Position along the belt in slot units. 0 is the start of the track.
@export var position: float = 0.0
```

`data/level_data.gd`:

```gdscript
class_name LevelData
extends Resource
## Everything that defines one level.

@export var number: int = 0
@export var track: Curve2D
@export var slot_count: int = 14
## Belt speed in slots per second.
@export var belt_speed: float = 1.5
## Seconds between feeder inserts.
@export var feed_interval: float = 1.2
@export var colors: Array[int] = [0, 1, 2]
@export var bin_target: int = 6
@export var prisms: Array[PrismData] = []
## Feeder position along the belt in slot units.
@export var feeder_position: float = 7.0
## Fixed colour order. Empty means a seeded random order.
@export var sequence: Array[int] = []
@export var rng_seed: int = 1
```

`data/track_shapes.gd`:

```gdscript
class_name TrackShapes
extends RefCounted
## Builds belt paths.

const ARC_SEGMENTS := 12


## A rounded rectangle loop. Starts at bottom centre and runs clockwise on screen.
static func stadium(center: Vector2, size: Vector2, radius: float) -> Curve2D:
	var curve := Curve2D.new()
	curve.bake_interval = 4.0
	var half := size / 2.0
	var r := minf(radius, minf(half.x, half.y))
	var bottom_center := center + Vector2(0.0, half.y)
	curve.add_point(bottom_center)
	_add_arc(curve, center + Vector2(-half.x + r, half.y - r), r, PI / 2.0, PI)
	_add_arc(curve, center + Vector2(-half.x + r, -half.y + r), r, PI, PI * 1.5)
	_add_arc(curve, center + Vector2(half.x - r, -half.y + r), r, PI * 1.5, TAU)
	_add_arc(curve, center + Vector2(half.x - r, half.y - r), r, 0.0, PI / 2.0)
	curve.add_point(bottom_center)
	return curve


static func _add_arc(curve: Curve2D, arc_center: Vector2, r: float, from_angle: float, to_angle: float) -> void:
	for k in ARC_SEGMENTS + 1:
		var angle := lerpf(from_angle, to_angle, float(k) / ARC_SEGMENTS)
		curve.add_point(arc_center + Vector2(cos(angle), sin(angle)) * r)
```

`data/prototype_levels.gd`:

```gdscript
class_name PrototypeLevels
extends RefCounted
## The 3 feel-prototype levels. Values are starting points for tuning on device.

const TRACK_CENTER := Vector2(540, 800)
const TRACK_SIZE := Vector2(860, 1060)
const TRACK_RADIUS := 260.0


static func all() -> Array[LevelData]:
	return [
		_make(1, [0, 1], 12, 1.6, 1.5, 8, 11),
		_make(2, [0, 1, 2], 14, 1.8, 1.1, 6, 22),
		_make(3, [0, 1, 2, 3], 16, 2.0, 0.9, 6, 33),
	]


static func _make(number: int, colors: Array[int], slot_count: int, belt_speed: float,
		feed_interval: float, bin_target: int, rng_seed: int) -> LevelData:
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
	return data
```

`tests/helpers/test_levels.gd`:

```gdscript
class_name TestLevels
extends RefCounted
## Builders for tests. Step size 1/16 s is exact in binary, so crossings land on whole slots.

const STEP := 0.0625


static func make(colors: Array[int], slot_count: int, bin_target: int, sequence: Array[int],
		feed_interval := 1.0, belt_speed := 1.0, prism_position := 0.0,
		feeder_position := -1.0) -> LevelData:
	var data := LevelData.new()
	data.colors = colors
	data.slot_count = slot_count
	data.bin_target = bin_target
	data.sequence = sequence
	data.feed_interval = feed_interval
	data.belt_speed = belt_speed
	var prism := PrismData.new()
	prism.position = prism_position
	data.prisms = [prism]
	data.feeder_position = feeder_position if feeder_position >= 0.0 else slot_count / 2.0
	return data
```

`TestLevels.run` is added in Task 5 Step 1, because it needs `GameSim`.

- [ ] **Step 4: Update the spec's LevelData table**

In `docs/02-spec.md`, in the LevelData table:
- Replace the `seed` row with `| rng_seed | int | yes | Random seed used when sequence is empty |`.
- Replace the `sequence` row with `| sequence | Array[int] | no | Fixed colour order; empty means a seeded random order |`.
- Add after the `prisms` row: `| feeder_position | float | yes | Feeder position along the belt in slot units |`.

- [ ] **Step 5: Run tests to verify they pass**

Run: `tools/run_tests.sh res://tests/data`
Expected: 6 tests passed.

- [ ] **Step 6: Commit**

```bash
git add data tests docs/02-spec.md
git commit -m "feat: add level data, stadium track and prototype levels"
```

---

### Task 3: Belt model

**Files:**
- Create: `game/logic/item_state.gd`, `game/logic/belt_model.gd`
- Test: `tests/logic/test_belt_model.gd`

**Interfaces:**
- Produces:
  - `ItemState.new(color: int)`, field `color: int`.
  - `BeltModel.new(slot_count: int)`; fields `slot_count: int`, `offset: float`.
  - `get_item(slot: int) -> ItemState` (null when empty), `set_item(slot: int, item: ItemState) -> void`, `clear_slot(slot: int) -> void`.
  - `occupied_count() -> int`, `is_full() -> bool`, `pressure() -> float` (occupied / slot_count).
  - `slot_position(slot: int) -> float`: position in slot units, in `[0, slot_count)`.
  - `crossings(from_offset: float, to_offset: float, point: float) -> Array[int]`: slots that reach `point` while the offset moves from `from_offset` (exclusive) to `to_offset` (inclusive), in order.

- [ ] **Step 1: Write the failing tests**

`tests/logic/test_belt_model.gd`:

```gdscript
extends GdUnitTestSuite


func test_new_belt_is_empty() -> void:
	var belt := BeltModel.new(8)
	assert_int(belt.occupied_count()).is_equal(0)
	assert_bool(belt.is_full()).is_false()
	assert_float(belt.pressure()).is_equal(0.0)


func test_pressure_is_occupied_share() -> void:
	var belt := BeltModel.new(8)
	belt.set_item(0, ItemState.new(0))
	belt.set_item(5, ItemState.new(1))
	assert_float(belt.pressure()).is_equal(0.25)
	belt.clear_slot(0)
	assert_int(belt.occupied_count()).is_equal(1)


func test_full_when_every_slot_has_an_item() -> void:
	var belt := BeltModel.new(4)
	for slot in 4:
		belt.set_item(slot, ItemState.new(0))
	assert_bool(belt.is_full()).is_true()


func test_slot_position_wraps() -> void:
	var belt := BeltModel.new(8)
	belt.offset = 3.5
	assert_float(belt.slot_position(0)).is_equal(3.5)
	assert_float(belt.slot_position(6)).is_equal(1.5)


func test_no_crossing_inside_one_slot() -> void:
	var belt := BeltModel.new(8)
	assert_array(belt.crossings(0.0, 0.5, 0.0)).is_empty()


func test_crossing_reports_the_slot_that_arrives() -> void:
	var belt := BeltModel.new(8)
	# At offset 1.0 slot 7 sits at position 8, which wraps to point 0.
	assert_array(belt.crossings(0.5, 1.5, 0.0)).contains_exactly([7])


func test_crossing_at_exact_end_counts_once() -> void:
	var belt := BeltModel.new(8)
	assert_array(belt.crossings(0.9375, 1.0, 0.0)).contains_exactly([7])
	assert_array(belt.crossings(1.0, 1.0625, 0.0)).is_empty()


func test_large_move_reports_every_slot_in_order() -> void:
	var belt := BeltModel.new(8)
	# Point 4: offset 1 brings slot 3, offset 2 slot 2, offset 3 slot 1.
	assert_array(belt.crossings(0.0, 3.0, 4.0)).contains_exactly([3, 2, 1])
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests/logic/test_belt_model.gd`
Expected: FAIL, `BeltModel` not declared.

- [ ] **Step 3: Write the implementation**

`game/logic/item_state.gd`:

```gdscript
class_name ItemState
extends RefCounted
## One item on the belt.

var color: int


func _init(p_color: int) -> void:
	color = p_color
```

`game/logic/belt_model.gd`:

```gdscript
class_name BeltModel
extends RefCounted
## Belt slots and their movement. Slot s sits at position (s + offset) mod slot_count.

var slot_count: int
var offset: float = 0.0

var _items: Array[ItemState] = []


func _init(p_slot_count: int) -> void:
	assert(p_slot_count >= 4, "A belt needs at least 4 slots")
	slot_count = p_slot_count
	_items.resize(slot_count)


func get_item(slot: int) -> ItemState:
	return _items[slot]


func set_item(slot: int, item: ItemState) -> void:
	_items[slot] = item


func clear_slot(slot: int) -> void:
	_items[slot] = null


func occupied_count() -> int:
	var count := 0
	for item in _items:
		if item != null:
			count += 1
	return count


func is_full() -> bool:
	return occupied_count() == slot_count


func pressure() -> float:
	return float(occupied_count()) / slot_count


func slot_position(slot: int) -> float:
	return fposmod(slot + offset, slot_count)


## Slots that reach `point` while the offset moves from `from_offset` (exclusive)
## to `to_offset` (inclusive), in arrival order.
func crossings(from_offset: float, to_offset: float, point: float) -> Array[int]:
	var result: Array[int] = []
	var m := floori(from_offset - point) + 1
	var last := floori(to_offset - point)
	while m <= last:
		result.append(posmod(-m, slot_count))
		m += 1
	return result
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `tools/run_tests.sh res://tests/logic/test_belt_model.gd`
Expected: 8 tests passed.

- [ ] **Step 5: Commit**

```bash
git add game/logic tests/logic
git commit -m "feat: add belt model with slot crossings"
```

---

### Task 4: Prism and feeder models

**Files:**
- Create: `game/logic/prism_model.gd`, `game/logic/feeder_model.gd`
- Test: `tests/logic/test_prism_model.gd`, `tests/logic/test_feeder_model.gd`

**Interfaces:**
- Consumes: `ItemState` (Task 3).
- Produces:
  - `PrismModel.new(exits: Array[int])`; fields `exits: Array[int]`, `active_index: int`.
  - `active_color() -> int`, `rotate() -> void` (one exit clockwise, skipping full exits), `mark_full(color: int) -> void`, `is_full(color: int) -> bool`, `accepts(item: ItemState) -> bool`.
  - `FeederModel.new(colors: Array[int], per_color: int, interval: float, sequence: Array[int], rng_seed: int)`.
  - `tick(delta: float) -> void`, `is_ready() -> bool`, `take() -> ItemState`, `remaining() -> int`.

- [ ] **Step 1: Write the failing tests**

`tests/logic/test_prism_model.gd`:

```gdscript
extends GdUnitTestSuite


func test_starts_on_first_exit() -> void:
	var prism := PrismModel.new([0, 1, 2])
	assert_int(prism.active_color()).is_equal(0)


func test_rotate_cycles_through_exits() -> void:
	var prism := PrismModel.new([0, 1, 2])
	prism.rotate()
	assert_int(prism.active_color()).is_equal(1)
	prism.rotate()
	prism.rotate()
	assert_int(prism.active_color()).is_equal(0)


func test_rotate_skips_full_exits() -> void:
	var prism := PrismModel.new([0, 1, 2])
	prism.mark_full(1)
	prism.rotate()
	assert_int(prism.active_color()).is_equal(2)


func test_rotate_with_one_open_exit_stays_there() -> void:
	var prism := PrismModel.new([0, 1, 2])
	prism.mark_full(0)
	prism.mark_full(2)
	prism.rotate()
	assert_int(prism.active_color()).is_equal(1)
	prism.rotate()
	assert_int(prism.active_color()).is_equal(1)


func test_accepts_only_matching_open_colour() -> void:
	var prism := PrismModel.new([0, 1])
	assert_bool(prism.accepts(ItemState.new(0))).is_true()
	assert_bool(prism.accepts(ItemState.new(1))).is_false()
	prism.mark_full(0)
	assert_bool(prism.accepts(ItemState.new(0))).is_false()
```

`tests/logic/test_feeder_model.gd`:

```gdscript
extends GdUnitTestSuite


func test_ready_at_start() -> void:
	var feeder := FeederModel.new([0, 1], 3, 1.0, [], 7)
	assert_bool(feeder.is_ready()).is_true()
	assert_int(feeder.remaining()).is_equal(6)


func test_take_resets_timer_until_interval_passes() -> void:
	var feeder := FeederModel.new([0, 1], 3, 1.0, [], 7)
	feeder.take()
	assert_bool(feeder.is_ready()).is_false()
	feeder.tick(0.5)
	assert_bool(feeder.is_ready()).is_false()
	feeder.tick(0.5)
	assert_bool(feeder.is_ready()).is_true()


func test_random_order_has_exact_counts_per_colour() -> void:
	var feeder := FeederModel.new([0, 1, 2], 4, 0.0, [], 7)
	var counts := {0: 0, 1: 0, 2: 0}
	while feeder.remaining() > 0:
		counts[feeder.take().color] += 1
	assert_dict(counts).is_equal({0: 4, 1: 4, 2: 4})


func test_same_seed_gives_same_order() -> void:
	var a := FeederModel.new([0, 1, 2], 4, 0.0, [], 99)
	var b := FeederModel.new([0, 1, 2], 4, 0.0, [], 99)
	for i in 12:
		assert_int(a.take().color).is_equal(b.take().color)


func test_fixed_sequence_is_used_in_order() -> void:
	var feeder := FeederModel.new([0, 1], 2, 0.0, [1, 0, 0, 1], 7)
	var colors: Array[int] = []
	while feeder.remaining() > 0:
		colors.append(feeder.take().color)
	assert_array(colors).contains_exactly([1, 0, 0, 1])


func test_not_ready_when_empty() -> void:
	var feeder := FeederModel.new([0], 1, 0.0, [], 7)
	feeder.take()
	feeder.tick(5.0)
	assert_bool(feeder.is_ready()).is_false()
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests/logic`
Expected: FAIL, `PrismModel` and `FeederModel` not declared.

- [ ] **Step 3: Write the implementation**

`game/logic/prism_model.gd`:

```gdscript
class_name PrismModel
extends RefCounted
## Prism exits and which one is active.

var exits: Array[int]
var active_index := 0

var _full := {}


func _init(p_exits: Array[int]) -> void:
	assert(not p_exits.is_empty(), "A prism needs at least one exit")
	exits = p_exits.duplicate()


func active_color() -> int:
	return exits[active_index]


## Moves one exit clockwise, skipping exits whose bin is full.
func rotate() -> void:
	for i in exits.size():
		active_index = (active_index + 1) % exits.size()
		if not _full.has(exits[active_index]):
			return


func mark_full(color: int) -> void:
	_full[color] = true


func is_full(color: int) -> bool:
	return _full.has(color)


func accepts(item: ItemState) -> bool:
	return item.color == active_color() and not _full.has(item.color)
```

`game/logic/feeder_model.gd`:

```gdscript
class_name FeederModel
extends RefCounted
## The queue of items still to enter the belt, and the insert timer.

var interval: float

var _queue: Array[int] = []
var _timer: float


func _init(colors: Array[int], per_color: int, p_interval: float, sequence: Array[int], rng_seed: int) -> void:
	interval = p_interval
	_timer = interval
	if not sequence.is_empty():
		_queue = sequence.duplicate()
		return
	for color in colors:
		for i in per_color:
			_queue.append(color)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	# Fisher-Yates with our own RNG, so the order depends only on the seed.
	for i in range(_queue.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := _queue[i]
		_queue[i] = _queue[j]
		_queue[j] = swap


func tick(delta: float) -> void:
	_timer = minf(_timer + delta, interval)


func is_ready() -> bool:
	return not _queue.is_empty() and _timer >= interval


func take() -> ItemState:
	_timer = 0.0
	return ItemState.new(_queue.pop_front())


func remaining() -> int:
	return _queue.size()
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `tools/run_tests.sh res://tests/logic`
Expected: 19 tests passed (8 belt, 5 prism, 6 feeder).

- [ ] **Step 5: Commit**

```bash
git add game/logic tests/logic
git commit -m "feat: add prism and feeder models"
```

---

### Task 5: GameSim, the rules of one level

**Files:**
- Create: `game/logic/game_sim.gd`
- Modify: `tests/helpers/test_levels.gd` (add `run`)
- Test: `tests/logic/test_game_sim.gd`

**Interfaces:**
- Consumes: `LevelData`, `PrismData` (Task 2), `BeltModel`, `ItemState` (Task 3), `PrismModel`, `FeederModel` (Task 4).
- Produces `GameSim.new(data: LevelData)` with:
  - Signals: `item_inserted(slot: int, item: ItemState)`, `item_sorted(slot: int, item: ItemState)`, `item_passed(slot: int, item: ItemState)`, `bin_filled(color: int)`, `prism_rotated(active_index: int)`, `combo_changed(step: int)`, `belt_pressure_changed(value: float)`, `level_won(stars: int)`, `level_lost(reason: StringName)`.
  - Fields: `data`, `belt`, `prism`, `feeder`, `state: State` (`PLAYING`, `WON`, `LOST`), `bin_counts: Dictionary` (colour to count), `peak_pressure: float`, `combo: int`, `prism_point: float`.
  - Methods: `tap() -> void`, `step(delta: float) -> void`, `combo_step() -> int` (combo capped at 8), static `stars_for_peak(peak: float) -> int`.
  - Constants: `MAX_STEP := 0.1`, `MAX_COMBO_STEP := 8`.

Timing used by these tests (slot_count 8, prism at 0, feeder at 4, speed 1 slot/s): the first insert happens at t = 1 s into slot 3. Slot 3 reaches the prism at t = 5 s. A second insert at t = 2 s goes into slot 2, which reaches the prism at t = 6 s.

- [ ] **Step 1: Add `run` to the test helper**

Append to `tests/helpers/test_levels.gd`:

```gdscript
static func run(sim: GameSim, seconds: float) -> void:
	var steps := roundi(seconds / STEP)
	for i in steps:
		sim.step(STEP)
```

- [ ] **Step 2: Write the failing tests**

`tests/logic/test_game_sim.gd`:

```gdscript
extends GdUnitTestSuite

var _events: Array = []


func _record(sim: GameSim) -> void:
	_events = []
	sim.item_inserted.connect(func(slot: int, item: ItemState) -> void: _events.append(["inserted", slot, item.color]))
	sim.item_sorted.connect(func(slot: int, item: ItemState) -> void: _events.append(["sorted", slot, item.color]))
	sim.item_passed.connect(func(slot: int, item: ItemState) -> void: _events.append(["passed", slot, item.color]))
	sim.bin_filled.connect(func(color: int) -> void: _events.append(["bin_filled", color]))
	sim.combo_changed.connect(func(step: int) -> void: _events.append(["combo", step]))
	sim.level_won.connect(func(stars: int) -> void: _events.append(["won", stars]))
	sim.level_lost.connect(func(reason: StringName) -> void: _events.append(["lost", reason]))


func _named(name: String) -> Array:
	return _events.filter(func(e: Array) -> bool: return e[0] == name)


func test_first_item_enters_at_feeder() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [0], 100.0))
	_record(sim)
	TestLevels.run(sim, 1.0)
	assert_array(_named("inserted")).contains_exactly([["inserted", 3, 0]])


func test_matching_item_is_sorted() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [0], 100.0))
	_record(sim)
	TestLevels.run(sim, 5.0)
	assert_array(_named("sorted")).contains_exactly([["sorted", 3, 0]])
	assert_int(sim.bin_counts[0]).is_equal(1)
	assert_object(sim.belt.get_item(3)).is_null()


func test_mismatched_item_passes_and_stays() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [1], 100.0))
	_record(sim)
	TestLevels.run(sim, 5.0)
	assert_array(_named("passed")).contains_exactly([["passed", 3, 1]])
	assert_int(sim.belt.get_item(3).color).is_equal(1)


func test_combo_counts_sorts_and_resets_on_pass() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [0, 0, 1], 1.0))
	_record(sim)
	TestLevels.run(sim, 7.0)
	assert_array(_named("combo")).contains_exactly([["combo", 1], ["combo", 2], ["combo", 0]])
	assert_int(sim.combo).is_equal(0)


func test_full_bin_emits_and_wins_when_all_full() -> void:
	var sim := GameSim.new(TestLevels.make([0], 8, 1, [0], 100.0))
	_record(sim)
	TestLevels.run(sim, 5.0)
	assert_array(_named("bin_filled")).contains_exactly([["bin_filled", 0]])
	# Peak pressure was 1 of 8 slots, below 50%.
	assert_array(_named("won")).contains_exactly([["won", 3]])
	assert_int(sim.state).is_equal(GameSim.State.WON)


func test_belt_full_loses() -> void:
	var sequence: Array[int] = [1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0]
	var sim := GameSim.new(TestLevels.make([0, 1], 4, 6, sequence, 0.25))
	_record(sim)
	TestLevels.run(sim, 10.0)
	assert_array(_named("lost")).contains_exactly([["lost", &"belt_full"]])
	assert_int(sim.state).is_equal(GameSim.State.LOST)


func test_nothing_happens_after_the_level_ends() -> void:
	var sim := GameSim.new(TestLevels.make([0], 8, 1, [0], 100.0))
	TestLevels.run(sim, 5.0)
	var offset := sim.belt.offset
	sim.step(0.05)
	sim.tap()
	assert_float(sim.belt.offset).is_equal(offset)
	assert_int(sim.prism.active_index).is_equal(0)


func test_step_clamps_large_delta() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [0], 100.0, 2.0))
	sim.step(5.0)
	assert_float(sim.belt.offset).is_equal_approx(2.0 * GameSim.MAX_STEP, 0.0001)


func test_tap_spam_counts_every_tap() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1, 2], 8, 6, [0], 100.0))
	var rotations: Array[int] = []
	sim.prism_rotated.connect(func(index: int) -> void: rotations.append(index))
	for i in 5:
		sim.tap()
	assert_array(rotations).contains_exactly([1, 2, 0, 1, 2])
	assert_int(sim.prism.active_index).is_equal(2)


func test_sort_before_insert_in_same_frame() -> void:
	# 4 slots, prism at 0, feeder at 2. Stepping from offset 0.9375 to 1.0
	# brings slot 3 to the prism and slot 1 to the feeder in the same frame.
	var sim := GameSim.new(TestLevels.make([0, 1], 4, 6, [0], 100.0, 1.0, 0.0, 2.0))
	_record(sim)
	sim.belt.offset = 0.9375
	sim.belt.set_item(0, ItemState.new(1))
	sim.belt.set_item(2, ItemState.new(1))
	sim.belt.set_item(3, ItemState.new(0))
	sim.step(0.0625)
	assert_array(_named("sorted")).contains_exactly([["sorted", 3, 0]])
	assert_array(_named("inserted")).contains_exactly([["inserted", 1, 0]])
	assert_array(_named("lost")).is_empty()


func test_combo_step_caps_at_eight() -> void:
	var sim := GameSim.new(TestLevels.make([0], 8, 6, [0], 100.0))
	sim.combo = 11
	assert_int(sim.combo_step()).is_equal(8)


func test_stars_for_peak() -> void:
	assert_int(GameSim.stars_for_peak(0.0)).is_equal(3)
	assert_int(GameSim.stars_for_peak(0.49)).is_equal(3)
	assert_int(GameSim.stars_for_peak(0.5)).is_equal(2)
	assert_int(GameSim.stars_for_peak(0.79)).is_equal(2)
	assert_int(GameSim.stars_for_peak(0.8)).is_equal(1)
	assert_int(GameSim.stars_for_peak(1.0)).is_equal(1)
```

- [ ] **Step 3: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests/logic/test_game_sim.gd`
Expected: FAIL, `GameSim` not declared.

- [ ] **Step 4: Write the implementation**

`game/logic/game_sim.gd`:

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
```

- [ ] **Step 5: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all tests passed (1 smoke, 6 data, 19 logic, 12 game sim).

- [ ] **Step 6: Commit**

```bash
git add game/logic tests
git commit -m "feat: add GameSim level rules"
```

---

### Task 6: Haptics service

**Files:**
- Create: `autoload/haptics.gd`
- Modify: `project.godot` (autoload)
- Test: `tests/autoload/test_haptics.gd`

**Interfaces:**
- Produces autoload `Haptics` with:
  - `enabled: bool` (default true), `backend: Callable` with signature `(duration_ms: int, amplitude: float) -> void` (default calls `Input.vibrate_handheld`).
  - `pattern_for(event: StringName, combo_step := 0) -> Array` returning pulses `[duration_ms: int, amplitude: float, gap_ms: int]`.
  - `play(event: StringName, combo_step := 0) -> void`. The first pulse fires synchronously; later pulses wait `duration + gap` ms in real time (ignoring `Engine.time_scale`).
  - Events: `&"tap"`, `&"sort"`, `&"bin_full"`, `&"pressure"`, `&"win"`, `&"lose"`.

- [ ] **Step 1: Write the failing tests**

`tests/autoload/test_haptics.gd`:

```gdscript
extends GdUnitTestSuite

const HapticsScript := preload("res://autoload/haptics.gd")

var _calls: Array = []


func _make() -> Node:
	_calls = []
	var haptics: Node = auto_free(HapticsScript.new())
	haptics.backend = func(ms: int, amp: float) -> void: _calls.append([ms, amp])
	add_child(haptics)
	return haptics


func test_patterns_match_design_doc() -> void:
	var h := _make()
	assert_array(h.pattern_for(&"tap")).is_equal([[10, 0.3, 0]])
	assert_array(h.pattern_for(&"bin_full")).is_equal([[20, 0.7, 60], [20, 0.7, 0]])
	assert_array(h.pattern_for(&"pressure")).is_equal([[12, 0.4, 0]])
	assert_array(h.pattern_for(&"win")).is_equal([[15, 0.4, 50], [20, 0.6, 50], [30, 0.9, 0]])
	assert_array(h.pattern_for(&"lose")).is_equal([[250, 0.5, 0]])


func test_sort_strength_rises_with_combo_and_caps() -> void:
	var h := _make()
	assert_float(h.pattern_for(&"sort", 0)[0][1]).is_equal_approx(0.5, 0.001)
	assert_float(h.pattern_for(&"sort", 4)[0][1]).is_equal_approx(0.7, 0.001)
	assert_float(h.pattern_for(&"sort", 8)[0][1]).is_equal_approx(0.9, 0.001)
	assert_float(h.pattern_for(&"sort", 20)[0][1]).is_equal_approx(0.9, 0.001)


func test_play_fires_first_pulse_immediately() -> void:
	var h := _make()
	h.play(&"tap")
	assert_array(_calls).is_equal([[10, 0.3]])


func test_play_fires_every_pulse_of_a_pattern() -> void:
	var h := _make()
	h.play(&"bin_full")
	await await_millis(200)
	assert_array(_calls).is_equal([[20, 0.7], [20, 0.7]])


func test_disabled_plays_nothing() -> void:
	var h := _make()
	h.enabled = false
	h.play(&"win")
	assert_array(_calls).is_empty()


func test_unknown_event_plays_nothing() -> void:
	var h := _make()
	h.play(&"nonsense")
	assert_array(_calls).is_empty()
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests/autoload/test_haptics.gd`
Expected: FAIL, cannot preload `res://autoload/haptics.gd`.

- [ ] **Step 3: Write the implementation**

`autoload/haptics.gd`:

```gdscript
extends Node
## Maps game events to vibration patterns. Autoload name: Haptics.
## A pulse is [duration_ms, amplitude 0..1, gap_ms before the next pulse].

const PATTERNS := {
	&"tap": [[10, 0.3, 0]],
	&"bin_full": [[20, 0.7, 60], [20, 0.7, 0]],
	&"pressure": [[12, 0.4, 0]],
	&"win": [[15, 0.4, 50], [20, 0.6, 50], [30, 0.9, 0]],
	&"lose": [[250, 0.5, 0]],
}
const SORT_DURATION_MS := 15
const SORT_BASE := 0.5
const SORT_PER_STEP := 0.05
const SORT_MAX := 0.9

var enabled := true
var backend: Callable


func _init() -> void:
	backend = _vibrate


func pattern_for(event: StringName, combo_step := 0) -> Array:
	if event == &"sort":
		var amplitude := minf(SORT_BASE + SORT_PER_STEP * combo_step, SORT_MAX)
		return [[SORT_DURATION_MS, amplitude, 0]]
	return PATTERNS.get(event, [])


func play(event: StringName, combo_step := 0) -> void:
	if not enabled:
		return
	var pulses := pattern_for(event, combo_step)
	for i in pulses.size():
		var pulse: Array = pulses[i]
		backend.call(pulse[0], pulse[1])
		if i < pulses.size() - 1:
			var wait_s := (pulse[0] + pulse[2]) / 1000.0
			# ignore_time_scale = true, so slow motion never stretches haptics.
			await get_tree().create_timer(wait_s, true, false, true).timeout


func _vibrate(duration_ms: int, amplitude: float) -> void:
	Input.vibrate_handheld(duration_ms, amplitude)
```

- [ ] **Step 4: Register the autoload**

Add to `project.godot`:

```ini
[autoload]

Haptics="*res://autoload/haptics.gd"
```

- [ ] **Step 5: Run tests to verify they pass**

Run: `tools/run_tests.sh res://tests/autoload/test_haptics.gd`
Expected: 6 tests passed.

- [ ] **Step 6: Commit**

```bash
git add autoload/haptics.gd project.godot tests/autoload
git commit -m "feat: add Haptics service with design-doc patterns"
```

---

### Task 7: Generated sound effects and Audio service

**Files:**
- Create: `audio/tone_synth.gd`, `autoload/audio.gd`
- Modify: `project.godot` (autoload)
- Test: `tests/audio/test_tone_synth.gd`

**Interfaces:**
- Produces:
  - `ToneSynth.make_tone(frequency: float, duration_s: float, volume := 0.6, pitch_drop := 0.0) -> AudioStreamWAV` (16-bit mono, 44100 Hz).
  - `ToneSynth.combo_pitch(step: int) -> float`: pitch scale for combo step 1 to 8 on a major scale; step 0 or 1 gives 1.0.
  - `ToneSynth.COLOR_NOTES`: base frequency per colour id.
  - Autoload `Audio` with `enabled: bool`, `play_sort(color: int, combo_step: int)`, `play_click()`, `play_bin_full()`, `play_win()`, `play_lose()`.

- [ ] **Step 1: Write the failing tests**

`tests/audio/test_tone_synth.gd`:

```gdscript
extends GdUnitTestSuite


func test_tone_has_expected_format_and_length() -> void:
	var wav := ToneSynth.make_tone(440.0, 0.1)
	assert_int(wav.format).is_equal(AudioStreamWAV.FORMAT_16_BITS)
	assert_int(wav.mix_rate).is_equal(44100)
	assert_bool(wav.stereo).is_false()
	assert_int(wav.data.size()).is_equal(4410 * 2)


func test_tone_is_not_silent_and_ends_quiet() -> void:
	var wav := ToneSynth.make_tone(440.0, 0.1)
	var peak := 0
	for i in range(0, 2000, 2):
		peak = maxi(peak, absi(wav.data.decode_s16(i)))
	assert_int(peak).is_greater(5000)
	var tail := absi(wav.data.decode_s16(wav.data.size() - 2))
	assert_int(tail).is_less(300)


func test_combo_pitch_follows_major_scale() -> void:
	assert_float(ToneSynth.combo_pitch(0)).is_equal_approx(1.0, 0.0001)
	assert_float(ToneSynth.combo_pitch(1)).is_equal_approx(1.0, 0.0001)
	assert_float(ToneSynth.combo_pitch(3)).is_equal_approx(pow(2.0, 4.0 / 12.0), 0.0001)
	assert_float(ToneSynth.combo_pitch(8)).is_equal_approx(2.0, 0.0001)
	assert_float(ToneSynth.combo_pitch(12)).is_equal_approx(2.0, 0.0001)


func test_every_colour_has_a_note() -> void:
	assert_int(ToneSynth.COLOR_NOTES.size()).is_equal(4)
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests/audio`
Expected: FAIL, `ToneSynth` not declared.

- [ ] **Step 3: Write the implementation**

`audio/tone_synth.gd`:

```gdscript
class_name ToneSynth
extends RefCounted
## Generates short sound effects in code, so the prototype needs no audio files.

const MIX_RATE := 44100
## C5, E5, G5, A5: a pentatonic set, so any two colours sound good together.
const COLOR_NOTES := [523.25, 659.25, 783.99, 880.0]
## Semitone offsets for combo steps 1 to 8.
const MAJOR_SCALE := [0, 2, 4, 5, 7, 9, 11, 12]


static func make_tone(frequency: float, duration_s: float, volume := 0.6, pitch_drop := 0.0) -> AudioStreamWAV:
	var count := int(MIX_RATE * duration_s)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var attack := int(MIX_RATE * 0.004)
	for i in count:
		var t := float(i) / count
		var envelope := minf(1.0, float(i) / maxi(attack, 1)) * pow(1.0 - t, 3.0)
		var freq := frequency * (1.0 - pitch_drop * t)
		phase += TAU * freq / MIX_RATE
		# Fundamental plus a soft octave gives a rounder "pop".
		var sample := (sin(phase) + 0.3 * sin(phase * 2.0)) / 1.3
		data.encode_s16(i * 2, int(clampf(sample * envelope * volume, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav


static func combo_pitch(step: int) -> float:
	if step <= 1:
		return 1.0
	var index := mini(step, MAJOR_SCALE.size()) - 1
	return pow(2.0, MAJOR_SCALE[index] / 12.0)
```

`autoload/audio.gd`:

```gdscript
extends Node
## Pooled sound effect playback. Autoload name: Audio.

const POOL_SIZE := 8

var enabled := true

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _sort_tones: Array[AudioStreamWAV] = []
var _click: AudioStreamWAV
var _bin_full: AudioStreamWAV
var _win: Array[AudioStreamWAV] = []
var _lose: AudioStreamWAV


func _ready() -> void:
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	for note in ToneSynth.COLOR_NOTES:
		_sort_tones.append(ToneSynth.make_tone(note, 0.16, 0.55, 0.08))
	_click = ToneSynth.make_tone(1800.0, 0.025, 0.25)
	_bin_full = ToneSynth.make_tone(1046.5, 0.3, 0.5)
	for note in [523.25, 659.25, 783.99]:
		_win.append(ToneSynth.make_tone(note, 0.35, 0.5))
	_lose = ToneSynth.make_tone(196.0, 0.45, 0.5, 0.4)


func play_sort(color: int, combo_step: int) -> void:
	_play(_sort_tones[color], ToneSynth.combo_pitch(combo_step))


func play_click() -> void:
	_play(_click, 1.0)


func play_bin_full() -> void:
	_play(_bin_full, 1.0)


func play_win() -> void:
	for i in _win.size():
		_play(_win[i], 1.0)
		await get_tree().create_timer(0.09, true, false, true).timeout


func play_lose() -> void:
	_play(_lose, 1.0)


func _play(stream: AudioStreamWAV, pitch: float) -> void:
	if not enabled:
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = stream
	player.pitch_scale = pitch
	player.play()
```

- [ ] **Step 4: Register the autoload**

In `project.godot` under `[autoload]`, add after the Haptics line:

```ini
Audio="*res://autoload/audio.gd"
```

- [ ] **Step 5: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all tests passed.

- [ ] **Step 6: Commit**

```bash
git add audio autoload/audio.gd project.godot tests/audio
git commit -m "feat: add generated sound effects and Audio service"
```

---

### Task 8: Views, level wiring and input

**Files:**
- Create: `ui/palette.gd`, `game/item_view.gd`, `game/belt_view.gd`, `game/prism_view.gd`, `game/bin_view.gd`, `game/input_zone.gd`, `tools/autoplay_bot.gd`, `game/level.gd`, `game/level.tscn`
- Test: `tests/game/test_input_zone.gd`, `tests/game/test_autoplay_bot.gd`, `tests/ui/test_palette.gd`

**Interfaces:**
- Consumes: `GameSim` and its signals (Task 5), `PrototypeLevels` (Task 2), `Haptics` (Task 6), `Audio` (Task 7).
- Produces:
  - `Palette` constants `BACKGROUND`, `SURFACE`, `BELT`, `TEXT`, `TEXT_DIM`, `DANGER`; `item_color(id: int) -> Color`; `glow(id: int, strength := 1.6) -> Color`; `shape_for(id: int) -> Shape`; `shape_points(shape: Shape, radius: float) -> PackedVector2Array`.
  - `ItemView`: `setup(color: int)`, `animate() -> Tween`, `stop()`, `pop_in()`, `wobble()`.
  - `BeltView`: `bind(sim: GameSim)`, `reset()`, `point_at(belt_position: float) -> Vector2`, `take(slot: int) -> ItemView`, `release(view: ItemView)`, field `pressure: float`.
  - `PrismView`: `setup(exits: Array[int])`, `set_active(index: int)`, `set_full(color: int)`, `set_combo(step: int)`.
  - `BinView`: `setup(color: int, target: int)`, `add_one()`, `burst()`, `is_full() -> bool`, `SIZE`.
  - `InputZone.is_play_area(local_position: Vector2, visible_size: Vector2) -> bool`.
  - `AutoplayBot.wants_tap(sim: GameSim) -> bool`.
  - `level.gd` methods `load_level(index: int)` and signals handled per below. Task 9 adds the HUD and Task 10 adds Juice.

- [ ] **Step 1: Write the failing tests**

`tests/game/test_input_zone.gd`:

```gdscript
extends GdUnitTestSuite

const SIZE := Vector2(1080, 1920)


func test_taps_in_the_middle_are_play_taps() -> void:
	assert_bool(InputZone.is_play_area(Vector2(540, 900), SIZE)).is_true()


func test_taps_in_hud_zones_are_ignored() -> void:
	assert_bool(InputZone.is_play_area(Vector2(540, 100), SIZE)).is_false()
	assert_bool(InputZone.is_play_area(Vector2(540, 1800), SIZE)).is_false()


func test_zones_follow_taller_screens() -> void:
	var tall := Vector2(1080, 2340)
	assert_bool(InputZone.is_play_area(Vector2(540, 2200), tall)).is_false()
	assert_bool(InputZone.is_play_area(Vector2(540, 1900), tall)).is_true()
```

`tests/game/test_autoplay_bot.gd`:

```gdscript
extends GdUnitTestSuite


func test_taps_when_next_item_does_not_match() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [], 100.0))
	sim.belt.set_item(6, ItemState.new(1))
	assert_bool(AutoplayBot.wants_tap(sim)).is_true()


func test_waits_when_next_item_matches() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [], 100.0))
	sim.belt.set_item(6, ItemState.new(0))
	sim.belt.set_item(2, ItemState.new(1))
	assert_bool(AutoplayBot.wants_tap(sim)).is_false()


func test_waits_on_empty_belt() -> void:
	var sim := GameSim.new(TestLevels.make([0, 1], 8, 6, [], 100.0))
	assert_bool(AutoplayBot.wants_tap(sim)).is_false()
```

`tests/ui/test_palette.gd`:

```gdscript
extends GdUnitTestSuite


func test_each_colour_has_its_own_shape() -> void:
	var shapes := {}
	for id in 4:
		shapes[Palette.shape_for(id)] = true
	assert_int(shapes.size()).is_equal(4)


func test_shape_point_counts() -> void:
	assert_int(Palette.shape_points(Palette.Shape.TRIANGLE, 30.0).size()).is_equal(3)
	assert_int(Palette.shape_points(Palette.Shape.SQUARE, 30.0).size()).is_equal(4)
	assert_int(Palette.shape_points(Palette.Shape.HEXAGON, 30.0).size()).is_equal(6)
	assert_int(Palette.shape_points(Palette.Shape.CIRCLE, 30.0).size()).is_equal(32)


func test_colours_match_design_doc() -> void:
	assert_str(Palette.item_color(0).to_html(false)).is_equal("ff4d6d")
	assert_str(Palette.item_color(3).to_html(false)).is_equal("4d9dff")
	assert_str(Palette.BACKGROUND.to_html(false)).is_equal("0e0f1a")
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests/game`
Expected: FAIL, `InputZone` and `AutoplayBot` not declared.

- [ ] **Step 3: Write the pure helpers**

`game/input_zone.gd`:

```gdscript
class_name InputZone
extends RefCounted
## Taps in the HUD strips must not rotate the prism.

const TOP_HUD := 200.0
const BOTTOM_HUD := 240.0


static func is_play_area(local_position: Vector2, visible_size: Vector2) -> bool:
	return local_position.y > TOP_HUD and local_position.y < visible_size.y - BOTTOM_HUD
```

`tools/autoplay_bot.gd`:

```gdscript
class_name AutoplayBot
extends RefCounted
## Plays perfectly enough for soak tests and screenshots.


static func wants_tap(sim: GameSim) -> bool:
	var best_slot := -1
	var best_distance := INF
	for slot in sim.belt.slot_count:
		if sim.belt.get_item(slot) == null:
			continue
		var distance := fposmod(sim.prism_point - sim.belt.slot_position(slot), sim.belt.slot_count)
		if distance < best_distance:
			best_distance = distance
			best_slot = slot
	if best_slot < 0:
		return false
	return sim.belt.get_item(best_slot).color != sim.prism.active_color()
```

`ui/palette.gd`:

```gdscript
class_name Palette
extends RefCounted
## Colours and shapes from docs/04-design.md.

enum Shape { CIRCLE, TRIANGLE, SQUARE, HEXAGON }

const BACKGROUND := Color("#0E0F1A")
const SURFACE := Color("#1A1C2E")
const BELT := Color("#2A2D45")
const TEXT := Color("#F4F5FA")
const TEXT_DIM := Color("#9A9DB8")
const DANGER := Color("#FF3B5C")
const ITEM_COLORS := [Color("#FF4D6D"), Color("#FFC23D"), Color("#3DDC97"), Color("#4D9DFF")]
const ITEM_SHAPES := [Shape.CIRCLE, Shape.TRIANGLE, Shape.SQUARE, Shape.HEXAGON]


static func item_color(id: int) -> Color:
	return ITEM_COLORS[id]


## HDR colour above 1.0, picked up by 2D glow.
static func glow(id: int, strength := 1.6) -> Color:
	var c := item_color(id)
	return Color(c.r * strength, c.g * strength, c.b * strength, 1.0)


static func shape_for(id: int) -> Shape:
	return ITEM_SHAPES[id]


static func shape_points(shape: Shape, radius: float) -> PackedVector2Array:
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
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all tests passed.

- [ ] **Step 5: Write the views**

`game/item_view.gd`:

```gdscript
class_name ItemView
extends Node2D
## One item's visuals. Pooled by BeltView.

const RADIUS := 34.0

var color_id := 0

var _tween: Tween


func setup(p_color: int) -> void:
	stop()
	color_id = p_color
	scale = Vector2.ONE
	rotation = 0.0
	visible = true
	queue_redraw()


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


func _draw() -> void:
	var base := Palette.item_color(color_id)
	for i in 3:
		draw_circle(Vector2.ZERO, RADIUS * (1.7 - i * 0.2), Color(base, 0.07))
	var points := Palette.shape_points(Palette.shape_for(color_id), RADIUS)
	draw_colored_polygon(points, Palette.glow(color_id, 1.35))
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, Color(1, 1, 1, 0.4), 3.0, true)
```

`game/belt_view.gd`:

```gdscript
class_name BeltView
extends Node2D
## Draws the belt and moves pooled ItemViews along it.

const BELT_WIDTH := 92.0
const EDGE_WIDTH := 104.0
const DANGER_PRESSURE := 0.8

var pressure := 0.0

var _sim: GameSim
var _curve: Curve2D
var _length := 0.0
var _views := {}
var _flying: Array[ItemView] = []
var _pool: Array[ItemView] = []
var _pulse_time := 0.0


func bind(sim: GameSim) -> void:
	reset()
	_sim = sim
	_curve = sim.data.track
	_length = _curve.get_baked_length()
	pressure = 0.0
	sim.item_inserted.connect(_on_item_inserted)
	sim.item_passed.connect(_on_item_passed)
	sim.belt_pressure_changed.connect(func(value: float) -> void: pressure = value)
	queue_redraw()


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


func _process(delta: float) -> void:
	if _sim == null:
		return
	for slot in _views:
		_views[slot].position = point_at(_sim.belt.slot_position(slot))
	if pressure > DANGER_PRESSURE:
		_pulse_time += delta
		queue_redraw()
	elif _pulse_time > 0.0:
		_pulse_time = 0.0
		queue_redraw()


func _draw() -> void:
	if _curve == null:
		return
	var points := _curve.get_baked_points()
	if points.size() < 2:
		return
	var closed := points.duplicate()
	closed.append(points[0])
	var edge := Color(1, 1, 1, 0.08)
	if pressure > DANGER_PRESSURE:
		var pulse := 0.5 + 0.5 * sin(_pulse_time * TAU)
		edge = Color(Palette.DANGER, 0.35 + 0.5 * pulse)
	draw_polyline(closed, edge, EDGE_WIDTH, true)
	draw_polyline(closed, Palette.BELT, BELT_WIDTH, true)


func _on_item_inserted(slot: int, item: ItemState) -> void:
	var view := _acquire()
	view.setup(item.color)
	view.position = point_at(_sim.belt.slot_position(slot))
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

`game/prism_view.gd`:

```gdscript
class_name PrismView
extends Node2D
## The rotating prism ring. Exit i sits at local angle PI/2 - i*step, so the
## active exit points down toward the bins when rotation = active_index * step.

const OUTER := 96.0
const INNER := 52.0
const GAP := 0.07
## 8 degrees in radians.
const OVERSHOOT := 0.13962634

var exits: Array[int] = []
var active_index := 0

var _target_angle := 0.0
var _tween: Tween
var _full := {}
var _combo := 0


func setup(p_exits: Array[int]) -> void:
	exits = p_exits.duplicate()
	active_index = 0
	_target_angle = 0.0
	rotation = 0.0
	_full.clear()
	_combo = 0
	queue_redraw()


## Spins clockwise to `index`: 60 ms out to the overshoot, 30 ms back.
func set_active(index: int) -> void:
	var count := exits.size()
	var steps := posmod(index - active_index, count)
	if steps == 0:
		steps = count
	active_index = index
	_target_angle += steps * TAU / count
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "rotation", _target_angle + OVERSHOOT, 0.06) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "rotation", _target_angle, 0.03) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	queue_redraw()


func set_full(color: int) -> void:
	_full[color] = true
	queue_redraw()


func set_combo(step: int) -> void:
	_combo = step
	queue_redraw()


func _draw() -> void:
	var count := exits.size()
	if count == 0:
		return
	var step := TAU / count
	for i in count:
		var center := PI / 2.0 - i * step
		var color := Palette.item_color(exits[i])
		if _full.has(exits[i]):
			color = Color(color, 0.25)
		elif i == active_index:
			color = Palette.glow(exits[i], 1.8)
		else:
			color = Color(color, 0.55)
		draw_colored_polygon(_ring_segment(center - step / 2.0 + GAP, center + step / 2.0 - GAP), color)
	if _combo > 0:
		draw_arc(Vector2.ZERO, OUTER + 12.0, 0.0, TAU, 64, Color(1, 1, 1, 0.06 * _combo), 6.0, true)


func _ring_segment(from_angle: float, to_angle: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in 13:
		var angle := lerpf(from_angle, to_angle, k / 12.0)
		points.append(Vector2(cos(angle), sin(angle)) * OUTER)
	for k in 13:
		var angle := lerpf(to_angle, from_angle, k / 12.0)
		points.append(Vector2(cos(angle), sin(angle)) * INNER)
	return points
```

`game/bin_view.gd`:

```gdscript
class_name BinView
extends Node2D
## A colour bin with a wobbling liquid fill.

const SIZE := Vector2(124, 190)
const INSET := 10.0
const WAVE_SEGMENTS := 16

var color_id := 0
var target := 6
var count := 0

var _fill := 0.0
var _wobble := 0.0
var _time := 0.0
var _style := StyleBoxFlat.new()


func setup(p_color: int, p_target: int) -> void:
	color_id = p_color
	target = p_target
	count = 0
	_fill = 0.0
	_wobble = 0.0
	scale = Vector2.ONE
	_style.bg_color = Palette.SURFACE
	_style.set_corner_radius_all(24)
	_style.border_color = Color(Palette.item_color(color_id), 0.6)
	_style.set_border_width_all(3)
	queue_redraw()


func is_full() -> bool:
	return count >= target


## Fill rises over 250 ms; the surface wobbles for 400 ms.
func add_one() -> void:
	count = mini(count + 1, target)
	_wobble = 1.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "_fill", float(count) / target, 0.25) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "_wobble", 0.0, 0.4)


## 300 ms scale burst when the bin is full.
func burst() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.15, 1.15), 0.12) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE, 0.18)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(-SIZE / 2.0, SIZE)
	_style.draw(get_canvas_item(), rect)
	if _fill > 0.0:
		var inner := rect.grow(-INSET)
		var top := inner.end.y - inner.size.y * _fill
		var points := PackedVector2Array()
		for k in WAVE_SEGMENTS + 1:
			var x := lerpf(inner.position.x, inner.end.x, float(k) / WAVE_SEGMENTS)
			var y := top + sin(_time * 18.0 + k * 0.9) * 9.0 * _wobble
			points.append(Vector2(x, y))
		points.append(inner.end)
		points.append(Vector2(inner.position.x, inner.end.y))
		draw_colored_polygon(points, Palette.glow(color_id, 1.25 if is_full() else 1.0))
	var marker := PackedVector2Array()
	for p in Palette.shape_points(Palette.shape_for(color_id), 14.0):
		marker.append(p + Vector2(0.0, SIZE.y / 2.0 + 34.0))
	draw_colored_polygon(marker, Palette.item_color(color_id))
```

- [ ] **Step 6: Write the level controller and scene**

`game/level.tscn`:

```
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://game/level.gd" id="1"]

[node name="Level" type="Node2D"]
script = ExtResource("1")
```

`game/level.gd` (Task 9 and Task 10 extend it):

```gdscript
extends Node2D
## Builds one level from data and wires GameSim signals to views, sound and haptics.
## User args (after `--`): --autoplay, --screenshot=<path>, --screenshot-at=<seconds, default 6>,
## --quit-after=<seconds>.

const BASE_SIZE := Vector2(1080, 1920)
const BIN_Y := 1560.0
const BIN_SPACING := 150.0
const FLIGHT_S := 0.18
const BOT_TAP_INTERVAL := 0.12
const HEARTBEAT_S := 1.0

var _levels: Array[LevelData] = []
var _index := 0
var _sim: GameSim
var _generation := 0
var _belt_view: BeltView
var _prism_view: PrismView
var _bins := {}
var _bins_root: Node2D
var _heartbeat := 0.0
var _paused := false
var _autoplay := false
var _bot_cooldown := 0.0


func _ready() -> void:
	RenderingServer.set_default_clear_color(Palette.BACKGROUND)
	_setup_glow()
	_belt_view = BeltView.new()
	add_child(_belt_view)
	_prism_view = PrismView.new()
	add_child(_prism_view)
	_bins_root = Node2D.new()
	add_child(_bins_root)
	get_viewport().size_changed.connect(_center_vertically)
	_center_vertically()
	_levels = PrototypeLevels.all()
	_read_user_args()
	load_level(0)


func load_level(index: int) -> void:
	_generation += 1
	Engine.time_scale = 1.0
	_index = posmod(index, _levels.size())
	_sim = GameSim.new(_levels[_index])
	_sim.item_sorted.connect(_on_item_sorted)
	_sim.prism_rotated.connect(_on_prism_rotated)
	_sim.combo_changed.connect(_prism_view.set_combo)
	_sim.level_won.connect(_on_level_won)
	_sim.level_lost.connect(_on_level_lost)
	_belt_view.bind(_sim)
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


func _process(delta: float) -> void:
	if _paused:
		return
	_sim.step(delta)
	if _autoplay:
		_bot_cooldown -= delta
		if _bot_cooldown <= 0.0 and AutoplayBot.wants_tap(_sim):
			_bot_cooldown = BOT_TAP_INTERVAL
			_on_tap()
	if _sim.state == GameSim.State.PLAYING and _belt_view.pressure > BeltView.DANGER_PRESSURE:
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
	Audio.play_sort(bin.color_id, combo_step)
	Haptics.play(&"sort", combo_step)
	if bin.is_full():
		bin.burst()
		_prism_view.set_full(bin.color_id)
		Audio.play_bin_full()
		Haptics.play(&"bin_full")


func _on_level_won(stars: int) -> void:
	Haptics.play(&"win")
	Audio.play_win()
	print("level_won stars=%d t=%.1f" % [stars, Time.get_ticks_msec() / 1000.0])


func _on_level_lost(reason: StringName) -> void:
	Haptics.play(&"lose")
	Audio.play_lose()
	print("level_lost reason=%s t=%.1f" % [reason, Time.get_ticks_msec() / 1000.0])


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
	get_viewport().get_texture().get_image().save_png(path)
	print("screenshot saved %s" % path)
	get_tree().quit()


func _quit_later(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
	get_tree().quit()
```

- [ ] **Step 7: Run tests**

Run: `tools/run_tests.sh`
Expected: all tests passed.

- [ ] **Step 8: Run the game with autoplay and check logs and a screenshot**

Run (from the project directory):

```bash
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
SHOT="$PWD/build/shots"   # build/ is gitignored
mkdir -p "$SHOT"
"$GODOT" --path . -- --autoplay --screenshot="$SHOT/task8.png" 2>&1 | tee "$SHOT/task8.log"
grep -E "ERROR|SCRIPT ERROR" "$SHOT/task8.log" && echo "ERRORS FOUND" || echo "no errors"
```

Expected: `screenshot saved ...` and `no errors`. Open `task8.png` with the Read tool. It must show the dark background, a grey stadium belt, coloured shape items on the belt, the prism ring at the bottom of the belt with the active exit glowing, and 2 bins below it with some fill.

- [ ] **Step 9: Soak-test a full level with autoplay**

```bash
"$GODOT" --path . -- --autoplay --quit-after=60 2>&1 | grep -E "level_won|level_lost|ERROR"
```

Expected: `level_won stars=...` for level 1, and no `ERROR` lines.

- [ ] **Step 10: Commit**

```bash
git add ui game tools tests
git commit -m "feat: add belt, prism, bin and item views wired to GameSim"
```

---

### Task 9: HUD with pressure bar, fps meter, win and lose overlay

**Files:**
- Create: `ui/hud/hud.gd`
- Modify: `game/level.gd`

**Interfaces:**
- Consumes: `Palette` (Task 8), `GameSim` signals (Task 5).
- Produces `Hud` (CanvasLayer) with:
  - Signals: `restart_pressed`, `prev_pressed`, `next_pressed`, `star_landed(index: int)`.
  - Methods: `show_level(number: int)`, `set_pressure(value: float)`, `show_win(stars: int)`, `show_lose()`, `hide_overlay()`.
  - An fps label showing `"<fps> fps · worst <ms> ms"` over the last 120 frames, measured in real time.

- [ ] **Step 1: Write `ui/hud/hud.gd`**

```gdscript
class_name Hud
extends CanvasLayer
## Prototype HUD: level label, pressure bar, fps meter, level switcher and result overlay.

signal restart_pressed
signal prev_pressed
signal next_pressed
signal star_landed(index: int)

const BAR_SIZE := Vector2(600, 16)
const FRAME_WINDOW := 120
const STAR_S := 0.25

var _root: Control
var _level_label: Label
var _bar_fill: ColorRect
var _fps_label: Label
var _overlay: Control
var _title: Label
var _stars: Array[Label] = []
var _next_button: Button
var _frame_ms := PackedFloat32Array()
var _last_usec := 0
var _fps_refresh := 0.0


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font_size = 40
	_root.theme = theme
	add_child(_root)
	_build_top()
	_build_bottom()
	_build_overlay()
	_last_usec = Time.get_ticks_usec()


func show_level(number: int) -> void:
	_level_label.text = "Level %d" % number
	set_pressure(0.0)
	hide_overlay()


func set_pressure(value: float) -> void:
	_bar_fill.size.x = BAR_SIZE.x * clampf(value, 0.0, 1.0)
	_bar_fill.color = Palette.DANGER if value > 0.8 else Palette.TEXT_DIM


func show_win(stars: int) -> void:
	_title.text = "Level complete"
	_next_button.visible = true
	_overlay.visible = true
	for star in _stars:
		star.visible = true
		star.modulate = Color(1, 1, 1, 0.15)
		star.scale = Vector2.ONE
	await get_tree().process_frame
	for i in stars:
		var star := _stars[i]
		star.pivot_offset = star.size / 2.0
		star.modulate = Color(1.6, 1.3, 0.4)
		star.scale = Vector2(2.2, 2.2)
		var tween := create_tween()
		tween.tween_property(star, "scale", Vector2.ONE, STAR_S) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await tween.finished
		star_landed.emit(i)


func show_lose() -> void:
	_title.text = "Belt full"
	_next_button.visible = false
	for star in _stars:
		star.visible = false
	_overlay.visible = true


func hide_overlay() -> void:
	_overlay.visible = false


func _process(delta: float) -> void:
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
		_fps_label.text = "%d fps · worst %.1f ms" % [Engine.get_frames_per_second(), worst]


func _build_top() -> void:
	_level_label = Label.new()
	_level_label.position = Vector2(48, 56)
	_level_label.add_theme_color_override("font_color", Palette.TEXT)
	_root.add_child(_level_label)
	var bar_back := ColorRect.new()
	bar_back.color = Palette.SURFACE
	bar_back.size = BAR_SIZE
	bar_back.position = Vector2(48, 130)
	bar_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bar_back)
	_bar_fill = ColorRect.new()
	_bar_fill.size = Vector2(0, BAR_SIZE.y)
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_back.add_child(_bar_fill)
	_fps_label = Label.new()
	_fps_label.add_theme_font_size_override("font_size", 24)
	_fps_label.add_theme_color_override("font_color", Palette.TEXT_DIM)
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_fps_label)
	_anchor(_fps_label, Vector2(1.0, 0.0), Rect2(-460, 60, 412, 40))


func _build_bottom() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	_root.add_child(row)
	_anchor(row, Vector2(0.5, 1.0), Rect2(-360, -210, 720, 120))
	row.add_child(_button("Prev", prev_pressed))
	row.add_child(_button("Restart", restart_pressed))
	row.add_child(_button("Next", next_pressed))


func _build_overlay() -> void:
	_overlay = ColorRect.new()
	(_overlay as ColorRect).color = Color(Palette.BACKGROUND, 0.85)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_overlay)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 40)
	_overlay.add_child(box)
	_anchor(box, Vector2(0.5, 0.5), Rect2(-300, -260, 600, 520))
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 56)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	var star_row := HBoxContainer.new()
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 24)
	box.add_child(star_row)
	for i in 3:
		var star := Label.new()
		star.text = "★"
		star.add_theme_font_size_override("font_size", 120)
		star_row.add_child(star)
		_stars.append(star)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	box.add_child(buttons)
	buttons.add_child(_button("Retry", restart_pressed))
	_next_button = _button("Next", next_pressed)
	buttons.add_child(_next_button)
	_overlay.visible = false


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


func _button(text: String, pressed_signal: Signal) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(180, 110)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(func() -> void: pressed_signal.emit())
	return button
```

- [ ] **Step 2: Wire the HUD in `game/level.gd`**

Add a field after `var _bins_root: Node2D`:

```gdscript
var _hud: Hud
```

In `_ready()`, after `add_child(_bins_root)`:

```gdscript
	_hud = Hud.new()
	add_child(_hud)
	_hud.restart_pressed.connect(func() -> void: load_level(_index))
	_hud.prev_pressed.connect(func() -> void: load_level(_index - 1))
	_hud.next_pressed.connect(func() -> void: load_level(_index + 1))
```

In `load_level()`, after `_sim.level_lost.connect(_on_level_lost)`:

```gdscript
	_sim.belt_pressure_changed.connect(_hud.set_pressure)
	_hud.show_level(_sim.data.number)
```

Replace `_on_level_won` and `_on_level_lost` with:

```gdscript
func _on_level_won(stars: int) -> void:
	var generation := _generation
	Haptics.play(&"win")
	Audio.play_win()
	print("level_won stars=%d t=%.1f" % [stars, Time.get_ticks_msec() / 1000.0])
	await get_tree().create_timer(0.6, true, false, true).timeout
	if generation == _generation:
		_hud.show_win(stars)


func _on_level_lost(reason: StringName) -> void:
	var generation := _generation
	Haptics.play(&"lose")
	Audio.play_lose()
	print("level_lost reason=%s t=%.1f" % [reason, Time.get_ticks_msec() / 1000.0])
	await get_tree().create_timer(0.4, true, false, true).timeout
	if generation == _generation:
		_hud.show_lose()
```

- [ ] **Step 3: Run tests**

Run: `tools/run_tests.sh`
Expected: all tests passed.

- [ ] **Step 4: Screenshot the win overlay with autoplay**

Read the win time from a soak run, then screenshot 2 seconds after it:

```bash
T=$("$GODOT" --path . -- --autoplay --quit-after=60 2>&1 | sed -n 's/.*level_won stars=[0-9] t=\([0-9.]*\).*/\1/p' | head -1)
"$GODOT" --path . -- --autoplay --screenshot="$SHOT/task9.png" --screenshot-at=$(echo "$T + 2" | bc) 2>&1 | grep -E "ERROR|screenshot"
```

Open `task9.png` with the Read tool. Expected: overlay with "Level complete", gold stars, Retry and Next buttons; level label and fps text at the top.

- [ ] **Step 5: Commit**

```bash
git add ui/hud game/level.gd
git commit -m "feat: add prototype HUD with pressure bar, fps meter and result overlay"
```

---

### Task 10: Juice: sparks, shake, slow motion

**Files:**
- Create: `game/juice.gd`
- Modify: `game/level.gd`

**Interfaces:**
- Consumes: `Palette` (Task 8), `Hud.star_landed` (Task 9).
- Produces `Juice` (Node) with `setup(camera: Camera2D, effects_parent: Node2D)`, `sparks(at: Vector2, color: int)`, `shake(pixels: float, duration_s: float)`, `slow_motion(time_scale: float, duration_s: float)`, `reset()`.

- [ ] **Step 1: Write `game/juice.gd`**

```gdscript
class_name Juice
extends Node
## Screen shake, slow motion and pooled spark bursts. All timing is real time.

const SPARK_POOL := 12

var _camera: Camera2D
var _sparks: Array[CPUParticles2D] = []
var _next := 0
var _shake_pixels := 0.0
var _shake_end_usec := 0
var _shake_duration_usec := 1
var _slow_generation := 0


func setup(camera: Camera2D, effects_parent: Node2D) -> void:
	_camera = camera
	var texture := _spark_texture()
	for i in SPARK_POOL:
		var particles := CPUParticles2D.new()
		particles.emitting = false
		particles.one_shot = true
		particles.amount = 18
		particles.lifetime = 0.45
		particles.explosiveness = 1.0
		particles.spread = 180.0
		particles.direction = Vector2.UP
		particles.initial_velocity_min = 260.0
		particles.initial_velocity_max = 420.0
		particles.gravity = Vector2(0, 600)
		particles.scale_amount_min = 0.35
		particles.scale_amount_max = 0.7
		particles.texture = texture
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 1))
		fade.set_color(1, Color(1, 1, 1, 0))
		particles.color_ramp = fade
		effects_parent.add_child(particles)
		_sparks.append(particles)


func sparks(at: Vector2, color: int) -> void:
	var particles := _sparks[_next]
	_next = (_next + 1) % _sparks.size()
	particles.position = at
	particles.color = Palette.glow(color, 1.8)
	particles.restart()


func shake(pixels: float, duration_s: float) -> void:
	_shake_pixels = maxf(_shake_pixels, pixels)
	_shake_duration_usec = int(duration_s * 1_000_000)
	_shake_end_usec = Time.get_ticks_usec() + _shake_duration_usec


func slow_motion(time_scale: float, duration_s: float) -> void:
	_slow_generation += 1
	var generation := _slow_generation
	Engine.time_scale = time_scale
	await get_tree().create_timer(duration_s, true, false, true).timeout
	if generation == _slow_generation:
		Engine.time_scale = 1.0


func reset() -> void:
	_slow_generation += 1
	Engine.time_scale = 1.0
	_shake_pixels = 0.0
	if _camera:
		_camera.offset = Vector2.ZERO


func _process(_delta: float) -> void:
	if _camera == null or _shake_pixels <= 0.0:
		return
	var remaining := _shake_end_usec - Time.get_ticks_usec()
	if remaining <= 0:
		_shake_pixels = 0.0
		_camera.offset = Vector2.ZERO
		return
	var strength := _shake_pixels * float(remaining) / _shake_duration_usec
	_camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength


static func _spark_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 32
	texture.height = 32
	return texture
```

- [ ] **Step 2: Wire Juice in `game/level.gd`**

Add a field after `var _hud: Hud`:

```gdscript
var _juice: Juice
```

In `_ready()`, after `add_child(_bins_root)` and before the HUD lines:

```gdscript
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
```

After the HUD connections in `_ready()`:

```gdscript
	_hud.star_landed.connect(func(_i: int) -> void: _juice.shake(6.0, 0.25))
```

In `load_level()`, replace `Engine.time_scale = 1.0` with:

```gdscript
	_juice.reset()
```

In `_on_item_landed`, after `bin.add_one()`:

```gdscript
	_juice.sparks(bin.position + Vector2(0.0, -40.0), bin.color_id)
```

In `_on_level_won`, after `Audio.play_win()`:

```gdscript
	_juice.slow_motion(0.3, 0.6)
```

In `_on_level_lost`, after `Audio.play_lose()`:

```gdscript
	_juice.shake(10.0, 0.3)
```

- [ ] **Step 3: Run tests and a soak run**

```bash
tools/run_tests.sh
"$GODOT" --path . -- --autoplay --quit-after=60 2>&1 | grep -E "level_won|level_lost|ERROR"
```

Expected: all tests pass; `level_won` printed; no `ERROR` lines.

- [ ] **Step 4: Screenshot mid-play**

```bash
"$GODOT" --path . -- --autoplay --screenshot="$SHOT/task10.png" 2>&1 | grep -E "ERROR|screenshot"
```

Open `task10.png` with the Read tool. Expected: items and prism show a soft glow; at least one bin has fill.

- [ ] **Step 5: Commit**

```bash
git add game
git commit -m "feat: add juice: sparks, shake and slow motion"
```

---

### Task 11: Phone builds

**Files:**
- Create: `export_presets.cfg`
- Modify: `.gitignore` (adds `build/` if missing)

**Interfaces:**
- Produces: `build/prism-loop.apk` (Android debug) and `build/ios/` (Xcode project).

- [ ] **Step 1: Install Godot 4.7.2 export templates**

```bash
DL=$(mktemp -d)
curl -fL -o "$DL/templates.tpz" https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz
unzip -q "$DL/templates.tpz" -d "$DL"
DEST="$HOME/Library/Application Support/Godot/export_templates/4.7.2.stable"
mkdir -p "$DEST" && cp -R "$DL/templates/." "$DEST/"
ls "$DEST" | grep -E "android_debug.apk|ios.zip"
```

Expected: `android_debug.apk` and `ios.zip` listed.

- [ ] **Step 2: Point Godot at the Android SDK, Java and a debug keystore**

```bash
[ -f ~/.android/debug.keystore ] || keytool -genkeypair -keyalg RSA -alias androiddebugkey \
  -keypass android -keystore ~/.android/debug.keystore -storepass android \
  -dname "CN=Android Debug,O=Android,C=US" -validity 9999
SETTINGS="$HOME/Library/Application Support/Godot/editor_settings-4.7.tres"
grep -n "export/android" "$SETTINGS"
```

If the keys are missing, add these lines under the `[resource]` section of `$SETTINGS`, with the editor closed:

```
export/android/android_sdk_path = "/Users/hrvojebencik/Library/Android/sdk"
export/android/java_sdk_path = "/Library/Java/JavaVirtualMachines/jdk-22.jdk/Contents/Home"
export/android/debug_keystore = "/Users/hrvojebencik/.android/debug.keystore"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
```

- [ ] **Step 3: Ask the user for their Apple Developer Team ID**

The iOS preset needs it. The user finds it at developer.apple.com → Account → Membership details. Use it as `<TEAM_ID>` below.

- [ ] **Step 4: Write `export_presets.cfg`**

```ini
[preset.0]

name="Android"
platform="Android"
runnable=true
export_filter="all_resources"
exclude_filter="tests/*, tools/run_tests.sh, addons/gdUnit4/*"
export_path="build/prism-loop.apk"

[preset.0.options]

gradle_build/use_gradle_build=false
package/unique_name="com.hrvojebencik.prismloop"
package/name="Prism Loop"
screen/immersive_mode=true
architectures/arm64-v8a=true
architectures/armeabi-v7a=false
architectures/x86_64=false
permissions/vibrate=true
version/min_sdk=24

[preset.1]

name="iOS"
platform="iOS"
runnable=true
export_filter="all_resources"
exclude_filter="tests/*, tools/run_tests.sh, addons/gdUnit4/*"
export_path="build/ios/prism-loop.ipa"

[preset.1.options]

application/app_store_team_id="<TEAM_ID>"
application/bundle_identifier="com.hrvojebencik.prismloop"
application/export_method_debug=1
application/export_project_only=true
application/min_ios_version="15.0"
application/additional_plist_content="<key>CADisableMinimumFrameDurationOnPhone</key><true/>"
```

The plist key unlocks 120 Hz on ProMotion iPhones.

- [ ] **Step 5: Build Android and install**

```bash
mkdir -p build/ios
"$GODOT" --headless --path . --export-debug "Android" build/prism-loop.apk 2>&1 | tail -5
ls -lh build/prism-loop.apk
adb devices
adb install -r build/prism-loop.apk
```

Expected: an APK under 80 MB. With the user's Android phone connected over USB (developer mode, USB debugging on), `adb install` prints `Success`.

- [ ] **Step 6: Build the iOS Xcode project**

```bash
"$GODOT" --headless --path . --export-debug "iOS" build/ios/prism-loop.ipa 2>&1 | tail -5
ls build/ios
```

Expected: `prism-loop.xcodeproj` in `build/ios`. The user opens it in Xcode, selects their iPhone, and presses Run. Xcode handles signing with the Team ID.

- [ ] **Step 7: Commit**

```bash
git add export_presets.cfg .gitignore
git commit -m "chore: add Android and iOS debug export presets"
```

---

### Task 12: Device playtest and go/no-go

**Files:**
- Modify: `docs/decisions/007-haptics-builtin-first.md`, `docs/01-idea.md`, `docs/03-architecture.md` (open questions answered)
- Create: `docs/decisions/009-feel-prototype-go-no-go.md`

- [ ] **Step 1: The user plays all 3 levels on both phones and answers this checklist**

| # | Check | Pass when |
|---|---|---|
| 1 | Frame rate on the Android phone, busiest moment of level 3 | HUD shows 60 fps and worst frame under 25 ms |
| 2 | Frame rate on the iPhone | HUD shows 120 fps on a ProMotion iPhone, 60 fps otherwise |
| 3 | Tap response | The prism moves the instant the finger lands |
| 4 | Tap spam | 4 fast taps always land on the expected exit |
| 5 | Sort feel | Pull, pop, sparks, sound and haptic feel like one satisfying moment |
| 6 | iPhone haptics | Taps feel crisp, not buzzy |
| 7 | Android haptics | Pulses are distinct and not mushy |
| 8 | Pressure | Red pulse and heartbeat make high pressure felt without reading the bar |
| 9 | Win | Slow motion, stars and shake feel rewarding |
| 10 | "One more try" | After a loss the user wants to retry right away |
| 11 | Difficulty | Level 1 is easy, level 3 needs attention |

- [ ] **Step 2: Tune values from feedback**

Adjust in `data/prototype_levels.gd` (belt speed, feed interval, slots), `docs/04-design.md` timings, and `autoload/haptics.gd` patterns. Rebuild with Task 11 Steps 5 and 6. Repeat Step 1 for the failed checks.

- [ ] **Step 3: Record the decision**

Write `docs/decisions/009-feel-prototype-go-no-go.md` from `~/Projects/.tooling/templates/decision.md` with the checklist results, the tuned values and the choice: Go, Go with changes, or No-go. Update decision 007 with whether a native iOS haptics plugin is needed. Move the answered questions (reference Android device, iPhone haptics) out of the Open questions sections of `docs/01-idea.md` and `docs/03-architecture.md` and state the answers as facts in the relevant sections.

- [ ] **Step 4: Commit**

```bash
git add docs data autoload
git commit -m "docs: record feel prototype go/no-go decision"
```
