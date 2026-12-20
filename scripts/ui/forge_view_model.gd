extends RefCounted
const Catalog = preload("res://scripts/rewards/item_catalog.gd")
const ForgeRecipes = preload("res://scripts/ui/forge_catalog.gd")
var _rewards: Node
func configure(rewards: Node) -> void:
	_rewards = rewards

func compatible(id: StringName, selected: Array[StringName]) -> bool:
	if not bool(_rewards.call("reforge_eligible", id)):
		return false
	if selected.is_empty():
		return true
	var first: Dictionary = Catalog.instances.get(selected[0], {})
	var data: Dictionary = Catalog.instances.get(id, {})
	return Catalog.template_for(id) == Catalog.template_for(selected[0]) and int(data.get("rarity", -1)) == int(first.get("rarity", -2))

func get_crafting_recipes() -> Array[Dictionary]:
	var recipes: Variant = ForgeRecipes.get_recipes()
	if _rewards.has_method("get_crafting_recipes"):
		recipes = _rewards.call("get_crafting_recipes")
	if not recipes is Array:
		return []
	var result: Array[Dictionary] = []
	for entry in recipes:
		if entry is Dictionary and not StringName(entry.get("id", &"")).is_empty():
			result.append(entry.duplicate(true))
	return result

func recipe_cost_summary(recipe: Dictionary) -> String:
	var costs := PackedStringArray()
	var materials: Variant = recipe.get("materials", {})
	if materials is Dictionary:
		for material_id in materials:
			var item := Catalog.get_item(StringName(material_id))
			costs.append("%s ×%d" % [item.display_name if item != null else String(material_id), int(materials[material_id])])
	var currency_cost := int(recipe.get("currency_cost", 0))
	if currency_cost > 0:
		costs.append("%d moedas" % currency_cost)
	if bool(recipe.get("provisional", false)):
		costs.append("Valores provisórios")
	return " · ".join(costs)

func format_materials(materials: Variant) -> String:
	if not materials is Dictionary or materials.is_empty():
		return "Sem materiais retornados"
	var entries := PackedStringArray()
	for material_id in materials:
		var item := Catalog.get_item(StringName(material_id))
		entries.append("%s ×%d" % [item.display_name if item != null else String(material_id), int(materials[material_id])])
	return " · ".join(entries)

func format_possible_attributes(recipe: Dictionary) -> String:
	var attributes: Variant = recipe.get("possible_attributes", [])
	if not attributes is Array or attributes.is_empty():
		return "Ver resultado da geração"
	var names := PackedStringArray()
	for attribute in attributes:
		names.append(str(attribute))
	return " · ".join(names)

func craft_result_name(result: Dictionary, recipe: Dictionary) -> String:
	var item_id := StringName(result.get("item_id", recipe.get("output", &"")))
	var item := Catalog.get_item(item_id)
	return item.display_name if item != null else String(recipe.get("name", item_id))

func disassembly_protection_reason(id: StringName) -> String:
	if not _rewards.has_method("is_item_locked") or not _rewards.has_method("equipped_count"):
		return "Proteção indisponível"
	if bool(_rewards.call("is_item_locked", id)):
		return "Bloqueado"
	if int(_rewards.call("equipped_count", id)) > 0:
		return "Equipado"
	return ""

func preview_reforge(ids: Array) -> Dictionary:
	return _rewards.call("preview_reforge", ids)

func reforge_items(ids: Array, guaranteed: String) -> Dictionary:
	return _rewards.call("reforge_items", ids, guaranteed)

func preview_craft(id: StringName) -> Dictionary:
	return _rewards.call("preview_craft", id)

func craft_item(id: StringName) -> Dictionary:
	return _rewards.call("craft_item", id)

func preview_disassembly(ids: Array) -> Dictionary:
	return _rewards.call("preview_disassembly", ids)

func disassemble_items(ids: Array) -> Dictionary:
	return _rewards.call("disassemble_items", ids)

func preview_enhancement(id: StringName) -> Dictionary:
	return _rewards.call("preview_enhancement", id)

func enhance_item(id: StringName, expected: int) -> Dictionary:
	return _rewards.call("enhance_item", id, expected)
