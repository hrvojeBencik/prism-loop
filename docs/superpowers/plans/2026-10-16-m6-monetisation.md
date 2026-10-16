# Prism Loop M6: Ads, Purchases and Analytics Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add interstitial and rewarded ads, the Remove ads purchase with Restore purchases, and analytics events, all behind facades with fake backends so the game is fully playable and testable without any account.

**Architecture:** Pure `AdRules` decides when an interstitial may show. Autoloads `Ads`, `Iap` and `Analytics` are the only code that talks to SDKs (architecture "Layers"); each picks a backend at startup: the native plugin when its singleton or class exists, else a fake. Fakes log every call; the debug fake ad shows a 1 s "Test ad" curtain. Native plugin wiring (Poing AdMob v5 with Google test ids) is Task 5 and depends on an Android Gradle build.

**Tech Stack:** Godot 4.7.2, typed GDScript, gdUnit4. Plugins (decision 024): Poing Studios godot-admob-plugin v5, OpenIAP godot-iap, GameAnalytics GA-SDK-GODOT 3.0.1.

**Spec:** `docs/02-spec.md` (Ads, Remove ads purchase, Settings, Daily streak "extra streak freeze"), `docs/03-architecture.md` (External services and APIs, Security), decision 024.

## Global Constraints

- Interstitial: only after a won level with number 8 or more; at most once every 2 finished levels and every 90 s; never after a loss; never for players who bought Remove ads; never in the daily challenge or the tutorial. It shows when the player leaves the win screen (Next level or Level map), never over the celebration.
- Rewarded: the "Clear 3 spaces" continue and the extra streak freeze (once per day, only while fewer than 2 freezes are held). A failed or unavailable rewarded ad grants the reward (architecture). Rewarded stays available after Remove ads.
- Remove ads: product id `remove_ads`, non-consumable, 3.99 USD. A failed purchase keeps ads and shows "Purchase failed". Restore purchases in Settings.
- Google test ad ids until real ids exist. Android app id `ca-app-pub-3940256099942544~3347511713`, interstitial `ca-app-pub-3940256099942544/1033173712`, rewarded `ca-app-pub-3940256099942544/5224354917`. iOS app id `ca-app-pub-3940256099942544~1458002511`, interstitial `ca-app-pub-3940256099942544/4411468910`, rewarded `ca-app-pub-3940256099942544/1712485313`.
- Analytics never blocks play; events: `level_start`, `level_complete`, `level_fail`, `ad_shown`, `ad_rewarded`, `purchase`, `streak`.
- Commit messages end with a blank line, `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01E2cTXfT7F3c24vWvXw19U8`.

## Review Focus

1. Remove ads bought mid-session: the next win shows no interstitial. Test: `test_removed_ads_never_show`.
2. Rewarded continue when the ad fails: the continue still happens. Test: `test_failed_rewarded_still_grants`.
3. Double tap on "Clear 3 spaces" while the ad is open: one continue only. Test: `test_rewarded_ignores_a_second_request_while_open`.
4. Ad freeze button after a freeze was already earned today or at 2 freezes: hidden. Test: `test_ad_freeze_offer_rules`.
5. An interstitial must not fire after a loss even when the next level is a win within 90 s of the last ad. Test: `test_losses_count_but_never_show`.

---

### Task 1: Ad rules and the Ads facade with a fake backend

**Files:**
- Create: `game/ad_rules.gd`, `autoload/ads.gd`, `autoload/fake_ads_backend.gd`
- Modify: `project.godot` (autoload `Ads` after `Save`)
- Test: `tests/game/test_ad_rules.gd`, `tests/game/test_ads.gd`

**Interfaces:**
- Produces:
  - `AdRules`: constants `FIRST_LEVEL := 8`, `EVERY_LEVELS := 2`, `MIN_GAP_S := 90.0`; methods `level_finished(number: int, won: bool, now_s: float, ads_removed: bool) -> bool` (records the finish and returns whether an interstitial may show now), `shown(now_s: float)`.
  - `FakeAdsBackend` (RefCounted): `fail_rewarded := false`, `show_interstitial(done: Callable)`, `show_rewarded(done: Callable)` (calls `done.call(granted: bool)`), `calls: Array[String]`.
  - Autoload `Ads`: `backend` (any object with the FakeAdsBackend methods), `rules: AdRules`, `after_level(number: int, won: bool, then: Callable)` (shows an interstitial if the rules allow, then calls `then`), `show_rewarded(placement: StringName, done: Callable)` (`done.call(granted: bool)`; a failed ad grants), `is_rewarded_open() -> bool`, `clock_s: Callable` (returns seconds; tests replace it).

