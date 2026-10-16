# Prism Loop M4b: 60 Levels, Save and Level Map Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the 3 prototype levels into 60 tuned levels in 4 worlds, save progress and stars, and add the level map with navigation between map and game.

**Architecture:** `LevelCatalog` holds the level table; `tools/build_levels.gd` tunes belt speed per level with `DifficultySim` and writes `data/levels/level_NNN.tres`; `LevelLoader` reads them. `SaveStore` persists progress as JSON with an atomic write and a backup; the `Save` autoload shares it. `Router` (autoload) switches between the map and the level with a 200 ms fade. The level map is built in code from `MapLayout` positions.

**Tech Stack:** Godot 4.7.2, typed GDScript, gdUnit4.

**Spec:** `docs/02-spec.md` (Level progression, Level map, Data model SaveData, Screens), `docs/03-architecture.md` (Data storage, Navigation), decisions 018 to 020.

## Global Constraints

- Static types; values from untyped Arrays or Dictionaries get explicit types.
- 60 levels, worlds of 15. Level 1 is the tutorial level from `PrototypeLevels`. Modifiers start at 16 (locked), 26 (4 colours and bombs), 36 (mystery), 46 (timed bins and mixes).
- Each level's measured mean stars (average-player bot, 40 runs, losses count 0) is within 0.6 of its target, and its measured win rate is at least 0.6.
- Save file `user://save.json`; write to `user://save.json.tmp`, copy the old file to `user://save.json.bak`, then rename. A corrupt file falls back to the backup, then to defaults.
- Debug builds: pause sheet keeps Previous level, Next level and Replay tutorial; the map has "Unlock all".
- Commit messages end with a blank line, `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01E2cTXfT7F3c24vWvXw19U8`.
- `tools/run_tests.sh` ends with `exit=0` before each commit.

## Review Focus

1. The save file is corrupt or missing a key: the game must start with sensible defaults, never crash. Test: `test_corrupt_file_falls_back_to_backup_then_defaults`.
2. A replay of an earlier level with fewer stars must not lower the best stars or the unlocked level. Test: `test_replay_never_lowers_progress`.
3. Winning level 60: "Next level" must not run past the last level. Test: `test_next_after_the_last_level_stays_on_it` (LevelLoader.next_index).
4. First launch must go straight into the level 1 tutorial, later launches to the map. Manual check in Task 4.
5. Five bins (4 colours plus trash) must fit on a 1080-wide screen. Test: `test_five_bins_fit_the_screen`.

---

### Task 1: Save store

**Files:**
- Create: `game/save_store.gd`, `autoload/save.gd`
- Delete: `game/progress_store.gd`, `tests/game/test_progress_store.gd`
- Modify: `project.godot` (autoload), `game/level.gd` (use `Save.store`)
- Test: `tests/game/test_save_store.gd`

**Interfaces:**
- Produces `SaveStore.new(path := SaveStore.PATH, legacy_path := SaveStore.LEGACY_PATH)` with fields `version`, `highest_unlocked: int` (level number, starts 1), `stars: Dictionary` (level number to 0..3), `tutorial_done: bool`, `seen_banners: Array[String]`; methods `record_win(level: int, stars: int)`, `best_stars(level: int) -> int`, `is_unlocked(level: int) -> bool`, `total_stars() -> int`, `unlock_all(count: int)`, `mark_tutorial_done()`, `has_seen(id)`, `mark_seen(id)`, `reset()`, `write()`. Autoload `Save` with `var store: SaveStore`.

- [ ] **Step 1: Write the failing tests**

`tests/game/test_save_store.gd`:

