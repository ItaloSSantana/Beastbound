extends SceneTree
const Bootstrap = preload("res://scripts/auth/account_bootstrap_service.gd")
const Paths = preload("res://scripts/persistence/save_path_repository.gd")
class FakeAuth extends RefCounted:
	var response: Dictionary = {"ok": false, "code": "no_session"}
	func restore_session() -> Dictionary:
		return response.duplicate(true)
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		failures += 1
func _run() -> void:
	var bootstrap := Bootstrap.new()
	_check(bootstrap.prepare_account().get("code") == "auth_unavailable", "missing service blocked")
	var auth := FakeAuth.new()
	bootstrap.configure(auth)
	_check(bootstrap.prepare_account().get("code") == "no_session", "missing session blocked")
	auth.response = {"ok": true, "account": {"id": "../invalid"}}
	_check(bootstrap.prepare_account().get("code") == "invalid_account", "invalid identity blocked")
	_check(Paths.current_account_id().is_empty(), "failed selection leaves scope unchanged")
	# Successful pre-boot selection must be tested in a separate Godot process,
	# not after the normal gameplay autoloads are already active.
	print("Account bootstrap failures: ", failures)
	quit(1 if failures else 0)
