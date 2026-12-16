extends Node

const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")

## Coordinates the legacy domain saves without forcing a risky data-format rewrite.
## Journaled transactions provide rollback across files; snapshots are recovery copies.
signal recovery_completed(recovered: bool, source: String)

const SNAPSHOT_INTERVAL_SECONDS := 60.0
const DOMAIN_FILES := [
	"user://economy.cfg",
	"user://hero_roster.cfg",
	"user://map_progression.cfg",
	"user://beastbond.cfg",
	"user://auto_loot_rules.cfg",
	"user://offline_progression.cfg",
	"user://player_profile.cfg",
	"user://player_settings.cfg",
	"user://tutorial_state.cfg",
	"user://bestiary_state.cfg",
	"user://battle_history.cfg",
	"user://permanent_progress.cfg",
	"user://collection_state.cfg",
	"user://build_presets.cfg",
]
var test_domain_files: PackedStringArray = []

func _domain_files() -> PackedStringArray:
	return test_domain_files if not test_domain_files.is_empty() else SavePaths.resolve_many(PackedStringArray(DOMAIN_FILES))

const JOURNAL_PATH := "user://save_transaction.json"

var _snapshot_timer: Timer
@export_range(2, 5, 1) var snapshot_limit := 3
var backup_directory := "user://save_backups"
var transaction_journal_path := JOURNAL_PATH
var _snapshot_generation := 0
var _transaction_active := false
var _snapshot_dirty := false
var last_recovery: Dictionary = {}
var domain_files_present_at_launch: Dictionary = {}

var _account_initialized := false

func _ready() -> void:
	if OS.get_cmdline_user_args().has("--auth-scoped-dev"):
		var bootstrap := get_node_or_null("/root/AuthBootstrap")
		if bootstrap == null or not bool(bootstrap.call("is_account_prepared")):
			return
	initialize_account_runtime()

func initialize_account_runtime() -> void:
	if _account_initialized:
		return
	_account_initialized = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	backup_directory = SavePaths.resolve(backup_directory)
	transaction_journal_path = SavePaths.resolve(transaction_journal_path)
	for path in _domain_files():
		domain_files_present_at_launch[path] = FileAccess.file_exists(path)
	_snapshot_generation = _find_latest_generation()
	_recover_atomic_replacements()
	_recover_transaction()
	_recover_from_snapshot_if_needed()
	_snapshot_timer = Timer.new()
	_snapshot_timer.name = "SaveSnapshotTimer"
	_snapshot_timer.one_shot = true
	_snapshot_timer.wait_time = SNAPSHOT_INTERVAL_SECONDS
	_snapshot_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_snapshot_timer)
	_snapshot_timer.timeout.connect(flush_backups)

func had_persistent_data_at_launch() -> bool:
	for existed in domain_files_present_at_launch.values():
		if bool(existed):
			return true
	return false

func _notification(what: int) -> void:
	if not _account_initialized:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		var offline := tree.root.get_node_or_null("OfflineProgression")
		if offline != null and offline.has_method("handle_background"):
			offline.call("handle_background")
		flush_backups()
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		var offline := tree.root.get_node_or_null("OfflineProgression")
		if offline != null and offline.has_method("handle_foreground"):
			offline.call_deferred("handle_foreground")
	elif what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_PREDELETE]:
		var offline := tree.root.get_node_or_null("OfflineProgression")
		if offline != null and offline.has_method("handle_shutdown"):
			offline.call("handle_shutdown")
		flush_backups()

func save_config_atomic(config: ConfigFile, path: String) -> bool:
	if not _account_initialized and OS.get_cmdline_user_args().has("--auth-scoped-dev"):
		return false
	if not SavePaths.permits_domain(path):
		return false
	if not path.begins_with("user://"):
		return config.save(path) == OK
	var absolute := ProjectSettings.globalize_path(path)
	if not _ensure_parent(absolute):
		return false
	var temp_path := absolute + ".write_tmp"
	var backup_path := absolute + ".replace_backup"
	var temp_user_path := path + ".write_tmp"
	var error := config.save(temp_user_path)
	if error != OK:
		push_error("SaveManager: escrita temporária falhou em %s (%s)" % [path, error])
		return false
	var verified := ConfigFile.new()
	if verified.load(temp_user_path) != OK:
		_remove_if_exists(temp_path)
		push_error("SaveManager: validação do save falhou em %s" % path)
		return false
	if not _replace_file(temp_path, absolute, backup_path):
		_remove_if_exists(temp_path)
		push_error("SaveManager: publicação atômica falhou em %s" % path)
		return false
	if _domain_files().has(path):
		_mark_snapshot_dirty()
	return true

