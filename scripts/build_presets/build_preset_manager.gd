class_name BuildPresetManager
extends RefCounted

const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")

## Persistent per-hero loadout snapshots. Apply only through an injected
## coordinator capable of atomically saving roster and economy domains.
const SAVE_VERSION := 1
const DEFAULT_SAVE_PATH := "user://build_presets.cfg"
const MAX_NAME_LENGTH := 32
const DEFAULT_MAX_PER_HERO := 3
const Catalog = preload("res://scripts/rewards/item_catalog.gd")
const SkillCatalog = preload("res://scripts/combat/skill_catalog.gd")
const TalentCatalog = preload("res://scripts/heroes/talent_catalog.gd")
const Comparison = preload("res://scripts/rewards/equipment_comparison.gd")
const HeroProfileScript = preload("res://scripts/heroes/hero_profile.gd")
const HeroRosterScript = preload("res://scripts/heroes/hero_roster.gd")

var save_path := DEFAULT_SAVE_PATH
var max_presets_per_hero := DEFAULT_MAX_PER_HERO
var hero_roster: Node
var reward_manager: Node
var save_manager: Node
var last_load_error := ""
var apply_handler: Callable
var _presets: Dictionary = {}
var _next_id := 1

func configure(roster: Node, rewards: Node, saver: Node = null, file_path: String = DEFAULT_SAVE_PATH) -> void:
	hero_roster = roster
	reward_manager = rewards
	save_manager = saver
	save_path = SavePaths.resolve(file_path if not file_path.is_empty() else DEFAULT_SAVE_PATH)
	load_state()

func set_apply_handler(handler: Callable) -> void:
	apply_handler = handler

func load_state() -> bool:
	last_load_error = ""
	_presets.clear()
	_next_id = 1
	var config := ConfigFile.new()
	var error := config.load(save_path)
	if error == ERR_FILE_NOT_FOUND:
		return true
	if error != OK or int(config.get_value("build_presets", "version", -1)) != SAVE_VERSION:
		last_load_error = "invalid_save"
		return false
	var raw: Variant = config.get_value("build_presets", "heroes", {})
	if not raw is Dictionary:
		last_load_error = "invalid_schema"
		return false
	_next_id = maxi(1, int(config.get_value("build_presets", "next_id", 1)))
	for raw_hero in raw:
		var hero_id := StringName(raw_hero)
		if hero_id == &"" or not raw[raw_hero] is Array:
			last_load_error = "invalid_hero_entry"
			_presets.clear()
			return false
		var rows: Array[Dictionary] = []
		for candidate in raw[raw_hero]:
			if not candidate is Dictionary:
				continue
			var sanitized := _sanitize_preset(candidate, hero_id)
			if sanitized.is_empty() or rows.size() >= maxi(1, max_presets_per_hero):
				continue
			rows.append(sanitized)
		_presets[hero_id] = rows
	return true

