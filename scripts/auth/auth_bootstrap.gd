extends Node
## First autoload. Explicit development-only opt-in while isolation is validated.
## Normal launch and existing regression scripts retain legacy behavior.
const Provider = preload("res://scripts/auth/mock_auth_provider.gd")
const Service = preload("res://scripts/auth/auth_manager.gd")
const Bootstrap = preload("res://scripts/auth/account_bootstrap_service.gd")
const Paths = preload("res://scripts/persistence/save_path_repository.gd")
var auth: RefCounted
var result: Dictionary = {"ok": false, "code": "legacy_mode"}

func _enter_tree() -> void:
	if not OS.get_cmdline_user_args().has("--auth-scoped-dev"):
		return
	# Select a namespace before later autoloads can read or write saves.
	# If restoration fails, use a disposable namespace, never the legacy files.
	var provider := Provider.new()
	auth = Service.new()
	auth.call("initialize", provider)
	if provider.initialize():
		var bootstrap := Bootstrap.new()
		bootstrap.configure(auth)
		result = bootstrap.prepare_account(OS.get_cmdline_user_args().has("--claim-legacy-dev"))
	else:
		result = {"ok": false, "code": "provider_storage_error"}
	if not result.get("ok", false):
		var quarantine := Crypto.new().generate_random_bytes(24).hex_encode()
		if not Paths.select_account_before_boot(quarantine):
			OS.crash("Auth bootstrap could not establish an isolated save namespace")
		push_error("Auth bootstrap blocked: " + str(result.get("code", "")))
		get_tree().quit(2)
