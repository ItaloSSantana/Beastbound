extends RefCounted
## Session service owned by AuthBootstrap; no scene or UI dependencies.
var _provider: RefCounted
const SessionRepository = preload("res://scripts/auth/session_repository.gd")
var _sessions := SessionRepository.new()
var _account: Dictionary = {}

func initialize(provider: RefCounted, session_path: String = "user://auth/session.cfg") -> void:
	_provider = provider
	_sessions.configure(session_path)
	_account.clear()

func current_account() -> Dictionary:
	return _account.duplicate(true)

func has_session() -> bool:
	return not _account.is_empty()

func _commit(result: Dictionary) -> Dictionary:
	if not result.get("ok", false):
		return result
	var account: Dictionary = result["account"]
	if not _sessions.save_account_id(str(account["id"])):
		return {"ok": false, "code": "session_storage_error"}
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
	var result: Dictionary = _provider.call("link_guest", str(_account["id"]), email, password, display_name)
	# Linking keeps the same ID and existing session file.
	if result.get("ok", false):
		_account = result["account"].duplicate(true)
	return result

func restore_session() -> Dictionary:
	_account.clear()
	var stored := _sessions.load_account_id()
	if not stored.get("ok", false):
		return stored
	var result: Dictionary = _provider.call("restore", str(stored.get("account_id", "")))
	if result.get("ok", false):
		_account = result["account"].duplicate(true)
	return result

func logout() -> bool:
	if not _sessions.clear():
		return false
	_account.clear()
	return true

func request_password_recovery(email: String) -> Dictionary:
	return _provider.call("request_password_recovery", email)

func change_password(old_password: String, new_password: String) -> Dictionary:
	if not has_session():
		return {"ok": false, "code": "session_invalid"}
	return _provider.call("change_password", str(_account["id"]), old_password, new_password)

func delete_current(password: String) -> Dictionary:
	if not has_session():
		return {"ok": false, "code": "session_invalid"}
	var id := str(_account["id"])
	# Clear the session first; restore it if the provider refuses deletion.
	if not _sessions.clear():
		return {"ok": false, "code": "session_storage_error"}
	var result: Dictionary = _provider.call("delete_account", id, password)
	if not result.get("ok", false):
		if not _sessions.save_account_id(id):
			return {"ok": false, "code": "session_restore_failed"}
		return result
	_account.clear()
	return result
