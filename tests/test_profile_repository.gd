extends SceneTree

var failures := 0

func _init() -> void:
	var repo: RefCounted = load("res://scripts/profile/profile_repository.gd").new()
	_check(repo != null, "profile repository loads")
	var path := "user://profile_repository_test.cfg"
	var config := ConfigFile.new()
	config.set_value("profile", "data", {"schema_version": 1, "display_name": "Aventureiro"})
	_check(repo.save_config(config, path), "profile repository saves config")
	var restored: ConfigFile = repo.load_config(path)
	_check(restored != null, "profile repository loads config")
	_check(str(restored.get_value("profile", "data", {}).get("display_name", "")) == "Aventureiro", "profile data preserved")
	_check(repo.load_config("user://profile_repository_missing.cfg") == null, "missing profile is safe")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Profile repository failures: ", failures)
	quit(1 if failures > 0 else 0)

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)
