extends SceneTree
const Storage = preload("res://scripts/auth/account_storage.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, description: String) -> void:
	print(("PASS " if condition else "FAIL ") + description)
	if not condition:
		failures += 1

func _write(path: String, value: int) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("fixture", "value", value)
	return cfg.save(path) == OK

func _read(path: String) -> int:
	var cfg := ConfigFile.new()
	return int(cfg.get_value("fixture", "value", -1)) if cfg.load(path) == OK else -1

func _cleanup(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for filename in dir.get_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path.path_join(filename)))
	for folder in dir.get_directories():
		_cleanup(path.path_join(folder))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _run() -> void:
	var folder := "user://auth_storage_tests/%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var storage := Storage.new()
	_check(storage.configure(folder), "isolated test root")
	var a := "a".repeat(48)
	var b := "b".repeat(48)
	_check(storage.account_directory("../escape").is_empty(), "unsafe account id rejected")
	_check(storage.domain_path(a, "../escape.cfg").is_empty(), "unsafe domain rejected")
	_check(storage.domain_paths(a).size() == Storage.DOMAINS.size() - 1, "all current save domains scoped")
	_check(storage.backup_directory(a) != storage.backup_directory(b), "backups scoped")
	_check(storage.journal_path(a) != storage.journal_path(b), "journals scoped")
	_check(_write(folder + "/economy.cfg", 123), "legacy economy fixture")
	_check(_write(folder + "/skill_loadouts.cfg", 42), "legacy skill fixture")
	var pending := FileAccess.open(folder + "/save_transaction.json", FileAccess.WRITE)
	if pending != null:
		pending.store_string("{}")
		pending.close()
	_check(storage.migrate_legacy(a).get("code") == "legacy_recovery_required", "pending transaction blocks migration")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder + "/save_transaction.json"))
	var migrated := storage.migrate_legacy(a)
	_check(migrated.get("ok", false) and migrated.get("copied") == 2, "legacy copied to explicit owner")
	_check(_read(storage.domain_path(a, "economy.cfg")) == 123, "economy preserved")
	_check(_read(storage.domain_path(a, "skill_loadouts.cfg")) == 42, "legacy skills preserved")
	_check(_read(folder + "/economy.cfg") == 123, "legacy original untouched")
	_check(storage.ensure_account(b), "second account directory created")
	_check(not FileAccess.file_exists(storage.domain_path(b, "economy.cfg")), "new account starts without legacy economy")
	_check(storage.migrate_legacy(b).get("code") == "legacy_already_claimed", "legacy cannot be claimed by second account")
	_check(_write(storage.domain_path(a, "economy.cfg"), 456), "first account writes")
	_check(_write(storage.domain_path(b, "economy.cfg"), 999), "second account writes")
	_check(_read(storage.domain_path(a, "economy.cfg")) == 456 and _read(storage.domain_path(b, "economy.cfg")) == 999, "accounts do not overwrite each other")
	_check(storage.migrate_legacy(a).get("code") == "already_migrated", "migration idempotent")
	_check(_read(storage.domain_path(a, "economy.cfg")) == 456, "retry does not overwrite newer progress")
	_cleanup(folder)
	print("Account storage failures: ", failures)
	quit(1 if failures > 0 else 0)
