extends GdUnitTestSuite

const IapScript := preload("res://autoload/iap.gd")


func test_purchases_are_unavailable_without_a_store_in_release() -> void:
	var iap: Node = auto_free(IapScript.new())
	iap.store = SaveStore.new("user://test_iap_save.json", "user://none.cfg")
	add_child(iap)
	assert_bool(IapScript.available_for(iap.backend, false)).is_false()
	assert_bool(IapScript.available_for(iap.backend, true)).is_true()
