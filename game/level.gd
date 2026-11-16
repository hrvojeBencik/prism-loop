extends Node2D
## Builds one level from data and wires GameSim signals to views, sound and haptics.
## User args (after `--`): --daily, --autoplay, --level=<number>, --screenshot=<path>, --screenshot-at=<seconds, default 6>,
## --quit-after=<seconds>.

const BASE_SIZE := Vector2(1080, 1920)
const BIN_Y := 1640.0
const BIN_SAG := 40.0
## Bins shrink and pack closer when 5 share the screen (4 colours plus trash).
const BIN_SMALL_SCALE := 0.8
## 64 px side margins on a 1080-wide screen.
const BIN_ROW_WIDTH := 952.0
const BIN_SPACING := 236.0
const FLIGHT_S := 0.18
const BOT_TAP_INTERVAL := 0.12
const HEARTBEAT_S := 1.0
const TUTORIAL_TEXT_ABOVE := 440.0
const TUTORIAL_RIPPLE_X := 180.0

var _levels: Array[LevelData] = []
var _index := 0
var _daily := false
var _won := false
var _sim: GameSim
var _generation := 0
var _belt_view: BeltView
var _free_counter: FreeCounter
var _chute: Chute
var _combo_pops: Array[ComboPop] = []
var _next_pop := 0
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
var _tutorial := TutorialController.new()
var _overlay: TutorialOverlay
var _banner: Banner
var _card: MechanicCard
var _guide := MechanicGuide.new()
## A colour banner held back while a mechanic card is open.
var _pending_banner := ""
var _settings: SettingsSheet
## The last win, kept for the share picture and the rating sheet; empty until a level is won.
var _share_info := {}
var _sharing := false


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
	_chute = Chute.new()
	add_child(_chute)
	move_child(_chute, _prism_view.get_index())
	for i in 3:
		var pop := ComboPop.new()
		pop.visible = false
		add_child(pop)
		_combo_pops.append(pop)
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
	_overlay = TutorialOverlay.new()
	add_child(_overlay)
	_banner = Banner.new()
	add_child(_banner)
	_card = MechanicCard.new()
	add_child(_card)
	_card.dismissed.connect(_on_card_dismissed)
	_settings = SettingsSheet.new()
	add_child(_settings)
	_settings.closed.connect(_apply_skin)
	_hud.settings_pressed.connect(func() -> void:
		_hud.set_paused(true)
		_settings.open())
	_hud.replay_tutorial_pressed.connect(func() -> void:
		Save.store.reset()
		load_level(0))
	_hud.restart_pressed.connect(func() -> void: load_level(_index))
	_hud.prev_pressed.connect(func() -> void: load_level(_index - 1))
	_hud.next_pressed.connect(func() -> void:
		_leave(func() -> void: load_level(LevelLoader.next_index(_index))))
	_hud.map_pressed.connect(func() -> void: _leave(Router.go_to_map))
	_hud.continue_pressed.connect(_on_continue_pressed)
	_hud.paused_changed.connect(func(paused: bool) -> void: get_tree().paused = paused)
	_hud.share_pressed.connect(_on_share_pressed)
	_hud.promo_pressed.connect(func(game: Dictionary) -> void: MoreGames.open(game, &"win"))
	_hud.win_presented.connect(func() -> void:
		if not _share_info.is_empty():
			Review.after_win(int(_share_info["level"]), int(_share_info["stars"])))
	_hud.star_landed.connect(func(i: int) -> void:
		Audio.play_star(i)
		_juice.shake(6.0, 0.25)
		Haptics.play(&"star"))
	get_viewport().size_changed.connect(_center_vertically)
	_center_vertically()
	_levels = LevelLoader.all()
	_index = -1 if DebugArgs.get_args().has("--daily") else Router.level_index
	if _index < 0:
		_daily = true
		_levels = [DailyGenerator.level_for(Clock.today())]
		_index = 0
	_read_user_args()
	Screenshot.from_args(self)
	load_level(_index)
	_preview_from_args()


