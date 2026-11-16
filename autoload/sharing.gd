extends Node
## Opens the system share sheet with the win picture or a link to the game (decision 031).
## Autoload name: Sharing.

const PLUGIN := "SharePlugin"
const IMAGE_NAME := "prism-loop-win.png"
const TITLE := "Prism Loop"
const APP_TEXT := "Prism Loop: turn the prism, sort the light. Free on iPhone and Android."

## The share plugin singleton, or null on desktop. Tests inject a stand-in with a share() method.
var plugin: Object
## What was last handed to the share sheet, for the debug fallback and tests.
var last_shared := {}


func _ready() -> void:
	if plugin == null and Engine.has_singleton(PLUGIN):
		plugin = Engine.get_singleton(PLUGIN)


## Whether share buttons are shown: a real share sheet, or a debug build (which only logs).
func is_available() -> bool:
	return plugin != null or OS.is_debug_build()


static func win_text(level: int, stars: int) -> String:
	var what := "today's daily challenge" if level == 0 else "level %d" % level
	var earned := "3 stars" if stars == 3 else ("1 star" if stars == 1 else "%d stars" % stars)
	return "I cleared %s of Prism Loop with %s. Can you?" % [what, earned]


## Shares the win picture with a line of text and the link to the game.
func share_win(image: Image, level: int, stars: int) -> void:
	var path := OS.get_user_data_dir().path_join(IMAGE_NAME)
	if image == null or image.is_empty() or image.save_png(path) != OK:
		_share({"title": TITLE, "subject": TITLE, "content": _with_link(win_text(level, stars)), "mime_type": "text/plain"})
	else:
		_share({"title": TITLE, "subject": TITLE, "content": _with_link(win_text(level, stars)), "mime_type": "image/*", "file_path": path})
	Analytics.share(&"win")


## The "Share Prism Loop" row in Settings.
func share_app() -> void:
	_share({"title": TITLE, "subject": TITLE, "content": _with_link(APP_TEXT), "mime_type": "text/plain"})
	Analytics.share(&"app")


static func _with_link(text: String) -> String:
	return "%s\n%s" % [text, StoreLinks.SHARE_URL]


func _share(data: Dictionary) -> void:
	last_shared = data
	if plugin != null:
		plugin.share(data)
	else:
		print("share: %s" % JSON.stringify(data))