```gdscript
extends GdUnitTestSuite

const PATH := "user://test_save.json"
const LEGACY := "user://test_progress.cfg"


func before_test() -> void:
	for p in [PATH, PATH + ".bak", PATH + ".tmp", LEGACY]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _store() -> SaveStore:
	return SaveStore.new(PATH, LEGACY)


func test_defaults() -> void:
	var store := _store()
	assert_int(store.highest_unlocked).is_equal(1)
	assert_bool(store.is_unlocked(1)).is_true()
	assert_bool(store.is_unlocked(2)).is_false()
	assert_int(store.total_stars()).is_equal(0)
	assert_bool(store.tutorial_done).is_false()


func test_win_unlocks_the_next_level_and_keeps_stars() -> void:
	var store := _store()
	store.record_win(1, 2)
	assert_int(store.highest_unlocked).is_equal(2)
	assert_int(store.best_stars(1)).is_equal(2)
	var again := _store()
	assert_int(again.highest_unlocked).is_equal(2)
	assert_int(again.best_stars(1)).is_equal(2)


func test_replay_never_lowers_progress() -> void:
	var store := _store()
	store.record_win(1, 3)
	store.record_win(2, 2)
	store.record_win(1, 1)
	assert_int(store.best_stars(1)).is_equal(3)
	assert_int(store.highest_unlocked).is_equal(3)
	assert_int(store.total_stars()).is_equal(5)


func test_corrupt_file_falls_back_to_backup_then_defaults() -> void:
	var store := _store()
	store.record_win(1, 3)
	store.record_win(2, 3)
	# The second write moved the first good file to .bak; now break the main file.
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("{not json")
	file.close()
	var recovered := _store()
	assert_int(recovered.best_stars(1)).is_equal(3)
	file = FileAccess.open(PATH + ".bak", FileAccess.WRITE)
	file.store_string("[]")
	file.close()
	file = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("{\"stars\": 7}")
	file.close()
	var fresh := _store()
	assert_int(fresh.highest_unlocked).is_equal(1)
	assert_int(fresh.total_stars()).is_equal(0)


func test_migrates_the_old_progress_file() -> void:
	var config := ConfigFile.new()
	config.set_value("tutorial", "done", true)
	config.set_value("banners", "seen", ["color_2"])
	config.save(LEGACY)
	var store := _store()
	assert_bool(store.tutorial_done).is_true()
	assert_bool(store.has_seen("color_2")).is_true()


func test_unlock_all_and_reset() -> void:
	var store := _store()
	store.unlock_all(60)
	assert_bool(store.is_unlocked(60)).is_true()
	store.reset()
	assert_bool(store.is_unlocked(2)).is_false()
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests/game/test_save_store.gd`
Expected: FAIL, `SaveStore` not declared.

- [ ] **Step 3: Write the implementation**

`game/save_store.gd`:

```gdscript
class_name SaveStore
extends RefCounted
## Player progress in user://save.json. Writes go to a temporary file, the old file becomes the
## backup, then the temporary file replaces it. A bad file falls back to the backup, then defaults.

const PATH := "user://save.json"
const LEGACY_PATH := "user://progress.cfg"
const VERSION := 1

var path: String
var legacy_path: String
var version := VERSION
var highest_unlocked := 1
var stars := {}
var tutorial_done := false
var seen_banners: Array[String] = []


func _init(p_path := PATH, p_legacy_path := LEGACY_PATH) -> void:
	path = p_path
	legacy_path = p_legacy_path
	if _read(path) or _read(path + ".bak"):
		return
	_read_legacy()


func record_win(level: int, earned: int) -> void:
	stars[level] = maxi(best_stars(level), earned)
	highest_unlocked = maxi(highest_unlocked, level + 1)
	write()


func best_stars(level: int) -> int:
	return int(stars.get(level, 0))


func is_unlocked(level: int) -> bool:
	return level <= highest_unlocked


func total_stars() -> int:
	var total := 0
	for level in stars:
		total += int(stars[level])
	return total


func unlock_all(count: int) -> void:
	highest_unlocked = maxi(highest_unlocked, count)
	write()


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
	highest_unlocked = 1
	stars = {}
	tutorial_done = false
	seen_banners.clear()
	write()


func write() -> void:
	var stars_out := {}
	for level in stars:
		stars_out[str(level)] = stars[level]
	var text := JSON.stringify({
		"version": version,
		"highest_unlocked": highest_unlocked,
		"stars": stars_out,
		"tutorial_done": tutorial_done,
		"seen_banners": seen_banners,
	})
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(text)
	file.close()
	var abs := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(abs, abs + ".bak")
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs)


## Reads one file. Returns false and changes nothing when it is missing or malformed.
func _read(file_path: String) -> bool:
	if not FileAccess.file_exists(file_path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file_path))
	if not parsed is Dictionary:
		return false
	var data: Dictionary = parsed
	var unlocked: Variant = data.get("highest_unlocked")
	var stars_in: Variant = data.get("stars")
	var done: Variant = data.get("tutorial_done")
	var seen: Variant = data.get("seen_banners")
	if not (unlocked is float or unlocked is int) or not stars_in is Dictionary or not done is bool or not seen is Array:
		return false
	highest_unlocked = maxi(int(unlocked), 1)
	stars = {}
	var stars_dict: Dictionary = stars_in
	for key in stars_dict:
		stars[int(str(key))] = clampi(int(stars_dict[key]), 0, 3)
	tutorial_done = done
	seen_banners.clear()
	var seen_list: Array = seen
	for id in seen_list:
		seen_banners.append(str(id))
	return true


func _read_legacy() -> void:
	var config := ConfigFile.new()
	if config.load(legacy_path) != OK:
		return
	var done: Variant = config.get_value("tutorial", "done", false)
	tutorial_done = done if done is bool else false
	var seen: Variant = config.get_value("banners", "seen", [])
	if seen is Array:
		var seen_list: Array = seen
		for id in seen_list:
			seen_banners.append(str(id))
	write()
```

