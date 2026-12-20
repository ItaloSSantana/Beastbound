extends "res://scripts/auth/auth_provider.gd"
## DEVELOPMENT ONLY: local fixture identities; no real credentials or OAuth.
## Salted iterated SHA-256 is a mock verifier, not a production password KDF.
var storage_path := "user://auth/mock_accounts.cfg"
var simulate_unavailable := false
var _accounts: Dictionary = {}
var _healthy := true

func initialize(path: String = "user://auth/mock_accounts.cfg") -> bool:
	storage_path = path
	_accounts.clear()
	var cfg := ConfigFile.new()
	var absolute := ProjectSettings.globalize_path(storage_path)
	if not FileAccess.file_exists(storage_path) and FileAccess.file_exists(absolute + ".bak"):
		if DirAccess.rename_absolute(absolute + ".bak", absolute) != OK:
			_healthy = false
			return false
	if not FileAccess.file_exists(storage_path):
		_healthy = true
		return true
	if cfg.load(storage_path) != OK:
		_healthy = false
		return false
	var data: Variant = cfg.get_value("mock", "accounts", null)
	if not data is Dictionary:
		_healthy = false
		return false
	for id in data:
		if not data[id] is Dictionary or str(data[id].get("id", "")) != str(id):
			_healthy = false
			return false
	_accounts = data.duplicate(true)
	_healthy = true
	return true

func _fail(code: String) -> Dictionary:
	return {"ok": false, "code": code}

func _available() -> bool:
	return _healthy and not simulate_unavailable

func _email(value: String) -> String:
	return value.strip_edges().to_lower()

func _valid_email(value: String) -> bool:
	var regex := RegEx.new()
	regex.compile("^[^@\\s]+@[^@\\s.]+(?:\\.[^@\\s.]+)+$")
	return value.length() <= 254 and regex.search(value) != null

func _valid_password(value: String) -> bool:
	return value.length() >= 8 and value.length() <= 256

func _valid_name(value: String) -> bool:
	return not value.strip_edges().is_empty() and value.strip_edges().length() <= 40

func _find_email(email: String) -> String:
	for id in _accounts:
		if str(_accounts[id].get("email", "")) == email and not email.is_empty():
			return str(id)
	return ""

func _random_id() -> String:
	return Crypto.new().generate_random_bytes(24).hex_encode()

func _verifier(password: String, salt: String) -> String:
	var digest := salt + ":" + password
	for i in range(4096):
		digest = (salt + ":" + digest).sha256_text()
	return digest

func _public_account(account: Dictionary) -> Dictionary:
	return {"id": account["id"], "display_name": account["display_name"], "email": account.get("email", ""), "kind": account["kind"], "provider": account.get("provider", ""), "mock": true}

func _success(account: Dictionary) -> Dictionary:
	return {"ok": true, "code": "ok", "account": _public_account(account)}

func _save(candidate: Dictionary) -> bool:
	var absolute := ProjectSettings.globalize_path(storage_path)
	if DirAccess.make_dir_recursive_absolute(absolute.get_base_dir()) != OK:
		return false
	var cfg := ConfigFile.new()
	cfg.set_value("mock", "accounts", candidate)
	if cfg.save(storage_path + ".tmp") != OK:
		return false
	var backup := absolute + ".bak"
	if FileAccess.file_exists(backup):
		if DirAccess.remove_absolute(backup) != OK:
			return false
	var existed := FileAccess.file_exists(absolute)
	if existed and DirAccess.rename_absolute(absolute, backup) != OK:
		return false
	if DirAccess.rename_absolute(absolute + ".tmp", absolute) != OK:
		if existed:
			DirAccess.rename_absolute(backup, absolute)
		return false
	if existed:
		DirAccess.remove_absolute(backup)
	_accounts = candidate
	return true

func _store(account: Dictionary) -> Dictionary:
	var candidate := _accounts.duplicate(true)
	candidate[account["id"]] = account
	if not _save(candidate):
		return _fail("storage_error")
	return _success(account)

