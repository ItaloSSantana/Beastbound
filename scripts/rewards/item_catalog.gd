class_name ItemCatalog
extends RefCounted

const ITEM_DEFINITIONS := {
	&"slime_jelly": {
		"name": "Gelatina de Slime",
		"description": "Uma gelatina translúcida deixada por um Slime.",
		"category": "materials",
		"icon": "res://Beastbound_UI_Export/Components/beastbound/materials/slime.svg",
	},
	&"mushroom_spore": {
		"name": "Esporo de Cogumelo",
		"description": "Um esporo brilhante deixado por um Cogumelo.",
		"category": "materials",
		"icon": "res://Beastbound_UI_Export/Components/beastbound/materials/spore.svg",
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
		str(definition.get("icon", ""))
	)

static func has_item(item_id: StringName) -> bool:
	return ITEM_DEFINITIONS.has(item_id)

static func get_item_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for item_id in ITEM_DEFINITIONS:
		ids.append(item_id)
	return ids
