extends RefCounted
## Intentionally not an autoload yet: account-specific gameplay saves must be
## selected before the existing gameplay managers initialize.
var _provider: RefCounted
var _session_path := "user://auth/session.cfg"
var _account: Dictionary = {}

func initialize(provider: RefCounted, session_path: String = "user://auth/session.cfg") -> void:
	_provider = provider
	_session_path = session_path
	_account.clear()

func current_account() -> Dictionary:
	return _account.duplicate(true)

func has_session() -> bool:
	return not _account.is_empty()

func _commit(result: Dictionary) -> Dictionary:
	if not result.get("ok", false):
		return result
	var account: Dictionary = result["account"]
	var absolute := ProjectSettings.globalize_path(_session_path)
	if DirAccess.make_dir_recursive_absolute(absolute.get_base_dir()) != OK:
		return {"ok": false, "code": "session_storage_error"}
	var cfg := ConfigFile.new()
	cfg.set_value("session", "account_id", account["id"])
	cfg.set_value("session", "mock", true)
	if cfg.save(_session_path + ".tmp") != OK:
		return {"ok": false, "code": "session_storage_error"}
	var backup := absolute + ".bak"
	if FileAccess.file_exists(backup) and DirAccess.remove_absolute(backup) != OK:
		return {"ok": false, "code": "session_storage_error"}
	var existed := FileAccess.file_exists(absolute)
	if existed and DirAccess.rename_absolute(absolute, backup) != OK:
		return {"ok": false, "code": "session_storage_error"}
	if DirAccess.rename_absolute(absolute + ".tmp", absolute) != OK:
		if existed:
			DirAccess.rename_absolute(backup, absolute)
		return {"ok": false, "code": "session_storage_error"}
	if existed:
		DirAccess.remove_absolute(backup)
	_account = account.duplicate(true)
	return result

func register_account(email: String, password: String, display_name: String) -> Dictionary:
	return _commit(_provider.call("register_account", email, password, display_name))

func login(email: String, password: String) -> Dictionary:
	return _commit(_provider.call("login", email, password))

func guest() -> Dictionary:
	return _commit(_provider.call("guest"))

func social(provider: String, subject: String) -> Dictionary:
	return _commit(_provider.call("social", provider, subject))

func link_guest(email: String, password: String, display_name: String) -> Dictionary:
	if not has_session():
		return {"ok": false, "code": "session_invalid"}
	return _commit(_provider.call("link_guest", str(_account["id"]), email, password, display_name))

func restore_session() -> Dictionary:
	_account.clear()
	var absolute := ProjectSettings.globalize_path(_session_path)
	if not FileAccess.file_exists(absolute) and FileAccess.file_exists(absolute + ".bak"):
		if DirAccess.rename_absolute(absolute + ".bak", absolute) != OK:
			return {"ok": false, "code": "session_storage_error"}
	if not FileAccess.file_exists(_session_path):
		return {"ok": false, "code": "no_session"}
	var cfg := ConfigFile.new()
	if cfg.load(_session_path) != OK or cfg.get_value("session", "mock", false) != true:
		return {"ok": false, "code": "session_invalid"}
	var result: Dictionary = _provider.call("restore", str(cfg.get_value("session", "account_id", "")))
	if result.get("ok", false):
		_account = result["account"].duplicate(true)
	return result

func logout() -> bool:
	var absolute := ProjectSettings.globalize_path(_session_path)
	for suffix in [".bak", ".tmp", ""]:
		if FileAccess.file_exists(absolute + suffix) and DirAccess.remove_absolute(absolute + suffix) != OK:
			return false
	_account.clear()
	return true
