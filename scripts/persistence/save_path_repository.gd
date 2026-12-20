extends RefCounted
## Process-wide save namespace, selected before any gameplay node is created.
## Legacy remains the default. Never switch this while managers are alive.
const Storage = preload("res://scripts/auth/account_storage.gd")
static var _account_id := ""
static var _storage := Storage.new()

static func configure_fixture_root(root: String) -> bool:
	if not OS.is_debug_build() or not _account_id.is_empty():
		return false
	if not root.begins_with("user://auth_runtime_fixtures/"):
		return false
	return _storage.configure(root)

static func select_account_before_boot(account_id: String) -> bool:
	if not _account_id.is_empty():
		return _account_id == account_id
	if not _storage.valid_id(account_id) or not _storage.ensure_account(account_id):
		return false
	_account_id = account_id
	return true

static func current_account_id() -> String:
	return _account_id

static func resolve(legacy_path: String) -> String:
	if _account_id.is_empty():
		return legacy_path
	if legacy_path.begins_with("user://accounts/"):
		return legacy_path
	if legacy_path.begins_with("user://"):
		var relative := legacy_path.substr(7)
		if Storage.DOMAINS.has(relative):
			return _storage.domain_path(_account_id, relative)
		if relative == "save_transaction.json":
			return _storage.journal_path(_account_id)
		if relative == "save_backups" or relative.begins_with("save_backups/"):
			return _storage.backup_directory(_account_id) + relative.substr(12)
		if relative.begins_with("restore_validate_") or relative.begins_with("restore_apply_"):
			return _storage.account_directory(_account_id) + "/" + relative
	return legacy_path

static func resolve_many(paths: PackedStringArray) -> PackedStringArray:
	var resolved := PackedStringArray()
	for path in paths:
		resolved.append(resolve(path))
	return resolved

static func permits_domain(path: String) -> bool:
	if _account_id.is_empty():
		return true
	for filename in Storage.DOMAINS:
		if path == _storage.domain_path(_account_id, filename):
			return true
	return false

static func release_after_runtime_destroyed(root: Window, expected_id: String) -> bool:
	if expected_id.is_empty() or expected_id != _account_id:
		return false
	var runtime = preload("res://scripts/auth/gameplay_runtime_service.gd")
	for manager_name in runtime.MANAGER_NAMES:
		if root.has_node(NodePath(manager_name)):
			return false
	_account_id = ""
	return true
