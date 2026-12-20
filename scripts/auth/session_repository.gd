extends RefCounted
## Local mock session persistence only. Not a production token store.
var storage_path := "user://auth/session.cfg"

func configure(path: String) -> void:
	storage_path = path

func save_account_id(account_id: String) -> bool:
	var absolute := ProjectSettings.globalize_path(storage_path)
	if DirAccess.make_dir_recursive_absolute(absolute.get_base_dir()) != OK:
		return false
	var cfg := ConfigFile.new()
	cfg.set_value("session", "account_id", account_id)
	cfg.set_value("session", "mock", true)
	if cfg.save(storage_path + ".tmp") != OK:
		return false
	var backup := absolute + ".bak"
	if FileAccess.file_exists(backup) and DirAccess.remove_absolute(backup) != OK:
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
	return true

func load_account_id() -> Dictionary:
	var absolute := ProjectSettings.globalize_path(storage_path)
	if not FileAccess.file_exists(absolute) and FileAccess.file_exists(absolute + ".bak"):
		if DirAccess.rename_absolute(absolute + ".bak", absolute) != OK:
			return {"ok": false, "code": "session_storage_error"}
	if not FileAccess.file_exists(storage_path):
		return {"ok": false, "code": "no_session"}
	var cfg := ConfigFile.new()
	if cfg.load(storage_path) != OK or cfg.get_value("session", "mock", false) != true:
		return {"ok": false, "code": "session_invalid"}
	return {"ok": true, "account_id": str(cfg.get_value("session", "account_id", ""))}

func clear() -> bool:
	var absolute := ProjectSettings.globalize_path(storage_path)
	for suffix in [".bak", ".tmp", ""]:
		if FileAccess.file_exists(absolute + suffix) and DirAccess.remove_absolute(absolute + suffix) != OK:
			return false
	return true
