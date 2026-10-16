extends Node
## The only code that talks to the stores (architecture "Layers"). Autoload name: Iap.

signal finished(message: String)

const REMOVE_ADS := "remove_ads"
const PRICE_TEXT := "3.99 USD"

var backend: Variant
var store: SaveStore


func _ready() -> void:
	if store == null:
		store = Save.store
	if backend == null:
		var fake := FakeStoreBackend.new()
		# Without a store plugin, release builds report failure instead of granting for free.
		fake.succeed = OS.is_debug_build()
		backend = fake


func buy_remove_ads() -> void:
	backend.purchase(REMOVE_ADS, func(ok: bool) -> void:
		if ok:
			store.set_ads_removed(true)
			Analytics.purchase(REMOVE_ADS)
		finished.emit("Ads removed" if ok else "Purchase failed"))


func restore() -> void:
	backend.restore(func(owned: Array) -> void:
		var found := owned.has(REMOVE_ADS)
		if found:
			store.set_ads_removed(true)
		finished.emit("Purchases restored" if found else "Nothing to restore"))
