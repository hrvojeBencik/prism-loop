class_name ResultFormat
extends RefCounted
## Text for the result screens.


static func time(seconds: float) -> String:
	var total := roundi(seconds)
	return "%d:%02d" % [floori(total / 60.0), total % 60]


static func closest_call(free: int) -> String:
	return "%d free" % free


static func combo(best: int) -> String:
	return "×%d" % best


static func progress(sorted: int, total: int) -> String:
	return "%d of %d sorted" % [sorted, total]


static func lose_title(sorted: int, total: int) -> String:
	return "So close" if sorted * 4 >= total * 3 else "Belt full"


static func sorts_left(count: int) -> String:
	return "1 sort from clear" if count == 1 else "%d sorts from clear" % count
