extends Node
## Asks the store for its native rating sheet after a strong win, and opens the store page from
## Settings (decision 031). The stores decide whether the sheet really appears. Autoload name: Review.

const PLUGIN := "InappReviewPlugin"
## The sheet opens this long after the win screen's buttons appear, so it never covers the stars.
const DELAY_S := 0.6

## The save holding the ask counters; defaults to the shared one. Tests inject their own.
var store: SaveStore
## The store plugin singleton, or null on desktop. Tests inject a stand-in with the same methods.
var plugin: Object
var clock_s := func() -> float: return Time.get_unix_time_from_system()
## Opens a web link; tests replace it.
var open_url := func(url: String) -> void: OS.shell_open(url)


func _ready() -> void:
	if store == null:
		store = Save.store
	if plugin == null and Engine.has_singleton(PLUGIN):
		plugin = Engine.get_singleton(PLUGIN)
	if plugin != null and plugin.has_signal("review_info_generated"):
		plugin.connect("review_info_generated", func() -> void: plugin.launch_review_flow())


## Whether a win on `level` with `stars` would ask now. Asking spends one of the few chances.
func is_due(level: int, stars: int) -> bool:
	return plugin != null and ReviewRule.should_ask(level, stars, store.review_asks, store.review_last_ask_unix, clock_s.call())


## Called when a win screen has finished presenting. Returns whether the sheet was requested.
func after_win(level: int, stars: int) -> bool:
	if not is_due(level, stars):
		return false
	store.record_review_ask(clock_s.call())
	Analytics.review_ask(level)
	if is_inside_tree():
		get_tree().create_timer(DELAY_S, true, false, true).timeout.connect(func() -> void: plugin.generate_review_info())
	else:
		plugin.generate_review_info()
	return true


## The "Rate Prism Loop" row: the player asked, so this goes straight to the store page.
func open_store_page() -> void:
	Analytics.review_open()
	open_url.call(StoreLinks.review_url(OS.get_name()))
