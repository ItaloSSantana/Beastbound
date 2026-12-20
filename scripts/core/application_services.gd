extends Node
class_name ApplicationServices

## Composition root for runtime services.
##
## Views and ViewModels may request a service through this registry instead of
## encoding `/root/<autoload>` paths. The registry only composes existing
## autoloads; it does not own their state or duplicate their rules.
const SERVICE_NAMES: PackedStringArray = [
	"AuthBootstrap", "SaveManager", "HeroRoster", "RewardManager",
	"MapProgression", "BondManager", "GameManager", "OfflineProgression",
	"PlayerProfile", "SettingsManager", "TutorialManager", "BestiaryManager",
	"BattleHistoryManager", "PermanentProgressManager", "CollectionManager",
	"BuildPresets", "Stage6EventBridge"
]

var _services: Dictionary = {}

func _ready() -> void:
	bind_tree(get_tree().root)

func bind_tree(root: Node) -> void:
	_services.clear()
	if root == null:
		return
	for service_name in SERVICE_NAMES:
		var service := root.get_node_or_null(NodePath(service_name))
		if service != null:
			_services[StringName(service_name)] = service

func get_service(service_name: StringName) -> Node:
	var service: Variant = _services.get(service_name)
	return service as Node if is_instance_valid(service) and service is Node else null

func has_service(service_name: StringName) -> bool:
	return get_service(service_name) != null

func snapshot() -> Dictionary:
	var result := {}
	for service_name in _services:
		result[String(service_name)] = is_instance_valid(_services[service_name])
	return result
