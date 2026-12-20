extends RefCounted
class_name EconomyRepository

## Persistence boundary for the economy domain.
## RewardManager owns the domain snapshot and migration rules; this repository
## owns ConfigFile I/O and the SaveManager atomic-publication contract.

func load_config(path: String) -> ConfigFile:
	var config := ConfigFile.new()
	if path.is_empty() or config.load(path) != OK:
		return null
	return config

func save_config(config: ConfigFile, path: String, saver: Node = null) -> bool:
	if config == null or path.is_empty():
		return false
	if saver != null and saver.has_method("save_config_atomic"):
		return bool(saver.call("save_config_atomic", config, path))
	return config.save(path) == OK