`autoload/save.gd`:

```gdscript
extends Node
## Shares one SaveStore between the level map and the game. Autoload name: Save.

var store := SaveStore.new()
```

Add to `project.godot` under `[autoload]`: `Save="*res://autoload/save.gd"`.

Delete `game/progress_store.gd` and `tests/game/test_progress_store.gd`.

In `game/level.gd`:
- Delete the line `var _progress := ProgressStore.new()`.
- Replace every `_progress.` with `Save.store.`.

- [ ] **Step 4: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 5: Commit**

```bash
git add -A game autoload project.godot tests
git commit -m "feat: save progress and stars as JSON with backup"
```

---

### Task 2: Level catalog, tuner and 60 level files

**Files:**
- Create: `data/level_catalog.gd`, `data/level_loader.gd`, `tools/build_levels.gd`, `data/levels/level_001.tres` to `level_060.tres` (generated)
- Modify: `data/level_data.gd` (tuning record fields), `game/bin_layout.gd` (fit)
- Test: `tests/data/test_level_catalog.gd`, `tests/data/test_level_files.gd`, `tests/game/test_bin_layout.gd` (append)

**Interfaces:**
- Produces:
  - `LevelData.target_stars: float`, `measured_stars: float`, `measured_win_rate: float`.
  - `LevelCatalog.COUNT := 60`, `LevelCatalog.entry(number: int) -> Dictionary` with keys `colors: int`, `per_bin: int`, `slots: int`, `locked: float`, `mystery: float`, `bombs: int`, `timed: bool`, `target_stars: float`; `LevelCatalog.make(number: int, belt_speed: float, feed_interval: float) -> LevelData`; `LevelCatalog.world_of(number: int) -> int` (1 to 4).
  - `LevelLoader.path(number) -> String`, `LevelLoader.load_level(number) -> LevelData`, `LevelLoader.all() -> Array[LevelData]`, `LevelLoader.next_index(index: int) -> int` (clamped to the last level).
  - `BinLayout.fit_spacing(count: int, spacing: float, bin_width: float, max_width: float) -> float`.

- [ ] **Step 1: Write the failing tests**

`tests/data/test_level_catalog.gd`:

```gdscript
extends GdUnitTestSuite


func test_sixty_levels_in_four_worlds() -> void:
	assert_int(LevelCatalog.COUNT).is_equal(60)
	assert_int(LevelCatalog.world_of(1)).is_equal(1)
	assert_int(LevelCatalog.world_of(15)).is_equal(1)
	assert_int(LevelCatalog.world_of(16)).is_equal(2)
	assert_int(LevelCatalog.world_of(60)).is_equal(4)


func test_modifiers_start_where_the_spec_says() -> void:
	assert_float(LevelCatalog.entry(15)["locked"]).is_equal(0.0)
	assert_float(LevelCatalog.entry(16)["locked"]).is_greater(0.0)
	assert_int(LevelCatalog.entry(25)["bombs"]).is_equal(0)
	assert_int(LevelCatalog.entry(26)["bombs"]).is_greater(0)
	assert_int(LevelCatalog.entry(26)["colors"]).is_equal(4)
	assert_float(LevelCatalog.entry(35)["mystery"]).is_equal(0.0)
	assert_float(LevelCatalog.entry(36)["mystery"]).is_greater(0.0)
	assert_bool(LevelCatalog.entry(45)["timed"]).is_false()
	assert_bool(LevelCatalog.entry(46)["timed"]).is_true()
	assert_int(LevelCatalog.entry(5)["colors"]).is_equal(2)
	assert_int(LevelCatalog.entry(6)["colors"]).is_equal(3)


func test_new_mechanic_levels_are_easier_than_the_level_before() -> void:
	for n in [16, 26, 36, 46]:
		assert_float(LevelCatalog.entry(n)["target_stars"]).is_greater(LevelCatalog.entry(n - 1)["target_stars"])


func test_level_one_is_the_tutorial_level() -> void:
	var one := LevelCatalog.make(1, 1.6, 0.9)
	assert_int(one.colors.size()).is_equal(2)
	assert_int(one.bin_target).is_equal(3)
	assert_float(one.ramp_per_sort).is_equal(1.0)
```

