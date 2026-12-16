extends Node

const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")
const Services = preload("res://scripts/core/service_access.gd")

signal settings_changed(settings: Dictionary)
signal backup_restored(restart_required: bool)
signal operation_message(message: String, is_error: bool)

const SAVE_PATH := "user://player_settings.cfg"
const SAVE_VERSION := 2
const MAX_BACKUP_BYTES := 32 * 1024 * 1024
const BACKUP_SCHEMA := 1
const DOMAIN_PATHS := [
	"user://economy.cfg",
	"user://hero_roster.cfg",
	"user://map_progression.cfg",
	"user://beastbond.cfg",
	"user://auto_loot_rules.cfg",
	"user://offline_progression.cfg",
	"user://player_profile.cfg",
	"user://tutorial_state.cfg",
	"user://bestiary_state.cfg",
	"user://battle_history.cfg",
	"user://permanent_progress.cfg",
	"user://collection_state.cfg",
	"user://build_presets.cfg",
	"user://player_settings.cfg",
]
const FPS_OPTIONS: Array[int] = [30, 60, 90, 120, 0]

@export_file("*.cfg") var persistence_test_path := ""

var _settings: Dictionary = {"master_volume": 0.8, "fps_limit": 60, "combat_live_stats_enabled": false}
var last_error := ""

var _account_initialized := false

func _ready() -> void:
	if OS.get_cmdline_user_args().has("--auth-scoped-dev"):
		var bootstrap := Services.resolve(self, &"AuthBootstrap")
		if bootstrap == null or not bool(bootstrap.call("is_account_prepared")):
			return
	initialize_account_runtime()

func initialize_account_runtime() -> void:
	if _account_initialized:
		return
	_account_initialized = true
	load_settings()

func settings_path() -> String:
	return persistence_test_path if not persistence_test_path.is_empty() else SavePaths.resolve(SAVE_PATH)

func get_settings() -> Dictionary:
	return _settings.duplicate(true)

func get_master_volume() -> float:
	return float(_settings.get("master_volume", 0.8))

func get_fps_limit() -> int:
	return int(_settings.get("fps_limit", 60))

func is_combat_live_stats_enabled() -> bool:
	return bool(_settings.get("combat_live_stats_enabled", false))

func set_combat_live_stats_enabled(value: bool) -> bool:
	_settings["combat_live_stats_enabled"] = value
	return save_settings()

func set_master_volume(value: float) -> bool:
	preview_master_volume(value)
	return save_settings()

func preview_master_volume(value: float) -> void:
	_settings["master_volume"] = clampf(value, 0.0, 1.0)
	_apply_master_volume()

func set_fps_limit(value: int) -> bool:
	if not FPS_OPTIONS.has(value):
		return false
	_settings["fps_limit"] = value
	_apply_fps_limit()
	return save_settings()

func get_available_audio_buses() -> Array[String]:
	var buses: Array[String] = []
	for index in range(AudioServer.get_bus_count()):
		buses.append(AudioServer.get_bus_name(index))
	return buses

func load_settings() -> bool:
	_settings = {"master_volume": 0.8, "fps_limit": 60, "combat_live_stats_enabled": false}
	var path := settings_path()
	if not FileAccess.file_exists(path):
		_apply_settings()
		return save_settings()
	var config := ConfigFile.new()
	var error := config.load(path)
	if error != OK:
		_preserve_corrupt_file(path)
		last_error = "O arquivo de configurações estava inválido; os padrões foram carregados."
		_apply_settings()
		operation_message.emit(last_error, true)
		return save_settings()
	var version := int(config.get_value("settings", "version", 0))
	if version > SAVE_VERSION:
		last_error = "Esta versão do jogo não reconhece as configurações salvas."
		_apply_settings()
		operation_message.emit(last_error, true)
		return false
	var volume: Variant = config.get_value("settings", "master_volume", 0.8)
	var fps: Variant = config.get_value("settings", "fps_limit", 60)
	if not (volume is float or volume is int) or not fps is int or not FPS_OPTIONS.has(int(fps)):
		_preserve_corrupt_file(path)
		last_error = "As configurações salvas não passaram na validação; os padrões foram carregados."
		_apply_settings()
		operation_message.emit(last_error, true)
		return save_settings()
	_settings["master_volume"] = clampf(float(volume), 0.0, 1.0)
	_settings["fps_limit"] = int(fps)
	_settings["combat_live_stats_enabled"] = bool(config.get_value("settings", "combat_live_stats_enabled", false))
	_apply_settings()
	settings_changed.emit(get_settings())
	return true

