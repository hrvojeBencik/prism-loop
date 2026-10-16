extends Node
## Local notifications. This backend only records and logs; M6 adds the native plugin.
## Autoload name: Notifications.

var last_scheduled := {}


func schedule(date: String, hour: int, text: String) -> void:
	last_scheduled = {"date": date, "hour": hour, "text": text}
	print("notification scheduled %s %02d:00 \"%s\"" % [date, hour, text])


func cancel_all() -> void:
	last_scheduled = {}