`tests/data/test_level_files.gd`:

```gdscript
extends GdUnitTestSuite


func test_every_level_file_loads_with_its_number() -> void:
	for n in range(1, LevelCatalog.COUNT + 1):
		var level := LevelLoader.load_level(n)
		assert_object(level).is_not_null()
		assert_int(level.number).is_equal(n)
		assert_object(level.track).is_not_null()


func test_every_level_is_tuned_to_its_target() -> void:
	for n in range(2, LevelCatalog.COUNT + 1):
		var level := LevelLoader.load_level(n)
		assert_float(absf(level.measured_stars - level.target_stars)).is_less_equal(0.6)
		assert_float(level.measured_win_rate).is_greater_equal(0.6)


func test_next_after_the_last_level_stays_on_it() -> void:
	assert_int(LevelLoader.next_index(0)).is_equal(1)
	assert_int(LevelLoader.next_index(LevelCatalog.COUNT - 1)).is_equal(LevelCatalog.COUNT - 1)
```

Append to `tests/game/test_bin_layout.gd`:

```gdscript
func test_five_bins_fit_the_screen() -> void:
	var spacing := BinLayout.fit_spacing(5, 236.0, 170.0, 1040.0)
	assert_float(spacing * 4.0 + 170.0).is_less_equal(1040.0)
	assert_float(BinLayout.fit_spacing(3, 236.0, 200.0, 1040.0)).is_equal(236.0)
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh`
Expected: FAIL; `LevelCatalog`, `LevelLoader`, `fit_spacing` not declared.

- [ ] **Step 3: Write the catalog, loader and layout fit**

Append to `data/level_data.gd`:

```gdscript
## Tuning record written by tools/build_levels.gd.
@export var target_stars: float = 0.0
@export var measured_stars: float = 0.0
@export var measured_win_rate: float = 0.0
```

`data/level_catalog.gd`:

```gdscript
class_name LevelCatalog
extends RefCounted
## The 60-level table (decision 020). Difficulty is a saw-tooth: each world and each new
## modifier starts easier than the level before it, then tightens.

const COUNT := 60
const LEVELS_PER_WORLD := 15
const INTRO_LEVELS := [16, 26, 36, 46]


static func world_of(number: int) -> int:
	return int((number - 1) / LEVELS_PER_WORLD) + 1


static func entry(number: int) -> Dictionary:
	var e := {"colors": 3, "per_bin": 8, "slots": 14, "locked": 0.0, "mystery": 0.0, "bombs": 0, "timed": false}
	if number <= 5:
		e["colors"] = 2
		e["per_bin"] = 6 + mini(number - 2, 2)
		e["slots"] = 12
	elif number <= 15:
		e["per_bin"] = 6 + mini((number - 6) / 3, 3)
	elif number <= 25:
		e["locked"] = 0.15 + 0.015 * (number - 16)
	elif number <= 35:
		e["colors"] = 4
		e["per_bin"] = 7 if number < 31 else 8
		e["slots"] = 16
		e["bombs"] = 1 + (number - 26) / 4
	elif number <= 45:
		e["colors"] = 3 if number <= 40 else 4
		e["slots"] = 14 if number <= 40 else 16
		e["mystery"] = 0.2 + 0.015 * (number - 36)
	else:
		e["colors"] = 4
		e["slots"] = 16
		e["timed"] = true
		e["locked"] = 0.15 if number <= 50 or number > 55 else 0.0
		e["mystery"] = 0.0 if number <= 50 else 0.2
		e["bombs"] = 0 if number <= 50 else 2
	e["target_stars"] = target_stars(number)
	return e


## 2.8 stars at the start of a world, falling 0.08 per level; intro levels get +0.5, later worlds -0.15.
static func target_stars(number: int) -> float:
	var world := world_of(number)
	var in_world := (number - 1) % LEVELS_PER_WORLD
	var stars := 2.8 - 0.08 * in_world - 0.15 * (world - 1)
	if INTRO_LEVELS.has(number):
		stars += 0.5
	return clampf(stars, 1.1, 3.0)


static func make(number: int, belt_speed: float, feed_interval: float) -> LevelData:
	if number == 1:
		var tutorial := PrototypeLevels.all()[0]
		tutorial.number = 1
		return tutorial
	var e := entry(number)
	var colors: Array[int] = []
	for c in int(e["colors"]):
		colors.append(c)
	var data := LevelData.new()
	data.number = number
	data.track = TrackShapes.stadium(PrototypeLevels.TRACK_CENTER, PrototypeLevels.TRACK_SIZE, PrototypeLevels.TRACK_RADIUS)
	data.slot_count = e["slots"]
	data.belt_speed = belt_speed
	data.feed_interval = feed_interval
	data.colors = colors
	data.bin_target = e["per_bin"]
	var prism := PrismData.new()
	data.prisms = [prism]
	data.feeder_position = data.slot_count / 2.0
	data.rng_seed = 1000 + number
	data.ramp_per_sort = 1.02
	data.ramp_max = 1.4
	data.locked_share = e["locked"]
	data.mystery_share = e["mystery"]
	data.bomb_count = e["bombs"]
	data.target_stars = e["target_stars"]
	return data
```

