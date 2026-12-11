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
const SkillCatalogScript = preload("res://scripts/combat/skill_catalog.gd")
const TalentCatalog = preload("res://scripts/heroes/talent_catalog.gd")
const TALENT_RESET_COST := 500

var _profiles: Dictionary = {}
var _selected_hero_id: StringName = &"tigran"
var _team_ids: Array[StringName] = [&"tigran", &"fyra"]

func _ready() -> void:
	if preload("res://scripts/heroes/talent_test_mode.gd").enabled():
		persistence_test_path = "user://hero_roster_talent_test.cfg"
		print("TALENT TEST MODE: 100 extra points per hero; separate save.")
	_profiles.clear()
	for profile in CharacterCatalogScript.create_roster():
		_profiles[profile.id] = profile
	_load_roster()

func get_profile(hero_id: StringName) -> HeroProfile:
	return _profiles.get(hero_id) as HeroProfile

func invest_talent(hero_id: StringName, talent_id: String) -> bool:
	var profile := get_profile(hero_id)
	if profile == null or not profile.is_unlocked or not profile.invest_talent(talent_id):
		return false
	_save_roster()
	hero_progress_changed.emit(hero_id)
	return true

func reset_talents(hero_id: StringName) -> bool:
	var profile := get_profile(hero_id)
	if profile == null or profile.talent_ranks.is_empty():
		return false
	var economy := get_node_or_null("/root/RewardManager")
	if economy == null or not economy.call("spend_currency", TALENT_RESET_COST):
		return false
	profile.restore_talents({})
	profile.equipped_skills.clear()
	profile.skill_modes.clear()
	_save_roster()
	hero_progress_changed.emit(hero_id)
	return true

func set_equipped_skills(hero_id: StringName, slots: Array) -> bool:
	var profile := get_profile(hero_id)
	if profile == null or slots.size() > 2:
		return false
	var valid: Array[StringName] = []
	for raw in slots:
		if not (raw is String or raw is StringName):
			return false
		var id := StringName(raw)
		if id == &"":
			continue
		if SkillCatalogScript.get_skill(id).is_empty() or not TalentCatalog.active_unlocked(profile.talent_ranks, id) or valid.has(id):
			return false
		valid.append(id)
	profile.equipped_skills = valid
	_save_roster()
	hero_progress_changed.emit(hero_id)
	return true

func set_skill_mode(hero_id: StringName, skill_id: StringName, automatic: bool) -> bool:
	var profile := get_profile(hero_id)
	if profile == null or skill_id not in profile.equipped_skills:
		return false
	profile.skill_modes[skill_id] = automatic
	_save_roster()
	hero_progress_changed.emit(hero_id)
	return true

func award_experience(hero_id: StringName, amount: int) -> Dictionary:
	var profile := get_profile(hero_id)
	if profile == null or amount <= 0:
		return {}
	var result := profile.award_experience(amount)
	result["hero_id"] = hero_id
	result["display_name"] = profile.display_name
	if int(result.get("experience_gained", 0)) > 0:
		_save_roster()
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
	_save_roster()
	selected_hero_changed.emit(hero_id)
	return true

func can_add_to_team(hero_id: StringName) -> bool:
	return is_unlocked(hero_id) and not is_in_team(hero_id) and _team_ids.size() < MAX_TEAM_SIZE

func add_to_team(hero_id: StringName) -> bool:
	if not can_add_to_team(hero_id):
		return false
	_team_ids.append(hero_id)
	_save_roster()
	team_changed.emit()
	return true

func remove_from_team(hero_id: StringName) -> bool:
	if not _team_ids.has(hero_id):
		return false
	_team_ids.erase(hero_id)
	_save_roster()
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

const ROSTER_SAVE_PATH := "user://hero_roster.cfg"
var persistence_test_path := ""

func _roster_persistence_enabled() -> bool:
	return not persistence_test_path.is_empty() or (not OS.get_cmdline_args().has("--script") and not OS.get_cmdline_args().has("-s"))

