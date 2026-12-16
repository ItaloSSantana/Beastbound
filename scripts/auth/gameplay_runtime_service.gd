extends RefCounted
## Central registry for account runtime. Existing autoload identities are retained
## until a complete reference audit permits replacing them.
const MANAGER_NAMES: Array[String] = ["SaveManager", "HeroRoster", "RewardManager", "MapProgression", "BondManager", "GameManager", "OfflineProgression", "PlayerProfile", "SettingsManager", "TutorialManager", "BestiaryManager", "BattleHistoryManager", "PermanentProgressManager", "CollectionManager", "BuildPresets", "Stage6EventBridge"]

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
