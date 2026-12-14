class_name EnemyContentCatalog
extends RefCounted

const ENEMY_DIR := "res://resources/enemies"
const ABILITY_DIR := "res://resources/enemy_abilities"
const REGION_DIR := "res://resources/regions"
const ENCOUNTER_DIR := "res://resources/encounters"
const REWARD_DIR := "res://resources/enemy_rewards"
const PASSIVE_DIR := "res://resources/enemy_passives"
static var _enemies: Dictionary = {}
static var _abilities: Dictionary = {}
static var _regions: Dictionary = {}
static var _encounters: Array[EncounterRule] = []
static var _rewards: Dictionary = {}
static var _passives: Dictionary = {}
static var _loaded := false

static func reload() -> void:
	_enemies.clear()
	_abilities.clear()
	_regions.clear()
	_encounters.clear()
	_rewards.clear()
	_passives.clear()
	_loaded = false
	_ensure_loaded()

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for value in _load_resources(ENEMY_DIR):
		if value is EnemyDefinition and not value.enemy_id.is_empty():
			_enemies[value.enemy_id] = value
	for value in _load_resources(ABILITY_DIR):
		if value is EnemyAbilityDefinition and not value.ability_id.is_empty():
			_abilities[value.ability_id] = value
	for value in _load_resources(REGION_DIR):
		if value is RegionDefinition and value.region_id > 0:
			_regions[value.region_id] = value
	for value in _load_resources(ENCOUNTER_DIR):
		if value is EncounterRule:
			_encounters.append(value)
	for value in _load_resources(REWARD_DIR):
		if value is EnemyRewardDefinition and not value.enemy_id.is_empty():
			_rewards[value.enemy_id] = value
	for value in _load_resources(PASSIVE_DIR):
		if value is EnemyPassiveDefinition and not value.passive_id.is_empty():
			_passives[value.passive_id] = value

static func _load_resources(directory: String) -> Array[Resource]:
	var result: Array[Resource] = []
	var dir := DirAccess.open(directory)
	if dir == null:
		return result
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if not dir.current_is_dir() and entry.ends_with(".tres"):
			var resource := load(directory.path_join(entry)) as Resource
			if resource != null:
				result.append(resource)
		entry = dir.get_next()
	dir.list_dir_end()
	return result

static func get_enemy(enemy_id: StringName) -> EnemyDefinition:
	_ensure_loaded()
	return _enemies.get(enemy_id) as EnemyDefinition

static func get_enemy_ids(include_development: bool = false) -> Array[StringName]:
	_ensure_loaded()
	var ids: Array[StringName] = []
	for raw_id in _enemies:
		var definition := _enemies[raw_id] as EnemyDefinition
		if include_development or (definition != null and not definition.development_only):
			ids.append(StringName(raw_id))
	ids.sort()
	return ids

static func get_ability(ability_id: StringName) -> EnemyAbilityDefinition:
	_ensure_loaded()
	return _abilities.get(ability_id) as EnemyAbilityDefinition

static func get_region(region_id: int) -> RegionDefinition:
	_ensure_loaded()
	return _regions.get(region_id) as RegionDefinition

static func get_region_ids() -> Array[int]:
	_ensure_loaded()
	var ids: Array[int] = []
	for raw_id in _regions:
		ids.append(int(raw_id))
	ids.sort()
	return ids

static func get_encounter(chapter: int, phase: int, wave: int, difficulty: StringName) -> EncounterRule:
	_ensure_loaded()
	for rule in _encounters:
		if rule.chapter_id != chapter or rule.phase_id != phase:
			continue
		if rule.difficulty_id != &"any" and rule.difficulty_id != difficulty:
			continue
		if rule.wave_number != 0 and rule.wave_number != wave:
			continue
		return rule
	return null

static func get_reward(enemy_id: StringName) -> EnemyRewardDefinition:
	_ensure_loaded()
	return _rewards.get(enemy_id) as EnemyRewardDefinition

static func get_passive(passive_id: StringName) -> EnemyPassiveDefinition:
	_ensure_loaded()
	return _passives.get(passive_id) as EnemyPassiveDefinition

static func compose(chapter: int, phase: int, wave: int, difficulty: StringName, fallback: Array[StringName]) -> Array[StringName]:
	var result := fallback.duplicate()
	var rule := get_encounter(chapter, phase, wave, difficulty)
	if rule == null:
		return result
	if not rule.enemy_ids.is_empty():
		result = rule.enemy_ids.duplicate()
	if rule.elite_every_n_waves > 0 and wave % rule.elite_every_n_waves == 0 and not rule.elite_pool.is_empty():
		result.append(rule.elite_pool[0])
	return result
