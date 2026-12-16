extends SceneTree
const Settings = preload("res://scripts/settings/settings_view_model.gd")
const Profile = preload("res://scripts/profile/profile_view_model.gd")
class SettingsFixture extends Node:
	signal settings_changed(settings: Dictionary)
	signal operation_message(message: String, is_error: bool)
	var last_error := "fixture failure"
	var volume := 0.8
	var fps := 60
	func get_settings() -> Dictionary:
		return {"master_volume": volume, "fps_limit": fps}
	func preview_master_volume(value: float) -> void:
		volume = value
	func save_settings() -> bool:
		return true
	func set_fps_limit(value: int) -> bool:
		fps = value
		settings_changed.emit(get_settings())
		return true
class ProfileFixture extends Node:
	signal profile_changed(profile: Dictionary)
	var player_name := "Aventureiro"
	func get_overview() -> Dictionary:
		return {"display_name": player_name}
	func update_identity(value: String, _avatar: StringName) -> bool:
		if value.is_empty():
			return false
		player_name = value
		profile_changed.emit(get_overview())
		return true
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func _run() -> void:
	var settings := SettingsFixture.new()
	var svm := Settings.new()
	var states: Array[Dictionary] = []
	svm.state_changed.connect(func(data: Dictionary): states.append(data))
	svm.configure(settings)
	svm.preview_volume(50.0)
	_check(is_equal_approx(settings.volume, 0.5), "volume presentation conversion")
	svm.set_fps(90)
	_check(states.size() == 1 and settings.fps == 90, "settings observable")
	_check(svm.backup_path("test") == "test.bbbackup", "backup extension")
	_check(svm.save_pending() and not svm.has_account(), "save and unavailable account")
	var profile := ProfileFixture.new()
	var pvm := Profile.new()
	var messages: Array[bool] = []
	pvm.message_requested.connect(func(_message: String, error: bool): messages.append(error))
	pvm.configure(profile)
	pvm.save_identity("Fixture", &"hero")
	pvm.save_identity("", &"hero")
	_check(pvm.snapshot().get("display_name") == "Fixture" and messages == [false, true], "identity result")
	_check(Profile.format_count(1234567) == "1.234.567", "count formatting")
	_check(Profile.format_duration(3660) == "1h 01min", "duration formatting")
	svm.configure(null)
	pvm.configure(null)
	settings.free()
	profile.free()
	quit(1 if failures else 0)
