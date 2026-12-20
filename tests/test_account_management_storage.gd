extends SceneTree
const Provider = preload("res://scripts/auth/mock_auth_provider.gd")
const Deletions = preload("res://scripts/auth/account_deletion_repository.gd")
const Storage = preload("res://scripts/auth/account_storage.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	var root := "user://auth_tests/management_%d_%d/" % [OS.get_process_id(), Time.get_ticks_usec()]
	var provider := Provider.new()
	_check(provider.initialize(root + "auth/mock_accounts.cfg"), "isolated provider")
	var a := provider.register_account("a@example.invalid", "fixture123", "A")
	var b := provider.register_account("b@example.invalid", "fixture123", "B")
	var a_id := str(a.get("account", {}).get("id", ""))
	var b_id := str(b.get("account", {}).get("id", ""))
	var storage := Storage.new()
	storage.configure(root)
	_check(storage.ensure_account(a_id) and storage.ensure_account(b_id), "separate account directories")
	var path_a := storage.domain_path(a_id, "economy.cfg")
	var path_b := storage.domain_path(b_id, "economy.cfg")
	var config := ConfigFile.new()
	config.set_value("test", "owner", "a")
	_check(config.save(path_a) == OK and config.save(path_b) == OK, "write isolated saves")
	var deletions := Deletions.new()
	deletions.configure(root)
	_check(deletions.stage(a_id), "stage A")
	_check(deletions.recover(provider) and FileAccess.file_exists(path_a), "interrupted deletion restores A")
	_check(deletions.stage(a_id), "stage A again")
	_check(provider.delete_account(a_id, "fixture123").get("ok", false), "delete identity A")
	_check(deletions.recover(provider), "interrupted deletion completes")
	_check(not FileAccess.file_exists(path_a) and FileAccess.file_exists(path_b), "B save untouched")
	_check(not bool(provider.restore(a_id).get("ok", false)) and bool(provider.restore(b_id).get("ok", false)), "B identity untouched")
	# The isolated fixture remains available for diagnosis.
	print("Account storage failures: ", failures)
	quit(1 if failures else 0)
