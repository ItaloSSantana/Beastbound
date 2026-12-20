extends Node
## Run as a scene (not --script) so persistence follows normal gameplay.
const Paths = preload("res://scripts/persistence/save_path_repository.gd")
const Storage = preload("res://scripts/auth/account_storage.gd")
var failures := 0
func _check(value: bool, label: String) -> void:
	print(("PASS " if value else "FAIL ") + label)
	if not value:
		failures += 1
func _ready() -> void:
	call_deferred("_run")
func _run() -> void:
	var bootstrap := get_node("/root/AuthBootstrap")
	var token := ""
	var stage := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--auth-fixture="):
			token = argument.trim_prefix("--auth-fixture=")
		if argument.begins_with("--fixture-stage="):
			stage = argument.trim_prefix("--fixture-stage=")
	if token.is_empty() or not bool(bootstrap.get("enabled")) or not bool(bootstrap.get("login_available")):
		_check(false, "explicit scoped fixture required")
		get_tree().quit(1)
		return
	var service: RefCounted = bootstrap.get("auth")
	var storage := Storage.new()
	storage.configure("user://auth_runtime_fixtures/" + token + "/")
	var email := "a@example.invalid" if stage != "b" else "b@example.invalid"
	if stage in ["a", "b", "restore_a"]:
		var probe := ConfigFile.new()
		probe.set_value("fixture", "blocked", true)
		_check(not bool(get_node("/root/SaveManager").call("save_config_atomic", probe, "user://economy.cfg")), "pre-login write blocked")
	if stage == "a" or stage == "b":
		_check(Paths.current_account_id().is_empty(), "no namespace before login")
		_check(not bool(get_node("/root/SaveManager").get("_account_initialized")), "gameplay deferred")
		var registration: Dictionary = service.call("register_account", email, "fixture123", "Fixture")
		_check(registration.get("ok", false), "register fixture")
		if not registration.get("ok", false):
			get_tree().quit(1)
			return
		_check(bool(bootstrap.call("activate_authenticated_account", registration["account"])), "activate account")
	elif stage == "restore_a":
		_check(Paths.current_account_id().is_empty(), "no previous session")
		var login: Dictionary = service.call("login", email, "fixture123")
		_check(login.get("ok", false), "restore A credentials")
		if not login.get("ok", false):
			get_tree().quit(1)
			return
		_check(bool(bootstrap.call("activate_authenticated_account", login["account"])), "activate A again")
	elif stage == "session_a":
		_check(bool(bootstrap.call("is_account_prepared")), "persisted session restored at boot")
	else:
		_check(false, "unknown fixture stage")
		get_tree().quit(1)
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var account: Dictionary = service.call("current_account")
	var id := str(account.get("id", ""))
	_check(storage.valid_id(id) and id == Paths.current_account_id(), "authenticated scope matches")
	var path := Paths.resolve("user://economy.cfg")
	_check(path == storage.domain_path(id, "economy.cfg"), "economy scoped")
	var saver := get_node("/root/SaveManager")
	_check(bool(saver.get("_account_initialized")), "save manager initialized")
	var marker := ConfigFile.new()
	var marker_path := Paths.resolve("user://skill_loadouts.cfg")
	if stage in ["restore_a", "session_a"]:
		_check(marker.load(marker_path) == OK and marker.get_value("fixture", "owner", "") == "a", "A marker survived B")
	else:
		_check(not FileAccess.file_exists(marker_path), "new account has no other account marker")
		marker.set_value("fixture", "owner", stage)
		_check(bool(saver.call("save_config_atomic", marker, marker_path)), "write scoped marker")
	var other_id := "0".repeat(48) if id != "0".repeat(48) else "1".repeat(48)
	_check(not Paths.select_account_before_boot(other_id), "live namespace cannot switch")
	_check(not bool(saver.call("save_config_atomic", marker, storage.domain_path(other_id, "economy.cfg"))), "foreign write refused")
	_check(not bool(saver.call("save_config_atomic", marker, "user://economy.cfg")), "legacy write refused")
	if failures != 0:
		get_tree().quit(1)
		return
	if stage == "restore_a":
		# Preserve session for the next process to exercise automatic restoration.
		if not bool(get_node("/root/OfflineProgression").call("handle_shutdown")):
			get_tree().quit(1)
			return
		get_tree().quit()
		return
	# Cross-process fixture intentionally ends after a verified logout.
	# Keep this test-only process exit separate from the production UI.
	if not bool(get_node("/root/PlayerProfile").call("flush_profile")) or not bool(get_node("/root/OfflineProgression").call("handle_shutdown")) or not bool(saver.call("flush_backups")) or not bool(service.call("logout")):
		_check(false, "logout flush failed")
	get_tree().quit(1 if failures else 0)
