extends Node
## Analytics events (architecture "External services"). Autoload name: Analytics.


func ad_event(kind: StringName, placement: StringName) -> void:
	print("analytics: ad %s %s" % [kind, placement])


func purchase(id: String) -> void:
	print("analytics: purchase %s" % id)
