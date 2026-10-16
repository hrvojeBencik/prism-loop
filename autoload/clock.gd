extends Node
## Today's local date as "YYYY-MM-DD". `-- --today=YYYY-MM-DD` fixes it for testing. Autoload name: Clock.

var _fixed := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--today="):
			_fixed = arg.trim_prefix("--today=")


func today() -> String:
	if _fixed != "":
		return _fixed
	return Time.get_date_string_from_system()


func hour_now() -> int:
	return int(Time.get_datetime_dict_from_system()["hour"])