- [ ] **Step 1: Write the failing tests**

`tests/game/test_ad_rules.gd`:

```gdscript
extends GdUnitTestSuite


func test_nothing_before_level_eight() -> void:
	var rules := AdRules.new()
	for n in range(1, 8):
		assert_bool(rules.level_finished(n, true, n * 100.0, false)).is_false()
	assert_bool(rules.level_finished(8, true, 900.0, false)).is_true()


func test_every_two_levels_and_ninety_seconds() -> void:
	var rules := AdRules.new()
	assert_bool(rules.level_finished(8, true, 1000.0, false)).is_true()
	rules.shown(1000.0)
	assert_bool(rules.level_finished(9, true, 1200.0, false)).is_false()
	assert_bool(rules.level_finished(10, true, 1050.0, false)).is_false()
	assert_bool(rules.level_finished(11, true, 1300.0, false)).is_true()


func test_losses_count_but_never_show() -> void:
	var rules := AdRules.new()
	rules.level_finished(8, true, 1000.0, false)
	rules.shown(1000.0)
	assert_bool(rules.level_finished(9, false, 1200.0, false)).is_false()
	assert_bool(rules.level_finished(9, true, 1300.0, false)).is_true()


func test_removed_ads_never_show() -> void:
	var rules := AdRules.new()
	assert_bool(rules.level_finished(20, true, 5000.0, true)).is_false()


func test_daily_never_shows() -> void:
	var rules := AdRules.new()
	assert_bool(rules.level_finished(0, true, 5000.0, false)).is_false()
```

`tests/game/test_ads.gd`:

```gdscript
extends GdUnitTestSuite

const AdsScript := preload("res://autoload/ads.gd")

var _now := 1000.0


func _ads() -> Node:
	var ads: Node = auto_free(AdsScript.new())
	ads.backend = FakeAdsBackend.new()
	ads.clock_s = func() -> float: return _now
	add_child(ads)
	return ads


func test_after_level_shows_then_continues() -> void:
	var ads := _ads()
	var went := [0]
	ads.after_level(8, true, func() -> void: went[0] += 1)
	await await_millis(100)
	assert_int(went[0]).is_equal(1)
	assert_array(ads.backend.calls).contains_exactly(["interstitial"])


func test_after_level_without_ad_continues_at_once() -> void:
	var ads := _ads()
	var went := [0]
	ads.after_level(3, true, func() -> void: went[0] += 1)
	assert_int(went[0]).is_equal(1)
	assert_array(ads.backend.calls).is_empty()


func test_failed_rewarded_still_grants() -> void:
	var ads := _ads()
	ads.backend.fail_rewarded = true
	var got: Array[bool] = []
	ads.show_rewarded(&"continue", func(granted: bool) -> void: got.append(granted))
	await await_millis(100)
	assert_array(got).contains_exactly([true])


func test_rewarded_ignores_a_second_request_while_open() -> void:
	var ads := _ads()
	var got: Array[bool] = []
	ads.show_rewarded(&"continue", func(granted: bool) -> void: got.append(granted))
	ads.show_rewarded(&"continue", func(granted: bool) -> void: got.append(granted))
	assert_bool(ads.is_rewarded_open()).is_true()
	await await_millis(100)
	assert_array(got).contains_exactly([true])
	assert_bool(ads.is_rewarded_open()).is_false()
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh res://tests/game`
Expected: FAIL, `AdRules` not declared.

- [ ] **Step 3: Write the implementation**

`game/ad_rules.gd`:

```gdscript
class_name AdRules
extends RefCounted
## When an interstitial may show (spec "Ads").

const FIRST_LEVEL := 8
const EVERY_LEVELS := 2
const MIN_GAP_S := 90.0

var _finished_since := EVERY_LEVELS
var _last_shown_s := -INF


## Records a finished level and returns whether an interstitial may show now. Level 0 is the daily.
func level_finished(number: int, won: bool, now_s: float, ads_removed: bool) -> bool:
	_finished_since += 1
	if not won or ads_removed or number < FIRST_LEVEL:
		return false
	return _finished_since >= EVERY_LEVELS and now_s - _last_shown_s >= MIN_GAP_S


func shown(now_s: float) -> void:
	_last_shown_s = now_s
	_finished_since = 0
```