`data/level_loader.gd`:

```gdscript
class_name LevelLoader
extends RefCounted
## Reads the generated level files.


static func path(number: int) -> String:
	return "res://data/levels/level_%03d.tres" % number


static func load_level(number: int) -> LevelData:
	var data: LevelData = load(path(number))
	return data


static func all() -> Array[LevelData]:
	var levels: Array[LevelData] = []
	for n in range(1, LevelCatalog.COUNT + 1):
		levels.append(load_level(n))
	return levels


static func next_index(index: int) -> int:
	return mini(index + 1, LevelCatalog.COUNT - 1)
```

Append to `game/bin_layout.gd`:

```gdscript
## Spacing that keeps `count` bins of `bin_width` inside `max_width`, never wider than `spacing`.
static func fit_spacing(count: int, spacing: float, bin_width: float, max_width: float) -> float:
	if count <= 1:
		return spacing
	return minf(spacing, (max_width - bin_width) / (count - 1))
```

- [ ] **Step 4: Write and run the tuner**

`tools/build_levels.gd`:

```gdscript
extends SceneTree
## Tunes each level's belt speed to its target stars and writes data/levels/level_NNN.tres.
## Run: godot --headless --path . -s tools/build_levels.gd

const RUNS := 40
const SEED := 2000
const SPEEDS := [1.2, 1.4, 1.6, 1.8, 2.0, 2.2, 2.4, 2.6, 2.8, 3.0]
const FEED_INTERVAL := 0.4
const TIMED_SLACK := 1.3


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/levels"))
	for n in range(1, LevelCatalog.COUNT + 1):
		var best: LevelData = null
		var best_result := {}
		if n == 1:
			best = LevelCatalog.make(1, 1.6, 0.9)
			best_result = DifficultySim.evaluate(best, RUNS, SEED)
		else:
			var best_gap := INF
			for speed: float in SPEEDS:
				var level := LevelCatalog.make(n, speed, FEED_INTERVAL)
				var r := DifficultySim.evaluate(level, RUNS, SEED)
				if float(r["win_rate"]) < 0.6:
					continue
				var gap := absf(float(r["mean_stars"]) - level.target_stars)
				if gap < best_gap:
					best_gap = gap
					best = level
					best_result = r
			if best == null:
				best = LevelCatalog.make(n, SPEEDS[0], FEED_INTERVAL)
				best_result = DifficultySim.evaluate(best, RUNS, SEED)
			if LevelCatalog.entry(n)["timed"]:
				var seconds := ceilf(float(best_result["mean_time_s"]) * TIMED_SLACK)
				best.timed_bins = {n % best.colors.size(): seconds}
				best_result = DifficultySim.evaluate(best, RUNS, SEED)
		best.measured_stars = best_result["mean_stars"]
		best.measured_win_rate = best_result["win_rate"]
		ResourceSaver.save(best, LevelLoader.path(n))
		print("level %2d speed %.1f target %.2f stars %.2f win %3.0f%%" % [n, best.belt_speed, best.target_stars, best.measured_stars, best.measured_win_rate * 100.0])
	quit()
```

```bash
"$GODOT" --headless --path . -s tools/build_levels.gd 2>&1 | grep -aE "^level|ERROR"
ls data/levels | wc -l
```

Expected: 60 lines, one per level; `60` files. If a level misses its band (gap above 0.6 or win below 0.6), adjust that level's band in `LevelCatalog.entry` (per-bin count or modifier share) and re-run; record each change in the ledger.

- [ ] **Step 5: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 6: Commit**

```bash
git add data tools game tests
git commit -m "feat: 60-level catalog tuned by simulation, with generated level files"
```

---

### Task 3: Router and level map

