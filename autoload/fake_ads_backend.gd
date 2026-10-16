class_name FakeAdsBackend
extends RefCounted
## Stands in for AdMob in the editor, tests and builds without the plugin. Logs every call.

var fail_rewarded := false
var calls: Array[String] = []


func show_interstitial(done: Callable) -> void:
	calls.append("interstitial")
	print("ads: interstitial (fake)")
	done.call_deferred()


func show_rewarded(done: Callable) -> void:
	calls.append("rewarded")
	print("ads: rewarded (fake) %s" % ("failed" if fail_rewarded else "watched"))
	done.call_deferred(not fail_rewarded)