`autoload/fake_ads_backend.gd`:

```gdscript
class_name FakeAdsBackend
extends RefCounted
## Stands in for AdMob in the editor, tests and builds without the plugin. Logs every call.

var fail_rewarded := false
var calls: Array[String] = []


func show_interstitial(done: Callable) -> void:
	calls.append("interstitial")
	print("ads: interstitial (fake)")
	done.call_deferred()


func show_rewarded(done: Callable) -> void:
	calls.append("rewarded")
	print("ads: rewarded (fake) %s" % ("failed" if fail_rewarded else "watched"))
	done.call_deferred(not fail_rewarded)
```

`autoload/ads.gd`:

```gdscript
extends Node
## The only code that shows ads (architecture "Layers"). Autoload name: Ads.

var backend: Variant = FakeAdsBackend.new()
var rules := AdRules.new()
## Seconds since start; tests replace it.
var clock_s := func() -> float: return Time.get_ticks_msec() / 1000.0

var _rewarded_open := false


## Called when the player leaves a finished level. Shows an interstitial when the rules allow,
## then calls `then`.
func after_level(number: int, won: bool, then: Callable) -> void:
	var now: float = clock_s.call()
	if not rules.level_finished(number, won, now, Save.store.ads_removed):
		then.call()
		return
	rules.shown(now)
	Analytics.ad_event(&"interstitial", &"level_end")
	backend.show_interstitial(then)


## Shows a rewarded ad; `done.call(granted)`. A failed ad still grants (architecture).
func show_rewarded(placement: StringName, done: Callable) -> void:
	if _rewarded_open:
		return
	_rewarded_open = true
	backend.show_rewarded(func(watched: bool) -> void:
		_rewarded_open = false
		Analytics.ad_event(&"rewarded" if watched else &"rewarded_failed", placement)
		done.call(true))


func is_rewarded_open() -> bool:
	return _rewarded_open
```

Note: `Save.store.ads_removed` and `Analytics` arrive in Tasks 2 and 3. Add them first as minimal pieces so this task runs: in `game/save_store.gd` add `var ads_removed := false`, and create `autoload/analytics.gd` with only:

```gdscript
extends Node
## Analytics events (architecture "External services"). Autoload name: Analytics.


func ad_event(kind: StringName, placement: StringName) -> void:
	print("analytics: ad %s %s" % [kind, placement])
```

Register autoloads in `project.godot` after `Save=`: `Analytics="*res://autoload/analytics.gd"` then `Ads="*res://autoload/ads.gd"`.

- [ ] **Step 4: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 5: Commit**

```bash
git add game autoload project.godot tests
git commit -m "feat: interstitial rules and an Ads facade with a fake backend"
```

---

### Task 2: Remove ads purchase, Restore purchases, Settings rows

**Files:**
- Create: `autoload/iap.gd`, `autoload/fake_store_backend.gd`
- Modify: `game/save_store.gd`, `ui/settings/settings_sheet.gd`, `project.godot`
- Test: `tests/game/test_iap.gd`, `tests/ui/test_settings_sheet.gd` (append), `tests/game/test_save_store.gd` (append)

**Interfaces:**
- Produces:
  - `SaveStore.ads_removed: bool` persisted (key `ads_removed`); `set_ads_removed(value: bool)`.
  - `FakeStoreBackend`: `succeed := true`, `owned: Array[String]`, `purchase(id: String, done: Callable)` (`done.call(ok: bool)`), `restore(done: Callable)` (`done.call(owned_ids: Array[String])`).
  - Autoload `Iap`: `REMOVE_ADS := "remove_ads"`, `PRICE_TEXT := "3.99 USD"`, `backend`, `store` (SaveStore; defaults to `Save.store`), signal `finished(message: String)`, `buy_remove_ads()`, `restore()`.
  - `SettingsSheet` rows "Remove ads   3.99 USD" (hidden once bought) and "Restore purchases"; `SettingsSheet.press(action: StringName)` for tests (`&"remove_ads"`, `&"restore"`).

- [ ] **Step 1: Write the failing tests**

`tests/game/test_iap.gd`:

