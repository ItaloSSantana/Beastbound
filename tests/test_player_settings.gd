extends SceneTree

const SaveManagerScript = preload("res://scripts/persistence/save_manager.gd")
const SettingsScript = preload("res://scripts/settings/player_settings_manager.gd")
const SettingsScene = preload("res://scenes/settings/player_settings_screen.tscn")
var failures := 0
var save_manager: Node
var settings: Node

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var base := "user://settings_stage4_test_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	save_manager = SaveManagerScript.new()
	save_manager.set("transaction_journal_path", base + "/journal.json")
	save_manager.set("backup_directory", base + "/snapshots")
	root.add_child(save_manager)
	settings = SettingsScript.new()
	settings.set("persistence_test_path", base + "/settings.cfg")
	root.add_child(settings)
	_check(float(settings.call("get_master_volume")) == 0.8, "new settings start from the documented defaults")
	_check(int(settings.call("get_fps_limit")) == 60 and Engine.max_fps == 60, "default FPS cap is applied to the real engine setting")
	_check(bool(settings.call("set_master_volume", 0.42)), "master bus volume setting saves")
	_check(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master")) - linear_to_db(0.42)) < 0.1, "master volume changes the actual AudioServer bus")
	_check(bool(settings.call("set_fps_limit", 90)) and Engine.max_fps == 90, "FPS cap changes Engine.max_fps and persists")
	_check(not bool(settings.call("set_fps_limit", 47)), "unsupported FPS values are rejected")
	var reloaded: Node = SettingsScript.new()
	reloaded.set("persistence_test_path", base + "/settings.cfg")
	root.add_child(reloaded)
	_check(absf(float(reloaded.call("get_master_volume")) - 0.42) < 0.001 and int(reloaded.call("get_fps_limit")) == 90, "settings survive a service reload")
	var backup_path := base + "/valid.bbbackup"
	var export_result: Dictionary = settings.call("export_backup", backup_path)
	_check(bool(export_result.get("ok", false)), "backup export writes a portable archive")
	settings.call("set_master_volume", 0.77)
	settings.call("set_fps_limit", 60)
	var restore: Dictionary = settings.call("import_backup", backup_path)
	_check(bool(restore.get("ok", false)) and bool(restore.get("restart_required", false)), "valid archive restores transactionally and reports that domains need reload")
	var restored_config := ConfigFile.new()
	_check(restored_config.load(base + "/settings.cfg") == OK and absf(float(restored_config.get_value("settings", "master_volume", 0.0)) - 0.42) < 0.001, "restored settings file contains the archived values")
	var corrupt_path := base + "/corrupt.bbbackup"
	var corrupt_file := FileAccess.open(corrupt_path, FileAccess.WRITE)
	corrupt_file.store_string("not a valid archive")
	corrupt_file.close()
	var before := FileAccess.get_file_as_bytes(base + "/settings.cfg")
	var corrupt_result: Dictionary = settings.call("import_backup", corrupt_path)
	_check(not bool(corrupt_result.get("ok", false)), "corrupt backup is rejected")
	_check(FileAccess.get_file_as_bytes(base + "/settings.cfg") == before, "invalid archive does not overwrite the current valid save")
	var tampered_path := base + "/tampered.bbbackup"
	var tampered_file := FileAccess.open(backup_path, FileAccess.READ)
	var parsed := JSON.new()
	parsed.parse(tampered_file.get_as_text())
	tampered_file.close()
	var tampered: Dictionary = parsed.data
	tampered["checksum"] = "0000"
	var tampered_output := FileAccess.open(tampered_path, FileAccess.WRITE)
	tampered_output.store_string(JSON.stringify(tampered))
	tampered_output.close()
	var tampered_result: Dictionary = settings.call("import_backup", tampered_path)
	_check(not bool(tampered_result.get("ok", false)) and FileAccess.get_file_as_bytes(base + "/settings.cfg") == before, "modified archive is rejected by checksum without touching the valid save")
	var screen := SettingsScene.instantiate()
	root.add_child(screen)
	_check(screen.find_child("SettingsScroll", true, false) != null and screen.find_child("SettingsStatus", true, false) != null, "Settings screen builds the compact Figma layout with scrollable sections and operation status")
	_check(screen.find_child("MasterVolume", true, false) != null and screen.find_child("FpsLimit", true, false) != null and screen.find_child("CombatLiveStats", true, false) != null, "settings controls are attached to the scrollable scene tree")
	_check(screen.find_child("SettingsBackdrop", true, false) is ColorRect and screen.find_child("SettingsFrame", true, false) is Control and screen.find_child("SettingsTitle", true, false) != null, "settings screen provides the Figma backdrop, responsive canvas and title card")
	var title_panel := screen.find_child("SettingsTitle", true, false) as PanelContainer
	_check(title_panel != null and title_panel.get_theme_stylebox("panel") is StyleBoxFlat, "compact settings cards use Figma-derived flat surfaces at the 390 px frame scale")
	_check(screen.has_signal("back_requested"), "settings screen exposes back navigation for the persistent shell")
	screen.queue_free()
	reloaded.queue_free()
	settings.queue_free()
	save_manager.queue_free()
	await process_frame
	_finish()

func _check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		failures += 1
		push_error(message)

func _finish() -> void:
	print("Player Settings: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)
