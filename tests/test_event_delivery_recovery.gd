extends SceneTree

const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	await process_frame
	# The queue is account-scoped. Never reuse the default player's queue.
	var fixture := Crypto.new().generate_random_bytes(16).hex_encode()
	if not SavePaths.configure_fixture_root("user://auth_runtime_fixtures/queue_" + fixture + "/") or not SavePaths.select_account_before_boot(Crypto.new().generate_random_bytes(24).hex_encode()):
		_check(false, "isolated account")
		quit(1)
		return
	var bridge = load("res://scripts/progression/stage6_event_bridge.gd").new()
	root.add_child(bridge)
	bridge.call("_queue_delivery", "PermanentProgressManager", "record_event", ["quality_test_event", {"phases_won": 1}], "quality_test")
	_check(not bool(bridge.get("_delivery_dirty")), "queue saved")
	bridge.queue_free()
	await process_frame
	var restored = load("res://scripts/progression/stage6_event_bridge.gd").new()
	root.add_child(restored)
	_check(restored.get("_pending_deliveries").size() == 1, "queue restored")
	restored.call("_retry_pending_deliveries")
	_check(restored.get("_pending_deliveries").is_empty(), "delivery acknowledged")
	restored.queue_free()
	await process_frame
	var again = load("res://scripts/progression/stage6_event_bridge.gd").new()
	root.add_child(again)
	_check(again.get("_pending_deliveries").is_empty(), "ack persisted")
	again.queue_free()
	quit(1 if failures else 0)