```gdscript
extends GdUnitTestSuite

const IapScript := preload("res://autoload/iap.gd")


func _iap(succeed: bool) -> Node:
	var store := SaveStore.new("user://test_iap_save.json", "user://none.cfg")
	store.reset()
	var iap: Node = auto_free(IapScript.new())
	var backend := FakeStoreBackend.new()
	backend.succeed = succeed
	iap.backend = backend
	iap.store = store
	add_child(iap)
	return iap


func test_purchase_removes_ads() -> void:
	var iap := _iap(true)
	var messages: Array[String] = []
	iap.finished.connect(func(m: String) -> void: messages.append(m))
	iap.buy_remove_ads()
	await await_millis(100)
	assert_bool(iap.store.ads_removed).is_true()
	assert_array(messages).contains_exactly(["Ads removed"])


func test_failed_purchase_keeps_ads() -> void:
	var iap := _iap(false)
	var messages: Array[String] = []
	iap.finished.connect(func(m: String) -> void: messages.append(m))
	iap.buy_remove_ads()
	await await_millis(100)
	assert_bool(iap.store.ads_removed).is_false()
	assert_array(messages).contains_exactly(["Purchase failed"])


func test_restore_finds_the_purchase() -> void:
	var iap := _iap(true)
	iap.backend.owned.append("remove_ads")
	iap.restore()
	await await_millis(100)
	assert_bool(iap.store.ads_removed).is_true()
```

Append to `tests/game/test_save_store.gd`:

```gdscript
func test_ads_removed_persists() -> void:
	var store := _store()
	store.set_ads_removed(true)
	assert_bool(_store().ads_removed).is_true()
```

Append to `tests/ui/test_settings_sheet.gd`:

```gdscript
func test_remove_ads_row_hides_once_bought() -> void:
	var store := SaveStore.new("user://test_settings_save.json", "user://none.cfg")
	store.reset()
	var sheet: SettingsSheet = auto_free(SettingsSheet.new())
	sheet.store = store
	add_child(sheet)
	sheet.open()
	assert_bool(sheet.has_row("Remove ads   3.99 USD")).is_true()
	assert_bool(sheet.has_row("Restore purchases")).is_true()
	store.set_ads_removed(true)
	sheet.open()
	await get_tree().process_frame
	assert_bool(sheet.has_row("Remove ads   3.99 USD")).is_false()
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `tools/run_tests.sh`
Expected: FAIL, `FakeStoreBackend` not declared.

- [ ] **Step 3: Write the implementation**

`autoload/fake_store_backend.gd`:

```gdscript
class_name FakeStoreBackend
extends RefCounted
## Stands in for Google Play Billing and StoreKit. Debug builds succeed; see Iap for release.

var succeed := true
var owned: Array[String] = []


func purchase(id: String, done: Callable) -> void:
	print("iap: purchase %s (fake) %s" % [id, "ok" if succeed else "failed"])
	if succeed and not owned.has(id):
		owned.append(id)
	done.call_deferred(succeed)


func restore(done: Callable) -> void:
	print("iap: restore (fake) %s" % [owned])
	done.call_deferred(owned.duplicate())
```

`autoload/iap.gd`:

```gdscript
extends Node
## The only code that talks to the stores (architecture "Layers"). Autoload name: Iap.

signal finished(message: String)

const REMOVE_ADS := "remove_ads"
const PRICE_TEXT := "3.99 USD"

var backend: Variant
var store: SaveStore


func _ready() -> void:
	if store == null:
		store = Save.store
	if backend == null:
		var fake := FakeStoreBackend.new()
		# Without a store plugin, release builds report failure instead of granting for free.
		fake.succeed = OS.is_debug_build()
		backend = fake


func buy_remove_ads() -> void:
	backend.purchase(REMOVE_ADS, func(ok: bool) -> void:
		if ok:
			store.set_ads_removed(true)
			Analytics.purchase(REMOVE_ADS)
		finished.emit("Ads removed" if ok else "Purchase failed"))


func restore() -> void:
	backend.restore(func(owned: Array) -> void:
		var found := owned.has(REMOVE_ADS)
		if found:
			store.set_ads_removed(true)
		finished.emit("Purchases restored" if found else "Nothing to restore"))
```

In `game/save_store.gd`: keep `var ads_removed := false` (from Task 1); add

```gdscript
func set_ads_removed(value: bool) -> void:
	ads_removed = value
	write()
```

reset it in `reset()` (`ads_removed = false`), write `"ads_removed": ads_removed`, and read it at the end of `_read()`: `var removed: Variant = data.get("ads_removed", false)` then `ads_removed = removed if removed is bool else false`.

In `autoload/analytics.gd` add:

```gdscript
func purchase(id: String) -> void:
	print("analytics: purchase %s" % id)