func _save_roster() -> void:
	if not _roster_persistence_enabled():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("roster", "version", 3)
	cfg.set_value("roster", "team", _team_ids)
	cfg.set_value("roster", "selected", String(_selected_hero_id))
	for profile in get_roster():
		cfg.set_value("progress", String(profile.id), [profile.level, profile.experience])
		cfg.set_value("skills", String(profile.id), {"equipped": profile.equipped_skills, "modes": profile.skill_modes})
		cfg.set_value("talents", String(profile.id), profile.talent_ranks)
	var err := cfg.save(ROSTER_SAVE_PATH if persistence_test_path.is_empty() else persistence_test_path)
	if err != OK:
		push_warning("Roster save failed: %s" % err)

func _load_roster() -> void:
	if not _roster_persistence_enabled():
		return
	var cfg := ConfigFile.new()
	if cfg.load(ROSTER_SAVE_PATH if persistence_test_path.is_empty() else persistence_test_path) != OK:
		if persistence_test_path.is_empty():
			_load_legacy_skill_loadouts()
			_save_roster()
		return
	var saved: Variant = cfg.get_value("roster", "team", [])
	if not saved is Array or saved.size() > MAX_TEAM_SIZE:
		return
	var valid: Array[StringName] = []
	for id in saved:
		if not (id is String or id is StringName):
			return
		var hero_id := StringName(id)
		if not is_unlocked(hero_id) or valid.has(hero_id):
			return
		valid.append(hero_id)
	_team_ids = valid
	var selected: Variant = cfg.get_value("roster", "selected", "tigran")
	if (selected is String or selected is StringName) and is_unlocked(StringName(selected)):
		_selected_hero_id = StringName(selected)

	if cfg.get_value("roster", "version", 0) not in [2, 3]:
		_save_roster()
		return
	var legacy_skill_cfg := ConfigFile.new()
	var legacy_loadouts: Variant = {}
	if persistence_test_path.is_empty() and legacy_skill_cfg.load("user://skill_loadouts.cfg") == OK:
		legacy_loadouts = legacy_skill_cfg.get_value("skills", "loadouts", {})
	for profile in get_roster():
		var progress: Variant = cfg.get_value("progress", String(profile.id), [])
		if progress is Array and progress.size() == 2 and progress[0] is int and progress[1] is int and progress[0] >= 1 and progress[1] >= 0:
			profile.level = progress[0]
			profile.experience = progress[1]
			profile.refresh_level_stats()
		profile.restore_talents(cfg.get_value("talents", String(profile.id), {}))
		var saved_skills: Variant = cfg.get_value("skills", String(profile.id), {})
		if not cfg.has_section_key("skills", String(profile.id)) and legacy_loadouts is Dictionary:
			saved_skills = {"equipped": legacy_loadouts.get(String(profile.id), [])}
		if saved_skills is Dictionary and saved_skills.get("equipped", []) is Array:
			var saved_selected_skills: Array = saved_skills.get("equipped", [])
			var valid_skills: Array[StringName] = []
			for value in saved_selected_skills:
				if (value is String or value is StringName) and not SkillCatalogScript.get_skill(StringName(value)).is_empty() and TalentCatalog.active_unlocked(profile.talent_ranks, StringName(value)) and StringName(value) not in valid_skills and valid_skills.size() < 2:
					valid_skills.append(StringName(value))
			profile.equipped_skills = valid_skills
			profile.skill_modes.clear()
			var saved_modes: Variant = saved_skills.get("modes", {})
			if saved_modes is Dictionary:
				for id in valid_skills:
					var mode: Variant = saved_modes.get(id, true)
					if mode is bool:
						profile.skill_modes[id] = mode

func _load_legacy_skill_loadouts() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://skill_loadouts.cfg") != OK:
		return
	var loadouts: Variant = cfg.get_value("skills", "loadouts", {})
	if not loadouts is Dictionary:
		return
	for profile in get_roster():
		var slots: Variant = loadouts.get(String(profile.id), [])
		if not slots is Array:
			continue
		for raw in slots:
			if (raw is String or raw is StringName) and not SkillCatalogScript.get_skill(StringName(raw)).is_empty() and TalentCatalog.active_unlocked(profile.talent_ranks, StringName(raw)) and StringName(raw) not in profile.equipped_skills and profile.equipped_skills.size() < 2:
				profile.equipped_skills.append(StringName(raw))
