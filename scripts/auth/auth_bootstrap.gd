extends Node
## First autoload. Explicit development-only opt-in while isolation is validated.
## Normal launch and existing regression scripts retain legacy behavior.
const Provider = preload("res://scripts/auth/mock_auth_provider.gd")
const Service = preload("res://scripts/auth/auth_manager.gd")
const Bootstrap = preload("res://scripts/auth/account_bootstrap_service.gd")
const Paths = preload("res://scripts/persistence/save_path_repository.gd")
const Runtime = preload("res://scripts/auth/gameplay_runtime_service.gd")
var _runtime := Runtime.new()
var auth: RefCounted
var enabled := false
var login_available := false
var _fixture_root := ""
var _switching := false
var _runtime_installed := false
var _claim_legacy_pending := false
var result: Dictionary = {"ok": false, "code": "legacy_mode"}

func _enter_tree() -> void:
	if not OS.get_cmdline_user_args().has("--auth-scoped-dev"):
		return
	enabled = true
	_claim_legacy_pending = OS.get_cmdline_user_args().has("--claim-legacy-dev")
	if not OS.is_debug_build() or OS.get_cmdline_user_args().has("--talent-test"):
		result = {"ok": false, "code": "unsupported_auth_mode"}
		return
	# Select a namespace before later autoloads can read or write saves.
	# Without a valid session, gameplay initialization remains deferred.
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--auth-fixture="):
			var token := argument.trim_prefix("--auth-fixture=")
			var valid := not token.is_empty() and token.length() <= 64
			for character in token:
				if not "abcdefghijklmnopqrstuvwxyz0123456789_".contains(character):
					valid = false
			if not OS.is_debug_build() or not valid or OS.get_cmdline_user_args().has("--claim-legacy-dev") or OS.get_cmdline_user_args().has("--talent-test"):
				result = {"ok": false, "code": "invalid_fixture"}
				return
			_fixture_root = "user://auth_runtime_fixtures/" + token + "/"
			if not Paths.configure_fixture_root(_fixture_root):
				result = {"ok": false, "code": "invalid_fixture"}
				return
	var provider := Provider.new()
	auth = Service.new()
	var auth_root := "user://auth/" if _fixture_root.is_empty() else _fixture_root + "auth/"
	auth.call("initialize", provider, auth_root + "session.cfg")
	if provider.initialize(auth_root + "mock_accounts.cfg"):
		login_available = true
		var bootstrap := Bootstrap.new()
		bootstrap.configure(auth)
		result = bootstrap.prepare_account(_claim_legacy_pending)
	else:
		result = {"ok": false, "code": "provider_storage_error"}
	if result.get("ok", false):
		_claim_legacy_pending = false
	if not result.get("ok", false):
		login_available = login_available and str(result.get("code", "")) in ["no_session", "session_invalid"]

func _ready() -> void:
	if enabled:
		call_deferred("_install_account_runtime")

func _install_account_runtime() -> void:
	if _runtime_installed:
		return
	var root := get_tree().root
	var scripts := _runtime.capture_scripts(root)
	if scripts.is_empty() or not _runtime.park_engine_autoloads(root) or not _runtime.recreate_dormant(root, scripts) or not _runtime.owns_runtime(root):
		login_available = false
		result = {"ok": false, "code": "runtime_install_failed"}
		push_error("Account runtime installation failed; refusing to enter gameplay.")
		get_tree().quit(2)
		return
	_runtime_installed = true
	_rebind_application_services()
	if bool(result.get("ok", false)):
		if not _runtime.initialize(root):
			login_available = false
			result = {"ok": false, "code": "runtime_initialize_failed"}
			get_tree().quit(2)

func is_account_prepared() -> bool:
	return enabled and _runtime_installed and bool(result.get("ok", false))

func activate_authenticated_account(account: Dictionary) -> bool:
	if not enabled or not _runtime_installed or not login_available or auth == null or account.is_empty():
		return false
	if is_account_prepared():
		return can_enter(account)
	if not _runtime.owns_runtime(get_tree().root):
		result = {"ok": false, "code": "manager_unavailable"}
		login_available = false
		return false
	var bootstrap := Bootstrap.new()
	bootstrap.configure(auth)
	var prepared := bootstrap.prepare_account(_claim_legacy_pending)
	if not prepared.get("ok", false):
		result = prepared
		return false
	if str(prepared.get("account", {}).get("id", "")) != str(account.get("id", "")):
		result = {"ok": false, "code": "account_mismatch"}
		login_available = false
		return false
	result = prepared
	_claim_legacy_pending = false
	return _runtime.initialize(get_tree().root)

func can_enter(account: Dictionary) -> bool:
	return is_account_prepared() and not account.is_empty() and str(account.get("id", "")) == Paths.current_account_id()

func active_account() -> Dictionary:
	return result.get("account", {}).duplicate(true) if is_account_prepared() else {}

func request_logout_to_login() -> bool:
	if not enabled or _switching or not is_account_prepared() or auth == null:
		return false
	var login_scene := load("res://scenes/auth/login_screen.tscn") as PackedScene
	var scripts := _runtime.capture_scripts(get_tree().root)
	if login_scene == null or scripts.is_empty() or not _runtime.owns_runtime(get_tree().root):
		return false
	if not _runtime.flush(get_tree().root):
		return false
	if not bool(auth.call("logout")):
		return false
	_switching = true
	login_available = false
	call_deferred("_finish_live_logout", login_scene, scripts)
	return true

func _finish_live_logout(login_scene: PackedScene, scripts: Dictionary) -> void:
	var tree := get_tree()
	var old_id := Paths.current_account_id()
	_trace_switch("begin teardown")
	# This runs outside the button signal stack. Remove the gameplay scene
	# while its dependencies and namespace still exist.
	var old_scene := tree.current_scene
	if is_instance_valid(old_scene):
		tree.current_scene = null
		old_scene.free()
	_trace_switch("gameplay scene removed")
	result = {"ok": false, "code": "switching"}
	if not _runtime.destroy(tree.root) or not Paths.release_after_runtime_destroyed(tree.root, old_id):
		push_error("Account teardown failed; refusing to reuse the namespace.")
		tree.quit(2)
		return
	_trace_switch("old managers removed; namespace released")
	if not _runtime.recreate_dormant(tree.root, scripts):
		push_error("Account runtime recreation failed.")
		tree.quit(2)
		return
	_rebind_application_services()
	_trace_switch("dormant managers recreated")
	result = {"ok": false, "code": "no_session"}
	login_available = true
	_switching = false
	if tree.change_scene_to_packed(login_scene) != OK:
		tree.quit(2)

func _trace_switch(message: String) -> void:
	if not _fixture_root.is_empty():
		print("TRACE auth: ", message)

func _rebind_application_services() -> void:
	var services := get_node_or_null("/root/AppServices")
	if services != null and services.has_method("bind_tree"):
		services.call("bind_tree", get_tree().root)