```

In `ui/settings/settings_sheet.gd`:
- In `_rebuild()`, before the "Done" button, add:

```gdscript
	_box.add_child(InkTheme.caps_label("Ads", Palette.TEXT_DIM))
	if not store.ads_removed:
		_box.add_child(_row("Remove ads   %s" % Iap.PRICE_TEXT, &"remove_ads"))
	_box.add_child(_row("Restore purchases", &"restore"))
```

- Add:

```gdscript
func press(action: StringName) -> void:
	match action:
		&"remove_ads":
			Iap.buy_remove_ads()
		&"restore":
			Iap.restore()


func has_row(text: String) -> bool:
	for child in _box.get_children():
		if child is Button and not child.is_queued_for_deletion() and (child as Button).text == text:
			return true
	return false


func _row(text: String, action: StringName) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = &"TextButton"
	button.custom_minimum_size = Vector2(ROW_SIZE.x, 96)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(press.bind(action))
	return button
```

- In `_ready()`, after creating `_box`, connect `Iap.finished.connect(func(_m: String) -> void: if _root.visible: _rebuild())`.

Register `Iap="*res://autoload/iap.gd"` in `project.godot` after `Ads=`.

- [ ] **Step 4: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 5: Commit**

```bash
git add game autoload ui project.godot tests
git commit -m "feat: Remove ads purchase and Restore purchases with a fake store"
```

---

### Task 3: Analytics events

**Files:**
- Modify: `autoload/analytics.gd`, `game/level.gd`
- Test: `tests/game/test_analytics.gd`

**Interfaces:**
- Produces: `Analytics.events: Array[Dictionary]` (last 200, each `{"name": String, ...fields}`), `level_start(number: int)`, `level_complete(number: int, stars: int, seconds: float)`, `level_fail(number: int, reason: StringName, sorted: int)`, `ad_event(kind, placement)`, `purchase(id)`, `streak(count: int)`. GameAnalytics backend arrives with keys (decision 024); this logs and records.

- [ ] **Step 1: Write the failing test**

`tests/game/test_analytics.gd`:

```gdscript
extends GdUnitTestSuite

const AnalyticsScript := preload("res://autoload/analytics.gd")


func test_events_are_recorded_and_capped() -> void:
	var analytics: Node = auto_free(AnalyticsScript.new())
	analytics.level_start(4)
	analytics.level_complete(4, 3, 61.5)
	analytics.level_fail(5, &"belt_full", 12)
	analytics.streak(3)
	var names: Array[String] = []
	for e: Dictionary in analytics.events:
		names.append(e["name"])
	assert_array(names).contains_exactly(["level_start", "level_complete", "level_fail", "streak"])
	assert_int(analytics.events[1]["stars"]).is_equal(3)
	for i in 300:
		analytics.level_start(1)
	assert_int(analytics.events.size()).is_equal(AnalyticsScript.MAX_EVENTS)
```

- [ ] **Step 2: Run test to verify it fails**

Run: `tools/run_tests.sh res://tests/game/test_analytics.gd`
Expected: FAIL, nonexistent function `level_start`.

- [ ] **Step 3: Write the implementation**

Replace `autoload/analytics.gd` with:

```gdscript
extends Node
## Analytics events (architecture "External services"). Game code calls only this. Until the
## GameAnalytics keys exist, events are logged and kept in memory. Autoload name: Analytics.

const MAX_EVENTS := 200

var events: Array[Dictionary] = []


func level_start(number: int) -> void:
	_send({"name": "level_start", "level": number})


func level_complete(number: int, stars: int, seconds: float) -> void:
	_send({"name": "level_complete", "level": number, "stars": stars, "seconds": snappedf(seconds, 0.1)})


func level_fail(number: int, reason: StringName, sorted: int) -> void:
	_send({"name": "level_fail", "level": number, "reason": String(reason), "sorted": sorted})


func ad_event(kind: StringName, placement: StringName) -> void:
	_send({"name": "ad_shown" if kind == &"interstitial" else "ad_rewarded", "kind": String(kind), "placement": String(placement)})


func purchase(id: String) -> void:
	_send({"name": "purchase", "id": id})


func streak(count: int) -> void:
	_send({"name": "streak", "count": count})


func _send(event: Dictionary) -> void:
	events.append(event)
	if events.size() > MAX_EVENTS:
		events.pop_front()
	print("analytics: %s" % JSON.stringify(event))
```