func transaction(transaction_id: String, paths: PackedStringArray, operation: Callable) -> Dictionary:
	if not _account_initialized and OS.get_cmdline_user_args().has("--auth-scoped-dev"):
		return {"ok": false, "code": "account_not_ready"}
	if _transaction_active or transaction_id.strip_edges().is_empty() or not operation.is_valid():
		return {"ok": false, "error": "transaction_unavailable"}
	var journal_files := _capture_files(paths)
	if journal_files.is_empty() and not paths.is_empty():
		return {"ok": false, "error": "invalid_transaction_paths"}
	var journal_body := {
		"version": 1,
		"id": transaction_id,
		"state": "prepared",
		"created_at_utc": int(Time.get_unix_time_from_system()),
		"files": journal_files,
	}
	if not _write_envelope(transaction_journal_path, journal_body):
		return {"ok": false, "error": "journal_write_failed"}
	_transaction_active = true
	_snapshot_timer.stop() if is_instance_valid(_snapshot_timer) else null
	var raw_result: Variant = operation.call()
	var succeeded := bool(raw_result.get("ok", false)) if raw_result is Dictionary else bool(raw_result)
	if succeeded:
		var committed := journal_body.duplicate(true)
		committed["state"] = "committed"
		succeeded = _write_envelope(transaction_journal_path, committed)
	if not succeeded:
		var restored := _restore_files(journal_files)
		_transaction_active = false
		if restored:
			_remove_if_exists(ProjectSettings.globalize_path(transaction_journal_path))
		else:
			last_recovery = {"recovered": false, "reason": "transaction_rollback_incomplete", "id": transaction_id}
			push_error("SaveManager: journal mantido para nova tentativa após rollback incompleto.")
		return {"ok": false, "error": "operation_failed" if restored else "rollback_incomplete", "result": raw_result}
	_transaction_active = false
	_snapshot_dirty = true
	flush_backups()
	_remove_if_exists(ProjectSettings.globalize_path(transaction_journal_path))
	return {"ok": true, "result": raw_result}

func flush_backups() -> bool:
	if _transaction_active:
		return false
	if not _snapshot_dirty:
		return true
	var files := _capture_files(_domain_files())
	if files.is_empty():
		return false
	_snapshot_generation += 1
	var body := {
		"version": 1,
		"generation": _snapshot_generation,
		"created_at_utc": int(Time.get_unix_time_from_system()),
		"files": files,
	}
	var slot := _snapshot_generation % maxi(2, snapshot_limit)
	if not _write_envelope(_snapshot_path(slot), body):
		_snapshot_generation -= 1
		return false
	_snapshot_dirty = false
	if is_instance_valid(_snapshot_timer):
		_snapshot_timer.stop()
	return true

func validate_all_domain_saves() -> Dictionary:
	var failures: Array[String] = []
	for path in _domain_files():
		if not FileAccess.file_exists(path):
			continue
		if not _validate_domain_file(path):
			failures.append(path)
	return {"ok": failures.is_empty(), "invalid_files": failures}

func _mark_snapshot_dirty() -> void:
	_snapshot_dirty = true
	if not _transaction_active and is_instance_valid(_snapshot_timer) and _snapshot_timer.is_stopped():
		_snapshot_timer.start()

func _capture_files(paths: PackedStringArray) -> Dictionary:
	var result := {}
	for path in paths:
		if not _safe_user_path(path):
			return {}
		var absolute := ProjectSettings.globalize_path(path)
		var exists := FileAccess.file_exists(path)
		var bytes := FileAccess.get_file_as_bytes(path) if exists else PackedByteArray()
		result[path] = {"exists": exists, "data": Marshalls.raw_to_base64(bytes) if not bytes.is_empty() else ""}
	return result

