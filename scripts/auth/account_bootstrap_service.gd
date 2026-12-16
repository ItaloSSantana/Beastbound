extends RefCounted
## Must run before gameplay autoloads initialize. No scene or UI dependencies.
const Paths = preload("res://scripts/persistence/save_path_repository.gd")
const Storage = preload("res://scripts/auth/account_storage.gd")

var _auth: RefCounted
var _storage := Storage.new()

func configure(auth: RefCounted) -> void:
	_auth = auth

func prepare_account(claim_legacy: bool = false) -> Dictionary:
	if _auth == null:
		return {"ok": false, "code": "auth_unavailable"}
	var restored: Dictionary = _auth.call("restore_session")
	if not restored.get("ok", false):
		return restored
	var account: Dictionary = restored.get("account", {})
	var id := str(account.get("id", ""))
	if not _storage.valid_id(id):
		return {"ok": false, "code": "invalid_account"}
	var active := Paths.current_account_id()
	if not active.is_empty():
		if active != id:
			return {"ok": false, "code": "restart_required"}
		return {"ok": true, "code": "already_selected", "account": account}
	# Explicit opt-in only. Never automatically assign an old device save.
	if claim_legacy:
		var migration := _storage.migrate_legacy(id)
		if not migration.get("ok", false):
			return migration
	if not Paths.select_account_before_boot(id):
		return {"ok": false, "code": "account_storage_error"}
	return {"ok": true, "code": "ready", "account": account}
