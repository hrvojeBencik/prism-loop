extends GdUnitTestSuite
## StoreIapBackend against a stand-in for the godot-iap wrapper: the same method names, return
## shapes and signals as GodotIapWrapper 4.0, without a store.

const IapTypes := preload("res://addons/godot-iap/types.gd")


class FakeWrapper extends Node:
	signal purchase_updated(purchase: Dictionary)
	signal purchase_error(error: Dictionary)

	var connect_ok := true
	var owned: Array = []  # purchase dictionaries the store reports as held
	var available_ok := true
	var finished: Array = []  # product ids passed to finish_transaction_dict
	var requested: Array = []  # props dictionaries passed to request_purchase
	var restored := 0
	## What request_purchase makes the store answer: "purchased", "pending", "cancelled" or "error".
	var answer := "purchased"

	func init_connection(_config = null) -> bool:
		await get_tree().process_frame
		return connect_ok

	func fetch_products(request) -> Array:
		await get_tree().process_frame
		var product := {"id": request.skus[0], "displayPrice": "€4.49"}
		return [product]

	func request_purchase(props) -> Variant:
		requested.append(props.to_dict())
		await get_tree().process_frame
		var id: String = props.request.google.skus[0]
		match answer:
			"purchased":
				purchase_updated.emit({"productId": id, "purchaseState": "purchased"})
			"pending":
				purchase_updated.emit({"productId": id, "purchaseState": "pending"})
			"cancelled":
				purchase_error.emit({"code": "user-cancelled", "message": "cancelled"})
			_:
				purchase_error.emit({"code": "service-error", "message": "boom"})
		return null

	func finish_transaction_dict(purchase: Dictionary, _is_consumable: bool = false) -> Variant:
		finished.append(purchase["productId"])
		await get_tree().process_frame
		return null

	func restore_purchases() -> Variant:
		restored += 1
		await get_tree().process_frame
		return null

	func get_available_purchases_result(_options = null) -> Dictionary:
		await get_tree().process_frame
		if not available_ok:
			return {"success": false, "code": "service-error", "error": "offline"}
		return {"success": true, "purchases": owned.duplicate()}


var _granted: Array = []


func _backend(wrapper: FakeWrapper) -> StoreIapBackend:
	_granted.clear()
	add_child(wrapper)
	auto_free(wrapper)
	var backend := StoreIapBackend.new(wrapper, ["remove_ads"])
	backend.granted = func(id: String) -> void: _granted.append(id)
	return backend


func _purchase(backend: StoreIapBackend, id: String) -> Array:
	var results: Array = []
	backend.purchase(id, func(result: String) -> void: results.append(result))
	await await_millis(200)
	return results


func test_start_reads_the_local_price() -> void:
	var backend := _backend(FakeWrapper.new())
	await backend.start()
	assert_str(backend.price("remove_ads")).is_equal("€4.49")


func test_start_grants_and_finishes_a_purchase_the_store_already_holds() -> void:
	var wrapper := FakeWrapper.new()
	wrapper.owned = [{"productId": "remove_ads", "purchaseState": "purchased"}]
	var backend := _backend(wrapper)
	await backend.start()
	assert_array(_granted).contains_exactly(["remove_ads"])
	assert_array(wrapper.finished).contains_exactly(["remove_ads"])


func test_purchase_grants_finishes_and_reports_ok() -> void:
	var wrapper := FakeWrapper.new()
	var backend := _backend(wrapper)
	await backend.start()
	var results := await _purchase(backend, "remove_ads")
	assert_array(results).contains_exactly(["ok"])
	assert_array(_granted).contains_exactly(["remove_ads"])
	assert_array(wrapper.finished).contains_exactly(["remove_ads"])