func load_level(index: int) -> void:
	_won = false
	get_tree().paused = false
	_tutorial.abort()
	_guide.abort()
	_card.close()
	_card.show_hint("", 0.0)
	Engine.time_scale = 1.0
	_generation += 1
	_juice.reset()
	for pop in _combo_pops:
		pop.visible = false
	_index = clampi(index, 0, _levels.size() - 1)
	_sim = GameSim.new(_levels[_index])
	_sim.item_sorted.connect(_on_item_sorted)
	_sim.prism_rotated.connect(_on_prism_rotated)
	_sim.bin_filled.connect(_on_bin_filled)
	_sim.combo_changed.connect(_on_combo_changed)
	_sim.belt_pressure_changed.connect(_on_pressure_changed)
	_sim.level_won.connect(_on_level_won)
	_sim.level_lost.connect(_on_level_lost)
	_sim.near_miss.connect(_on_near_miss)
	_sim.speed_step.connect(_on_speed_step)
	_sim.item_unlocked.connect(func(_s: int, _i: ItemState) -> void:
		Audio.play_unlock()
		Haptics.play(&"unlock"))
	_hud.show_level(_sim.data.number)
	_belt_view.bind(_sim)
	_free_counter.setup(_sim.data.slot_count)
	_free_counter.position = _belt_view.loop_center()
	_prism_view.setup(_sim.prism.exits)
	_prism_view.position = _belt_view.point_at(_sim.prism_point)
	for child in _bins_root.get_children():
		child.queue_free()
	_bins.clear()
	var colors: Array[int] = _sim.data.colors.duplicate()
	if _sim.data.bomb_count > 0:
		colors.append(ItemState.TRASH)
	var bin_scale := 1.0 if colors.size() <= 4 else BIN_SMALL_SCALE
	var spacing := BinLayout.fit_spacing(colors.size(), BIN_SPACING, BinView.SIZE.x * bin_scale, BIN_ROW_WIDTH)
	var spots := BinLayout.positions(colors.size(), BASE_SIZE.x / 2.0, BIN_Y, spacing, BIN_SAG)
	for i in colors.size():
		var bin := BinView.new()
		_bins_root.add_child(bin)
		bin.base_scale = bin_scale
		bin.setup(colors[i], 0 if colors[i] == ItemState.TRASH else _sim.data.bin_target)
		bin.position = spots[i]
		_bins[colors[i]] = bin
	_heartbeat = 0.0
	_on_pressure_changed(0.0)
	_hud.set_progress(0, _sim.total_items())
	_update_chute()
	_overlay.show_step(0)
	_free_counter.visible = true
	if _index == 0 and not _daily and not Save.store.tutorial_done:
		_tutorial = TutorialController.new()
		_tutorial.step_changed.connect(_on_tutorial_step)
		_tutorial.time_scale_requested.connect(func(s: float) -> void: Engine.time_scale = s)
		_tutorial.finished.connect(func() -> void:
			Save.store.mark_tutorial_done()
			_overlay.show_step(0))
		_tutorial.start(_sim)
	_pending_banner = ""
	for banner in ([] if _daily else Banners.for_level(_levels, _index)):
		var id: String = banner["id"]
		if not Save.store.has_seen(id):
			_pending_banner = banner["text"]
			Save.store.mark_seen(id)
			break
	var intro := "" if _daily or _autoplay else MechanicIntros.for_level(_levels, _index)
	if intro != "" and not Save.store.has_seen("intro_" + intro):
		_sim.hold = true
		_card.show_kind(intro)
	else:
		_show_pending_banner()
	_apply_skin()
	Analytics.level_start(_sim.data.number)


func _process(delta: float) -> void:
	if _paused:
		return
	_sim.step(delta)
	for key in _sim.data.timed_bins:
		var timed_color: int = key
		var total: float = _sim.data.timed_bins[key]
		if _bins.has(timed_color):
			var timed_bin: BinView = _bins[timed_color]
			timed_bin.set_time(_sim.time_left(timed_color), total)
	if _guide.active:
		_guide.update(delta / maxf(Engine.time_scale, 0.01))
	if _tutorial.active:
		_tutorial.update(delta / maxf(Engine.time_scale, 0.01))
		if _tutorial.step == 2 and _tutorial.watched_slot >= 0:
			var item_pos := _to_screen(_belt_view.item_position(_tutorial.watched_slot))
			var prism_pos := _to_screen(_prism_view.position)
			_overlay.set_spotlight((item_pos + prism_pos) / 2.0, item_pos.distance_to(prism_pos) / 2.0 + 140.0)
	if _autoplay:
		_bot_cooldown -= delta
		var bot_direction := AutoplayBot.tap_direction(_sim)
		if _bot_cooldown <= 0.0 and (_sim.hold or bot_direction != 0):
			_bot_cooldown = BOT_TAP_INTERVAL
			_on_tap(bot_direction if bot_direction != 0 else 1)
	if _sim.state == GameSim.State.PLAYING and _danger == Danger.Level.DANGER:
		_heartbeat += delta
		if _heartbeat >= HEARTBEAT_S:
			_heartbeat = 0.0
			Haptics.play(&"pressure")
			_free_counter.throb()
	else:
		_heartbeat = 0.0


