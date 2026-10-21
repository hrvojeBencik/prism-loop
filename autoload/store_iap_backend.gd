class_name StoreIapBackend
extends RefCounted
## Google Play Billing and StoreKit 2 through the godot-iap plugin (decision 030). Speaks to the
## plugin's GodotIapPlugin autoload. Every purchase the store reports as bought is granted and then
## finished; an unfinished one replays on the next start (StoreKit) or is refunded after 3 days
## (Play), so granting must be safe to repeat.

const IapTypes := preload("res://addons/godot-iap/types.gd")

## Called with a product id whenever the store reports it bought, including purchases that complete
## outside a purchase call (a pending payment approved later, a replay at launch, a restore).
var granted := Callable()

var _wrapper: Node
var _ids: Array[String] = []
var _connected := false
var _prices := {}
## The purchase call waiting for its outcome: id -> Callable(result: String).
var _waiting := {}


## True on a device build that carries the native plugin.
static func available(wrapper: Node) -> bool:
	return wrapper != null and not wrapper.is_stub_mode()


func _init(wrapper: Node, ids: Array) -> void:
	_wrapper = wrapper
	_ids.assign(ids)
	_wrapper.purchase_updated.connect(_on_purchase_updated)
	_wrapper.purchase_error.connect(_on_purchase_error)


## Connects, reads local prices and grants whatever the store already holds (a reinstall, a new
## phone, a purchase finished while the game was closed).
func start() -> void:
	if not await _ensure_connected():
		return
	var request := IapTypes.ProductRequest.new()
	request.skus.assign(_ids)
	request.type = IapTypes.ProductQueryType.IN_APP
	for product: Variant in await _wrapper.fetch_products(request):
		var data := _as_dict(product)
		if data.get("displayPrice", "") != "":
			_prices[data.get("id", "")] = data["displayPrice"]
	var held: Dictionary = await _wrapper.get_available_purchases_result()
	if held.get("success", false):
		for purchase: Variant in held.get("purchases", []):
			await _deliver(_as_dict(purchase))


## The store's local price text, such as "4,49 €", or "" before the store answered.
func price(id: String) -> String:
	return _prices.get(id, "")


## Calls done once with "ok", "pending", "cancelled" or "failed".
func purchase(id: String, done: Callable) -> void:
	if not await _ensure_connected():
		done.call("failed")
		return
	_waiting[id] = done
	var platforms := IapTypes.RequestPurchasePropsByPlatforms.new()
	platforms.apple = IapTypes.RequestPurchaseIosProps.new()
	platforms.apple.sku = id
	platforms.google = IapTypes.RequestPurchaseAndroidProps.new()
	platforms.google.skus.assign([id])
	await _wrapper.request_purchase(IapTypes.RequestPurchaseProps.in_app(platforms))


## Calls done with the owned product ids, or null when the store could not answer.
func restore(done: Callable) -> void:
	if not await _ensure_connected():
		done.call(null)
		return
	await _wrapper.restore_purchases()
	var held: Dictionary = await _wrapper.get_available_purchases_result()
	if not held.get("success", false):
		done.call(null)
		return
	var owned: Array[String] = []
	for purchase: Variant in held.get("purchases", []):
		var data := _as_dict(purchase)
		if await _deliver(data):
			owned.append(data["productId"])
	done.call(owned)


func _ensure_connected() -> bool:
	if not _connected:
		_connected = await _wrapper.init_connection()
	return _connected


func _on_purchase_updated(purchase: Dictionary) -> void:
	var id: String = purchase.get("productId", "")
	if purchase.get("purchaseState", "") == "pending":
		_answer(id, "pending")
		return
	if await _deliver(purchase):
		_answer(id, "ok")


func _on_purchase_error(error: Dictionary) -> void:
	var result := "cancelled" if error.get("code", "") == "user-cancelled" else "failed"
	var id: String = error.get("productId", "")
	if _waiting.has(id):
		_answer(id, result)
		return
	# Errors do not always name the product; with one purchase open it is that one.
	for waiting_id: String in _waiting.keys():
		_answer(waiting_id, result)


## Grants and finishes a bought purchase; returns whether it was one of ours and bought.
func _deliver(purchase: Dictionary) -> bool:
	var id: String = purchase.get("productId", "")
	if not _ids.has(id) or purchase.get("purchaseState", "") != "purchased":
		return false
	if granted.is_valid():
		granted.call(id)
	# Non-consumable: finishing acknowledges it (Play) or ends the transaction (StoreKit).
	await _wrapper.finish_transaction_dict(purchase, false)
	return true


func _answer(id: String, result: String) -> void:
	var done: Variant = _waiting.get(id)
	_waiting.erase(id)
	if done is Callable and (done as Callable).is_valid():
		(done as Callable).call(result)


static func _as_dict(value: Variant) -> Dictionary:
	if value is Dictionary:
		return value
	if value is Object and (value as Object).has_method("to_dict"):
		return (value as Object).call("to_dict")
	return {}
