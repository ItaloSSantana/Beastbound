extends SceneTree

const RulesScript = preload("res://scripts/rewards/auto_loot_rules.gd")
const RouterScript = preload("res://scripts/rewards/auto_loot_router.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var path := "user://auto_loot_rules_test.cfg"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var rules: RefCounted = RulesScript.new(path)
	rules.call("set_destruction_enabled", false)
	var router: RefCounted = RouterScript.new(rules)
	var context := {
		"has_inventory_space": true,
		"has_reserve_space": true,
		"destruction_enabled": false,
	}
	var item := {
		"id": "gear_sword_1",
		"category": "equipment",
		"item_type": "weapon",
		"slot": "weapon",
		"weapon_family": "sword",
		"rarity": "legendary",
		"level": 25,
	}
	_check(router.evaluate(item, context)["route"] == "reject", "empty rules reject by default")

	_check(bool(rules.call("set_rules", [
		{"id": "gear_to_inventory", "priority": 10, "category": "equipment", "destination": "inventory", "inventory_space": "has_space"},
		{"id": "legendary_swords_to_reserve", "priority": 50, "category": "equipment", "item_type": "weapon", "slot": "weapon", "weapon_family": "sword", "rarity_min": 4, "rarity_max": 5, "level_min": 20, "destination": "reserve", "reserve_space": "has_space"},
	])), "valid ordered rules are accepted")
	var decision: Dictionary = router.call("evaluate", item, context)
	_check(decision.get("route") == "reserve" and decision.get("rule_id") == "legendary_swords_to_reserve", "priority plus type, slot, weapon family, rarity and level choose reserve")

	var different_family := item.duplicate(true)
	different_family["weapon_family"] = "staff"
	decision = router.call("evaluate", different_family, context)
	_check(decision.get("route") == "inventory" and decision.get("rule_id") == "gear_to_inventory", "nonmatching family falls through to the lower priority rule")

	var full_context := {"has_inventory_space": false, "has_reserve_space": true, "destruction_enabled": false}
	_check(bool(rules.call("set_rules", [
		{"id": "inventory_only_with_room", "priority": 20, "category": "equipment", "destination": "inventory", "inventory_space": "has_space"},
		{"id": "fallback_reserve_when_full", "priority": 10, "category": "equipment", "destination": "reserve", "inventory_space": "no_space", "reserve_space": "has_space"},
	])), "capacity fallback rules are accepted")
	decision = router.call("evaluate", item, full_context)
	_check(decision.get("route") == "reserve", "capacity criteria allow explicit inventory-to-reserve fallback")
	full_context["has_reserve_space"] = false
	decision = router.call("evaluate", item, full_context)
	_check(decision.get("route") == "reject" and decision.get("reason") == "no_matching_rule", "full inventory and reserve do not invent a destination")

	_check(bool(rules.call("set_rules", [{"id": "destroy", "priority": 1, "category": "equipment", "destination": "disassembly", "allow_destructive": true}])), "destructive rule may be configured explicitly")
	context["destruction_enabled"] = true
	decision = router.call("evaluate", item, context)
	_check(decision.get("route") == "reject" and decision.get("reason") == "destructive_action_disabled", "destruction remains blocked until the separate global safety gate is enabled")
	rules.call("set_destruction_enabled", true)
	decision = router.call("evaluate", item, context)
	_check(decision.get("route") == "disassembly" and decision.get("rule_id") == "destroy", "disassembly requires explicit rule and global confirmation")

	_check(not bool(rules.call("set_rules", [{"id": "bad", "destination": "destroy_everything", "rarity_min": 5, "rarity_max": 2}])), "invalid destination and range are rejected")
	_check(bool(rules.call("upsert_rule", {"id": "destroy", "priority": 1, "category": "equipment", "destination": "disassembly", "allow_destructive": true})), "rule replacement preserves a stable identifier")
	_check(bool(rules.call("save_rules")), "rules and safety gate save to an isolated path")
	var loaded: RefCounted = RulesScript.new(path)
	_check(bool(loaded.get("destruction_enabled")), "explicit destruction gate persists")
	var loaded_rules: Array = loaded.call("get_rules")
	_check(loaded_rules.size() == 1 and loaded_rules[0]["id"] == "destroy", "rule definitions persist and load")

	var corrupted_path := "user://auto_loot_rules_corrupt_test.cfg"
	if FileAccess.file_exists(corrupted_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(corrupted_path))
	var corrupt := ConfigFile.new()
	corrupt.set_value("auto_loot", "version", 1)
	corrupt.set_value("auto_loot", "rules", [{"id": "invalid", "destination": "delete"}])
	corrupt.set_value("auto_loot", "destruction_enabled", true)
	_check(corrupt.save(corrupted_path) == OK, "corrupt rule fixture is written in the ignored test directory")
	var safe_default: RefCounted = RulesScript.new(corrupted_path)
	_check((safe_default.call("get_rules") as Array).is_empty() and not bool(safe_default.get("destruction_enabled")), "invalid persisted data fails closed to safe defaults")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(corrupted_path))
	_finish()

func _check(ok: bool, description: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", description])
	if not ok:
		failures += 1
		push_error(description)

func _finish() -> void:
	print("Auto Loot Rules: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)
