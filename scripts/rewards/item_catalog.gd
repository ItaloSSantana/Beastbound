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

static var instances: Dictionary = {}

static func get_item(item_id: StringName) -> ItemDefinition:
	if not has_item(item_id):
		return null
	var definition: Dictionary = instances.get(item_id, ITEM_DEFINITIONS.get(item_id, {}))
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
	return ITEM_DEFINITIONS.has(item_id) or instances.has(item_id)

static func get_item_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for item_id in ITEM_DEFINITIONS:
		ids.append(item_id)
	return ids

static func equipment_level(progression_level: int) -> int:
	return maxi(1, floori(float(progression_level) / 10.0) * 10)

static func generate(rng: RandomNumberGenerator, level: int, serial: int) -> StringName:
	level = equipment_level(level)
	var templates := [
		["Lança", "weapon", "physical", 12.0, "tigran"],
		["Escudo pesado", "weapon", "armor", 10.0, "brutus"],
		["Grimório", "weapon", "magic", 12.0, "fyra"],
		["Cajado", "weapon", "magic", 12.0, "luma"],
		["Lâminas duplas", "weapon", "physical", 12.0, "niko"],
		["Capacete", "helmet", "magic_defense", 8.0, ""],
		["Armadura", "armor", "hp", 100.0, ""],
		["Botas", "boots", "dodge", 0.02, ""],
		["Colar", "necklace", "hp", 60.0, ""],
		["Anel", "ring", "crit", 0.03, ""]
	]
	var template: Array = templates[rng.randi_range(0, templates.size() - 1)]
	var roll := rng.randf() * 100.0
	var rank := 0
	for threshold in [50.0, 80.0, 94.0, 99.0, 99.9]:
		if roll >= threshold:
			rank += 1
	var rarities := ["Comum", "Incomum", "Raro", "Épico", "Lendário", "Mítico"]
	var scale := (1.0 + 0.08 * (maxi(1, level) - 1)) * (1.0 + 0.18 * rank)
	var mods := {}
	mods[template[2]] = float(template[3]) * scale * rng.randf_range(0.9, 1.1)
	var pool := {"hp": 35.0, "armor": 4.0, "magic_defense": 4.0, "crit": 0.015, "dodge": 0.01, "block": 0.015, "physical_pen": 0.02, "magic_pen": 0.02, "speed": 0.025}
	var keys := pool.keys()
	keys.erase(template[2])
	for index in range(rank):
		var key: String = keys.pop_at(rng.randi_range(0, keys.size() - 1))
		mods[key] = float(pool[key]) * scale * rng.randf_range(0.8, 1.2)
	var id := StringName("gear_%d" % serial)
	var labels := {"hp": "Vida", "armor": "Defesa física", "magic_defense": "Defesa mágica", "physical": "Dano físico", "magic": "Dano mágico", "crit": "Crítico", "dodge": "Esquiva", "block": "Bloqueio", "physical_pen": "Penetração física", "magic_pen": "Penetração mágica", "speed": "Vel. ataque"}
	var lines := PackedStringArray()
	for key in mods:
		var percent := key in ["crit", "dodge", "block", "physical_pen", "magic_pen"]
		lines.append("%s: +%.1f%s" % [labels.get(key, key), float(mods[key]) * (100.0 if percent else 1.0), "%" if percent else ""])
	instances[id] = {"name": "%s do viajante [%s]" % [template[0], rarities[rank]], "description": "Nv. %d | %s" % [level, ", ".join(lines)], "category": "equipment", "slot": StringName(template[1]), "modifiers": mods, "hero": template[4], "rarity": rank, "level": level, "icon": ITEM_DEFINITIONS[&"training_armor"]["icon"] if template[1] == "armor" else ITEM_DEFINITIONS[&"training_accessory"]["icon"]}
	return id
