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
		login_available = login_available and str(result.get("code", "")) in ["no_session", "session_invalid"]

func is_account_prepared() -> bool:
	return enabled and bool(result.get("ok", false))

func activate_authenticated_account(account: Dictionary) -> bool:
	if not enabled or not login_available or auth == null or account.is_empty():
		return false
	if is_account_prepared():
		return can_enter(account)
	var managers := ["SaveManager", "HeroRoster", "RewardManager", "MapProgression", "BondManager", "GameManager", "OfflineProgression", "PlayerProfile", "SettingsManager", "TutorialManager", "BestiaryManager", "BattleHistoryManager", "PermanentProgressManager", "CollectionManager", "BuildPresets", "Stage6EventBridge"]
	for manager_name in managers:
		var manager := get_node_or_null("/root/" + manager_name)
		if manager == null or not manager.has_method("initialize_account_runtime"):
			result = {"ok": false, "code": "manager_unavailable"}
			login_available = false
			return false
	var bootstrap := Bootstrap.new()
	bootstrap.configure(auth)
	var prepared := bootstrap.prepare_account(OS.get_cmdline_user_args().has("--claim-legacy-dev"))
	if not prepared.get("ok", false) or str(prepared.get("account", {}).get("id", "")) != str(account.get("id", "")):
		result = prepared
		return false
	result = prepared
	for manager_name in managers:
		get_node("/root/" + manager_name).call("initialize_account_runtime")
	return true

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