func _restore_files(files: Dictionary) -> bool:
	# Reject an invalid archive as a whole before touching any file.
	for key in files:
		if not _safe_user_path(str(key)) or not files[key] is Dictionary:
			return false
	var success := true
	for path_variant in files:
		var path := str(path_variant)
		var entry: Variant = files[path_variant]
		if not _safe_user_path(path) or not entry is Dictionary:
			success = false
			continue
		if bool(entry.get("exists", false)):
			var encoded := str(entry.get("data", ""))
			var bytes := Marshalls.base64_to_raw(encoded) if not encoded.is_empty() else PackedByteArray()
			if not _write_bytes_atomic(path, bytes):
				success = false
		else:
			_remove_if_exists(ProjectSettings.globalize_path(path))
	return success

func _recover_transaction() -> void:
	if not FileAccess.file_exists(transaction_journal_path):
		return
	var journal := _read_envelope(transaction_journal_path)
	if journal.is_empty() or int(journal.get("version", 0)) != 1 or not journal.get("files", {}) is Dictionary:
		var corrupt_path := ProjectSettings.globalize_path(transaction_journal_path) + ".corrupt"
		DirAccess.copy_absolute(ProjectSettings.globalize_path(transaction_journal_path), corrupt_path)
		last_recovery = {"recovered": false, "reason": "invalid_transaction_journal", "path": corrupt_path}
		push_error("SaveManager: journal inválido preservado para diagnóstico.")
		return
	if str(journal.get("state", "")) == "prepared":
		var restored := _restore_files(journal["files"])
		last_recovery = {"recovered": restored, "reason": "interrupted_transaction_rollback", "id": journal.get("id", "")}
		if not restored:
			push_error("SaveManager: transação interrompida não pôde ser totalmente revertida.")
			return
	else:
		last_recovery = {"recovered": true, "reason": "committed_transaction_cleanup", "id": journal.get("id", "")}
	_remove_if_exists(ProjectSettings.globalize_path(transaction_journal_path))

func _recover_from_snapshot_if_needed() -> void:
	var validation := validate_all_domain_saves()
	var snapshots := _valid_snapshots()
	if snapshots.is_empty():
		if bool(validation.get("ok", true)):
			return
		for invalid_path in validation["invalid_files"]:
			var invalid_absolute := ProjectSettings.globalize_path(str(invalid_path))
			if FileAccess.file_exists(invalid_absolute):
				DirAccess.copy_absolute(invalid_absolute, invalid_absolute + ".corrupt_%d" % int(Time.get_unix_time_from_system()))
		last_recovery = {"recovered": false, "reason": "no_valid_backup", "invalid_files": validation["invalid_files"]}
		push_error("SaveManager: saves corrompidos e nenhum backup válido disponível.")
		return
	var snapshot: Dictionary = snapshots[0]
	var files: Dictionary = snapshot.get("files", {})
	var invalid_files: Array[String] = validation.get("invalid_files", [])
	for path_variant in files:
		var path := str(path_variant)
		var entry: Dictionary = files[path_variant]
		if bool(entry.get("exists", false)) and not FileAccess.file_exists(path) and not invalid_files.has(path):
			invalid_files.append(path)
	if invalid_files.is_empty():
		return
	for invalid_path in invalid_files:
		var absolute := ProjectSettings.globalize_path(invalid_path)
		if FileAccess.file_exists(absolute):
			var diagnostic := absolute + ".corrupt_%d" % int(Time.get_unix_time_from_system())
			DirAccess.copy_absolute(absolute, diagnostic)
	var restored := _restore_files(files)
	last_recovery = {"recovered": restored, "reason": "backup_snapshot", "generation": snapshot.get("generation", 0), "corrupt_files": invalid_files}
	recovery_completed.emit(restored, "backup_snapshot")
	if not restored:
		push_error("SaveManager: falha ao recuperar o snapshot válido mais recente.")

