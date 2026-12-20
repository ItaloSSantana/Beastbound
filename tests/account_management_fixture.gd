extends Node
## Run only with --auth-scoped-dev --auth-fixture=<unique token>.
const Paths = preload("res://scripts/persistence/save_path_repository.gd")
const Storage = preload("res://scripts/auth/account_storage.gd")
const Runtime = preload("res://scripts/auth/gameplay_runtime_service.gd")
class FailingRuntime extends "res://scripts/auth/gameplay_runtime_service.gd":
	func flush(_root: Window) -> bool:
		return false

var failures := 0
var _bootstrap: Node
var _auth: RefCounted
var _capture := ""

func _ready() -> void:
	call_deferred("_run")

func _check(ok: bool, description: String) -> bool:
	print(("PASS " if ok else "FAIL ") + description)
	if not ok:
		failures += 1
	return ok

func _wait_scene(path: String) -> bool:
	for i in range(180):
		await get_tree().process_frame
		if is_instance_valid(get_tree().current_scene) and get_tree().current_scene.scene_file_path == path:
			return true
	return false

func _open_game() -> bool:
	if get_tree().change_scene_to_file("res://Main.tscn") != OK:
		return false
	return await _wait_scene("res://Main.tscn")

func _button_with_text(parent: Node, caption: String) -> Button:
	for node in parent.find_children("*", "Button", true, false):
		var button := node as Button
		if button != null and button.text == caption:
			return button
	return null

func _capture_screen(filename: String) -> void:
	if _capture.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image != null:
		_check(image.save_png(_capture.path_join(filename)) == OK, "capture " + filename)

