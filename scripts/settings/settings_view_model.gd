extends RefCounted
signal state_changed(settings: Dictionary)
signal message_requested(message: String, is_error: bool)
var _manager: Node
var _auth: Node
func configure(manager: Node, auth: Node = null) -> void:
	if is_instance_valid(_manager):
		if _manager.is_connected("settings_changed", _on_settings_changed):
			_manager.disconnect("settings_changed", _on_settings_changed)
		if _manager.is_connected("operation_message", _on_message):
			_manager.disconnect("operation_message", _on_message)
	_manager = manager
	_auth = auth
	if is_instance_valid(_manager):
		_manager.connect("settings_changed", _on_settings_changed)
		_manager.connect("operation_message", _on_message)
func available() -> bool:
	return is_instance_valid(_manager)
func snapshot() -> Dictionary:
	return _manager.call("get_settings") if available() else {}
func audio_buses() -> Array:
	return _manager.call("get_available_audio_buses") if available() else ["Master"]
func has_account() -> bool:
	return is_instance_valid(_auth) and bool(_auth.get("enabled")) and not _auth.call("active_account").is_empty()
func preview_volume(percent: float) -> void:
	if available():
		_manager.call("preview_master_volume", clampf(percent / 100.0, 0.0, 1.0))
func save_pending() -> bool:
	if not available():
		return false
	var ok := bool(_manager.call("save_settings"))
	if not ok:
		_on_message(str(_manager.get("last_error")), true)
	return ok
func set_fps(fps: int) -> void:
	if available():
		_report(bool(_manager.call("set_fps_limit", fps)), "Limite de quadros atualizado e salvo.")
func set_live_stats(enabled: bool) -> void:
	if available():
		_report(bool(_manager.call("set_combat_live_stats_enabled", enabled)), "Preferência de estatísticas de combate salva.")
func logout() -> bool:
	if not has_account() or not save_pending():
		return false
	var ok := bool(_auth.call("request_logout_to_login"))
	if not ok:
		_on_message("Não foi possível encerrar a sessão com segurança.", true)
	return ok
func backup_path(path: String) -> String:
	return path if path.get_extension().to_lower() == "bbbackup" else path + ".bbbackup"
func export_backup(path: String) -> void:
	if not available():
		return
	var result: Dictionary = _manager.call("export_backup", backup_path(path))
	var ok := bool(result.get("ok", false))
	_on_message("Backup exportado: %s" % backup_path(path) if ok else str(result.get("error", "Falha no backup.")), not ok)
func import_backup(path: String) -> void:
	if not available():
		return
	var result: Dictionary = _manager.call("import_backup", backup_path(path))
	var ok := bool(result.get("ok", false))
	_on_message("Backup restaurado. Reinicie o jogo para recarregar os dados." if ok else str(result.get("error", "Falha na restauração.")), not ok)
func _report(ok: bool, success: String) -> void:
	_on_message(success if ok else str(_manager.get("last_error")), not ok)
func _on_settings_changed(settings: Dictionary) -> void:
	state_changed.emit(settings.duplicate(true))
func _on_message(message: String, is_error: bool) -> void:
	message_requested.emit(message, is_error)
