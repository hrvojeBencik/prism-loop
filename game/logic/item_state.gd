class_name ItemState
extends RefCounted
## One item on the belt.

## Colour of a bomb: sorts only into the trash exit.
const TRASH := -1
## Colour of debris a passing bomb leaves behind: occupies a slot, never sorts.
const DEBRIS := -2

var color: int
## How many times the item passed the prism before it was sorted.
var laps := 0
## A locked item passes the prism once, which breaks its chain.
var locked := false
## A mystery item hides its colour until it is near the prism.
var mystery := false
var revealed := true
## For a bomb: the debris it left on the belt, if any.
var debris: ItemState


func _init(p_color: int, p_locked := false, p_mystery := false) -> void:
	color = p_color
	locked = p_locked
	mystery = p_mystery
	revealed = not p_mystery
