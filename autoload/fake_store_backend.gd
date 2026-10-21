class_name FakeStoreBackend
extends RefCounted
## Stands in for Google Play Billing and StoreKit. Debug builds succeed; see Iap for release.

var succeed := true
## Overrides the purchase outcome when set: "ok", "pending", "cancelled" or "failed".
var answer := ""
var restore_fails := false
var owned: Array[String] = []
var prices := {}


func price(id: String) -> String:
	return prices.get(id, "")


func purchase(id: String, done: Callable) -> void:
	var result := answer if answer != "" else ("ok" if succeed else "failed")
	print("iap: purchase %s (fake) %s" % [id, result])
	if result == "ok" and not owned.has(id):
		owned.append(id)
	done.call_deferred(result)


func restore(done: Callable) -> void:
	print("iap: restore (fake) %s" % [owned])
	done.call_deferred(null if restore_fails else owned.duplicate())
