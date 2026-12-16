extends Node
## A root-owned runner survives scene replacement, but owns no gameplay nodes.
const Paths = preload("res://scripts/persistence/save_path_repository.gd")
const Runtime = preload("res://scripts/auth/gameplay_runtime_service.gd")
var failures := 0
func _ready() -> void:
	call_deferred("_run")
func _check(ok: bool, description: String) -> bool:
	print(("PASS " if ok else "FAIL ") + description)
	if not ok:
		failures += 1
	return ok
func _run() -> void:
	var tree := get_tree()
	var bootstrap := tree.root.get_node("AuthBootstrap")
	var has_fixture := false
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--auth-fixture="):
			has_fixture = true
			break
	if not _check(bool(bootstrap.get("enabled")) and has_fixture and not str(bootstrap.get("_fixture_root")).is_empty(), "isolated live switch mode"):
		tree.quit(1)
		return
	# Runner is a root sibling of the disposable launch scene.
	if not _check(tree.current_scene != self and get_parent() == tree.root, "runner independent from current scene"):
		tree.quit(1)
		return
	var watchdog := tree.create_timer(30.0, true, false, true)
	watchdog.timeout.connect(func():
		push_error("Live switch fixture watchdog: did not finish all stages")
		tree.quit(1)
	)
	var service: RefCounted = bootstrap.get("auth")
	var parked_ids := {}
	for manager_name in Runtime.MANAGER_NAMES:
		var parked := tree.root.get_node_or_null(NodePath(Runtime.PARKED_PREFIX + manager_name))
		var live := tree.root.get_node_or_null(NodePath(manager_name))
		if not _check(parked != null and live != null and parked != live and bool(live.get_meta(Runtime.OWNED, false)) and not bool(parked.get("_account_initialized")), "engine autoload preserved " + manager_name):
			tree.quit(1)
			return
		parked_ids[manager_name] = parked.get_instance_id()
	var a_id := ""
	var a_path := ""
	for stage in ["a", "b", "a"]:
		print("TRACE live switch stage ", stage)
		var email := str(stage) + "@example.invalid"
		var response: Dictionary
		if stage == "a" and not a_id.is_empty():
			response = service.call("login", email, "fixture123")
		else:
			response = service.call("register_account", email, "fixture123", "Fixture " + str(stage))
		if not _check(bool(response.get("ok", false)), "authenticate " + str(stage)):
			tree.quit(1)
			return
		if not _check(bool(bootstrap.call("activate_authenticated_account", response["account"])), "activate " + str(stage)):
			tree.quit(1)
			return
		await tree.process_frame
		await tree.process_frame
		print("TRACE managers initialized; opening gameplay")
		# Exercise real shell creation and destruction rather than only services.
		if not _check(tree.change_scene_to_file("res://Main.tscn") == OK, "open gameplay shell"):
			tree.quit(1)
			return
		for frame in range(30):
			await tree.process_frame
			if is_instance_valid(tree.current_scene) and tree.current_scene.scene_file_path == "res://Main.tscn":
				break
		if not _check(is_instance_valid(tree.current_scene) and tree.current_scene.scene_file_path == "res://Main.tscn", "gameplay scene present"):
			tree.quit(1)
			return
		await tree.process_frame
		var id := Paths.current_account_id()
		var path := Paths.resolve("user://skill_loadouts.cfg")
		var marker := ConfigFile.new()
		if stage == "a" and not a_id.is_empty():
			_check(id == a_id and path == a_path, "A identity restored")
			_check(marker.load(path) == OK and marker.get_value("fixture", "owner", "") == "a", "A marker intact")
		else:
			_check(not FileAccess.file_exists(path), "new account has no marker")
			marker.set_value("fixture", "owner", stage)
			_check(bool(tree.root.get_node("SaveManager").call("save_config_atomic", marker, path)), "save account marker")
			if stage == "a":
				a_id = id
				a_path = path
			else:
				_check(id != a_id and path != a_path, "B uses different namespace")
				_check(not bool(tree.root.get_node("SaveManager").call("save_config_atomic", marker, a_path)), "B cannot write A")
		var old_ids := {}
		for name in Runtime.MANAGER_NAMES:
			old_ids[name] = tree.root.get_node(NodePath(name)).get_instance_id()
		print("TRACE requesting logout")
		if not _check(bool(bootstrap.call("request_logout_to_login")), "request real logout"):
			tree.quit(1)
			return
		for i in range(120):
			await tree.process_frame
			if Paths.current_account_id().is_empty() and is_instance_valid(tree.current_scene) and tree.current_scene.scene_file_path == "res://scenes/auth/login_screen.tscn":
				break
		_check(Paths.current_account_id().is_empty(), "namespace released")
		_check(not bool(service.call("has_session")), "session cleared")
		_check(is_instance_valid(tree.current_scene) and tree.current_scene.scene_file_path == "res://scenes/auth/login_screen.tscn", "returned to login")
		for name in Runtime.MANAGER_NAMES:
			var node := tree.root.get_node_or_null(NodePath(name))
			_check(node != null and node.get_instance_id() != old_ids[name] and not is_instance_id_valid(old_ids[name]), "recreated " + name)
			if node != null:
				_check(not bool(node.get("_account_initialized")), "dormant " + name)
		for manager_name in Runtime.MANAGER_NAMES:
			var parked := tree.root.get_node_or_null(NodePath(Runtime.PARKED_PREFIX + manager_name))
			_check(parked != null and parked.get_instance_id() == parked_ids[manager_name] and not bool(parked.get("_account_initialized")), "original autoload still dormant " + manager_name)
		if failures != 0:
			tree.quit(1)
			return
	print("Live account switch A/B/A passed")
	tree.quit(0)
