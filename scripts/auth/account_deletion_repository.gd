extends RefCounted
## Recoverable deletion of one account namespace. Never follows directory links.
const Storage = preload("res://scripts/auth/account_storage.gd")
var _storage := Storage.new()
var _root := "user://"

func configure(root: String) -> void:
	_root = root if root.ends_with("/") else root + "/"
	_storage.configure(_root)

func _journal() -> String:
	return _root + "auth/account_deletion.cfg"

func _absolute(path: String) -> String:
	return ProjectSettings.globalize_path(path)

func stage(id: String) -> bool:
	if not _storage.valid_id(id) or FileAccess.file_exists(_journal()):
		return false
	var source := _storage.account_directory(id)
	var staged := source + ".deleting"
	var parent := DirAccess.open(_absolute(source).get_base_dir())
	if parent == null or parent.is_link(_absolute(source).get_file()):
		return false
	if DirAccess.dir_exists_absolute(_absolute(staged)):
		return false
	if DirAccess.make_dir_recursive_absolute(_absolute(_journal()).get_base_dir()) != OK:
		return false
	var cfg := ConfigFile.new()
	cfg.set_value("deletion", "id", id)
	if cfg.save(_journal() + ".tmp") != OK:
		return false
	if DirAccess.rename_absolute(_absolute(_journal() + ".tmp"), _absolute(_journal())) != OK:
		return false
	if DirAccess.dir_exists_absolute(_absolute(source)) and DirAccess.rename_absolute(_absolute(source), _absolute(staged)) != OK:
		DirAccess.remove_absolute(_absolute(_journal()))
		return false
	return true

func finish(id: String, deleted: bool) -> bool:
	if not _storage.valid_id(id):
		return false
	var cfg := ConfigFile.new()
	if cfg.load(_journal()) != OK or str(cfg.get_value("deletion", "id", "")) != id:
		return false
	var source := _storage.account_directory(id)
	var staged := source + ".deleting"
	var parent := DirAccess.open(_absolute(source).get_base_dir())
	if parent == null or parent.is_link(_absolute(source).get_file()):
		return false
	if DirAccess.dir_exists_absolute(_absolute(staged)):
		if deleted:
			if not _remove_tree(staged):
				return false
		elif DirAccess.dir_exists_absolute(_absolute(source)) or DirAccess.rename_absolute(_absolute(staged), _absolute(source)) != OK:
			return false
	return DirAccess.remove_absolute(_absolute(_journal())) == OK

func recover(provider: RefCounted) -> bool:
	if not FileAccess.file_exists(_journal()):
		return true
	var cfg := ConfigFile.new()
	if cfg.load(_journal()) != OK:
		return false
	var id := str(cfg.get_value("deletion", "id", ""))
	if not _storage.valid_id(id):
		return false
	var result: Dictionary = provider.call("restore", id)
	if result.get("ok", false):
		return finish(id, false)
	if result.get("code") == "session_invalid":
		return finish(id, true)
	return false

func _remove_tree(path: String) -> bool:
	var parent := DirAccess.open(_absolute(path).get_base_dir())
	if parent == null:
		return false
	if parent.is_link(_absolute(path).get_file()):
		parent = null
		return DirAccess.remove_absolute(_absolute(path)) == OK
	parent = null
	var dir := DirAccess.open(_absolute(path) + "/")
	if dir == null:
		return false
	dir.include_hidden = true
	var entries: Array[Dictionary] = []
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		entries.append({"name": entry, "link": dir.is_link(entry), "directory": dir.current_is_dir()})
		entry = dir.get_next()
	dir.list_dir_end()
	dir = null
	for item in entries:
		var child := path + "/" + str(item["name"])
		if item["directory"] and not item["link"]:
			if not _remove_tree(child):
				return false
		elif DirAccess.remove_absolute(_absolute(child)) != OK:
			return false
	return DirAccess.remove_absolute(_absolute(path)) == OK
