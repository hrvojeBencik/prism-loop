class_name BeltView
extends Node2D
## Draws the track once, empty-slot sockets every frame, a pulsing danger edge,
## and moves pooled ItemViews along the belt.

const TRACK_WIDTH := 112.0
const HAIRLINE := 4.0
const DANGER_WIDTH := 132.0
const SOCKET_RADIUS := 5.0
const SOCKET_FADE_S := 0.12
const DASHES_PER_SLOT := 3
const DASH_SLOTS := 0.06
const DASH_ALPHA := 0.45
const STREAK_S := 0.6
const STREAK_SLOTS := 1.5

var _sim: GameSim
var _center := Vector2.INF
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
var _trails: Array = []
var _streak_time := -1.0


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
	_center = Vector2.INF
	_socket_alpha = PackedFloat32Array()
	_socket_alpha.resize(sim.belt.slot_count)
	_socket_alpha.fill(1.0)
	_trails.clear()
	_streak_time = -1.0
	set_danger(false)
	sim.item_inserted.connect(_on_item_inserted)
	sim.item_passed.connect(_on_item_passed)
	sim.item_removed.connect(_on_item_removed)
	sim.item_unlocked.connect(func(slot: int, _item: ItemState) -> void:
		if _views.has(slot):
			_views[slot].unlock())
	sim.item_revealed.connect(func(slot: int, _item: ItemState) -> void:
		if _views.has(slot):
			_views[slot].reveal())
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


## Centre of the loop's bounds; worked out once per track, it is read on every sort.
func loop_center() -> Vector2:
	if _center == Vector2.INF:
		var bounds := Rect2(_points[0], Vector2.ZERO)
		for p in _points:
			bounds = bounds.expand(p)
		_center = bounds.get_center()
	return _center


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
	if _streak_time >= 0.0:
		_streak_time += delta
		if _streak_time > STREAK_S:
			_streak_time = -1.0
	_sockets.queue_redraw()
	if _danger:
		_pulse_time += delta
		_danger_edge.modulate.a = 0.35 + 0.5 * (0.5 + 0.5 * sin(_pulse_time * TAU))


func _draw() -> void:
	if _points.size() < 2:
		return
	draw_polyline(_points, Palette.LINE, TRACK_WIDTH + 2.0 * HAIRLINE, true)
	draw_polyline(_points, Palette.BELT, TRACK_WIDTH, true)


func _draw_sockets() -> void:
	if _sim == null:
		return
	var slots := _sim.belt.slot_count
	# Flowing dashes on the centre line so speed is felt even on an empty belt.
	for k in slots * DASHES_PER_SLOT:
		var pos := float(k) / DASHES_PER_SLOT + _sim.belt.offset
		_sockets.draw_line(point_at(pos), point_at(pos + DASH_SLOTS), Color(Palette.LINE, DASH_ALPHA), HAIRLINE, true)
	for slot in _socket_alpha.size():
		var alpha := _socket_alpha[slot]
		if alpha > 0.01:
			_sockets.draw_circle(item_position(slot), SOCKET_RADIUS, Color(Palette.LINE, alpha))
	if _streak_time >= 0.0:
		var head := _sim.prism_point + _streak_time / STREAK_S * slots
		var streak := PackedVector2Array()
		for i in 13:
			streak.append(point_at(head - STREAK_SLOTS * i / 12.0))
		_sockets.draw_polyline(streak, Color(Palette.TEXT, 0.8), HAIRLINE, true)


func _draw_danger_edge() -> void:
	# Danger glows white, never in a ball colour (decision 014).
	if _points.size() >= 2:
		_danger_edge.draw_polyline(_points, Color(Palette.TEXT, 0.35), DANGER_WIDTH, true)


func _on_item_inserted(slot: int, item: ItemState) -> void:
	var view := _acquire()
	view.setup_item(item)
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


func _on_item_removed(slot: int) -> void:
	if not _views.has(slot):
		return
	var view: ItemView = _views[slot]
	_views.erase(slot)
	_flying.append(view)
	var tween := view.animate()
	tween.tween_property(view, "scale", Vector2.ZERO, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: release(view))


func run_streak() -> void:
	_streak_time = 0.0


## Records a sorted ball's path for the win screen's light drawing. Nothing draws during play,
## so early levels stay clean (decision 015).
func add_trail(color: int, laps: int) -> void:
	var span := TrailPath.span(_sim.data.feeder_position, _sim.prism_point, laps, _sim.belt.slot_count)
	var points := TrailPath.points(_curve, _sim.belt.slot_count, _sim.data.feeder_position, span, TrailPath.lane_inset(color, laps), loop_center())
	_trails.append({"points": points, "color": color})


func trail_drawing() -> Array:
	return _trails.duplicate()


func loop_bounds() -> Rect2:
	var bounds := Rect2(_points[0], Vector2.ZERO)
	for p in _points:
		bounds = bounds.expand(p)
	return bounds


func loop_outline() -> PackedVector2Array:
	return _points


## Overlapping trails add up instead of mixing (decision 015).
static func additive_material() -> CanvasItemMaterial:
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return material