func save_settings() -> bool:
	var config := ConfigFile.new()
	config.set_value("settings", "version", SAVE_VERSION)
	config.set_value("settings", "master_volume", get_master_volume())
	config.set_value("settings", "fps_limit", get_fps_limit())
	config.set_value("settings", "combat_live_stats_enabled", is_combat_live_stats_enabled())
	var path := settings_path()
	var save_manager := _save_manager()
	var saved := bool(save_manager.call("save_config_atomic", config, path)) if save_manager != null else config.save(path) == OK
	if not saved:
		last_error = "Não foi possível salvar as configurações."
		operation_message.emit(last_error, true)
		return false
	last_error = ""
	settings_changed.emit(get_settings())
	return true

func _apply_settings() -> void:
	_apply_master_volume()
	_apply_fps_limit()

func _apply_master_volume() -> void:
	var master_index := AudioServer.get_bus_index("Master")
	if master_index < 0:
		return
	var volume := get_master_volume()
	AudioServer.set_bus_mute(master_index, volume <= 0.0001)
	AudioServer.set_bus_volume_db(master_index, linear_to_db(maxf(volume, 0.0001)))

func _apply_fps_limit() -> void:
	Engine.max_fps = get_fps_limit()

func _save_manager() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("SaveManager") if tree != null and tree.root != null else null

func export_backup(path: String) -> Dictionary:
	if path.is_empty():
		return _failure("Caminho de backup vazio.")
	var files := _capture_domains()
	if files.is_empty():
		return _failure("Não foi possível ler os dados para o backup.")
	var payload := {"schema": BACKUP_SCHEMA, "created_at_utc": int(Time.get_unix_time_from_system()), "files": files}
	var envelope := {"payload": payload, "checksum": _payload_checksum(payload)}
	var raw := JSON.stringify(envelope, "\t")
	if raw.to_utf8_buffer().size() > MAX_BACKUP_BYTES:
		return _failure("O backup excede o limite de tamanho permitido.")
	if path.begins_with("user://"):
		var absolute := ProjectSettings.globalize_path(path)
		DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return _failure("Não foi possível criar o arquivo de backup.")
	file.store_string(raw)
	file.close()
	operation_message.emit("Backup exportado.", false)
	return {"ok": true, "path": path}

func import_backup(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return _failure("Arquivo de backup não encontrado.")
	if FileAccess.get_file_as_bytes(path).size() > MAX_BACKUP_BYTES:
		return _failure("O arquivo de backup excede o limite permitido.")
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _failure("Não foi possível abrir o backup.")
	var parser := JSON.new()
	var parse_error := parser.parse(file.get_as_text())
	file.close()
	if parse_error != OK or not parser.data is Dictionary:
		return _failure("O backup não contém JSON válido.")
	var envelope: Dictionary = parser.data
	var payload: Variant = envelope.get("payload")
	if not payload is Dictionary or int(payload.get("schema", 0)) != BACKUP_SCHEMA:
		return _failure("A versão do backup não é compatível.")
	if str(envelope.get("checksum", "")) != _payload_checksum(payload):
		return _failure("A integridade do backup não foi confirmada.")
	var files: Variant = payload.get("files")
	if not files is Dictionary or not _validate_backup_files(files):
		return _failure("O backup contém dados inválidos ou caminhos não permitidos.")
	var manager := _save_manager()
	if manager == null or not manager.has_method("transaction"):
		return _failure("O serviço de salvamento transacional não está disponível.")
	var pre_restore_path := SavePaths.resolve("user://save_backups/pre_restore_%d_%d.bbbackup" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()])
	var backup_result := export_backup(pre_restore_path)
	if not bool(backup_result.get("ok", false)):
		return _failure("Não foi possível criar o backup de segurança antes da restauração.")
	var paths := _transaction_paths()
	var transaction: Dictionary = manager.call("transaction", "settings_restore_%d" % int(Time.get_unix_time_from_system()), paths, Callable(self, "_apply_backup_files").bind(files))
	if not bool(transaction.get("ok", false)):
		return _failure("Restauração revertida: os arquivos não foram aplicados integralmente.")
	load_settings()
	backup_restored.emit(true)
	operation_message.emit("Backup restaurado. Reinicie o jogo para recarregar campanha, equipe e inventário.", false)
	return {"ok": true, "backup_before_restore": pre_restore_path, "restart_required": true}

