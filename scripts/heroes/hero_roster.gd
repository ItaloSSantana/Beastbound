extends Node

const LoadoutService = preload("res://scripts/heroes/hero_loadout_service.gd")
const TeamService = preload("res://scripts/heroes/hero_team_service.gd")
const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")

signal selected_hero_changed(hero_id: StringName)
signal team_changed
signal hero_progress_changed(hero_id: StringName)
signal recruitment_unlocked(hero_id: StringName)
signal pending_recruits_changed

const MAX_TEAM_SIZE := 2
const ACTION_IN_TEAM: StringName = &"in_team"
const ACTION_ADD: StringName = &"add"
const ACTION_FULL: StringName = &"full"
const ACTION_LOCKED: StringName = &"locked"
const CharacterCatalogScript = preload("res://scripts/combat/character_catalog.gd")
const SkillCatalogScript = preload("res://scripts/combat/skill_catalog.gd")
const TalentCatalog = preload("res://scripts/heroes/talent_catalog.gd")
const RecruitmentCatalog = preload("res://scripts/heroes/recruitment_catalog.gd")
const BondCatalog = preload("res://scripts/heroes/bond_catalog.gd")
const TALENT_RESET_COST := 500
const MAP_PROGRESSION_PATH := "/root/MapProgression"

var _profiles: Dictionary = {}
var _selected_hero_id: StringName = &"tigran"
var _team_ids: Array[StringName] = [&"tigran", &"fyra"]
var _pending_recruits: Array[StringName] = []
var _loaded_legacy_roster := false

var _account_initialized := false

func _ready() -> void:
	if OS.get_cmdline_user_args().has("--auth-scoped-dev"):
		var bootstrap := get_node_or_null("/root/AuthBootstrap")
		if bootstrap == null or not bool(bootstrap.call("is_account_prepared")):
			return
	initialize_account_runtime()

func initialize_account_runtime() -> void:
	if _account_initialized:
		return
	_account_initialized = true
	if preload("res://scripts/heroes/talent_test_mode.gd").enabled():
		persistence_test_path = "user://hero_roster_talent_test.cfg"
		print("TALENT TEST MODE: 100 extra points per hero; separate save.")
	_profiles.clear()
	for profile in CharacterCatalogScript.create_roster():
		_profiles[profile.id] = profile
	_connect_campaign_progression()
	_load_roster()
	# Campaign's autoload may still be restoring its ConfigFile in _ready.
	call_deferred("_bootstrap_campaign_recruits")

func _connect_campaign_progression() -> void:
	var progression := get_node_or_null(MAP_PROGRESSION_PATH)
	if progression == null or not progression.has_signal("phase_completed"):
		return
	var callback := Callable(self, "_on_phase_completed")
	if not progression.is_connected("phase_completed", callback):
		progression.connect("phase_completed", callback)

func _bootstrap_campaign_recruits() -> void:
	# Reconcile earned unlocks from a loaded campaign save without replaying
	# presentation events from earlier sessions.
	_preserve_legacy_equipped_heroes()
	_preserve_legacy_bond_heroes()
	_reconcile_campaign_recruits(false)
	_save_roster()

func _preserve_legacy_equipped_heroes() -> void:
	var rewards := get_node_or_null("/root/RewardManager")
	if rewards == null or not rewards.has_method("get_equipment"):
		return
	for hero_id in RecruitmentCatalog.get_hero_ids():
		if is_unlocked(hero_id):
			continue
		var equipped: Variant = rewards.call("get_equipment", hero_id)
		if equipped is Dictionary and not equipped.is_empty():
			var profile := get_profile(hero_id)
			if profile != null:
				profile.is_unlocked = true

func _preserve_legacy_bond_heroes() -> void:
	if not _loaded_legacy_roster:
		return
	var bonds := get_node_or_null("/root/BondManager")
	if bonds == null or not bonds.has_method("get_xp"):
		return
	for key in BondCatalog.DEFINITIONS:
		if int(bonds.call("get_xp", key)) <= 0:
			continue
		for raw_id in String(key).split("|"):
			var hero_id := StringName(raw_id)
			var profile := get_profile(hero_id)
			if profile != null:
				profile.is_unlocked = true

func get_profile(hero_id: StringName) -> HeroProfile:
	return _profiles.get(hero_id) as HeroProfile

