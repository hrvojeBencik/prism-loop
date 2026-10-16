extends Node
## Shares one SaveStore between the level map and the game, and applies settings. Autoload name: Save.

var store := SaveStore.new()


func _ready() -> void:
	apply_settings.call_deferred()


func apply_settings() -> void:
	Haptics.enabled = store.settings["haptics"]
	Audio.enabled = store.settings["sound"]
	reschedule_reminder()


func reschedule_reminder() -> void:
	Notifications.cancel_all()
	var today := Clock.today()
	var date := ReminderRule.next_fire(today, Clock.hour_now(), store.streak.won_today(today), store.streak.count, store.settings["reminder"], store.streak.freezes)
	if date != "":
		Notifications.schedule(date, ReminderRule.HOUR, ReminderRule.text(store.streak.count))