In `game/level.gd`:
- At the end of `load_level()` add `Analytics.level_start(_sim.data.number)`.
- In `_on_level_won`, after the streak block add `Analytics.level_complete(_sim.data.number, stars, _sim.elapsed)` and, when `streak` is not empty and `streak["increased"]`, `Analytics.streak(streak["count"])`.
- In `_on_level_lost`, after the print add `Analytics.level_fail(_sim.data.number, reason, _sim.sorted_count)`.

- [ ] **Step 4: Run tests to verify they pass**

Run: `tools/run_tests.sh`
Expected: all pass, exit=0.

- [ ] **Step 5: Commit**

```bash
git add autoload game tests
git commit -m "feat: analytics events for levels, ads, purchases and the streak"
```

---

### Task 4: Ads in the game: interstitial on leaving a win, rewarded continue, rewarded freeze

**Files:**
- Modify: `game/level.gd`, `ui/level_map/level_map.gd`, `game/streak_model.gd`, `autoload/fake_ads_backend.gd`
- Test: `tests/game/test_streak_model.gd` (append)

**Interfaces:**
- Consumes: Tasks 1 to 3.
- Produces: `StreakModel.can_earn_ad_freeze(today: String) -> bool`.

- [ ] **Step 1: Write the failing test**

Append to `tests/game/test_streak_model.gd`:

```gdscript
func test_ad_freeze_offer_rules() -> void:
	var s := StreakModel.new()
	s.freezes = 1
	assert_bool(s.can_earn_ad_freeze("2026-10-13")).is_true()
	s.grant_ad_freeze("2026-10-13")
	assert_bool(s.can_earn_ad_freeze("2026-10-13")).is_false()
	s.freezes = 0
	assert_bool(s.can_earn_ad_freeze("2026-10-13")).is_false()
	assert_bool(s.can_earn_ad_freeze("2026-10-14")).is_true()
	s.freezes = 2
	assert_bool(s.can_earn_ad_freeze("2026-10-14")).is_false()
```

- [ ] **Step 2: Run test to verify it fails**

Run: `tools/run_tests.sh res://tests/game/test_streak_model.gd`
Expected: FAIL, nonexistent function `can_earn_ad_freeze`.

- [ ] **Step 3: Write the implementation**

In `game/streak_model.gd` add:

```gdscript
func can_earn_ad_freeze(today: String) -> bool:
	return last_ad_freeze_date != today and freezes < MAX_FREEZES
```

and make `grant_ad_freeze` start with `if not can_earn_ad_freeze(today): return false`.

In `game/level.gd`:
- Add `var _won := false` after `var _daily := false`; set `_won = false` at the start of `load_level()`, `_won = true` at the start of `_on_level_won`.
- Replace the `next_pressed` and `map_pressed` connections with:

```gdscript
	_hud.next_pressed.connect(func() -> void:
		_leave(func() -> void: load_level(LevelLoader.next_index(_index))))
	_hud.map_pressed.connect(func() -> void: _leave(Router.go_to_map))
```

- Add:

```gdscript
## Leaving a won level may show an interstitial first; leaving any other way never does.
func _leave(then: Callable) -> void:
	if _won and not _daily and _tutorial_done_before_level():
		_won = false
		Ads.after_level(_sim.data.number, true, then)
	else:
		then.call()


func _tutorial_done_before_level() -> bool:
	return _sim.data.number != 1 or Save.store.tutorial_done
```

- In `_on_level_lost`, after the analytics line, add `Ads.rules.level_finished(_sim.data.number, false, Ads.clock_s.call(), Save.store.ads_removed)` so losses count toward "every 2 levels".
- Replace `_on_continue_pressed` with:

```gdscript
func _on_continue_pressed() -> void:
	Ads.show_rewarded(&"continue", func(granted: bool) -> void:
		if granted and _sim.continue_after_loss():
			_hud.hide_overlay())
```

In `ui/level_map/level_map.gd`, after `add_child(flame)`:

