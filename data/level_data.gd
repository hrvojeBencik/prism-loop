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
@export var ramp_per_sort: float = 1.03
## Highest belt speed multiple the ramp reaches.
@export var ramp_max: float = 1.8
