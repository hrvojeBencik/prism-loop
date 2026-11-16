extends Node
## The developer's other games: fetched from the website, cached on the device, shown in Settings
## and now and then on the win screen (decision 031). Nothing shows until a game is listed there.
## Autoload name: MoreGames.

signal changed

## Project setting with the list's address; fetching is off while it is empty.
const URL_SETTING := "prism_loop/games_url"
const CACHE := "user://games.json"
const ICON_CACHE := "user://promo-%s.png"
const MAX_BYTES := 64 * 1024
const MAX_ICON_BYTES := 512 * 1024
const DEMO := '{"games":[{"id":"orbit-drift","name":"Orbit Drift","tagline":"Sling through gravity","ios":"https://apps.apple.com/app/id6825671284","android":"https://play.google.com/store/apps/details?id=dev.hrvojebencik.orbitdrift"}]}'

var games: Array[Dictionary] = []
## The save holding the pacing counters; defaults to the shared one. Tests inject their own.
var store: SaveStore
## Opens a web link; tests replace it.
var open_url := func(url: String) -> void: OS.shell_open(url)

var _icons := {}


func _ready() -> void:
	if store == null:
		store = Save.store
	if DebugArgs.get_args().has("--promo-demo"):
		set_from_text(DEMO)
		return
	if FileAccess.file_exists(CACHE):
		set_from_text(FileAccess.get_file_as_string(CACHE))
	var url := str(ProjectSettings.get_setting(URL_SETTING, ""))
	# Tests and headless tools never touch the network.
	if url == "" or DisplayServer.get_name() == "headless":
		return
	_fetch(url, MAX_BYTES, func(body: PackedByteArray) -> void:
		var text := body.get_string_from_utf8()
		# Only a file that parses replaces the cache; an empty list is valid and clears it.
		var json := JSON.new()
		if json.parse(text) != OK or not json.data is Dictionary or not (json.data as Dictionary).get("games") is Array:
			return
		var file := FileAccess.open(CACHE, FileAccess.WRITE)
		if file != null:
			file.store_string(text)
			file.close()
		set_from_text(text))


func set_from_text(text: String) -> void:
	games = CrossPromo.parse(text, OS.get_name())
	for game in games:
		_load_icon(game)
	changed.emit()


## The game's icon once it has been downloaded, or null.
func icon(id: String) -> Texture2D:
	return _icons.get(id)


## The game to suggest on this win's result screen, or {} when it is not time. `reserved` is true
## when the win already carries the rating sheet, so the suggestion waits for another win.
func for_win(level: int, reserved: bool) -> Dictionary:
	store.count_win_for_promo()
	if reserved or not CrossPromo.due(level, store.wins_since_promo, games.size()):
		return {}
	var game := CrossPromo.pick(games, store.promos_shown)
	store.record_promo_shown()
	Analytics.promo(&"show", game["id"], &"win")
	return game


func open(game: Dictionary, placement: StringName) -> void:
	Analytics.promo(&"tap", game["id"], placement)
	open_url.call(game["url"])


func _load_icon(game: Dictionary) -> void:
	var id: String = game["id"]
	var path := ICON_CACHE % id
	if _icons.has(id):
		return
	if FileAccess.file_exists(path):
		_set_icon(id, FileAccess.get_file_as_bytes(path))
		return
	var url: String = game["icon"]
	if url == "" or DisplayServer.get_name() == "headless":
		return
	_fetch(url, MAX_ICON_BYTES, func(body: PackedByteArray) -> void:
		if not _set_icon(id, body):
			return
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_buffer(body)
			file.close()
		changed.emit())


func _set_icon(id: String, bytes: PackedByteArray) -> bool:
	var image := Image.new()
	if bytes.is_empty() or image.load_png_from_buffer(bytes) != OK:
		return false
	_icons[id] = ImageTexture.create_from_image(image)
	return true


## One GET; `done` runs only for a 200 answer within the size limit. Failures stay silent: the
## cached list (or nothing) is shown and the next launch tries again.
func _fetch(url: String, max_bytes: int, done: Callable) -> void:
	var request := HTTPRequest.new()
	request.timeout = 10.0
	request.body_size_limit = max_bytes
	request.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(request)
	request.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		request.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			done.call(body))
	if request.request(url) != OK:
		request.queue_free()
