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
