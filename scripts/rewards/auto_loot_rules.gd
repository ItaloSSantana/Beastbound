class_name AutoLootRules
extends RefCounted

const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")

## Persistent, data-only rules for automatic loot decisions. No rule is active by default.
const SAVE_PATH := "user://auto_loot_rules.cfg"
const SAVE_VERSION := 1
const MAX_RULES := 128
const DESTINATIONS := [&"inventory", &"reserve", &"disassembly"]
const CATEGORIES := [&"any", &"equipment", &"materials"]
const ITEM_TYPES := [&"any", &"equipment", &"weapon", &"material"]
const SPACE_FILTERS := [&"any", &"has_space", &"no_space"]

var persistence_test_path := ""
var destruction_enabled := false
var _rules: Array[Dictionary] = []

func _init(path_override: String = "", load_immediately: bool = true) -> void:
	persistence_test_path = path_override
	if load_immediately:
		load_rules()

func get_rules() -> Array[Dictionary]:
	var copy: Array[Dictionary] = []
	for rule in _rules:
		copy.append(rule.duplicate(true))
	return copy

func set_rules(candidate_rules: Array) -> bool:
	if candidate_rules.size() > MAX_RULES:
		return false
	var sanitized: Array[Dictionary] = []
	var seen_ids := {}
	for index in candidate_rules.size():
		var candidate: Variant = candidate_rules[index]
		if not candidate is Dictionary:
			return false
		var rule := _sanitize_rule(candidate, index)
		if rule.is_empty() or seen_ids.has(rule["id"]):
			return false
		seen_ids[rule["id"]] = true
		sanitized.append(rule)
	_rules = sanitized
	return true

func upsert_rule(rule: Dictionary) -> bool:
	var sanitized := _sanitize_rule(rule, _rules.size())
	if sanitized.is_empty():
		return false
	var next := get_rules()
	for index in next.size():
		if next[index]["id"] == sanitized["id"]:
			next[index] = sanitized
			return set_rules(next)
	if next.size() >= MAX_RULES:
		return false
	next.append(sanitized)
	return set_rules(next)

func remove_rule(rule_id: String) -> bool:
	var next := get_rules()
	for index in range(next.size() - 1, -1, -1):
		if next[index]["id"] == rule_id:
			next.remove_at(index)
			_rules = next
			return true
	return false

func set_destruction_enabled(enabled: bool) -> void:
	destruction_enabled = enabled

func save_rules() -> bool:
	if not _persistence_enabled():
		return true
	var config := ConfigFile.new()
	config.set_value("auto_loot", "version", SAVE_VERSION)
	config.set_value("auto_loot", "destruction_enabled", destruction_enabled)
	config.set_value("auto_loot", "rules", _rules)
	var target := _save_target()
	var tree := Engine.get_main_loop() as SceneTree
	var saver: Node = tree.root.get_node_or_null("SaveManager") if tree != null else null
	return bool(saver.call("save_config_atomic", config, target)) if saver != null else config.save(target) == OK

func load_rules() -> bool:
	if not _persistence_enabled():
		return false
	var config := ConfigFile.new()
	if config.load(_save_target()) != OK:
		return false
	if int(config.get_value("auto_loot", "version", 0)) != SAVE_VERSION:
		return false
	var raw_rules: Variant = config.get_value("auto_loot", "rules", [])
	var raw_destruction: Variant = config.get_value("auto_loot", "destruction_enabled", false)
	if not raw_rules is Array or not raw_destruction is bool:
		return false
	var previous_rules := _rules
	if not set_rules(raw_rules):
		_rules = previous_rules
		return false
	destruction_enabled = raw_destruction
	return true

func _persistence_enabled() -> bool:
	return not persistence_test_path.is_empty() or (not OS.get_cmdline_args().has("--script") and not OS.get_cmdline_args().has("-s"))

func _save_target() -> String:
	return SavePaths.resolve(SAVE_PATH) if persistence_test_path.is_empty() else persistence_test_path

func _sanitize_rule(raw: Dictionary, fallback_index: int) -> Dictionary:
	var id := str(raw.get("id", "")).strip_edges()
	var destination := StringName(raw.get("destination", &""))
	var category := StringName(raw.get("category", &"any"))
	var item_type := StringName(raw.get("item_type", &"any"))
	var inventory_space := StringName(raw.get("inventory_space", &"any"))
	var reserve_space := StringName(raw.get("reserve_space", &"any"))
	var rarity_min := int(raw.get("rarity_min", -1))
	var rarity_max := int(raw.get("rarity_max", 5))
	var level_min := int(raw.get("level_min", 0))
	var level_max := int(raw.get("level_max", 0))
	var priority: Variant = raw.get("priority", fallback_index)
	if id.is_empty() or destination not in DESTINATIONS or category not in CATEGORIES or item_type not in ITEM_TYPES:
		return {}
	if inventory_space not in SPACE_FILTERS or reserve_space not in SPACE_FILTERS:
		return {}
	if not priority is int or rarity_min < -1 or rarity_max > 5 or rarity_min > rarity_max or level_min < 0 or level_max < 0:
		return {}
	if level_max > 0 and level_min > level_max:
		return {}
	return {
		"id": id,
		"enabled": bool(raw.get("enabled", true)),
		"priority": priority,
		"category": String(category),
		"item_type": String(item_type),
		"slot": str(raw.get("slot", "")),
		"weapon_family": str(raw.get("weapon_family", "")),
		"material_id": str(raw.get("material_id", "")),
		"material_family": str(raw.get("material_family", "")),
		"rarity_min": rarity_min,
		"rarity_max": rarity_max,
		"level_min": level_min,
		"level_max": level_max,
		"inventory_space": String(inventory_space),
		"reserve_space": String(reserve_space),
		"destination": String(destination),
		"allow_destructive": bool(raw.get("allow_destructive", false)),
	}