**Files:**
- Create: `autoload/router.gd`, `ui/level_map/map_layout.gd`, `ui/level_map/level_node.gd`, `ui/level_map/level_map.gd`, `ui/level_map/level_map.tscn`
- Modify: `project.godot` (autoload, main scene)
- Test: `tests/ui/test_map_layout.gd`

**Interfaces:**
- Produces:
  - Autoload `Router`: `var level_index := 0`; `go_to_level(index: int)`; `go_to_map()`.
  - `MapLayout.ROW := 220.0`, `MapLayout.content_height(count: int) -> float`, `MapLayout.node_position(number: int, count: int, width: float) -> Vector2` (level 1 at the bottom, snake path), `MapLayout.is_world_start(number: int) -> bool`.
  - `LevelNode` (Button): `setup(number: int, unlocked: bool, current: bool, stars: int)`.

- [ ] **Step 1: Write the failing tests**

`tests/ui/test_map_layout.gd`:

```gdscript
extends GdUnitTestSuite


func test_level_one_is_at_the_bottom_and_levels_rise() -> void:
	var one := MapLayout.node_position(1, 60, 1080.0)
	var two := MapLayout.node_position(2, 60, 1080.0)
	var sixty := MapLayout.node_position(60, 60, 1080.0)
	assert_float(one.y).is_greater(two.y)
	assert_float(sixty.y).is_less(two.y)
	assert_float(one.y).is_less(MapLayout.content_height(60))


func test_path_snakes_and_stays_on_screen() -> void:
	var xs := {}
	for n in range(1, 61):
		var p := MapLayout.node_position(n, 60, 1080.0)
		assert_float(p.x).is_between(MapLayout.MARGIN, 1080.0 - MapLayout.MARGIN)
		xs[roundi(p.x / 50.0)] = true
	assert_int(xs.size()).is_greater(3)


func test_world_starts() -> void:
	assert_bool(MapLayout.is_world_start(1)).is_true()
	assert_bool(MapLayout.is_world_start(16)).is_true()
	assert_bool(MapLayout.is_world_start(17)).is_false()
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests/ui/test_map_layout.gd`
Expected: FAIL, `MapLayout` not declared.

- [ ] **Step 3: Write the implementation**

`ui/level_map/map_layout.gd`:

```gdscript
class_name MapLayout
extends RefCounted
## Positions on the level map: level 1 at the bottom, a gentle snake upward, a gap before each world.

const ROW := 220.0
const WORLD_GAP := 200.0
const TOP := 260.0
const BOTTOM := 320.0
const MARGIN := 140.0
const SWING := 300.0


static func is_world_start(number: int) -> bool:
	return (number - 1) % LevelCatalog.LEVELS_PER_WORLD == 0


static func content_height(count: int) -> float:
	var worlds := ceili(float(count) / LevelCatalog.LEVELS_PER_WORLD)
	return TOP + BOTTOM + (count - 1) * ROW + worlds * WORLD_GAP


static func node_position(number: int, count: int, width: float) -> Vector2:
	var world := LevelCatalog.world_of(number)
	var y := content_height(count) - BOTTOM - (number - 1) * ROW - world * WORLD_GAP
	var swing := minf(SWING, width / 2.0 - MARGIN)
	var x := width / 2.0 + sin((number - 1) * 0.75) * swing
	return Vector2(x, y)
```

`ui/level_map/level_node.gd`:

```gdscript
class_name LevelNode
extends Button
## One level on the map: number in a circle, best stars underneath, pulse when it is next.

const RADIUS := 64.0
const STAR := 16.0

var number := 0
var unlocked := false
var current := false
var stars := 0


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(RADIUS * 2.0 + 40.0, RADIUS * 2.0 + 60.0)
	size = custom_minimum_size


func setup(p_number: int, p_unlocked: bool, p_current: bool, p_stars: int) -> void:
	number = p_number
	unlocked = p_unlocked
	current = p_current
	stars = p_stars
	disabled = not unlocked
	set_process(current)
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var c := Vector2(size.x / 2.0, RADIUS + 10.0)
	var text_color := Palette.TEXT
	if current:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 0.8)
		draw_circle(c, RADIUS + 10.0 + 8.0 * pulse, Color(Palette.TEXT, 0.15 * (1.0 - pulse)))
		draw_circle(c, RADIUS, Palette.TEXT)
		text_color = Palette.BACKGROUND
	elif unlocked:
		draw_arc(c, RADIUS, 0.0, TAU, 64, Palette.TEXT, InkTheme.LINE, true)
	else:
		draw_arc(c, RADIUS, 0.0, TAU, 64, Palette.LINE, InkTheme.LINE, true)
		text_color = Palette.LINE
	draw_string(InkTheme.LIGHT, Vector2(c.x - RADIUS, c.y + 20.0), str(number), HORIZONTAL_ALIGNMENT_CENTER, RADIUS * 2.0, 56, text_color)
	if unlocked and not current:
		for i in 3:
			var at := Vector2(c.x + (i - 1) * STAR * 2.4, c.y + RADIUS + STAR + 8.0)
			var points := StarRow.star_points(STAR)
			var moved := PackedVector2Array()
			for p in points:
				moved.append(p + at)
			if i < stars:
				draw_colored_polygon(moved, Palette.item_color(1))
			else:
				moved.append(moved[0])
				draw_polyline(moved, Palette.LINE, 2.0, true)
```

