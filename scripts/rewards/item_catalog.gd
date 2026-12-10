class_name ItemCatalog
extends RefCounted

const ITEM_DEFINITIONS := {
	&"training_accessory": {
		"name": "Amuleto de treino",
		"description": "Amuleto simples de proteção.",
		"category": "equipment",
		"icon": "res://skill_tree_ui/figma/Components/beastbound/skill_atlas/icons/spark.svg",
		"slot": &"accessory",
		"modifiers": {"hp": 40.0},
	},
	&"slime_jelly": {
		"name": "Gelatina de Slime",
		"description": "Uma gelatina translúcida deixada por um Slime.",
		"category": "materials",
		"icon": "res://inventory_ui/Components/beastbound/materials/slime.svg",
	},
	&"mushroom_spore": {
		"name": "Esporo de Cogumelo",
		"description": "Um esporo brilhante deixado por um Cogumelo.",
		"category": "materials",
		"icon": "res://inventory_ui/Components/beastbound/materials/spore.svg",
	},
	&"training_sword": {
		"name": "Espada de treino",
		"description": "Arma simples para treinamento.",
		"category": "equipment",
		"icon": "res://inventory_ui/Components/beastbound/item_system/icons/sword.svg",
		"slot": &"weapon",
		"modifiers": {"physical": 12.0},
	},
	&"training_staff": {
		"name": "Foco de treino",
		"description": "Foco simples para praticar magia.",
		"category": "equipment",
		"icon": "res://skill_tree_ui/figma/Components/beastbound/skill_atlas/icons/spark.svg",
		"slot": &"weapon",
		"modifiers": {"magic": 12.0},
	},
	&"training_armor": {
		"name": "Armadura de treino",
		"description": "Proteção leve para iniciantes.",
		"category": "equipment",
		"icon": "res://inventory_ui/Components/beastbound/equipment/icons/armor.svg",
		"slot": &"armor",
		"modifiers": {"hp": 100.0, "armor": 8.0},
	},
}

static func get_item(item_id: StringName) -> ItemDefinition:
	if not ITEM_DEFINITIONS.has(item_id):
		return null
	var definition: Dictionary = ITEM_DEFINITIONS[item_id]
	return ItemDefinition.new(
		item_id,
		str(definition["name"]),
		str(definition.get("description", "")),
		str(definition.get("category", "")),
		str(definition.get("icon", "")),
		StringName(definition.get("slot", &"")),
		definition.get("modifiers", {})
	)

static func has_item(item_id: StringName) -> bool:
	return ITEM_DEFINITIONS.has(item_id)

static func get_item_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for item_id in ITEM_DEFINITIONS:
		ids.append(item_id)
	return ids