func _capture_domains() -> Dictionary:
	var files := {}
	for path in _domain_paths():
		var source_path := settings_path() if path == SavePaths.resolve(SAVE_PATH) else path
		var exists := FileAccess.file_exists(source_path)
		var bytes := FileAccess.get_file_as_bytes(source_path) if exists else PackedByteArray()
		files[path] = {"exists": exists, "data": Marshalls.raw_to_base64(bytes) if exists else ""}
	return files

func _validate_backup_files(files: Dictionary) -> bool:
	var allowed := _domain_paths()
	if files.size() != allowed.size():
		return false
	for path_variant in files:
		var path := str(path_variant)
		var entry: Variant = files[path_variant]
		if not allowed.has(path) or not entry is Dictionary:
			return false
		if not bool(entry.get("exists", false)):
			if str(entry.get("data", "")) != "":
				return false
			continue
		var bytes := Marshalls.base64_to_raw(str(entry.get("data", "")))
		if bytes.is_empty() or not _config_bytes_are_valid(bytes, path):
			return false
	return true

func _config_bytes_are_valid(bytes: PackedByteArray, original_path: String) -> bool:
	var temp_path := SavePaths.resolve("user://restore_validate_%s.cfg" % str(abs(hash(original_path))))
	var temp := FileAccess.open(temp_path, FileAccess.WRITE)
	if temp == null:
		return false
	temp.store_buffer(bytes)
	temp.close()
	var config := ConfigFile.new()
	var valid := config.load(temp_path) == OK and config.get_sections().size() > 0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	return valid

func _apply_backup_files(files: Dictionary) -> bool:
	var manager := _save_manager()
	if manager == null:
		return false
	for path_variant in files:
		var archive_path := str(path_variant)
		var path := settings_path() if archive_path == SavePaths.resolve(SAVE_PATH) else archive_path
		var entry: Dictionary = files[path_variant]
		if not bool(entry.get("exists", false)):
			if FileAccess.file_exists(path) and DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK:
				return false
			continue
		var temp_path := SavePaths.resolve("user://restore_apply_%s.cfg" % str(abs(hash(path))))
		var temp := FileAccess.open(temp_path, FileAccess.WRITE)
		if temp == null:
			return false
		temp.store_buffer(Marshalls.base64_to_raw(str(entry.get("data", ""))))
		temp.close()
		var config := ConfigFile.new()
		if config.load(temp_path) != OK:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
			return false
		var saved := bool(manager.call("save_config_atomic", config, path))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
		if not saved:
			return false
	return true

func _domain_paths() -> PackedStringArray:
	return SavePaths.resolve_many(PackedStringArray(DOMAIN_PATHS))

func _transaction_paths() -> PackedStringArray:
	var paths := _domain_paths()
	if settings_path() != SavePaths.resolve(SAVE_PATH):
		paths[paths.find(SavePaths.resolve(SAVE_PATH))] = settings_path()
	return paths

func _preserve_corrupt_file(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(absolute):
		DirAccess.copy_absolute(absolute, absolute + ".corrupt_%d" % int(Time.get_unix_time_from_system()))

func _sha256(value: String) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(value.to_utf8_buffer())
	return context.finish().hex_encode()

func _payload_checksum(payload: Dictionary) -> String:
	var canonical := "schema=%d\ncreated_at_utc=%d\n" % [int(payload.get("schema", 0)), int(payload.get("created_at_utc", 0))]
	var files: Variant = payload.get("files", {})
	if files is Dictionary:
		var paths := PackedStringArray()
		for path_variant in files:
			paths.append(str(path_variant))
		paths.sort()
		for path in paths:
			var entry: Dictionary = files[path]
			canonical += "%s|%s|%s\n" % [path, str(bool(entry.get("exists", false))), str(entry.get("data", ""))]
	return _sha256(canonical)

func _failure(message: String) -> Dictionary:
	last_error = message
	operation_message.emit(message, true)
	return {"ok": false, "error": message}
