extends RefCounted
class_name ProfileRepository

## Persistence boundary for the account profile.
## Validation, migration and profile rules remain in PlayerProfileManager.

func load_config(path: String) -> ConfigFile:
	if path.is_empty():
		return null
	var config := ConfigFile.new()
	return config if config.load(path) == OK else null

func save_config(config: ConfigFile, path: String, saver: Node = null) -> bool:
	if config == null or path.is_empty():
		return false
	if saver != null and saver.has_method("save_config_atomic"):
		return bool(saver.call("save_config_atomic", config, path))
	return config.save(path) == OK