func _roster_transaction(operation: Callable) -> bool:
	var saver := get_node_or_null("/root/SaveManager")
	var script_fixture := OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s")
	if saver == null or bool(saver.call("is_transaction_active")) or (script_fixture and not OS.get_cmdline_user_args().has("--quality-transactions")):
		return bool(operation.call())
	var previous := {}
	for profile in get_roster():
		previous[profile.id] = {"unlocked": profile.is_unlocked, "level": profile.level, "xp": profile.experience, "hp": profile.current_hp,
			"talents": profile.talent_ranks.duplicate(true), "skills": profile.equipped_skills.duplicate(),
			"modes": profile.skill_modes.duplicate(true)}
	var pending := _pending_recruits.duplicate()
	if not _save_roster():
		return false
	var paths: PackedStringArray = saver.call("_domain_files")
	var result: Dictionary = saver.call("transaction", "hero_progress", paths, operation)
	if bool(result.get("ok", false)):
		return true
	for hero_id in previous:
		var profile := get_profile(hero_id)
		var state: Dictionary = previous[hero_id]
		profile.is_unlocked = state.unlocked
		profile.level = state.level
		profile.experience = state.xp
		profile.equipped_skills.assign(state.skills)
		profile.skill_modes = state.modes
		profile.refresh_level_stats()
		profile.restore_talents(state.talents)
		profile.current_hp = state.hp
	_pending_recruits = pending
	for entry in [["PermanentProgressManager", "load_state"], ["CollectionManager", "_load_state"]]:
		var consumer := get_node_or_null("/root/" + String(entry[0]))
		if consumer != null:
			consumer.call(String(entry[1]))
	var bridge := get_node_or_null("/root/Stage6EventBridge")
	if bridge != null:
		bridge.call("resync_after_rollback")
	return false

func invest_talent(hero_id: StringName, talent_id: String) -> bool:
	return _roster_transaction(func() -> bool: return _invest_talent(hero_id, talent_id))

func _invest_talent(hero_id: StringName, talent_id: String) -> bool:
	var profile := get_profile(hero_id)
	if profile == null or not profile.is_unlocked or not profile.invest_talent(talent_id):
		return false
	_save_roster()
	hero_progress_changed.emit(hero_id)
	return true

func reset_talents(hero_id: StringName) -> bool:
	return _roster_transaction(func() -> bool: return _reset_talents(hero_id))

func _reset_talents(hero_id: StringName) -> bool:
	var profile := get_profile(hero_id)
	if profile == null or not profile.is_unlocked or profile.talent_ranks.is_empty():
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
	var validation := LoadoutService.validate(profile, slots)
	if not bool(validation["ok"]):
		return false
	var valid: Array[StringName] = validation["slots"]
	profile.equipped_skills = valid
	_save_roster()
	hero_progress_changed.emit(hero_id)
	return true

func set_skill_mode(hero_id: StringName, skill_id: StringName, automatic: bool) -> bool:
	var profile := get_profile(hero_id)
	if profile == null or not profile.is_unlocked or skill_id not in profile.equipped_skills:
		return false
	profile.skill_modes[skill_id] = automatic
	_save_roster()
	hero_progress_changed.emit(hero_id)
	return true

func award_experience(hero_id: StringName, amount: int) -> Dictionary:
	var profile := get_profile(hero_id)
	if profile == null or not profile.is_unlocked or amount <= 0:
		return {}
	var old_level := profile.level
	var old_xp := profile.experience
	var old_hp := profile.current_hp
	var result := profile.award_experience(amount)
	result["hero_id"] = hero_id
	result["display_name"] = profile.display_name
	if int(result.get("experience_gained", 0)) > 0:
		if not _save_roster():
			profile.level = old_level
			profile.experience = old_xp
			profile.refresh_level_stats()
			profile.current_hp = old_hp
			return {}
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

func get_recruitment_requirement(hero_id: StringName) -> Dictionary:
	return RecruitmentCatalog.get_requirement(hero_id)

func get_recruitment_status(hero_id: StringName) -> Dictionary:
	var requirement := get_recruitment_requirement(hero_id)
	var unlocked := is_unlocked(hero_id)
	var available := _requirement_is_met(requirement)
	return {
		"hero_id": hero_id,
		"unlocked": unlocked,
		"available": available and not unlocked,
		"requirement": requirement,
		"description": String(requirement.get("description", "Requisito indisponível")),
	}

func get_recruitment_details(hero_id: StringName) -> Dictionary:
	var requirement := get_recruitment_requirement(hero_id)
	return {
		"requirement_text": String(requirement.get("requirement_text", "Requisito indisponível")),
		"description": String(requirement.get("description", "")),
		"specialization": String(requirement.get("specialization", "")),
		"unlocked": is_unlocked(hero_id),
		"met": _requirement_is_met(requirement),
	}

func get_recruitment_catalog() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for hero_id in RecruitmentCatalog.get_hero_ids():
		entries.append(get_recruitment_status(hero_id))
	return entries