func _run() -> void:
	var tree := get_tree()
	var token := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--auth-fixture="):
			token = arg.trim_prefix("--auth-fixture=")
		if arg.begins_with("--capture-dir="):
			_capture = arg.trim_prefix("--capture-dir=")
	_bootstrap = tree.root.get_node("AuthBootstrap")
	if not _check(not token.is_empty() and bool(_bootstrap.get("login_available")) and not bool(_bootstrap.call("is_account_prepared")), "isolated fresh fixture"):
		tree.quit(1)
		return
	_auth = _bootstrap.get("auth")
	var provider: RefCounted = _auth.get("_provider")
	var existing: Dictionary = provider.call("register_account", "b@example.invalid", "fixture123", "B")
	var guest: Dictionary = _auth.call("guest")
	if not _check(existing.get("ok", false) and guest.get("ok", false), "create B and guest"):
		tree.quit(1)
		return
	var id := str(guest["account"]["id"])
	var b_id := str(existing["account"]["id"])
	if not _check(bool(_bootstrap.call("activate_authenticated_account", guest["account"])), "activate guest"):
		tree.quit(1)
		return
	if not _check(await _open_game(), "open game"):
		tree.quit(1)
		return
	var saver := tree.root.get_node("SaveManager")
	var marker := ConfigFile.new()
	marker.set_value("fixture", "owner", "a")
	var marker_path := Paths.resolve("user://skill_loadouts.cfg")
	_check(bool(saver.call("save_config_atomic", marker, marker_path)), "save guest progress")
	var conflict: Dictionary = _bootstrap.call("link_current_guest", "b@example.invalid", "fixture123", "A")
	_check(not conflict.get("ok", false) and conflict.get("code") == "email_exists", "link conflict rejected")
	_check(Paths.current_account_id() == id and FileAccess.file_exists(marker_path), "conflict preserves guest")
	var linked: Dictionary = _bootstrap.call("link_current_guest", "a@example.invalid", "fixture123", "A")
	_check(linked.get("ok", false) and Paths.current_account_id() == id, "link preserves identity")
	_check(FileAccess.file_exists(marker_path), "link preserves progress")
	var changed: Dictionary = _bootstrap.call("change_current_password", "wrong", "newpass123")
	_check(not changed.get("ok", false), "wrong current password rejected")
	changed = _bootstrap.call("change_current_password", "fixture123", "newpass123")
	_check(changed.get("ok", false), "password changed")
	var recovery: Dictionary = _bootstrap.call("request_current_recovery")
	_check(recovery.get("ok", false) and recovery.get("code") == "recovery_simulated", "mock recovery")
	_check(not bool(provider.call("login", "a@example.invalid", "fixture123").get("ok", false)) and bool(provider.call("login", "a@example.invalid", "newpass123").get("ok", false)), "new password verified")
	var shell := tree.current_scene
	shell.call("_open_settings")
	await tree.process_frame
	var settings := shell.get_node_or_null("PlayerSettingsOverlay")
	if not _check(settings != null, "settings opens"):
		tree.quit(1)
		return
	var manage := _button_with_text(settings, "Gerenciar conta")
	if not _check(manage != null, "management button exists"):
		tree.quit(1)
		return
	manage.pressed.emit()
	await tree.process_frame
	var screen := settings.get_node_or_null("AccountManagement")
	if not _check(screen != null, "account screen opens"):
		tree.quit(1)
		return
	_check(str(screen.get("_mode")) == "overview", "account overview")
	await _capture_screen("account-overview.png")
	var password_button := _button_with_text(screen, "Alterar senha")
	if not _check(password_button != null, "password action exists"):
		tree.quit(1)
		return
	password_button.pressed.emit()
	await tree.process_frame
	_check(str(screen.get("_mode")) == "password", "password form opens")
	await _capture_screen("account-password.png")
	screen.call("_go", "delete")
	screen.call("_delete")
	_check(Paths.current_account_id() == id, "unconfirmed deletion blocked")
	var cancel := _button_with_text(screen, "Cancelar")
	if cancel != null:
		cancel.pressed.emit()
	_check(str(screen.get("_mode")) == "overview", "cancel returns to overview")
	var close := screen.find_child("CloseAccountManagement", true, false) as Button
	if not _check(close != null, "close button exists"):
		tree.quit(1)
		return
	close.pressed.emit()
	await tree.process_frame
	_check(settings.get_node_or_null("AccountManagement") == null, "account screen closes")
	var runtime: RefCounted = _bootstrap.get("_runtime")
	_bootstrap.set("_runtime", FailingRuntime.new())
	_check(not bool(_bootstrap.call("request_logout_to_login")) and Paths.current_account_id() == id, "failed flush blocks switch")
	_bootstrap.set("_runtime", runtime)
	for stage in ["b", "a"]:
		if not _check(bool(_bootstrap.call("request_logout_to_login")), "logout before " + stage):
			tree.quit(1)
			return
		if not _check(await _wait_scene("res://scenes/auth/login_screen.tscn"), "returned to login"):
			tree.quit(1)
			return
		var email := str(stage) + "@example.invalid"
		var password := "newpass123" if stage == "a" else "fixture123"
		var login: Dictionary = _auth.call("login", email, password)
		if not _check(login.get("ok", false) and bool(_bootstrap.call("activate_authenticated_account", login.get("account", {}))), "activate " + stage):
			tree.quit(1)
			return
		_check(Paths.current_account_id() == (id if stage == "a" else b_id), "correct namespace " + stage)
		if not _check(await _open_game(), "open " + stage):
			tree.quit(1)
			return
		if stage == "a":
			var loaded := ConfigFile.new()
			_check(loaded.load(Paths.resolve("user://skill_loadouts.cfg")) == OK and loaded.get_value("fixture", "owner", "") == "a", "A progress restored")
	var failed_delete: Dictionary = _bootstrap.call("request_delete_account", "wrong")
	_check(not failed_delete.get("ok", false) and Paths.current_account_id() == id, "invalid deletion rolls back")
	_check(FileAccess.file_exists(Paths.resolve("user://skill_loadouts.cfg")), "failed deletion restores data")
	var deletion: Dictionary = _bootstrap.call("request_delete_account", "newpass123")
	if not _check(deletion.get("ok", false), "delete A"):
		tree.quit(1)
		return
	_check(await _wait_scene("res://scenes/auth/login_screen.tscn"), "delete returns to login")
	var storage := Storage.new()
	storage.configure("user://auth_runtime_fixtures/" + token + "/")
	_check(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(storage.account_directory(id))), "A save removed")
	_check(DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(storage.account_directory(b_id))), "B save retained")
	_check(not bool(provider.call("login", "a@example.invalid", "newpass123").get("ok", false)), "A credentials removed")
	_check(bool(provider.call("login", "b@example.invalid", "fixture123").get("ok", false)), "B credentials retained")
	print("Account management failures: ", failures)
	tree.quit(1 if failures else 0)
