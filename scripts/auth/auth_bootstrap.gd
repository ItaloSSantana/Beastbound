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
var _fixture_root := ""
var result: Dictionary = {"ok": false, "code": "legacy_mode"}

func _enter_tree() -> void:
	if not OS.get_cmdline_user_args().has("--auth-scoped-dev"):
		return
	enabled = true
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
	if not prepared.get("ok", false):
		result = prepared
		return false
	if str(prepared.get("account", {}).get("id", "")) != str(account.get("id", "")):
		result = {"ok": false, "code": "account_mismatch"}
		login_available = false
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
	if not is_account_prepared() or auth == null:
		return false
	var saver := get_node_or_null("/root/SaveManager")
	var offline := get_node_or_null("/root/OfflineProgression")
	var profile := get_node_or_null("/root/PlayerProfile")
	if saver == null or offline == null or profile == null:
		return false
	if not bool(profile.call("flush_profile")):
		return false
	if not bool(offline.call("handle_shutdown")):
		return false
	if not bool(saver.call("flush_backups")):
		return false
	if not bool(auth.call("logout")):
		return false
	# Keep the namespace immutable until process exit; never reuse live managers.
	get_tree().quit()
	return true
