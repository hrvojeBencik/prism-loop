class_name DebugArgs
extends RefCounted
## Command-line options for desktop checks (--level, --autoplay, --today, --screenshot, ...).
## Release builds ignore them: Android passes intent extras as arguments, so any app could
## otherwise reset progress, unlock levels or fake the date.


static func get_args() -> PackedStringArray:
	return filter(OS.get_cmdline_user_args(), OS.is_debug_build())


static func filter(args: PackedStringArray, debug: bool) -> PackedStringArray:
	return args if debug else PackedStringArray()
