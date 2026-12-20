extends Node
const Paths = preload("res://scripts/persistence/save_path_repository.gd")
func _ready() -> void:
	get_tree().current_scene = null
	call_deferred("_run")

func _fail(message: String) -> void:
	print("FAIL ", message)
	get_tree().quit(1)

func _logout(boot: Node) -> bool:
	if not bool(boot.call("request_logout_to_login")):
		return false
	for i in range(120):
		await get_tree().process_frame
		if Paths.current_account_id().is_empty() and bool(boot.get("login_available")):
			return true
	return false

func _run() -> void:
	await get_tree().process_frame
	var boot := get_node("/root/AuthBootstrap")
	if not bool(boot.get("enabled")) or str(boot.get("_fixture_root")).is_empty() or OS.get_environment("BEAST_CRASH_MARKER").is_empty():
		_fail("unsafe fixture")
		return
	var auth: RefCounted = boot.get("auth")
	var mode := OS.get_cmdline_user_args()[-1]
	if mode == "crash":
		for owner in ["b", "a"]:
			var result: Dictionary = auth.call("register_account", owner + "@example.invalid", "fixture123", "Fixture " + owner)
			if not result.get("ok", false) or not bool(boot.call("activate_authenticated_account", result["account"])):
				_fail("activation " + owner)
				return
			get_tree().change_scene_to_file("res://Main.tscn")
			for frame in range(4):
				await get_tree().process_frame
			var cfg := ConfigFile.new()
			cfg.set_value("fixture", "owner", owner)
			if not bool(get_node("/root/SaveManager").call("save_config_atomic", cfg, Paths.resolve("user://skill_loadouts.cfg"))):
				_fail("save " + owner)
				return
			if owner == "a":
				if not bool(boot.call("request_logout_to_login")):
					_fail("logout A")
					return
				var f := FileAccess.open(OS.get_environment("BEAST_CRASH_MARKER"), FileAccess.WRITE)
				f.store_string("logout_requested")
				f.close()
				while true:
					OS.delay_msec(100)
			if not await _logout(boot):
				_fail("logout B")
				return
	elif mode == "verify":
		for owner in ["a", "b", "a"]:
			var result: Dictionary = auth.call("login", owner + "@example.invalid", "fixture123")
			if not result.get("ok", false) or not bool(boot.call("activate_authenticated_account", result["account"])):
				_fail("login " + owner)
				return
			get_tree().change_scene_to_file("res://Main.tscn")
			for frame in range(4):
				await get_tree().process_frame
			var cfg := ConfigFile.new()
			if cfg.load(Paths.resolve("user://skill_loadouts.cfg")) != OK or cfg.get_value("fixture", "owner", "") != owner:
				_fail("namespace " + owner)
				return
			if not await _logout(boot):
				_fail("logout " + owner)
				return
		print("PASS account crash recovery A/B/A")
		get_tree().quit(0)
