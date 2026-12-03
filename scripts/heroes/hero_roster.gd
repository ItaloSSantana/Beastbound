extends Node

signal selected_hero_changed(hero_id: StringName)
signal team_changed
signal hero_progress_changed(hero_id: StringName)

const MAX_TEAM_SIZE := 2
const ACTION_IN_TEAM: StringName = &"in_team"
const ACTION_ADD: StringName = &"add"
const ACTION_FULL: StringName = &"full"
const ACTION_LOCKED: StringName = &"locked"
const CharacterCatalogScript = preload("res://scripts/combat/character_catalog.gd")

var _profiles: Dictionary = {}
var _selected_hero_id: StringName = &"tigran"
var _team_ids: Array[StringName] = [&"tigran", &"fyra"]

func _ready() -> void:
	_profiles.clear()
	for profile in CharacterCatalogScript.create_roster():
		_profiles[profile.id] = profile

func get_profile(hero_id: StringName) -> HeroProfile:
	return _profiles.get(hero_id) as HeroProfile

func award_experience(hero_id: StringName, amount: int) -> Dictionary:
	var profile := get_profile(hero_id)
	if profile == null or amount <= 0:
		return {}
	var result := profile.award_experience(amount)
	result["hero_id"] = hero_id
	result["display_name"] = profile.display_name
	if int(result.get("experience_gained", 0)) > 0:
		hero_progress_changed.emit(hero_id)
	return result

func get_roster() -> Array[HeroProfile]:
	var profiles: Array[HeroProfile] = []
	for hero_id in _profiles:
		profiles.append(_profiles[hero_id] as HeroProfile)
	return profiles

func get_selected_hero_id() -> StringName:
	return _selected_hero_id

func get_team_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for hero_id in _team_ids:
		result.append(hero_id)
	return result

func get_team_size() -> int:
	return _team_ids.size()

func get_max_team_size() -> int:
	return MAX_TEAM_SIZE

func is_unlocked(hero_id: StringName) -> bool:
	var profile := get_profile(hero_id)
	return profile != null and profile.is_unlocked

func is_in_team(hero_id: StringName) -> bool:
	return _team_ids.has(hero_id)

func select_hero(hero_id: StringName) -> bool:
	if not is_unlocked(hero_id):
		return false
	if _selected_hero_id == hero_id:
		return true
	_selected_hero_id = hero_id
	selected_hero_changed.emit(hero_id)
	return true

func can_add_to_team(hero_id: StringName) -> bool:
	return is_unlocked(hero_id) and not is_in_team(hero_id) and _team_ids.size() < MAX_TEAM_SIZE

func add_to_team(hero_id: StringName) -> bool:
	if not can_add_to_team(hero_id):
		return false
	_team_ids.append(hero_id)
	team_changed.emit()
	return true

func remove_from_team(hero_id: StringName) -> bool:
	if not _team_ids.has(hero_id):
		return false
	_team_ids.erase(hero_id)
	team_changed.emit()
	return true

func get_action_state(hero_id: StringName) -> StringName:
	if not is_unlocked(hero_id):
		return ACTION_LOCKED
	if is_in_team(hero_id):
		return ACTION_IN_TEAM
	if _team_ids.size() >= MAX_TEAM_SIZE:
		return ACTION_FULL
	return ACTION_ADD

# Retorna cópias para que o combate não altere o estado do catálogo.
func get_combat_party() -> Array[CombatantData]:
	var party: Array[CombatantData] = []
	for hero_id in _team_ids:
		var profile := get_profile(hero_id)
		if profile != null:
			party.append(profile.create_combatant())
	return party