`ui/level_map/level_map.gd`:

```gdscript
extends Control
## The level map: 60 levels bottom to top in 4 worlds, best stars, the next level pulses.

const WORLD_NAMES := ["World 1", "World 2", "World 3", "World 4"]

var _scroll: ScrollContainer
var _content: Control


func _ready() -> void:
	RenderingServer.set_default_clear_color(Palette.BACKGROUND)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = InkTheme.build()
	if not Save.store.tutorial_done:
		Router.go_to_level.call_deferred(0)
		return
	var top_inset := SafeArea.top_inset(DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(), get_viewport().get_visible_rect().size)
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_content = Control.new()
	var width := get_viewport().get_visible_rect().size.x
	_content.custom_minimum_size = Vector2(width, MapLayout.content_height(LevelCatalog.COUNT))
	_content.draw.connect(_draw_path)
	_scroll.add_child(_content)
	var next := mini(Save.store.highest_unlocked, LevelCatalog.COUNT)
	for n in range(1, LevelCatalog.COUNT + 1):
		var node := LevelNode.new()
		node.setup(n, Save.store.is_unlocked(n), n == next, Save.store.best_stars(n))
		node.position = MapLayout.node_position(n, LevelCatalog.COUNT, width) - Vector2(node.size.x / 2.0, LevelNode.RADIUS + 10.0)
		var index := n - 1
		node.pressed.connect(func() -> void: Router.go_to_level(index))
		_content.add_child(node)
		if MapLayout.is_world_start(n):
			var header := InkTheme.caps_label(WORLD_NAMES[LevelCatalog.world_of(n) - 1], Palette.TEXT_DIM)
			header.size = Vector2(width, 60.0)
			header.position = Vector2(0.0, MapLayout.node_position(n, LevelCatalog.COUNT, width).y + LevelNode.RADIUS + 110.0)
			_content.add_child(header)
	var bar := ColorRect.new()
	bar.color = Color(Palette.BACKGROUND, 0.92)
	bar.position = Vector2.ZERO
	bar.size = Vector2(width, 200.0 + top_inset)
	add_child(bar)
	var title := InkTheme.caps_label("Prism Loop", Palette.TEXT)
	title.size = Vector2(width, 60.0)
	title.position = Vector2(0.0, 70.0 + top_inset)
	add_child(title)
	var total := InkTheme.body("★ %d" % Save.store.total_stars(), Palette.TEXT_DIM)
	total.size = Vector2(width, 60.0)
	total.position = Vector2(0.0, 120.0 + top_inset)
	add_child(total)
	if OS.is_debug_build():
		var unlock := Button.new()
		unlock.text = "Unlock all"
		unlock.theme_type_variation = &"TextButton"
		unlock.position = Vector2(width - 360.0, 60.0 + top_inset)
		unlock.pressed.connect(func() -> void:
			Save.store.unlock_all(LevelCatalog.COUNT)
			Router.go_to_map())
		add_child(unlock)
	await get_tree().process_frame
	var target := MapLayout.node_position(next, LevelCatalog.COUNT, width).y
	_scroll.scroll_vertical = int(target - get_viewport().get_visible_rect().size.y / 2.0)


func _draw_path() -> void:
	var width := _content.size.x
	var done := Save.store.highest_unlocked
	for n in range(1, LevelCatalog.COUNT):
		var a := MapLayout.node_position(n, LevelCatalog.COUNT, width)
		var b := MapLayout.node_position(n + 1, LevelCatalog.COUNT, width)
		var color := Palette.TEXT_DIM if n + 1 <= done else Palette.LINE
		_content.draw_line(a, b, color, InkTheme.LINE, true)
```

`ui/level_map/level_map.tscn`:

```
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://ui/level_map/level_map.gd" id="1"]

[node name="LevelMap" type="Control"]
script = ExtResource("1")
```

