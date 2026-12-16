extends RefCounted
signal state_changed(data: Dictionary)
signal message_requested(message: String, is_error: bool)
var _manager: Node
func configure(manager: Node) -> void:
	if is_instance_valid(_manager) and _manager.is_connected("profile_changed", _on_profile_changed):
		_manager.disconnect("profile_changed", _on_profile_changed)
	_manager = manager
	if is_instance_valid(_manager) and _manager.has_signal("profile_changed"):
		_manager.connect("profile_changed", _on_profile_changed)
func available() -> bool:
	return is_instance_valid(_manager)
func snapshot() -> Dictionary:
	return _manager.call("get_overview") if available() else {}
func save_identity(player_name: String, avatar_id: StringName) -> void:
	var ok := available() and bool(_manager.call("update_identity", player_name, avatar_id))
	message_requested.emit("Perfil salvo." if ok else "Confira o nome e selecione um avatar recrutado.", not ok)
func _on_profile_changed(_profile: Dictionary) -> void:
	state_changed.emit(snapshot())
static func format_count(value: int) -> String:
	var text := str(maxi(0, value))
	var result := ""
	while text.length() > 3:
		result = "." + text.right(3) + result
		text = text.left(text.length() - 3)
	return text + result

static func format_duration(seconds: int) -> String:
	var hours := seconds / 3600
	var minutes := (seconds % 3600) / 60
	return "%dh %02dmin" % [hours, minutes]
