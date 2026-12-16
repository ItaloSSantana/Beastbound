extends SceneTree
const Paths = preload("res://scripts/persistence/save_path_repository.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func _check(condition: bool, message: String) -> void:
	print(("PASS " if condition else "FAIL ") + message)
	if not condition:
		failures += 1
func _run() -> void:
	_check(Paths.resolve("user://economy.cfg") == "user://economy.cfg", "legacy default")
	_check(not Paths.select_account_before_boot("../invalid"), "reject unsafe account")
	# Do not select a real namespace in a SceneTree test: existing autoloads
	# may already be live. AccountStorage tests cover isolated directories.
	_check(Paths.resolve_many(PackedStringArray(["user://economy.cfg", "user://hero_roster.cfg"])).size() == 2, "transaction mapping retains domains")
	_check(Paths.permits_domain("user://economy.cfg"), "legacy compatibility")
	print("Save path repository failures: ", failures)
	quit(1 if failures else 0)