func register_account(email: String, password: String, display_name: String) -> Dictionary:
	if not _available():
		return _fail("unavailable")
	email = _email(email)
	if not _valid_email(email) or not _valid_password(password) or not _valid_name(display_name):
		return _fail("invalid_fields")
	if not _find_email(email).is_empty():
		return _fail("email_exists")
	var salt := _random_id()
	return _store({"id": _random_id(), "kind": "registered", "provider": "email", "email": email, "display_name": display_name.strip_edges(), "salt": salt, "verifier": _verifier(password, salt)})

func login(email: String, password: String) -> Dictionary:
	if not _available():
		return _fail("unavailable")
	var id := _find_email(_email(email))
	if id.is_empty() or not _valid_password(password):
		return _fail("invalid_credentials")
	var account: Dictionary = _accounts[id]
	if str(account.get("verifier", "")) != _verifier(password, str(account.get("salt", ""))):
		return _fail("invalid_credentials")
	return _success(account)

func guest() -> Dictionary:
	if not _available():
		return _fail("unavailable")
	return _store({"id": _random_id(), "kind": "guest", "provider": "guest", "display_name": "Visitante", "email": ""})

func social(provider: String, subject: String) -> Dictionary:
	if not _available():
		return _fail("unavailable")
	if provider not in ["google", "facebook"] or subject.strip_edges().is_empty() or subject.length() > 128:
		return _fail("invalid_provider")
	for id in _accounts:
		var account: Dictionary = _accounts[id]
		if account.get("provider") == provider and account.get("subject") == subject:
			return _success(account)
	return _store({"id": _random_id(), "kind": "social", "provider": provider, "subject": subject, "display_name": "Teste " + provider.capitalize(), "email": ""})

func restore(account_id: String) -> Dictionary:
	if not _available():
		return _fail("unavailable")
	if not _accounts.has(account_id):
		return _fail("session_invalid")
	return _success(_accounts[account_id])

func link_guest(account_id: String, email: String, password: String, display_name: String) -> Dictionary:
	if not _available():
		return _fail("unavailable")
	if not _accounts.has(account_id) or _accounts[account_id].get("kind") != "guest":
		return _fail("not_guest")
	email = _email(email)
	if not _valid_email(email) or not _valid_password(password) or not _valid_name(display_name):
		return _fail("invalid_fields")
	if not _find_email(email).is_empty():
		return _fail("email_exists")
	var salt := _random_id()
	return _store({"id": account_id, "kind": "registered", "provider": "email", "email": email, "display_name": display_name.strip_edges(), "salt": salt, "verifier": _verifier(password, salt)})

func request_password_recovery(email: String) -> Dictionary:
	if not _available():
		return _fail("unavailable")
	if not _valid_email(_email(email)):
		return _fail("invalid_fields")
	# Simulate acceptance only. No email delivery, account disclosure, or
	# password mutation without a verified recovery channel.
	return {"ok": true, "code": "recovery_simulated"}

func change_password(account_id: String, old: String, new_password: String) -> Dictionary:
	if not _available():
		return _fail("unavailable")
	if not _accounts.has(account_id) or _accounts[account_id].get("kind") != "registered":
		return _fail("not_registered")
	if not _valid_password(new_password):
		return _fail("invalid_fields")
	var account: Dictionary = _accounts[account_id].duplicate(true)
	if str(account.get("verifier", "")) != _verifier(old, str(account.get("salt", ""))):
		return _fail("invalid_credentials")
	var salt := _random_id()
	account["salt"] = salt
	account["verifier"] = _verifier(new_password, salt)
	return _store(account)

func delete_account(account_id: String, password: String) -> Dictionary:
	if not _available():
		return _fail("unavailable")
	if not _accounts.has(account_id):
		return _fail("session_invalid")
	var account: Dictionary = _accounts[account_id]
	if account.get("kind") == "registered" and str(account.get("verifier", "")) != _verifier(password, str(account.get("salt", ""))):
		return _fail("invalid_credentials")
	var candidate := _accounts.duplicate(true)
	candidate.erase(account_id)
	if not _save(candidate):
		return _fail("storage_error")
	return {"ok": true, "code": "deleted"}
