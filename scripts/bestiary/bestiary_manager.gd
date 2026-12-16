extends Node

const Services = preload("res://scripts/core/service_access.gd")

const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")

signal state_changed

const SAVE_PATH := "user://bestiary_state.cfg"
const SAVE_VERSION := 1
const Content = preload("res://scripts/combat/enemy_content_catalog.gd")
const EnemyRewardCatalog = preload("res://scripts/rewards/enemy_reward_catalog.gd")

@export_file("*.cfg") var persistence_test_path := ""
var _discovered: Dictionary = {}
var _defeats: Dictionary = {}
var _processed_events: Dictionary = {}
var last_load_error := ""

var _account_initialized := false

func _ready() -> void:
	if OS.get_cmdline_user_args().has("--auth-scoped-dev"):
		var bootstrap := Services.resolve(self, &"AuthBootstrap")
		if bootstrap == null or not bool(bootstrap.call("is_account_prepared")):
			return
	initialize_account_runtime()

func initialize_account_runtime() -> void:
	if _account_initialized:
		return
	_account_initialized = true
	_load_state()

func save_path() -> String:
	return persistence_test_path if not persistence_test_path.is_empty() else SavePaths.resolve(SAVE_PATH)

func _load_state() -> bool:
	_discovered.clear()
	_defeats.clear()
	_processed_events.clear()
	last_load_error = ""
	var config := ConfigFile.new()
	var error := config.load(save_path())
	if error == ERR_FILE_NOT_FOUND:
		return true
	if error != OK or int(config.get_value("bestiary", "version", -1)) != SAVE_VERSION:
		last_load_error = "save_missing_or_invalid"
		return false
	var discovered: Variant = config.get_value("bestiary", "discovered", {})
	var defeats: Variant = config.get_value("bestiary", "defeats", {})
	var processed: Variant = config.get_value("bestiary", "processed_events", {})
	if not discovered is Dictionary or not defeats is Dictionary or not processed is Dictionary:
		last_load_error = "invalid_schema"
		return false
	for raw_id in discovered:
		var id := StringName(raw_id)
		if Content.get_enemy(id) != null:
			_discovered[id] = maxi(0, int(discovered[raw_id]))
	for raw_id in defeats:
		var id := StringName(raw_id)
		if Content.get_enemy(id) != null:
			_defeats[id] = maxi(0, int(defeats[raw_id]))
	_processed_events = processed.duplicate(true)
	return true

func record_encountered(enemy_id: StringName, region_id: int) -> bool:
	if Content.get_enemy(enemy_id) == null or _discovered.has(enemy_id):
		return false
	_discovered[enemy_id] = maxi(0, region_id)
	if not _save_state():
		_discovered.erase(enemy_id)
		return false
	state_changed.emit()
	return true

## Called from RewardManager's SaveManager transaction after a reward is accepted.
func record_defeated(enemy_id: StringName, event_id: String, region_id: int = 0) -> bool:
	if Content.get_enemy(enemy_id) == null or event_id.strip_edges().is_empty():
		return false
	if _processed_events.has(event_id):
		return true
	var before_discovered := _discovered.duplicate(true)
	var before_defeats := _defeats.duplicate(true)
	var before_events := _processed_events.duplicate(true)
	if not _discovered.has(enemy_id):
		_discovered[enemy_id] = maxi(0, region_id)
	_defeats[enemy_id] = int(_defeats.get(enemy_id, 0)) + 1
	_processed_events[event_id] = true
	_trim_events()
	if not _save_state():
		_discovered = before_discovered
		_defeats = before_defeats
		_processed_events = before_events
		return false
	state_changed.emit()
	return true

func get_catalog_entries(category: StringName = &"all") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for enemy_id in Content.get_enemy_ids():
		var definition := Content.get_enemy(enemy_id)
		if definition == null or (category != &"all" and definition.role != category):
			continue
		var found := _discovered.has(enemy_id)
		var region_id := int(_discovered.get(enemy_id, definition.region_ids[0] if not definition.region_ids.is_empty() else 0))
		var region := Content.get_region(region_id)
		var entry := {
			"enemy_id": enemy_id,
			"discovered": found,
			"defeats": int(_defeats.get(enemy_id, 0)),
			"display_name": definition.display_name if found else "Inimigo desconhecido",
			"description": definition.description if found else "Encontre esta criatura durante uma batalha para registrar sua ficha.",
			"role": definition.role if found else &"unknown",
			"family_id": definition.family_id if found else &"",
			"region_name": region.display_name if found and region != null else ("Região de treino" if found and region_id == 0 else "Região desconhecida"),
			"hp": definition.base_hp if found else 0,
			"attack": definition.base_attack if found else 0,
			"defense": definition.base_defense if found else 0,
			"attack_speed": definition.base_attack_speed if found else 0.0,
			"resistances": definition.resistances.duplicate(true) if found else {},
			"weaknesses": definition.weaknesses.duplicate(true) if found else {},
			"abilities": definition.ability_ids.duplicate() if found else [],
			"passives": definition.passive_ids.duplicate() if found else [],
			"effects": definition.effect_ids.duplicate() if found else [],
			"rewards": EnemyRewardCatalog.get_reward_definition(definition.reward_id) if found else {},
			"visual_path": definition.visual_path if found else "",
		}
		result.append(entry)
	return result

func get_overview() -> Dictionary:
	return {"discovered_count": _discovered.size(), "catalog_count": Content.get_enemy_ids().size(), "total_defeats": _total_defeats(), "defeats": _defeats.duplicate(true)}

func get_discovered_region_ids() -> Array[int]:
	var result: Array[int] = []
	for value in _discovered.values():
		var region := int(value)
		if region > 0 and region not in result:
			result.append(region)
	result.sort()
	return result

func _total_defeats() -> int:
	var total := 0
	for value in _defeats.values():
		total += int(value)
	return total

func _trim_events() -> void:
	while _processed_events.size() > 2048:
		_processed_events.erase(_processed_events.keys()[0])

func _save_state() -> bool:
	var config := ConfigFile.new()
	config.set_value("bestiary", "version", SAVE_VERSION)
	config.set_value("bestiary", "discovered", _discovered)
	config.set_value("bestiary", "defeats", _defeats)
	config.set_value("bestiary", "processed_events", _processed_events)
	var saver := Services.resolve(self, &"SaveManager")
	if saver != null and saver.has_method("save_config_atomic"):
		return bool(saver.call("save_config_atomic", config, save_path()))
	return config.save(save_path()) == OK
