extends GdUnitTestSuite

const IapScript := preload("res://autoload/iap.gd")


func _iap(succeed: bool) -> Node:
	var store := SaveStore.new("user://test_iap_save.json", "user://none.cfg")
	store.reset()
	var iap: Node = auto_free(IapScript.new())
	var backend := FakeStoreBackend.new()
	backend.succeed = succeed
	iap.backend = backend
	iap.store = store
	add_child(iap)
	return iap


func test_purchase_removes_ads() -> void:
	var iap := _iap(true)
	var messages: Array[String] = []
	iap.finished.connect(func(m: String) -> void: messages.append(m))
	iap.buy_remove_ads()
	await await_millis(100)
	assert_bool(iap.store.ads_removed).is_true()
	assert_array(messages).contains_exactly(["Ads removed"])


func test_failed_purchase_keeps_ads() -> void:
	var iap := _iap(false)
	var messages: Array[String] = []
	iap.finished.connect(func(m: String) -> void: messages.append(m))
	iap.buy_remove_ads()
	await await_millis(100)
	assert_bool(iap.store.ads_removed).is_false()
	assert_array(messages).contains_exactly(["Purchase failed"])


func test_restore_finds_the_purchase() -> void:
	var iap := _iap(true)
	iap.backend.owned.append("remove_ads")
	iap.restore()
	await await_millis(100)
	assert_bool(iap.store.ads_removed).is_true()


func test_cancelled_purchase_shows_no_message() -> void:
	var iap := _iap(true)
	iap.backend.answer = "cancelled"
	var messages: Array[String] = []
	iap.finished.connect(func(m: String) -> void: messages.append(m))
	iap.buy_remove_ads()
	await await_millis(100)
	assert_bool(iap.store.ads_removed).is_false()
	assert_array(messages).contains_exactly([""])


func test_pending_purchase_says_so_and_keeps_ads() -> void:
	var iap := _iap(true)
	iap.backend.answer = "pending"
	var messages: Array[String] = []
	iap.finished.connect(func(m: String) -> void: messages.append(m))
	iap.buy_remove_ads()
	await await_millis(100)
	assert_bool(iap.store.ads_removed).is_false()
	assert_array(messages).contains_exactly([IapScript.PENDING_TEXT])


func test_a_purchase_the_store_delivers_later_removes_ads() -> void:
	var iap := _iap(true)
	iap.grant("remove_ads")
	assert_bool(iap.store.ads_removed).is_true()


func test_failed_restore_says_so() -> void:
	var iap := _iap(true)
	iap.backend.restore_fails = true
	var messages: Array[String] = []
	iap.finished.connect(func(m: String) -> void: messages.append(m))
	iap.restore()
	await await_millis(100)
	assert_array(messages).contains_exactly(["Restore failed"])


func test_price_comes_from_the_store_when_it_has_one() -> void:
	var iap := _iap(true)
	assert_str(iap.price_text()).is_equal(IapScript.PRICE_TEXT)
	iap.backend.prices["remove_ads"] = "€4.49"
	assert_str(iap.price_text()).is_equal("€4.49")
