extends Node
## The only code that talks to the stores (architecture "Layers"). Autoload name: Iap.

signal finished(message: String)

const REMOVE_ADS := "remove_ads"
## Shown by the debug fake; a real store supplies the local price.
const PRICE_TEXT := "3.99 USD"
const PENDING_TEXT := "Payment pending. Ads go away once it completes."
## Added by the godot-iap plugin (decision 030).
const WRAPPER_PATH := ^"/root/GodotIapPlugin"

var backend: Variant
var store: SaveStore


func _ready() -> void:
	if store == null:
		store = Save.store
	if backend == null:
		var wrapper := get_node_or_null(WRAPPER_PATH)
		if StoreIapBackend.available(wrapper):
			var real := StoreIapBackend.new(wrapper, [REMOVE_ADS])
			real.granted = grant
			backend = real
			real.start()
			return
		var fake := FakeStoreBackend.new()
		# Without a store plugin, release builds report failure instead of granting for free.
		fake.succeed = OS.is_debug_build()
		backend = fake


## Whether the Purchases rows are shown: a real store, or the debug fake. A release build without
## a store plugin hides them rather than offer a purchase that always fails.
func is_available() -> bool:
	return available_for(backend, OS.is_debug_build())


static func available_for(p_backend: Variant, debug: bool) -> bool:
	return debug or not (p_backend is FakeStoreBackend)


## The local price for the Remove ads row; "" until the store has answered.
func price_text() -> String:
	if backend is FakeStoreBackend and backend.price(REMOVE_ADS) == "":
		return PRICE_TEXT
	return backend.price(REMOVE_ADS)


func buy_remove_ads() -> void:
	backend.purchase(REMOVE_ADS, _on_purchase_result)


func restore() -> void:
	backend.restore(_on_restore_result)


func _on_purchase_result(result: String) -> void:
	match result:
		"ok":
			grant(REMOVE_ADS)
			finished.emit("Ads removed")
		"pending":
			finished.emit(PENDING_TEXT)
		"cancelled":
			finished.emit("")
		_:
			finished.emit("Purchase failed")


func _on_restore_result(owned: Variant) -> void:
	if owned == null:
		finished.emit("Restore failed")
		return
	var found := (owned as Array).has(REMOVE_ADS)
	if found:
		grant(REMOVE_ADS)
	finished.emit("Purchases restored" if found else "Nothing to restore")


## Unlocks a bought product. Safe to repeat: stores replay purchases until they are finished.
func grant(id: String) -> void:
	if id == REMOVE_ADS and not store.ads_removed:
		store.set_ads_removed(true)
		Analytics.purchase(REMOVE_ADS)
