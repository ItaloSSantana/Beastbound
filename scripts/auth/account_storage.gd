extends RefCounted
## Explicit account namespace. No global path changes until bootstrap is integrated.
## Single-process migration; originals are never moved or deleted.
const DOMAINS := [
	"economy.cfg", "hero_roster.cfg", "map_progression.cfg", "beastbond.cfg",
	"auto_loot_rules.cfg", "offline_progression.cfg", "player_profile.cfg",
	"player_settings.cfg", "tutorial_state.cfg", "bestiary_state.cfg",
	"battle_history.cfg", "permanent_progress.cfg", "collection_state.cfg",
	"build_presets.cfg", "skill_loadouts.cfg", "event_delivery.cfg"
]
const CLAIM := "legacy_migration_claim.cfg"
const MANIFEST := "legacy_migration.cfg"
var _root := "user://"

func configure(root_path: String = "user://") -> bool:
	if not root_path.begins_with("user://") or root_path.contains("..") or root_path.substr(7).contains(":") or root_path.contains("\\"):
		return false
	_root = root_path if root_path.ends_with("/") else root_path + "/"
	return true

func valid_id(account_id: String) -> bool:
	if account_id.length() != 48:
		return false
	for character in account_id:
		if not "0123456789abcdef".contains(character):
			return false
	return true

func account_directory(account_id: String) -> String:
	return _root + "accounts/" + account_id if valid_id(account_id) else ""

func domain_path(account_id: String, filename: String) -> String:
	var directory := account_directory(account_id)
	return directory + "/" + filename if not directory.is_empty() and DOMAINS.has(filename) else ""

func backup_directory(account_id: String) -> String:
	var directory := account_directory(account_id)
	return directory + "/save_backups" if not directory.is_empty() else ""

func journal_path(account_id: String) -> String:
	var directory := account_directory(account_id)
	return directory + "/save_transaction.json" if not directory.is_empty() else ""

func domain_paths(account_id: String) -> PackedStringArray:
	var paths := PackedStringArray()
	if not valid_id(account_id):
		return paths
	for filename in DOMAINS:
		if filename != "skill_loadouts.cfg":
			paths.append(domain_path(account_id, filename))
	return paths

func ensure_account(account_id: String) -> bool:
	var directory := account_directory(account_id)
	return not directory.is_empty() and DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory)) == OK

func _fail(code: String) -> Dictionary:
	return {"ok": false, "code": code}

func _absolute(path: String) -> String:
	return ProjectSettings.globalize_path(path)

func _has_legacy_pending_writes() -> bool:
	if FileAccess.file_exists(_root + "save_transaction.json"):
		return true
	for filename in DOMAINS:
		for suffix in [".write_tmp", ".replace_backup"]:
			if FileAccess.file_exists(_root + filename + suffix):
				return true
	return false

func _read_claim() -> Dictionary:
	var path := _root + CLAIM
	if not FileAccess.file_exists(path):
		return {"ok": true, "owner": ""}
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return _fail("claim_unreadable")
	var owner := str(cfg.get_value("migration", "owner", ""))
	if not valid_id(owner):
		return _fail("claim_invalid")
	return {"ok": true, "owner": owner}

func _reserve_claim(account_id: String) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("migration", "owner", account_id)
	var path := _root + CLAIM
	if FileAccess.file_exists(path):
		return false
	if cfg.save(path + ".tmp") != OK:
		return false
	return DirAccess.rename_absolute(_absolute(path + ".tmp"), _absolute(path)) == OK

func _remove_stage(stage: String) -> void:
	for filename in DOMAINS:
		if FileAccess.file_exists(stage + "/" + filename):
			DirAccess.remove_absolute(_absolute(stage + "/" + filename))
	if FileAccess.file_exists(stage + "/" + MANIFEST):
		DirAccess.remove_absolute(_absolute(stage + "/" + MANIFEST))
	DirAccess.remove_absolute(_absolute(stage))

func _existing_migration(target: String, account_id: String) -> Dictionary:
	var cfg := ConfigFile.new()
	if not FileAccess.file_exists(target + "/" + MANIFEST):
		return _fail("target_exists")
	if cfg.load(target + "/" + MANIFEST) != OK or cfg.get_value("migration", "owner", "") != account_id:
		return _fail("target_exists")
	# Account files may legitimately change after migration. Never recopy them.
	return {"ok": true, "code": "already_migrated", "copied": 0}

func migrate_legacy(account_id: String) -> Dictionary:
	if not valid_id(account_id):
		return _fail("invalid_account")
	var claim := _read_claim()
	if not claim.get("ok", false):
		return claim
	var owner := str(claim.get("owner", ""))
	if not owner.is_empty() and owner != account_id:
		return _fail("legacy_already_claimed")
	var target := account_directory(account_id)
	if DirAccess.dir_exists_absolute(_absolute(target)):
		return _existing_migration(target, account_id) if owner == account_id else _fail("target_exists")
	if _has_legacy_pending_writes():
		return _fail("legacy_recovery_required")
	var checksums := {}
	for filename in DOMAINS:
		var path: String = _root + str(filename)
		if not FileAccess.file_exists(path):
			continue
		var cfg := ConfigFile.new()
		if cfg.load(path) != OK:
			return _fail("legacy_invalid")
		var checksum := FileAccess.get_sha256(path)
		if checksum.is_empty():
			return _fail("legacy_unreadable")
		checksums[filename] = checksum
	if checksums.is_empty():
		return {"ok": true, "code": "no_legacy_data", "copied": 0}
	if DirAccess.make_dir_recursive_absolute(_absolute(_root + "accounts")) != OK:
		return _fail("storage_error")
	if owner.is_empty() and not _reserve_claim(account_id):
		return _fail("claim_error")
	var stage := target + ".migration_" + Crypto.new().generate_random_bytes(12).hex_encode()
	if DirAccess.make_dir_recursive_absolute(_absolute(stage)) != OK:
		return _fail("storage_error")
	for filename in checksums:
		var source := _root + str(filename)
		var destination := stage + "/" + str(filename)
		if DirAccess.copy_absolute(_absolute(source), _absolute(destination)) != OK or FileAccess.get_sha256(destination) != checksums[filename]:
			_remove_stage(stage)
			return _fail("copy_error")
	for filename in checksums:
		if FileAccess.get_sha256(_root + str(filename)) != checksums[filename]:
			_remove_stage(stage)
			return _fail("legacy_changed")
	if _has_legacy_pending_writes():
		_remove_stage(stage)
		return _fail("legacy_recovery_required")
	var manifest := ConfigFile.new()
	manifest.set_value("migration", "owner", account_id)
	manifest.set_value("migration", "source_sha256", checksums)
	if manifest.save(stage + "/" + MANIFEST) != OK:
		_remove_stage(stage)
		return _fail("storage_error")
	if DirAccess.dir_exists_absolute(_absolute(target)) or DirAccess.rename_absolute(_absolute(stage), _absolute(target)) != OK:
		_remove_stage(stage)
		return _fail("publish_error")
	return {"ok": true, "code": "migrated", "copied": checksums.size()}
