extends Node

const Services = preload("res://scripts/core/service_access.gd")

const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")

const Core = preload("res://scripts/build_presets/build_preset_manager.gd")
const TRANSACTION_PATHS: Array[String] = ["user://hero_roster.cfg", "user://economy.cfg"]
const TalentCatalog = preload("res://scripts/heroes/talent_catalog.gd")

var _core = Core.new()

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
	_core.configure(Services.resolve(self, &"HeroRoster"), Services.resolve(self, &"RewardManager"), Services.resolve(self, &"SaveManager"))
	_core.set_apply_handler(Callable(self, "_apply_atomically"))

func list_presets(hero_id: StringName) -> Array[Dictionary]:
	return _core.list_presets(hero_id)

func get_preset(hero_id: StringName, preset_id: StringName) -> Dictionary:
	return _core.get_preset(hero_id, preset_id)

func create_from_current(hero_id: StringName, preset_name: String) -> Dictionary:
	return _core.create_from_current(hero_id, preset_name)

func update_from_current(hero_id: StringName, preset_id: StringName) -> Dictionary:
	return _core.update_from_current(hero_id, preset_id)

func rename_preset(hero_id: StringName, preset_id: StringName, preset_name: String) -> Dictionary:
	return _core.rename_preset(hero_id, preset_id, preset_name)

func duplicate_preset(hero_id: StringName, preset_id: StringName, preset_name: String) -> Dictionary:
	return _core.duplicate_preset(hero_id, preset_id, preset_name)

func delete_preset(hero_id: StringName, preset_id: StringName) -> bool:
	return _core.delete_preset(hero_id, preset_id)

func preview_apply(hero_id: StringName, preset_id: StringName) -> Dictionary:
	return _core.preview_apply(hero_id, preset_id)

func apply_preset(hero_id: StringName, preset_id: StringName) -> Dictionary:
	return _core.apply_preset(hero_id, preset_id)

func _apply_atomically(hero_id: StringName, preset: Dictionary, preview: Dictionary) -> Dictionary:
	var roster := Services.resolve(self, &"HeroRoster")
	var rewards := Services.resolve(self, &"RewardManager")
	var saver := Services.resolve(self, &"SaveManager")
	if roster == null or rewards == null or saver == null:
		return {"ok": false, "error": "systems_unavailable"}
	var operation := func() -> Dictionary:
		return {"ok": _apply_loadout(hero_id, preset)}
	var result: Dictionary = saver.call("transaction", "build-preset-%s-%d" % [String(hero_id), Time.get_ticks_usec()], SavePaths.resolve_many(PackedStringArray(TRANSACTION_PATHS)), operation)
	if not bool(result.get("ok", false)):
		rewards.call("_load_economy")
		roster.call("_load_roster")
		return {"ok": false, "error": str(result.get("error", "transaction_failed")), "preview": preview}
	roster.emit_signal("hero_progress_changed", hero_id)
	return {"ok": true, "preview": preview}

func _apply_loadout(hero_id: StringName, preset: Dictionary) -> bool:
	var roster := Services.resolve(self, &"HeroRoster")
	var rewards := Services.resolve(self, &"RewardManager")
	var profile = roster.call("get_profile", hero_id)
	if profile == null:
		return false
	var desired_talents: Dictionary = preset.get("talents", {})
	if profile.talent_ranks != desired_talents:
		if not bool(roster.call("reset_talents", hero_id)):
			return false
		for talent_id in TalentCatalog.DEFINITIONS:
			for _rank in range(int(desired_talents.get(talent_id, 0))):
				if not bool(roster.call("invest_talent", hero_id, talent_id)):
					return false
	if not bool(roster.call("set_equipped_skills", hero_id, preset.get("skills", []))):
		return false
	for raw_skill in preset.get("skills", []):
		var skill_id := StringName(raw_skill)
		if not bool(roster.call("set_skill_mode", hero_id, skill_id, bool(preset.get("skill_modes", {}).get(String(skill_id), true)))):
			return false
	var current: Dictionary = rewards.call("get_equipment", hero_id)
	var desired: Dictionary = preset.get("equipment", {})
	for slot in current:
		if StringName(current[slot]) != StringName(desired.get(slot, &"")):
			if not bool(rewards.call("unequip_item", hero_id, StringName(slot))):
				return false
	for slot in desired:
		var item_id := StringName(desired[slot])
		if StringName(rewards.call("get_equipment", hero_id).get(slot, &"")) != item_id:
			if not bool(rewards.call("equip_item", hero_id, item_id)):
				return false
	return true
