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
## Direction of the planned taps: 1 clockwise, -1 counter-clockwise.
var direction := 1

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
	var slot := sim.next_actionable_slot()
	if slot < 0:
		return 0
	var steps := sim.prism.steps_to(sim.belt.get_item(slot).color)
	if steps == 0:
		return 0
	direction = signi(steps)
	var needed := absi(steps)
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
