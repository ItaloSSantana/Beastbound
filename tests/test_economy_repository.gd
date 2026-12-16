extends SceneTree

var failures := 0

func _init() -> void:
	var repo: RefCounted = load("res://scripts/rewards/economy_repository.gd").new()
	_check(repo != null, "economy repository loads")
	var path := "user://economy_repository_test.cfg"
	var config := ConfigFile.new()
	config.set_value("economy", "version", 3)
	config.set_value("economy", "coins", 321)
	_check(repo.save_config(config, path), "repository saves config")
	var restored: ConfigFile = repo.load_config(path)
	_check(restored != null, "repository loads config")
	_check(int(restored.get_value("economy", "coins", 0)) == 321, "repository preserves values")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Economy repository failures: ", failures)
	quit(1 if failures > 0 else 0)

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)