func test_purchase_sends_the_id_to_both_stores() -> void:
	var wrapper := FakeWrapper.new()
	var backend := _backend(wrapper)
	await backend.start()
	await _purchase(backend, "remove_ads")
	var request: Dictionary = wrapper.requested[0]["requestPurchase"]
	assert_str(request["apple"]["sku"]).is_equal("remove_ads")
	assert_array(request["google"]["skus"]).contains_exactly(["remove_ads"])


func test_cancelled_purchase_grants_nothing() -> void:
	var wrapper := FakeWrapper.new()
	wrapper.answer = "cancelled"
	var backend := _backend(wrapper)
	await backend.start()
	var results := await _purchase(backend, "remove_ads")
	assert_array(results).contains_exactly(["cancelled"])
	assert_array(_granted).is_empty()


func test_store_error_reports_failed() -> void:
	var wrapper := FakeWrapper.new()
	wrapper.answer = "error"
	var backend := _backend(wrapper)
	await backend.start()
	assert_array(await _purchase(backend, "remove_ads")).contains_exactly(["failed"])


func test_pending_purchase_reports_pending_then_grants_when_it_completes() -> void:
	var wrapper := FakeWrapper.new()
	wrapper.answer = "pending"
	var backend := _backend(wrapper)
	await backend.start()
	var results := await _purchase(backend, "remove_ads")
	assert_array(results).contains_exactly(["pending"])
	assert_array(_granted).is_empty()
	assert_array(wrapper.finished).is_empty()
	# The bank approves later: the store sends the purchase on its own.
	wrapper.purchase_updated.emit({"productId": "remove_ads", "purchaseState": "purchased"})
	await await_millis(100)
	assert_array(_granted).contains_exactly(["remove_ads"])
	assert_array(results).contains_exactly(["pending"])


func test_purchase_without_a_store_connection_fails() -> void:
	var wrapper := FakeWrapper.new()
	wrapper.connect_ok = false
	var backend := _backend(wrapper)
	await backend.start()
	assert_array(await _purchase(backend, "remove_ads")).contains_exactly(["failed"])
	assert_array(wrapper.requested).is_empty()


func test_purchase_reconnects_when_the_first_connection_failed() -> void:
	var wrapper := FakeWrapper.new()
	wrapper.connect_ok = false
	var backend := _backend(wrapper)
	await backend.start()
	wrapper.connect_ok = true
	assert_array(await _purchase(backend, "remove_ads")).contains_exactly(["ok"])


func test_restore_lists_owned_ids_and_finishes_them() -> void:
	var wrapper := FakeWrapper.new()
	var backend := _backend(wrapper)
	await backend.start()
	wrapper.owned = [{"productId": "remove_ads", "purchaseState": "purchased"}, {"productId": "other", "purchaseState": "pending"}]
	var owned: Array = []
	backend.restore(func(ids: Variant) -> void: owned.append(ids))
	await await_millis(200)
	assert_int(wrapper.restored).is_equal(1)
	assert_array(owned[0]).contains_exactly(["remove_ads"])
	assert_array(wrapper.finished).contains_exactly(["remove_ads"])


func test_restore_reports_null_when_the_store_cannot_answer() -> void:
	var wrapper := FakeWrapper.new()
	var backend := _backend(wrapper)
	await backend.start()
	wrapper.available_ok = false
	var owned: Array = []
	backend.restore(func(ids: Variant) -> void: owned.append(ids))
	await await_millis(200)
	assert_array(owned).has_size(1)
	assert_that(owned[0]).is_null()


func test_typed_purchase_objects_are_read_like_dictionaries() -> void:
	var wrapper := FakeWrapper.new()
	var typed := IapTypes.PurchaseAndroid.from_dict({"id": "t1", "productId": "remove_ads", "purchaseState": "purchased", "platform": "android", "store": "google", "transactionDate": 1.0, "isAutoRenewing": false, "quantity": 1})
	wrapper.owned = [typed]
	var backend := _backend(wrapper)
	await backend.start()
	assert_array(_granted).contains_exactly(["remove_ads"])