func _unhandled_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null or not touch.pressed:
		return
	if InputZone.is_play_area(touch.position, _hud.top_inset):
		_on_tap(InputZone.direction_for(touch.position.x, get_viewport_rect().size.x))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()
		return
	# Autoplay is a desktop test tool; the test window often runs without focus.
	if _autoplay:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_paused = true
		# Coming back must not drop the player into a moving belt: open the pause sheet.
		if _sim != null and _sim.state == GameSim.State.PLAYING and not _card.is_open() and not _hud.is_paused():
			_hud.set_paused(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_paused = false


func _on_back() -> void:
	if _settings.is_open():
		_settings.close()
	elif _card.is_open():
		_card.press_got_it()
	elif _sim.state != GameSim.State.PLAYING and not _hud.is_result_open():
		# The result screen is about to open; Back waits for it.
		return
	else:
		_hud.handle_back()


func _on_tap(direction := 1) -> void:
	if _sim.state != GameSim.State.PLAYING:
		return
	_sim.tap(direction)
	Haptics.play(&"tap")
	Audio.play_click()


func _on_prism_rotated(index: int) -> void:
	_prism_view.set_active(index, _sim.last_turn)
	_update_chute()


func _on_bin_filled(color: int) -> void:
	_prism_view.close_exit(color)
	_update_chute()


func _on_combo_changed(step: int) -> void:
	_prism_view.set_combo(step)


func _on_near_miss() -> void:
	_juice.slow_motion(0.5, 0.3)
	_free_counter.show_near_miss()
	Haptics.play(&"pressure")


func _on_speed_step(_step: int) -> void:
	_belt_view.run_streak()
	_free_counter.show_faster()


func _update_chute() -> void:
	var color := _sim.prism.active_color()
	if _sim.prism.is_full(color) or not _bins.has(color):
		_chute.clear()
		return
	var bin: BinView = _bins[color]
	_chute.point_to(_prism_view.position + Vector2(0.0, PrismView.RIM), bin.position - Vector2(0.0, BinView.SIZE.y / 2.0), color)


func _on_pressure_changed(_value: float) -> void:
	var free := _sim.free_slots()
	_danger = Danger.level_for(free, _sim.data.slot_count)
	_free_counter.set_state(free, _danger)
	_belt_view.set_danger(_danger == Danger.Level.DANGER)


func _on_item_sorted(slot: int, item: ItemState) -> void:
	var view := _belt_view.take(slot)
	var bin: BinView = _bins[item.color]
	var generation := _generation
	var combo_step := _sim.combo_step()
	if item.color >= 0:
		_belt_view.add_trail(item.color, item.laps)
		_hud.set_progress(_sim.sorted_count, _sim.total_items())
	if _sim.combo >= 2:
		_combo_pops[_next_pop].pop("×%d" % _sim.combo, item.color, _prism_view.position - Vector2(0.0, PrismView.RIM + 40.0))
		_next_pop = (_next_pop + 1) % _combo_pops.size()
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


func _on_level_won(stars: int) -> void:
	_won = true
	_tutorial.finish_now()
	_guide.abort()
	# The win counts for the day it lands on, even when the level started before midnight.
	var today := Clock.today()
	var streak := {}
	if _daily:
		# The daily counts as done for the date it was built for, even when won after midnight.
		Save.store.mark_daily_done(_sim.data.daily_date)
	else:
		Save.store.record_win(_sim.data.number, stars)
	if _daily or _sim.data.number <= LevelCatalog.COUNT:
		streak = Save.store.record_streak_win(today)
		Save.reschedule_reminder()
	Analytics.level_complete(_sim.data.number, stars, _sim.elapsed)
	if not streak.is_empty() and bool(streak["increased"]):
		Analytics.streak(streak["count"])
	var generation := _generation
	# The stars chime as they land, so the win itself has only the haptic.
	Haptics.play(&"win")
	_juice.slow_motion(0.3, 0.6)
	print("level_won stars=%d t=%.1f" % [stars, Time.get_ticks_msec() / 1000.0])
	await get_tree().create_timer(0.6, true, false, true).timeout
	if generation == _generation:
		# The daily challenge is level 0 here: it never asks for a rating or suggests another game.
		var number := 0 if _daily else _sim.data.number
		var promo := MoreGames.for_win(number, Review.is_due(number, stars))
		if not promo.is_empty():
			promo["icon_texture"] = MoreGames.icon(promo["id"])
		_share_info = {"level": number, "stars": stars, "heading": "Daily challenge" if _daily else "Level %d" % number,
			"best_combo": _sim.best_combo, "time_s": _sim.elapsed, "trails": _belt_view.trail_drawing(),
			"bounds": _belt_view.loop_bounds(), "outline": _belt_view.loop_outline()}
		_hud.show_win(stars, {"last": _index == _levels.size() - 1, "streak": streak, "best_combo": _sim.best_combo, "time_s": _sim.elapsed,
			"misses": _sim.misses, "teaser": "" if _daily else ResultFormat.teaser(_sim.data.number, stars),
			"trails": _share_info["trails"], "bounds": _share_info["bounds"], "outline": _share_info["outline"],
			"share": Sharing.is_available(), "promo": promo})


## Draws the win picture off screen and hands it to the system share sheet.
func _on_share_pressed() -> void:
	if _sharing or _share_info.is_empty():
		return
	_sharing = true
	var info := _share_info
	var image: Image = await ShareCard.render(self, info)
	_sharing = false
	Sharing.share_win(image, int(info["level"]), int(info["stars"]))


func _on_level_lost(reason: StringName) -> void:
	_guide.abort()
	var generation := _generation
	Haptics.play(&"lose")
	Audio.play_lose()
	_juice.shake(10.0, 0.3)
	print("level_lost reason=%s t=%.1f" % [reason, Time.get_ticks_msec() / 1000.0])
	Analytics.level_fail(_sim.data.number, reason, _sim.sorted_count)
	# Losses count toward "every 2 levels" but never show an interstitial.
	Ads.level_lost(_sim.data.number)
	await get_tree().create_timer(0.4, true, false, true).timeout
	if generation == _generation:
		var bins: Array = []
		for color in _sim.data.colors:
			bins.append({"color": color, "count": _sim.bin_counts[color], "target": _sim.data.bin_target})
		var can_continue := not _sim.continue_used and reason == &"belt_full"
		_hud.show_lose(_sim.sorted_count, _sim.total_items(), can_continue, bins, reason)


func _center_vertically() -> void:
	position.y = (get_viewport_rect().size.y - BASE_SIZE.y) / 2.0


func _setup_glow() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	environment.glow_enabled = true
	environment.glow_intensity = 0.8
	# No bloom: only HDR colours (items, prism) glow, per docs/04-design.md.
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 1.0
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _read_user_args() -> void:
	for arg in DebugArgs.get_args():
		if arg == "--autoplay":
			_autoplay = true
		elif arg == "--sampler":
			_levels = [ModifierSampler.level()]
			_index = 0
		elif arg.begins_with("--level="):
			_index = clampi(int(arg.trim_prefix("--level=")) - 1, 0, _levels.size() - 1)
		elif arg == "--reset-progress":
			Save.store.reset()
		elif arg.begins_with("--quit-after="):
			_quit_later(float(arg.trim_prefix("--quit-after=")))


## Debug only: `--preview=win|lose|pause` opens that screen with sample numbers, for screenshots.
func _preview_from_args() -> void:
	if not OS.is_debug_build():
		return
	for arg in DebugArgs.get_args():
		if not arg.begins_with("--preview="):
			continue
		_sim.hold = true
		match arg.trim_prefix("--preview="):
			"win":
				var promo := CrossPromo.pick(MoreGames.games, 0)
				_share_info = {"level": _sim.data.number, "stars": 3, "heading": "Level %d" % _sim.data.number, "best_combo": 14,
					"time_s": 48.2, "trails": _belt_view.trail_drawing(), "bounds": _belt_view.loop_bounds(),
					"outline": _belt_view.loop_outline()}
				_hud.show_win(3, {"last": false, "streak": {"count": 3, "increased": true, "skin": "ember"}, "best_combo": 14,
					"time_s": 48.2, "misses": 1, "trails": _share_info["trails"], "bounds": _share_info["bounds"],
					"outline": _share_info["outline"], "share": true, "promo": promo})
			"share":
				# Saves the share picture next to the screenshot path's folder, for design checks.
				_share_info = {"level": _sim.data.number, "stars": 3, "heading": "Level %d" % _sim.data.number, "best_combo": 14,
					"time_s": 48.2, "trails": _belt_view.trail_drawing(), "bounds": _belt_view.loop_bounds(),
					"outline": _belt_view.loop_outline()}
				_on_share_pressed()
			"lose":
				var bins: Array = []
				for color in _sim.data.colors:
					bins.append({"color": color, "count": 5 + color, "target": _sim.data.bin_target})
				_hud.show_lose(18, _sim.total_items(), true, bins)
			"pause":
				_hud.set_paused(true)


func _quit_later(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
	get_tree().quit()


func _on_continue_pressed() -> void:
	Ads.show_rewarded(&"continue", func(granted: bool) -> void:
		if granted and _sim.continue_after_loss():
			_hud.hide_overlay())


func _on_tutorial_step(step: int) -> void:
	_overlay.show_step(step)
	# The counter waits until step 4 explains it; earlier it only crowds the instruction.
	_free_counter.visible = step == 0 or step >= 3
	var prism_pos := _to_screen(_prism_view.position)
	match step:
		1:
			_overlay.set_spotlight(prism_pos, 220.0)
			# One ripple on each half of the screen, level with the prism: the two places to tap.
			_overlay.set_ripples([Vector2(TUTORIAL_RIPPLE_X, prism_pos.y), Vector2(get_viewport_rect().size.x - TUTORIAL_RIPPLE_X, prism_pos.y)])
			_overlay.set_text_y(_to_screen(_belt_view.loop_center()).y - TUTORIAL_TEXT_ABOVE)
		2:
			_overlay.set_text_y(_to_screen(_belt_view.loop_center()).y - TUTORIAL_TEXT_ABOVE)
		3:
			var bins_pos := _to_screen(Vector2(BASE_SIZE.x / 2.0, BIN_Y - BinView.SIZE.y / 2.0))
			_overlay.set_text_y(bins_pos.y - 520.0)
			_overlay.set_arrow(bins_pos + Vector2(0.0, -360.0), bins_pos + Vector2(0.0, -40.0))
		4:
			var counter_pos := _to_screen(_free_counter.position)
			_overlay.set_text_y(counter_pos.y + 260.0)
			_overlay.set_arrow(counter_pos + Vector2(0.0, 250.0), counter_pos + Vector2(0.0, 120.0))


func _on_card_dismissed() -> void:
	var kind := MechanicIntros.for_level(_levels, _index)
	Save.store.mark_seen("intro_" + kind)
	_sim.hold = false
	_guide = MechanicGuide.new()
	var hint_y := _to_screen(_belt_view.loop_center()).y - TUTORIAL_TEXT_ABOVE
	_guide.hint_changed.connect(func(text: String) -> void: _card.show_hint(text, hint_y))
	_guide.time_scale_requested.connect(func(s: float) -> void: Engine.time_scale = s)
	_guide.start(_sim, kind)
	_show_pending_banner()


func _show_pending_banner() -> void:
	if _pending_banner != "":
		_banner.show_text(_pending_banner, InputZone.TOP_HUD + _hud.top_inset + 40.0)
		_pending_banner = ""


func _to_screen(local: Vector2) -> Vector2:
	return get_global_transform_with_canvas() * local


func _apply_skin() -> void:
	var skin := Skins.get_skin(Save.store.settings["skin_id"])
	_prism_view.set_skin(skin)
	_juice.set_spark_amount(skin["sparks"])


## Leaving a won level may show an interstitial first; leaving any other way never does.
func _leave(then: Callable) -> void:
	# A second tap while the interstitial opens must not navigate again.
	if Ads.is_leaving():
		return
	if _won and not _daily and (_sim.data.number != 1 or Save.store.tutorial_done):
		_won = false
		Ads.after_level(_sim.data.number, true, then)
	else:
		then.call()
