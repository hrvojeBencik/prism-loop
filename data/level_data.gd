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
## Belt speed multiplier per correct sort. 1.0 turns the ramp off.
@export var ramp_per_sort: float = 1.02
## Highest belt speed multiple the ramp reaches.
@export var ramp_max: float = 1.4
## Share of items that start locked, 0 to 1.
@export var locked_share: float = 0.0
## Share of items that start as mystery items, 0 to 1.
@export var mystery_share: float = 0.0
## Bombs mixed into the item sequence.
@export var bomb_count: int = 0
## Colour to seconds of play before that bin closes.
@export var timed_bins: Dictionary = {}
## For the daily challenge (number 0): the date it was built for, "YYYY-MM-DD".
@export var daily_date := ""
## Tuning record written by tools/build_levels.gd.
@export var target_stars: float = 0.0
@export var measured_stars: float = 0.0
@export var measured_win_rate: float = 0.0
