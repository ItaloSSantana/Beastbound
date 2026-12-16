extends Node
## First autoload. Explicit development-only opt-in while isolation is validated.
## Normal launch and existing regression scripts retain legacy behavior.
const Provider = preload("res://scripts/auth/mock_auth_provider.gd")
const Service = preload("res://scripts/auth/auth_manager.gd")
const Bootstrap = preload("res://scripts/auth/account_bootstrap_service.gd")
const Paths = preload("res://scripts/persistence/save_path_repository.gd")
var auth: RefCounted
var enabled := false
var login_available := false
var result: Dictionary = {"ok": false, "code": "legacy_mode"}

func _enter_tree() -> void:
	if not OS.get_cmdline_user_args().has("--auth-scoped-dev"):
		return
	enabled = true
	# Select a namespace before later autoloads can read or write saves.
	# If restoration fails, use a disposable namespace, never the legacy files.
	var provider := Provider.new()
	auth = Service.new()
	auth.call("initialize", provider)
	if provider.initialize():
		login_available = true
		var bootstrap := Bootstrap.new()
		bootstrap.configure(auth)
		result = bootstrap.prepare_account(OS.get_cmdline_user_args().has("--claim-legacy-dev"))
	else:
		result = {"ok": false, "code": "provider_storage_error"}
	if not result.get("ok", false):
		var quarantine := Crypto.new().generate_random_bytes(24).hex_encode()
		if not Paths.select_account_before_boot(quarantine):
			OS.crash("Auth bootstrap could not establish an isolated save namespace")
		# A first login can run against quarantine, but never enter gameplay.
		# All other errors stay blocked until the next launch.
		login_available = login_available and str(result.get("code", "")) in ["no_session", "session_invalid"]

func can_enter(account: Dictionary) -> bool:
	return enabled and bool(result.get("ok", false)) and not account.is_empty() and str(account.get("id", "")) == Paths.current_account_id()

func active_account() -> Dictionary:
	return result.get("account", {}).duplicate(true) if result.get("ok", false) else {}

func logout_and_close() -> bool:
	if not enabled or not result.get("ok", false) or auth == null:
		return false
	var saver := get_node_or_null("/root/SaveManager")
	if saver == null:
		return false
	var offline := get_node_or_null("/root/OfflineProgression")
	if offline != null and offline.has_method("handle_shutdown"):
		offline.call("handle_shutdown")
	if not bool(saver.call("flush_backups")):
		return false
	if not bool(auth.call("logout")):
		return false
	get_tree().quit()
	return true
