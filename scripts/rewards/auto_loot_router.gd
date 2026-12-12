class_name AutoLootRouter
extends RefCounted

const RARITIES := ["common", "uncommon", "rare", "epic", "legendary", "mythic"]

var rules: RefCounted

func _init(rule_set: RefCounted) -> void:
	rules = rule_set

## Pure decision function. It never mutates RewardManager, inventory, reserve, or items.
## Item keys: category/type, id, slot, weapon_family, material_family, rarity, level.
## Context keys: has_inventory_space, has_reserve_space, destruction_enabled.
func evaluate(item_snapshot: Dictionary, context: Dictionary) -> Dictionary:
	if rules == null:
		return _reject("rules_unavailable")
	var ordered: Array[Dictionary] = []
	var source_rules: Array = rules.call("get_rules")
	for index in source_rules.size():
		ordered.append({"index": index, "rule": source_rules[index]})
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var rule_a: Dictionary = a["rule"]
		var rule_b: Dictionary = b["rule"]
		if int(rule_a["priority"]) == int(rule_b["priority"]):
			return int(a["index"]) < int(b["index"])
		return int(rule_a["priority"]) > int(rule_b["priority"])
	)
	for entry in ordered:
		var rule: Dictionary = entry["rule"]
		if not bool(rule["enabled"]) or not _matches(rule, item_snapshot, context):
			continue
		var rule_id := str(rule["id"])
		var destination := str(rule["destination"])
		if destination == "disassembly":
			if not bool(rules.get("destruction_enabled")) or not bool(context.get("destruction_enabled", false)) or not bool(rule["allow_destructive"]):
				return _reject("destructive_action_disabled", rule_id)
		elif destination == "inventory":
			if not context.has("has_inventory_space") or not bool(context["has_inventory_space"]):
				return _reject("inventory_full_or_unknown", rule_id)
		elif destination == "reserve":
			if not context.has("has_reserve_space") or not bool(context["has_reserve_space"]):
				return _reject("reserve_full_or_unknown", rule_id)
		return {"route": destination, "rule_id": rule_id, "reason": "matched", "matched": true}
	return _reject("no_matching_rule")

func _matches(rule: Dictionary, item: Dictionary, context: Dictionary) -> bool:
	var category := str(item.get("category", item.get("type", ""))).to_lower()
	var item_type := _item_type(item, category)
	if rule["category"] != "any" and rule["category"] != category:
		return false
	if rule["item_type"] != "any" and rule["item_type"] != item_type:
		return false
	if not _text_match(str(rule["slot"]), str(item.get("slot", item.get("equipment_slot", "")))):
		return false
	if not _text_match(str(rule["weapon_family"]), str(item.get("weapon_family", ""))):
		return false
	if not _text_match(str(rule["material_id"]), str(item.get("id", item.get("material_id", "")))):
		return false
	if not _text_match(str(rule["material_family"]), str(item.get("material_family", item.get("family", "")))):
		return false
	var rarity := _rarity_rank(item.get("rarity", -1))
	if rarity < int(rule["rarity_min"]) or rarity > int(rule["rarity_max"]):
		return false
	var level := int(item.get("level", 0))
	if level < int(rule["level_min"]):
		return false
	if int(rule["level_max"]) > 0 and level > int(rule["level_max"]):
		return false
	if not _space_match(str(rule["inventory_space"]), context, "has_inventory_space"):
		return false
	if not _space_match(str(rule["reserve_space"]), context, "has_reserve_space"):
		return false
	return true

func _item_type(item: Dictionary, category: String) -> String:
	var explicit_type := str(item.get("item_type", "")).to_lower()
	if explicit_type in ["equipment", "weapon", "material"]:
		return explicit_type
	if category == "materials" or category == "material":
		return "material"
	if category == "equipment":
		return "weapon" if str(item.get("slot", item.get("equipment_slot", ""))) == "weapon" else "equipment"
	return ""

func _text_match(expected: String, actual: String) -> bool:
	return expected.is_empty() or expected == "any" or expected == actual

func _space_match(filter: String, context: Dictionary, key: String) -> bool:
	if filter == "any":
		return true
	if not context.has(key):
		return false
	var has_space := bool(context[key])
	return has_space if filter == "has_space" else not has_space

func _rarity_rank(value: Variant) -> int:
	if value is int:
		return clampi(value, -1, 5)
	var rarity := str(value).to_lower()
	return RARITIES.find(rarity) if RARITIES.has(rarity) else -1

func _reject(reason: String, rule_id: String = "") -> Dictionary:
	return {"route": "reject", "rule_id": rule_id, "reason": reason, "matched": false}