func list_presets(hero_id: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for row in _presets.get(hero_id, []):
		result.append((row as Dictionary).duplicate(true))
	return result

func get_preset(hero_id: StringName, preset_id: StringName) -> Dictionary:
	for row in _presets.get(hero_id, []):
		if StringName(row.get("preset_id", &"")) == preset_id:
			return (row as Dictionary).duplicate(true)
	return {}

func create_from_current(hero_id: StringName, raw_name: String) -> Dictionary:
	var validation := _validate_name(raw_name)
	if not bool(validation.get("ok", false)):
		return validation
	if not _has_capacity(hero_id):
		return {"ok": false, "error": "preset_limit"}
	var snapshot := _capture_current(hero_id)
	if not bool(snapshot.get("ok", false)):
		return snapshot
	snapshot.erase("ok")
	var now := int(Time.get_unix_time_from_system())
	var preset_id := StringName("%s_%06d" % [String(hero_id), _next_id])
	_next_id += 1
	snapshot.merge({"preset_id": preset_id, "name": validation["name"], "created_at": now, "updated_at": now}, true)
	var rows := _rows(hero_id)
	rows.append(snapshot)
	_presets[hero_id] = rows
	if not _save_state():
		rows.pop_back()
		_next_id -= 1
		return {"ok": false, "error": "save_failed"}
	return {"ok": true, "preset": snapshot.duplicate(true)}

func update_from_current(hero_id: StringName, preset_id: StringName) -> Dictionary:
	var index := _find_index(hero_id, preset_id)
	if index < 0:
		return {"ok": false, "error": "preset_missing"}
	var snapshot := _capture_current(hero_id)
	if not bool(snapshot.get("ok", false)):
		return snapshot
	snapshot.erase("ok")
	var rows := _rows(hero_id)
	var old: Dictionary = rows[index].duplicate(true)
	snapshot.merge({"preset_id": preset_id, "name": old.get("name", "Preset"), "created_at": old.get("created_at", 0), "updated_at": int(Time.get_unix_time_from_system())}, true)
	rows[index] = snapshot
	_presets[hero_id] = rows
	if not _save_state():
		rows[index] = old
		return {"ok": false, "error": "save_failed"}
	return {"ok": true, "preset": snapshot.duplicate(true)}

func rename_preset(hero_id: StringName, preset_id: StringName, raw_name: String) -> Dictionary:
	var validation := _validate_name(raw_name)
	if not bool(validation.get("ok", false)):
		return validation
	var index := _find_index(hero_id, preset_id)
	if index < 0:
		return {"ok": false, "error": "preset_missing"}
	var rows := _rows(hero_id)
	var old_name: String = str(rows[index].get("name", ""))
	rows[index]["name"] = validation["name"]
	rows[index]["updated_at"] = int(Time.get_unix_time_from_system())
	_presets[hero_id] = rows
	if not _save_state():
		rows[index]["name"] = old_name
		return {"ok": false, "error": "save_failed"}
	return {"ok": true, "preset": rows[index].duplicate(true)}

func duplicate_preset(hero_id: StringName, preset_id: StringName, raw_name: String) -> Dictionary:
	var validation := _validate_name(raw_name)
	if not bool(validation.get("ok", false)):
		return validation
	if not _has_capacity(hero_id):
		return {"ok": false, "error": "preset_limit"}
	var source := get_preset(hero_id, preset_id)
	if source.is_empty():
		return {"ok": false, "error": "preset_missing"}
	var now := int(Time.get_unix_time_from_system())
	var new_id := StringName("%s_%06d" % [String(hero_id), _next_id])
	_next_id += 1
	var duplicate := source.duplicate(true)
	duplicate["preset_id"] = new_id
	duplicate["name"] = validation["name"]
	duplicate["created_at"] = now
	duplicate["updated_at"] = now
	var rows := _rows(hero_id)
	rows.append(duplicate)
	_presets[hero_id] = rows
	if not _save_state():
		rows.pop_back()
		_next_id -= 1
		return {"ok": false, "error": "save_failed"}
	return {"ok": true, "preset": duplicate.duplicate(true)}

func delete_preset(hero_id: StringName, preset_id: StringName) -> bool:
	var index := _find_index(hero_id, preset_id)
	if index < 0:
		return false
	var rows := _rows(hero_id)
	var removed: Dictionary = rows[index]
	rows.remove_at(index)
	_presets[hero_id] = rows
	if not _save_state():
		rows.insert(index, removed)
		return false
	return true

func preview_apply(hero_id: StringName, preset_id: StringName) -> Dictionary:
	var preset := get_preset(hero_id, preset_id)
	if preset.is_empty():
		return {"ok": false, "can_apply": false, "errors": ["preset_missing"]}
	var profile: HeroProfile = hero_roster.call("get_profile", hero_id) if hero_roster != null and hero_roster.has_method("get_profile") else null
	if profile == null or not profile.is_unlocked:
		return {"ok": false, "can_apply": false, "errors": ["hero_locked"]}
	var errors := _validate_snapshot(hero_id, profile, preset)
	if not errors.is_empty():
		return {"ok": false, "can_apply": false, "errors": errors, "preset": preset}
	var candidate := _candidate_profile(profile, preset)
	var current_equipment: Dictionary = reward_manager.call("get_equipment", hero_id)
	var before := Comparison._resolve_slots(profile, current_equipment)
	var after := Comparison._resolve_slots(candidate, preset.get("equipment", {}))
	var changes := _describe_changes(hero_id, profile, preset)
	var cost := int(changes.get("talent_reset_cost", 0))
	var currency := int(reward_manager.call("get_currency_balance")) if reward_manager.has_method("get_currency_balance") else 0
	if cost > currency:
		errors.append("insufficient_talent_reset_currency:%d:%d" % [cost, currency])
	return {"ok": errors.is_empty(), "can_apply": errors.is_empty(), "errors": errors, "preset": preset, "before": before, "after": after, "delta": _delta(before, after), "changes": changes, "currency_balance": currency}

## No partial-application fallback exists. The integrating caller must provide
## a handler that validates and commits roster + economy in one SaveManager transaction.
func apply_preset(hero_id: StringName, preset_id: StringName) -> Dictionary:
	var preview := preview_apply(hero_id, preset_id)
	if not bool(preview.get("can_apply", false)):
		return {"ok": false, "error": "preset_incompatible", "preview": preview}
	if not apply_handler.is_valid():
		return {"ok": false, "error": "atomic_apply_unavailable", "preview": preview}
	var result: Variant = apply_handler.call(hero_id, preview["preset"].duplicate(true), preview.duplicate(true))
	return result if result is Dictionary else {"ok": false, "error": "invalid_apply_result"}

func _capture_current(hero_id: StringName) -> Dictionary:
	if hero_roster == null or reward_manager == null:
		return {"ok": false, "error": "systems_unavailable"}
	var profile: HeroProfile = hero_roster.call("get_profile", hero_id) as HeroProfile
	if profile == null or not profile.is_unlocked:
		return {"ok": false, "error": "hero_locked"}
	var equipment: Dictionary = reward_manager.call("get_equipment", hero_id)
	var modes: Dictionary = {}
	for skill_id in profile.equipped_skills:
		modes[String(skill_id)] = bool(profile.skill_modes.get(skill_id, true))
	return {"ok": true, "hero_id": hero_id, "equipment": _normalize_equipment(equipment), "talents": profile.talent_ranks.duplicate(true), "skills": _normalize_ids(profile.equipped_skills), "skill_modes": modes}

func _validate_snapshot(hero_id: StringName, profile: HeroProfile, preset: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if StringName(preset.get("hero_id", &"")) != hero_id:
		errors.append("wrong_hero")
	var talents: Variant = preset.get("talents", {})
	if not talents is Dictionary or TalentCatalog.sanitize(talents, profile.talent_budget_level()) != talents:
		errors.append("talents_locked_or_invalid")
	var skills: Variant = preset.get("skills", [])
	if not skills is Array or skills.size() > 2:
		errors.append("skills_invalid")
	else:
		var seen_skills: Array[StringName] = []
		for raw_skill in skills:
			var skill_id := StringName(raw_skill)
			if seen_skills.has(skill_id) or SkillCatalog.get_skill(skill_id, hero_id, talents).is_empty() or not TalentCatalog.active_unlocked(talents, skill_id):
				errors.append("skill_locked_or_missing:%s" % String(skill_id))
			else:
				seen_skills.append(skill_id)
	var modes: Variant = preset.get("skill_modes", {})
	if not modes is Dictionary:
		errors.append("skill_modes_invalid")
	else:
		for raw_skill in modes:
			if StringName(raw_skill) not in skills or not modes[raw_skill] is bool:
				errors.append("skill_mode_unavailable:%s" % str(raw_skill))
	var equipment: Variant = preset.get("equipment", {})
	if not equipment is Dictionary:
		errors.append("equipment_invalid")
		return errors
	var seen_items: Array[StringName] = []
	for raw_slot in equipment:
		var item_id := StringName(equipment[raw_slot])
		var slot := StringName(raw_slot)
		var item := Catalog.get_item(item_id)
		if item == null or item.category != "equipment" or item.equipment_slot != slot:
			errors.append("equipment_missing_or_slot_changed:%s" % String(item_id))
			continue
		if seen_items.has(item_id):
			errors.append("duplicate_equipment:%s" % String(item_id))
		seen_items.append(item_id)
		if not Catalog.compatible_with(item_id, hero_id):
			errors.append("equipment_incompatible:%s" % String(item_id))
		var owner := StringName(reward_manager.call("get_equipment_owner", item_id)) if reward_manager.has_method("get_equipment_owner") else &""
		var own_current: Dictionary = reward_manager.call("get_equipment", hero_id)
		var already_on_hero := item_id in own_current.values()
		var quantity := int(reward_manager.call("get_item_quantity", item_id)) if reward_manager.has_method("get_item_quantity") else 0
		if (owner != &"" and owner != hero_id) or (quantity <= 0 and not already_on_hero):
			errors.append("equipment_unavailable_or_owned:%s" % String(item_id))
	if equipment.has(&"weapon") and Catalog.is_two_handed(StringName(equipment[&"weapon"])) and equipment.has(&"offhand"):
		errors.append("two_handed_offhand_conflict")
	return errors

func _candidate_profile(profile: HeroProfile, preset: Dictionary) -> HeroProfile:
	var candidate: HeroProfile = HeroProfileScript.new(profile.id, profile.display_name, profile.hero_class, profile.is_unlocked, profile.base_hp, profile.max_hp, profile.base_attack, profile.base_defense, profile.attack_speed, profile.level, profile.experience)
	candidate.attribute_modifiers = profile.attribute_modifiers.duplicate(true)
	candidate.attribute_modifiers.erase("equipment")
	candidate.talent_ranks = TalentCatalog.sanitize(preset.get("talents", {}), candidate.talent_budget_level())
	candidate.attribute_modifiers["skills"] = TalentCatalog.modifiers(candidate.talent_ranks, profile.id)
	candidate.equipped_skills.clear()
	for raw_skill in preset.get("skills", []):
		candidate.equipped_skills.append(StringName(raw_skill))
	candidate.skill_modes.clear()
	for raw_skill in preset.get("skills", []):
		candidate.skill_modes[StringName(raw_skill)] = bool(preset.get("skill_modes", {}).get(raw_skill, true))
	return candidate

func _describe_changes(hero_id: StringName, profile: HeroProfile, preset: Dictionary) -> Dictionary:
	var current_equipment: Dictionary = reward_manager.call("get_equipment", hero_id)
	var reset_cost := 0 if profile.talent_ranks == preset["talents"] else HeroRosterScript.TALENT_RESET_COST
	return {"equipment_before": current_equipment.duplicate(true), "equipment_after": preset["equipment"].duplicate(true), "talents_before": profile.talent_ranks.duplicate(true), "talents_after": preset["talents"].duplicate(true), "skills_before": _normalize_ids(profile.equipped_skills), "skills_after": preset["skills"].duplicate(), "skill_modes_before": profile.skill_modes.duplicate(true), "skill_modes_after": preset["skill_modes"].duplicate(true), "talent_reset_cost": reset_cost}

func _delta(before: Dictionary, after: Dictionary) -> Dictionary:
	var result := {}
	for key in after:
		var change := float(after[key]) - float(before.get(key, 0.0))
		if not is_zero_approx(change):
			result[key] = change
	return result

func _normalize_equipment(raw: Dictionary) -> Dictionary:
	var result := {}
	for slot in raw:
		var item_id := StringName(raw[slot])
		if item_id != &"":
			result[StringName(slot)] = item_id
	return result

func _normalize_ids(raw: Array) -> Array[StringName]:
	var result: Array[StringName] = []
	for value in raw:
		result.append(StringName(value))
	return result

func _validate_name(raw: String) -> Dictionary:
	var name := raw.strip_edges()
	if name.is_empty() or name.length() > MAX_NAME_LENGTH:
		return {"ok": false, "error": "invalid_name"}
	return {"ok": true, "name": name}

func _has_capacity(hero_id: StringName) -> bool:
	return _rows(hero_id).size() < maxi(1, max_presets_per_hero)

func _find_index(hero_id: StringName, preset_id: StringName) -> int:
	var rows: Array = _presets.get(hero_id, [])
	for index in range(rows.size()):
		if StringName(rows[index].get("preset_id", &"")) == preset_id:
			return index
	return -1

func _rows(hero_id: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var raw: Variant = _presets.get(hero_id, [])
	if raw is Array:
		for row in raw:
			if row is Dictionary:
				result.append(row)
	_presets[hero_id] = result
	return result

func _sanitize_preset(raw: Dictionary, hero_id: StringName) -> Dictionary:
	var preset_id := StringName(raw.get("preset_id", &""))
	var name_check := _validate_name(str(raw.get("name", "")))
	if preset_id == &"" or not bool(name_check.get("ok", false)) or StringName(raw.get("hero_id", hero_id)) != hero_id:
		return {}
	if not raw.get("equipment", {}) is Dictionary or not raw.get("talents", {}) is Dictionary or not raw.get("skills", []) is Array or not raw.get("skill_modes", {}) is Dictionary:
		return {}
	var result := raw.duplicate(true)
	result["preset_id"] = preset_id
	result["hero_id"] = hero_id
	result["name"] = name_check["name"]
	result["equipment"] = _normalize_equipment(raw.get("equipment", {}))
	result["skills"] = _normalize_ids(raw.get("skills", []))
	result["talents"] = raw.get("talents", {}).duplicate(true)
	result["skill_modes"] = raw.get("skill_modes", {}).duplicate(true)
	return result

func _save_state() -> bool:
	var config := ConfigFile.new()
	config.set_value("build_presets", "version", SAVE_VERSION)
	config.set_value("build_presets", "next_id", _next_id)
	config.set_value("build_presets", "heroes", _presets)
	if save_manager != null and save_manager.has_method("save_config_atomic"):
		return bool(save_manager.call("save_config_atomic", config, save_path))
	return config.save(save_path) == OK