func get_pending_recruits() -> Array[StringName]:
	return _pending_recruits.duplicate()

func consume_pending_recruit(hero_id: StringName) -> bool:
	var index := _pending_recruits.find(hero_id)
	if index < 0:
		return false
	_pending_recruits.remove_at(index)
	_save_roster()
	pending_recruits_changed.emit()
	return true

func _on_phase_completed(difficulty_id: StringName, phase_id: StringName, first_clear: bool, _chapter_complete: bool, _difficulty_complete: bool) -> void:
	if not first_clear or difficulty_id != &"normal":
		return
	for hero_id in RecruitmentCatalog.get_hero_ids():
		var requirement := get_recruitment_requirement(hero_id)
		if StringName(requirement.get("type", &"")) != &"phase_completed":
			continue
		if StringName(requirement.get("difficulty", &"")) != difficulty_id or StringName(requirement.get("phase_id", &"")) != phase_id:
			continue
		_recruit_hero(hero_id, true)

func _reconcile_campaign_recruits(queue_presentations: bool) -> void:
	for hero_id in RecruitmentCatalog.get_hero_ids():
		if is_unlocked(hero_id):
			continue
		if _requirement_is_met(get_recruitment_requirement(hero_id)):
			_recruit_hero(hero_id, queue_presentations)

func _requirement_is_met(requirement: Dictionary) -> bool:
	var requirement_type := StringName(requirement.get("type", &""))
	if requirement_type == &"starting":
		return true
	if requirement_type != &"phase_completed":
		# Future requirement types can be added here without changing catalog
		# shape. Unsupported types remain safely unavailable.
		return false
	var progression := get_node_or_null(MAP_PROGRESSION_PATH)
	if progression == null or not progression.has_method("is_phase_completed"):
		return false
	return bool(progression.call(
		"is_phase_completed",
		StringName(requirement.get("difficulty", &"")),
		StringName(requirement.get("phase_id", &""))
	))

func _recruit_hero(hero_id: StringName, queue_presentation: bool) -> bool:
	return _roster_transaction(func() -> bool: return _commit_recruit_hero(hero_id, queue_presentation))

func _commit_recruit_hero(hero_id: StringName, queue_presentation: bool) -> bool:
	var profile := get_profile(hero_id)
	if profile == null or profile.is_unlocked:
		return false
	profile.is_unlocked = true
	if queue_presentation and not _pending_recruits.has(hero_id):
		_pending_recruits.append(hero_id)
	_save_roster()
	hero_progress_changed.emit(hero_id)
	if queue_presentation:
		recruitment_unlocked.emit(hero_id)
		pending_recruits_changed.emit()
	return true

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
	var unlocked: Array[StringName] = []
	for profile in _profiles.values():
		var hero := profile as HeroProfile
		if hero != null and hero.is_unlocked:
			unlocked.append(hero.id)
	return TeamService.can_add(_team_ids, unlocked, hero_id, MAX_TEAM_SIZE)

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
		if profile != null and profile.is_unlocked:
			party.append(profile.create_combatant())
	return party

const ROSTER_SAVE_PATH := "user://hero_roster.cfg"
var persistence_test_path := ""

func _roster_persistence_enabled() -> bool:
	return not persistence_test_path.is_empty() or (not OS.get_cmdline_args().has("--script") and not OS.get_cmdline_args().has("-s"))

func _save_roster() -> bool:
	if not _roster_persistence_enabled():
		return true
	var cfg := ConfigFile.new()
	cfg.set_value("roster", "version", 4)
	cfg.set_value("roster", "team", _team_ids)
	cfg.set_value("roster", "selected", String(_selected_hero_id))
	var unlocked: Array[StringName] = []
	for profile in get_roster():
		if profile.is_unlocked:
			unlocked.append(profile.id)
	cfg.set_value("roster", "unlocked", unlocked)
	cfg.set_value("roster", "pending_recruits", _pending_recruits)
	for profile in get_roster():
		cfg.set_value("progress", String(profile.id), [profile.level, profile.experience])
		cfg.set_value("skills", String(profile.id), {"equipped": profile.equipped_skills, "modes": profile.skill_modes})
		cfg.set_value("talents", String(profile.id), profile.talent_ranks)
	var target := SavePaths.resolve(ROSTER_SAVE_PATH) if persistence_test_path.is_empty() else persistence_test_path
	var saver := get_node_or_null("/root/SaveManager")
	var saved := bool(saver.call("save_config_atomic", cfg, target)) if saver != null else cfg.save(target) == OK
	if not saved:
		push_warning("Roster save failed: %s" % target)
	return saved