func _recover_atomic_replacements() -> void:
	for path in _domain_files():
		var absolute := ProjectSettings.globalize_path(path)
		var backup := absolute + ".replace_backup"
		var temp := absolute + ".write_tmp"
		if FileAccess.file_exists(backup) and (not FileAccess.file_exists(absolute) or not _validate_domain_file(path)):
			if FileAccess.file_exists(absolute):
				DirAccess.copy_absolute(absolute, absolute + ".corrupt_%d" % int(Time.get_unix_time_from_system()))
				_remove_if_exists(absolute)
			DirAccess.rename_absolute(backup, absolute)
		elif FileAccess.file_exists(absolute):
			_remove_if_exists(backup)
		_remove_if_exists(temp)

func _valid_snapshots() -> Array[Dictionary]:
	var valid: Array[Dictionary] = []
	for slot in maxi(2, snapshot_limit):
		var body := _read_envelope(_snapshot_path(slot))
		if int(body.get("version", 0)) == 1 and body.get("files", {}) is Dictionary:
			var safe := true
			for path in body["files"]:
				if not _safe_user_path(str(path)) or not body["files"][path] is Dictionary:
					safe = false
			if safe:
				valid.append(body)
	valid.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("generation", 0)) > int(b.get("generation", 0)))
	return valid

func _find_latest_generation() -> int:
	var latest := 0
	for body in _valid_snapshots():
		latest = maxi(latest, int(body.get("generation", 0)))
	return latest

func _snapshot_path(slot: int) -> String:
	return "%s/snapshot_%d.json" % [backup_directory.trim_suffix("/"), slot]

func _validate_domain_file(path: String) -> bool:
	if path.ends_with(".json"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		return parsed is Dictionary
	var config := ConfigFile.new()
	return config.load(path) == OK

func _write_envelope(path: String, body: Dictionary) -> bool:
	var payload_json := JSON.stringify(body)
	var envelope := {"payload_json": payload_json, "sha256": _hash_text(payload_json)}
	return _write_bytes_atomic(path, JSON.stringify(envelope).to_utf8_buffer())

func _read_envelope(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var envelope: Variant = parser.data
	if not envelope is Dictionary:
		return {}
	if envelope.get("payload_json", null) is String:
		var payload_json := str(envelope["payload_json"])
		if str(envelope.get("sha256", "")) != _hash_text(payload_json):
			return {}
		var payload_parser := JSON.new()
		if payload_parser.parse(payload_json) != OK or not payload_parser.data is Dictionary:
			return {}
		return payload_parser.data
	# Read the early dictionary envelope format for compatibility with snapshots
	# written during development before the payload was made deterministic.
	if not envelope.get("payload", {}) is Dictionary:
		return {}
	var legacy_body: Dictionary = envelope["payload"]
	return legacy_body if str(envelope.get("sha256", "")) == _hash_text(JSON.stringify(legacy_body)) else {}

func _hash_text(value: String) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(value.to_utf8_buffer())
	return context.finish().hex_encode()

func _write_bytes_atomic(path: String, bytes: PackedByteArray) -> bool:
	var absolute := ProjectSettings.globalize_path(path)
	if not _ensure_parent(absolute):
		return false
	var temp := absolute + ".write_tmp"
	var backup := absolute + ".replace_backup"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(bytes)
	file.flush()
	file.close()
	if _domain_files().has(path):
		var config := ConfigFile.new()
		if config.load(path + ".write_tmp") != OK:
			_remove_if_exists(temp)
			return false
	return _replace_file(temp, absolute, backup)

func _replace_file(temp: String, target: String, backup: String) -> bool:
	_remove_if_exists(backup)
	var had_target := FileAccess.file_exists(target)
	if had_target and DirAccess.rename_absolute(target, backup) != OK:
		return false
	if DirAccess.rename_absolute(temp, target) != OK:
		if had_target and FileAccess.file_exists(backup):
			DirAccess.rename_absolute(backup, target)
		return false
	_remove_if_exists(backup)
	return true

func _ensure_parent(absolute_path: String) -> bool:
	var parent := absolute_path.get_base_dir()
	return DirAccess.make_dir_recursive_absolute(parent) == OK or DirAccess.dir_exists_absolute(parent)

func _safe_user_path(path: String) -> bool:
	return path.begins_with("user://") and not path.contains("..") and not path.substr(7).contains(":") and SavePaths.permits_domain(path)

func _remove_if_exists(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