`autoload/router.gd`:

```gdscript
extends CanvasLayer
## Switches between the level map and the game with a 200 ms fade. Autoload name: Router.

const MAP := "res://ui/level_map/level_map.tscn"
const LEVEL := "res://game/level.tscn"
const FADE_S := 0.2

## Index of the level the game scene should start (0 is level 1).
var level_index := 0

var _curtain: ColorRect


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
	level_index = index
	_change(LEVEL)


func go_to_map() -> void:
	_change(MAP)


func _change(scene: String) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	var out := create_tween()
	out.tween_property(_curtain, "modulate:a", 1.0, FADE_S / 2.0)
	await out.finished
	get_tree().change_scene_to_file(scene)
	var back := create_tween()
	back.tween_property(_curtain, "modulate:a", 0.0, FADE_S / 2.0)
```

In `project.godot`: set `run/main_scene="res://ui/level_map/level_map.tscn"` and add `Router="*res://autoload/router.gd"` under `[autoload]`.

- [ ] **Step 4: Run tests**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 5: Commit**

```bash
git add autoload ui project.godot tests
git commit -m "feat: add the level map and a router between map and game"
```

---

### Task 4: Wire the game to the catalog, save and map

**Files:**
- Modify: `game/level.gd`, `ui/hud/hud.gd`

**Interfaces:**
- Consumes: `LevelLoader`, `Save`, `Router` (Tasks 1 to 3).
- Produces: `Hud` signal `map_pressed`; pause sheet "Level map".

- [ ] **Step 1: HUD**

In `ui/hud/hud.gd`:
- Add `signal map_pressed` after `signal replay_tutorial_pressed`.
- In `_build_sheet()`, replace the "Previous level" and "Next level" lines with:

```gdscript
	box.add_child(_sheet_button("Level map", &"TextButton", &"map"))
	if OS.is_debug_build():
		box.add_child(_sheet_button("Previous level", &"TextButton", &"prev"))
		box.add_child(_sheet_button("Next level", &"TextButton", &"next"))
```

- In `sheet_action`, add a branch `&"map": map_pressed.emit()`.

- [ ] **Step 2: Level**

In `game/level.gd`:
- Replace `_levels = PrototypeLevels.all()` in `_ready()` with:

```gdscript
	_levels = LevelLoader.all()
	_index = Router.level_index
```

- Replace the final `load_level(0)` in `_ready()` with `load_level(_index)`.
- In `load_level`, replace `_index = posmod(index, _levels.size())` with `_index = clampi(index, 0, _levels.size() - 1)`.
- Replace `_hud.next_pressed.connect(func() -> void: load_level(_index + 1))` with `_hud.next_pressed.connect(func() -> void: load_level(LevelLoader.next_index(_index)))`.
- After the `_hud.next_pressed.connect(...)` line, add `_hud.map_pressed.connect(func() -> void: Router.go_to_map())`.
- In `_on_level_won`, after `_tutorial.finish_now()`, add `Save.store.record_win(_sim.data.number, stars)`.
- The `--sampler` branch keeps working: it replaces `_levels` and `_read_user_args()` runs after `_index` is set, so set `_index = 0` inside that branch.

- [ ] **Step 3: Run tests, soak, screenshot the map**

```bash
tools/run_tests.sh
"$GODOT" --path . res://game/level.tscn -- --autoplay --quit-after=40 2>&1 | grep -aE "level_won|ERROR|SCRIPT"
"$GODOT" --path . -- --screenshot="$SHOT/m4b-map.png" --screenshot-at=2 2>&1 | grep -aE "ERROR|SCRIPT|screenshot"
```

The map screenshot needs screenshot support in the map: add the same `_read_user_args()` screenshot handling by moving `_take_screenshot_later` into a small `tools/screenshot.gd` helper used by both scenes (`Screenshot.later(node, path, seconds)`).

Expected: tests exit=0; level 1 wins; the map screenshot shows the title, total stars, world headers and level nodes with the next level filled white.

- [ ] **Step 4: Build and install on Android**

```bash
"$GODOT" --headless --path . --export-debug "Android" build/prism-loop.apk 2>&1 | grep -aE "ERROR" | grep -v "project icon"
adb devices | tail -n +2
adb install -r build/prism-loop.apk
```

Expected: export with no errors; install `Success` when the phone is connected (skip install when it is not).

- [ ] **Step 5: Commit**

```bash
git add game ui tools
git commit -m "feat: play the 60 catalog levels, save wins, map navigation"
```