func _load_roster() -> void:
	_loaded_legacy_roster = false
	if not _roster_persistence_enabled():
		return
	var cfg := ConfigFile.new()
	if cfg.load(SavePaths.resolve(ROSTER_SAVE_PATH) if persistence_test_path.is_empty() else persistence_test_path) != OK:
		if persistence_test_path.is_empty():
			_load_legacy_skill_loadouts()
			_save_roster()
		return
	var version := int(cfg.get_value("roster", "version", 0))
	if version not in [2, 3, 4]:
		return
	_loaded_legacy_roster = version < 4
	for profile in get_roster():
		profile.is_unlocked = RecruitmentCatalog.is_starting_hero(profile.id)
	var saved_team: Variant = cfg.get_value("roster", "team", [])
	var selected: Variant = cfg.get_value("roster", "selected", "tigran")
	var saved_unlocked: Variant = cfg.get_value("roster", "unlocked", [])
	var saved_pending: Variant = cfg.get_value("roster", "pending_recruits", [])
	if not saved_team is Array or saved_team.size() > MAX_TEAM_SIZE:
		return
	if version == 4 and (not saved_unlocked is Array or not saved_pending is Array):
		return
	for id in saved_team:
		if not (id is String or id is StringName):
			return
		if get_profile(StringName(id)) == null:
			return
	if (selected is String or selected is StringName) and get_profile(StringName(selected)) == null:
		return
	for id in saved_unlocked if version == 4 else []:
		if not (id is String or id is StringName) or get_profile(StringName(id)) == null:
			return
	for id in saved_pending if version == 4 else []:
		if not (id is String or id is StringName) or get_profile(StringName(id)) == null:
			return

	var legacy_skill_cfg := ConfigFile.new()
	var legacy_loadouts: Variant = {}
	if persistence_test_path.is_empty() and legacy_skill_cfg.load(SavePaths.resolve("user://skill_loadouts.cfg")) == OK:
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

	# v2/v3 saves came from the temporary all-unlocked catalog. Retain access
	# only for heroes with evidence of player investment or actual use.
	if version < 4:
		var legacy_team_ids: Array[StringName] = []
		for raw_id in saved_team:
			var hero_id := StringName(raw_id)
			if not legacy_team_ids.has(hero_id):
				legacy_team_ids.append(hero_id)
		var legacy_selected := StringName(selected) if selected is String or selected is StringName else &""
		for profile in get_roster():
			if RecruitmentCatalog.is_starting_hero(profile.id):
				profile.is_unlocked = true
			elif legacy_team_ids.has(profile.id) or legacy_selected == profile.id or _has_legacy_hero_investment(profile):
				profile.is_unlocked = true
	else:
		var unlocked_ids: Array[StringName] = []
		for raw_id in saved_unlocked:
			var hero_id := StringName(raw_id)
			if not unlocked_ids.has(hero_id):
				unlocked_ids.append(hero_id)
		for profile in get_roster():
			profile.is_unlocked = RecruitmentCatalog.is_starting_hero(profile.id) or unlocked_ids.has(profile.id)

	_team_ids.clear()
	for raw_id in saved_team:
		var hero_id := StringName(raw_id)
		if is_unlocked(hero_id) and not _team_ids.has(hero_id):
			_team_ids.append(hero_id)
	_selected_hero_id = &"tigran"
	if (selected is String or selected is StringName) and is_unlocked(StringName(selected)):
		_selected_hero_id = StringName(selected)
	_pending_recruits.clear()
	if version == 4:
		for raw_id in saved_pending:
			var hero_id := StringName(raw_id)
			if is_unlocked(hero_id) and not _pending_recruits.has(hero_id):
				_pending_recruits.append(hero_id)
	_save_roster()

func _has_legacy_hero_investment(profile: HeroProfile) -> bool:
	if profile.level > 1 or profile.experience > 0:
		return true
	if not profile.talent_ranks.is_empty() or not profile.equipped_skills.is_empty():
		return true
	var rewards := get_node_or_null("/root/RewardManager")
	if rewards != null and rewards.has_method("get_equipment"):
		var equipped: Variant = rewards.call("get_equipment", profile.id)
		if equipped is Dictionary and not equipped.is_empty():
			return true
	var bonds := get_node_or_null("/root/BondManager")
	if bonds != null and bonds.has_method("get_xp"):
		for key in BondCatalog.DEFINITIONS:
			if String(key).split("|").has(String(profile.id)) and int(bonds.call("get_xp", key)) > 0:
				return true
	return false

func _load_legacy_skill_loadouts() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SavePaths.resolve("user://skill_loadouts.cfg")) != OK:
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
