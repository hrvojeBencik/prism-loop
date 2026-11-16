class_name CrossPromo
extends RefCounted
## The developer's other games, read from a small JSON file on the website (decision 031).
## Pure: parsing, filtering and pacing only. The file can change without an app update, so every
## field is checked: a link may only point at the two stores and an icon only at the website.

const SELF_ID := "prism-loop"
const MAX_GAMES := 6
const MAX_NAME := 24
const MAX_TAGLINE := 40
const STORE_PREFIX := {"iOS": "https://apps.apple.com/", "Android": "https://play.google.com/store/apps/"}
const ICON_PREFIX := "https://hrvojebencik.github.io/"
## The win screen suggests another game at most once every this many wins, from this level on.
const EVERY_WINS := 5
const MIN_LEVEL := 10


## The games to show on `platform` (an OS.get_name() value): [{id, name, tagline, url, icon}].
## Desktop builds (the editor) take whichever store link an entry has.
static func parse(text: String, platform: String) -> Array[Dictionary]:
	var games: Array[Dictionary] = []
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return games
	var list: Variant = (json.data as Dictionary).get("games")
	if not list is Array:
		return games
	for entry: Variant in list as Array:
		if not entry is Dictionary:
			continue
		var game := _game(entry, platform)
		if not game.is_empty() and games.size() < MAX_GAMES:
			games.append(game)
	return games


static func _game(entry: Dictionary, platform: String) -> Dictionary:
	var id := str(entry.get("id", ""))
	var name := str(entry.get("name", "")).strip_edges()
	if id == SELF_ID or name == "" or not _is_slug(id):
		return {}
	var url := ""
	for store: String in ([platform] if STORE_PREFIX.has(platform) else STORE_PREFIX.keys()):
		var link := str(entry.get(store.to_lower(), ""))
		if link.begins_with(STORE_PREFIX[store]):
			url = link
			break
	if url == "":
		return {}
	var icon := str(entry.get("icon", ""))
	return {"id": id, "name": name.left(MAX_NAME), "tagline": str(entry.get("tagline", "")).strip_edges().left(MAX_TAGLINE),
		"url": url, "icon": icon if icon.begins_with(ICON_PREFIX) and icon.ends_with(".png") else ""}


## Ids become file names for cached icons, so only lowercase letters, digits and dashes pass.
static func _is_slug(id: String) -> bool:
	if id == "" or id.length() > 40:
		return false
	for c in id:
		if not (c >= "a" and c <= "z") and not (c >= "0" and c <= "9") and c != "-":
			return false
	return true


## Whether this win may carry a suggestion: `wins_since` counts wins since the last one shown.
static func due(level: int, wins_since: int, game_count: int) -> bool:
	return game_count > 0 and level >= MIN_LEVEL and wins_since >= EVERY_WINS


## Takes the games in turn, so each one gets shown.
static func pick(games: Array[Dictionary], shown_count: int) -> Dictionary:
	if games.is_empty():
		return {}
	return games[posmod(shown_count, games.size())]
