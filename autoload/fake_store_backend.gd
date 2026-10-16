class_name FakeStoreBackend
extends RefCounted
## Stands in for Google Play Billing and StoreKit. Debug builds succeed; see Iap for release.

var succeed := true
var owned: Array[String] = []


func purchase(id: String, done: Callable) -> void:
	print("iap: purchase %s (fake) %s" % [id, "ok" if succeed else "failed"])
	if succeed and not owned.has(id):
		owned.append(id)
	done.call_deferred(succeed)


func restore(done: Callable) -> void:
	print("iap: restore (fake) %s" % [owned])
	done.call_deferred(owned.duplicate())
