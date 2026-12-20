extends RefCounted
## Central registry for account runtime and session teardown.
const MANAGER_NAMES: Array[String] = ["SaveManager", "HeroRoster", "RewardManager", "MapProgression", "BondManager", "GameManager", "OfflineProgression", "PlayerProfile", "SettingsManager", "TutorialManager", "BestiaryManager", "BattleHistoryManager", "PermanentProgressManager", "CollectionManager", "BuildPresets", "Stage6EventBridge"]

const OWNED = &"account_runtime_owned"
const PARKED_PREFIX = "_DormantAutoload_"

func owns_runtime(root: Window) -> bool:
	if not preflight(root):
		return false
	for manager_name in MANAGER_NAMES:
		if not bool(root.get_node(NodePath(manager_name)).get_meta(OWNED, false)):
			return false
	return true

func park_engine_autoloads(root: Window) -> bool:
	if not preflight(root):
		return false
	for manager_name in MANAGER_NAMES:
		var manager := root.get_node(NodePath(manager_name))
		if bool(manager.get("_account_initialized")) or manager.has_meta(OWNED) or root.has_node(NodePath(PARKED_PREFIX + manager_name)):
			return false
	# Engine autoload nodes remain alive for the process lifetime.
	for manager_name in MANAGER_NAMES:
		var manager := root.get_node(NodePath(manager_name))
		manager.process_mode = Node.PROCESS_MODE_DISABLED
		manager.name = PARKED_PREFIX + manager_name
	return true

func preflight(root: Window) -> bool:
	for manager_name in MANAGER_NAMES:
		var manager := root.get_node_or_null(NodePath(manager_name))
		if manager == null or not manager.has_method("initialize_account_runtime"):
			return false
	return true

func initialize(root: Window) -> bool:
	if not preflight(root):
		return false
	for manager_name in MANAGER_NAMES:
		root.get_node(NodePath(manager_name)).call("initialize_account_runtime")
	return true

func flush(root: Window) -> bool:
	var saver := root.get_node_or_null("SaveManager")
	var offline := root.get_node_or_null("OfflineProgression")
	var profile := root.get_node_or_null("PlayerProfile")
	if saver == null or offline == null or profile == null:
		return false
	if not bool(profile.call("flush_profile")):
		return false
	if not bool(offline.call("handle_shutdown")):
		return false
	return bool(saver.call("flush_backups"))

func capture_scripts(root: Window) -> Dictionary:
	if not preflight(root):
		return {}
	var scripts := {}
	for manager_name in MANAGER_NAMES:
		var script: Script = root.get_node(NodePath(manager_name)).get_script()
		if script == null or not script.can_instantiate():
			return {}
		scripts[manager_name] = script
	return scripts

func destroy(root: Window) -> bool:
	if not owns_runtime(root):
		return false
	# Disable persistence notifications before freeing any manager. The caller
	# must already have flushed the old session and removed its gameplay scene.
	for manager_name in MANAGER_NAMES:
		var manager := root.get_node(NodePath(manager_name))
		manager.set("_account_initialized", false)
		manager.process_mode = Node.PROCESS_MODE_DISABLED
	for index in range(MANAGER_NAMES.size() - 1, -1, -1):
		var manager := root.get_node_or_null(NodePath(MANAGER_NAMES[index]))
		if manager != null:
			manager.free()
	for manager_name in MANAGER_NAMES:
		if root.has_node(NodePath(manager_name)):
			return false
	return true

func recreate_dormant(root: Window, scripts: Dictionary) -> bool:
	# Instantiate all scripts before attaching any. _ready stays gated by
	# AuthBootstrap.is_account_prepared() until a new identity is selected.
	var nodes: Array[Node] = []
	for manager_name in MANAGER_NAMES:
		var script: Script = scripts.get(manager_name)
		if script == null or not script.can_instantiate() or root.has_node(NodePath(manager_name)):
			for node in nodes:
				node.free()
			return false
		var node := script.new() as Node
		if node == null:
			for pending in nodes:
				pending.free()
			return false
		node.name = manager_name
		node.set_meta(OWNED, true)
		nodes.append(node)
	for node in nodes:
		root.add_child(node)
	return preflight(root)