```gdscript
	var today := Clock.today()
	var freezes := InkTheme.body("%d freeze%s" % [Save.store.streak.freezes, "" if Save.store.streak.freezes == 1 else "s"], Palette.TEXT_DIM)
	freezes.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	freezes.position = Vector2(48.0, 150.0 + top_inset)
	add_child(freezes)
	if Save.store.streak.can_earn_ad_freeze(today):
		var earn := Button.new()
		earn.text = "▶ +1 freeze"
		earn.theme_type_variation = &"TextButton"
		earn.focus_mode = Control.FOCUS_NONE
		earn.position = Vector2(32.0, 200.0 + top_inset)
		earn.pressed.connect(func() -> void:
			Ads.show_rewarded(&"streak_freeze", func(granted: bool) -> void:
				if granted and Save.store.streak.grant_ad_freeze(today):
					Save.store.write()
				Router.go_to_map()))
		add_child(earn)
```

Move the daily button right so it does not overlap: `daily.position = Vector2(width - 560.0, 200.0 + top_inset)`.

In `autoload/fake_ads_backend.gd`, in debug builds outside tests show a 1 s full-screen "Test ad" curtain before calling `done`: add

```gdscript
## A visible stand-in so a tester sees where ads appear. Off in unit tests.
var visible_curtain := false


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
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	rect.add_child(label)
	tree.root.add_child(layer)
	await tree.create_timer(1.0, true, false, true).timeout
	layer.queue_free()
	then.call()
```

and route both `show_*` through it when `visible_curtain` is true (`_curtain(func() -> void: done.call())` / `_curtain(func() -> void: done.call(not fail_rewarded))`). In `autoload/ads.gd` `_ready()`, set `backend.visible_curtain = OS.is_debug_build()` when the backend is a `FakeAdsBackend` and the user args do not contain `--autoplay`.

- [ ] **Step 4: Run tests, soak and screenshot**

```bash
tools/run_tests.sh
"$GODOT" --path . res://game/level.tscn -- --autoplay --quit-after=40 2>&1 | grep -aE "level_won|analytics|ads:|ERROR|SCRIPT"
"$GODOT" --path . -- --today=2026-10-16 --screenshot="$SHOT/m6-map.png" --screenshot-at=2
```

Expected: tests exit=0; analytics lines for `level_start` and `level_complete`; the map shows the freeze count and "▶ +1 freeze".

- [ ] **Step 5: Commit**

```bash
git add game ui autoload tests
git commit -m "feat: interstitials on leaving a win, rewarded continue and streak freeze"
```

---

### Task 5: AdMob plugin on Android with Google test ids

**Files:**
- Create: `addons/admob/` (Poing Studios v5 release), `android/` (Gradle build template), `autoload/admob_backend.gd`
- Modify: `export_presets.cfg` (Android: Gradle build on, plugin enabled), `autoload/ads.gd`, `project.godot`

This task needs network downloads and an Android Gradle build. If the download or the Gradle build fails, revert this task's changes, keep the fake backend, and ledger the failure with its error text; the game stays shippable on the fake.

- [ ] **Step 1: Download and inspect the plugin**

Download the v5 release zip from `https://github.com/poingstudios/godot-admob-plugin/releases` into the scratchpad, read its README and the files it adds, then copy the addon into `addons/admob/`. Read the plugin's GDScript API for loading and showing interstitial and rewarded ads before writing the backend.

- [ ] **Step 2: Gradle build template**

Run `"$GODOT" --headless --path . --install-android-build-template` and set `gradle_build/use_gradle_build=true` in the Android preset. Put the Android test app id `ca-app-pub-3940256099942544~3347511713` where the plugin's README says.

- [ ] **Step 3: Backend**

`autoload/admob_backend.gd` implements `show_interstitial(done)` and `show_rewarded(done)` with the plugin API: preload one interstitial and one rewarded ad at startup with the test unit ids from Global Constraints; on show, call `done` when the ad is dismissed (rewarded: `done.call(true)` only when the reward callback fired before dismissal, else `false`); when no ad is loaded, call `done` at once (`false` for rewarded); reload after each show. In `autoload/ads.gd` `_ready()`, use `AdMobBackend` when the plugin's singleton exists on the device (`Engine.has_singleton("PoingGodotAdMob")`), else the fake.

- [ ] **Step 4: Build**

```bash
"$GODOT" --headless --path . --export-debug "Android" build/prism-loop.apk
```

Expected: the APK builds. Install only when a device is connected. `tools/run_tests.sh` still passes (the fake is used on desktop).

- [ ] **Step 5: Commit**

```bash
git add addons/admob android autoload export_presets.cfg project.godot
git commit -m "feat: AdMob on Android with Google test ad ids"
```
