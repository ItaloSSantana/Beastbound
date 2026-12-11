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
		"hero": "tigran",
		"name": "Espada de treino",
		"description": "Arma simples para treinamento.",
		"category": "equipment",
		"icon": "res://inventory_ui/Components/beastbound/item_system/icons/sword.svg",
		"slot": &"weapon",
		"modifiers": {"physical": 12.0},
	},
	&"training_staff": {
		"hero": "fyra",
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

const TEMPLATES := [
	["Lança", "weapon", "physical", 12.0, "tigran"],
	["Escudo gigante", "weapon", "armor", 16.0, "brutus"],
	["Grimório", "weapon", "magic", 12.0, "fyra"],
	["Cajado", "weapon", "magic", 12.0, "luma"],
	["Lâmina curva", "weapon", "physical", 12.0, "niko"],
	["Capacete", "helmet", "magic_defense", 8.0, ""],
	["Armadura", "armor", "hp", 100.0, ""],
	["Botas", "boots", "dodge", 0.02, ""],
	["Amuleto", "amulet", "hp", 60.0, ""],
	["Calça", "pants", "armor", 6.0, ""],
	["Broquel", "offhand", "block", 0.03, "tigran"],
	["Foco astral", "offhand", "magic", 6.0, "fyra"],
	["Relíquia", "offhand", "healing_done", 0.03, "luma"],
	["Lâmina secundária", "offhand", "physical", 6.0, "niko"],
	["Anel", "ring", "crit", 0.03, ""]
]

const RARITIES := ["Comum", "Incomum", "Raro", "Épico", "Lendário", "Mítico"]
const UPGRADE_CHANCES := [0.40, 0.30, 0.20, 0.10, 0.05, 0.0]
const STAT_LABELS := {"hp": "Vida", "armor": "Defesa física", "magic_defense": "Defesa mágica", "physical": "Dano físico", "magic": "Dano mágico", "crit": "Crítico", "dodge": "Esquiva", "block": "Bloqueio", "physical_pen": "Penetração física", "magic_pen": "Penetração mágica", "speed": "Vel. ataque", "healing_done": "Cura realizada", "healing_received": "Cura recebida", "block_efficiency": "Eficiência de bloqueio", "reduction": "Redução de dano", "crit_damage": "Dano crítico", "element_pen": "Penetração elemental", "damage_light": "Dano de luz", "regen": "Regeneração", "cooldown": "Redução de recarga"}
const MAX_ENHANCEMENT := 15
const ENHANCEMENT_STEP := 0.05
const PERCENT_KEYS := ["crit", "dodge", "block", "physical_pen", "magic_pen", "healing_done", "block_efficiency", "reduction", "crit_damage", "element_pen", "healing_received", "cooldown"]
static var instances: Dictionary = {}

static func enhancement(item_id: StringName) -> int:
	var data: Dictionary = instances.get(item_id, {})
	return clampi(int(data.get("enhancement", 0)), 0, MAX_ENHANCEMENT)

static func enhancement_base(item_id: StringName) -> Dictionary:
	var data: Dictionary = instances.get(item_id, {})
	var mods: Dictionary = data.get("base_modifiers", data.get("modifiers", {}))
	return mods.duplicate(true)

static func enhanced_modifiers(item_id: StringName, target: int) -> Dictionary:
	var mods := enhancement_base(item_id)
	var factor := 1.0 + ENHANCEMENT_STEP * clampi(target, 0, MAX_ENHANCEMENT)
	for key in mods:
		mods[key] = float(mods[key]) * factor
	return mods

static func format_stat(key: String, value: float) -> String:
	var percent := key in PERCENT_KEYS
	var number := value * (100.0 if percent else 1.0)
	return ("%s: +%.3f%s" % [STAT_LABELS.get(key, key), number, "%" if percent else ""]).replace(".", ",")

static func enhanced_data(item_id: StringName, target: int) -> Dictionary:
	var data: Dictionary = instances.get(item_id, {}).duplicate(true)
	if data.is_empty():
		return {}
	data["base_modifiers"] = enhancement_base(item_id)
	data["enhancement"] = clampi(target, 0, MAX_ENHANCEMENT)
	data["modifiers"] = enhanced_modifiers(item_id, target)
	var lines := PackedStringArray()
	for key in data["modifiers"]:
		lines.append(format_stat(str(key), float(data["modifiers"][key])))
	data["description"] = "Nv. %d | +%d | %s" % [int(data.get("level", 1)), int(data["enhancement"]), ", ".join(lines)]
	return data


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
		canonical_slot(StringName(definition.get("slot", &""))),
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

static func generate(rng: RandomNumberGenerator, level: int, serial: int, active_heroes: Array = []) -> StringName:
	level = equipment_level(level)
	var eligible: Array = []
	for entry in TEMPLATES:
		if entry[4] == "" or active_heroes.has(StringName(entry[4])) or active_heroes.has(entry[4]):
			eligible.append(entry)
	var template: Array = eligible[rng.randi_range(0, eligible.size() - 1)]
	var roll := rng.randf() * 100.0
	var rank := 0
	for threshold in [50.0, 80.0, 94.0, 99.0, 99.9]:
		if roll >= threshold:
			rank += 1
	return _generate_from_template(rng, level, serial, template, rank)

static func template_for(item_id: StringName) -> Array:
	var data: Dictionary = instances.get(item_id, {})
	# Training/legacy gear without roll metadata is deliberately not eligible.
	if data.get("category") != "equipment" or not data.has("primary"):
		return []
	for template in TEMPLATES:
		if str(data.get("slot")) == str(template[1]) and str(data.get("hero", "")) == str(template[4]):
			return template
	return []

static func _roll_setup(level: int, template: Array, rank: int) -> Dictionary:
	var tier := floori(float(level) / 10.0)
	var flat_scale := 1.0 + 0.35 * tier
	var rate_scale := 1.0 + 0.12 * tier
	# R2: stronger defensive rolls without changing existing saved item rolls.
	var defensive_scale := 1.25 * (1.0 + 0.45 * tier + 0.04 * tier * tier)
	var primary: String = template[2]
	var amount: float = template[3]
	if template[1] == "weapon":
		match template[4]:
			"tigran", "niko":
				if rank in [2, 5]:
					primary = "speed"
					amount = 0.05 if rank == 2 else 0.10
			"brutus":
				if rank in [2, 5]:
					primary = "block"
					amount = 0.04 if rank == 2 else 0.09
			"fyra", "luma":
				if rank in [2, 5]:
					primary = "magic_pen" if template[4] == "fyra" else "healing_done"
					amount = 0.05 if rank == 2 else 0.10
	var rates := ["crit", "dodge", "block", "physical_pen", "magic_pen", "speed", "healing_done"]
	var mods := {}
	var is_rate := primary in rates
	var primary_scale := defensive_scale if primary in ["hp", "armor", "magic_defense"] else flat_scale
	if primary in ["block", "dodge"]:
		amount *= 1.25
	var two_handed: bool = template[1] == "weapon" and template[4] == "brutus"
	var switched: bool = primary != template[2]
	mods[primary] = snappedf(amount * (rate_scale if is_rate else primary_scale) * (1.0 if switched else 1.0 + 0.12 * rank), 0.001 if is_rate else 1.0)
	if two_handed:
		mods["hp"] = roundf(60.0 * defensive_scale)
		if primary == "block":
			mods["armor"] = roundf(16.0 * defensive_scale)
		else:
			mods["block"] = snappedf(0.0375 * rate_scale * (1.0 + 0.12 * rank), 0.001)
	var pool := {"hp": 25.0, "armor": 3.0, "magic_defense": 3.0, "crit": 0.008, "dodge": 0.006, "block": 0.008, "physical_pen": 0.01, "magic_pen": 0.01, "speed": 0.012}
	match template[4]:
		"brutus":
			pool = {"hp": 35.0, "armor": 4.0, "magic_defense": 4.0, "block": 0.01, "block_efficiency": 0.01, "reduction": 0.005, "dodge": 0.005}
		"tigran", "niko":
			pool = {"hp": 25.0, "armor": 3.0, "physical": 3.0, "crit": 0.008, "crit_damage": 0.02, "physical_pen": 0.01, "speed": 0.012, "dodge": 0.006}
		"fyra":
			pool = {"hp": 25.0, "magic_defense": 3.0, "magic": 3.0, "magic_pen": 0.01, "crit": 0.008, "speed": 0.012, "element_pen": 0.01, "damage_light": 2.0}
		"luma":
			pool = {"hp": 25.0, "magic_defense": 3.0, "magic": 3.0, "healing_done": 0.015, "healing_received": 0.01, "regen": 0.5, "cooldown": 0.008, "dodge": 0.006}
	rates.append_array(["block_efficiency", "reduction", "crit_damage", "element_pen", "healing_received", "cooldown"])
	var keys := pool.keys()
	for existing_key in mods:
		keys.erase(existing_key)
	return {"mods": mods, "pool": pool, "keys": keys, "rates": rates, "primary": primary, "two_handed": two_handed, "flat_scale": flat_scale, "rate_scale": rate_scale, "defensive_scale": defensive_scale}

static func secondary_keys(item_id: StringName) -> Array:
	var template := template_for(item_id)
	if template.is_empty():
		return []
	var data: Dictionary = instances[item_id]
	var setup := _roll_setup(int(data.get("level", 1)), template, int(data.get("rarity", 0)))
	var actual: Dictionary = data.get("modifiers", {})
	var keys: Array = []
	for key in setup["keys"]:
		if actual.has(key):
			keys.append(key)
	return keys

static func guaranteed_options(ids: Array, template: Array, rank: int, level: int) -> Array:
	var keys: Array = []
	if rank <= 0:
		return keys
	var current: Array = _roll_setup(level, template, rank)["keys"]
	var upgraded: Array = _roll_setup(level, template, mini(rank + 1, 5))["keys"]
	for id in ids:
		for key in secondary_keys(StringName(id)):
			if key in current and key in upgraded and key not in keys:
				keys.append(key)
	keys.sort()
	return keys

static func generate_reforged(rng: RandomNumberGenerator, level: int, serial: int, template: Array, rank: int, guaranteed: String = "") -> StringName:
	if template not in TEMPLATES or rank < 0 or rank >= RARITIES.size():
		return &""
	var setup := _roll_setup(level, template, rank)
	if not guaranteed.is_empty() and (rank == 0 or guaranteed not in setup["keys"]):
		return &""
	return _generate_from_template(rng, level, serial, template, rank, guaranteed)

static func _generate_from_template(rng: RandomNumberGenerator, level: int, serial: int, template: Array, rank: int, guaranteed: String = "") -> StringName:
	var setup := _roll_setup(level, template, rank)
	var mods: Dictionary = setup["mods"]
	var pool: Dictionary = setup["pool"]
	var keys: Array = setup["keys"]
	var rates: Array = setup["rates"]
	var primary: String = setup["primary"]
	var two_handed: bool = setup["two_handed"]
	var flat_scale: float = setup["flat_scale"]
	var rate_scale: float = setup["rate_scale"]
	var defensive_scale: float = setup["defensive_scale"]
	for index in range(mini(rank, keys.size())):
		var key: String = guaranteed if index == 0 and not guaranteed.is_empty() else str(keys[rng.randi_range(0, keys.size() - 1)])
		keys.erase(key)
		var defensive_rate := 1.25 if key in ["block", "dodge", "block_efficiency", "reduction"] else 1.0
		mods[key] = snappedf(float(pool[key]) * defensive_rate * (1.6 if two_handed else 1.0) * (rate_scale if key in rates else (defensive_scale if key in ["hp", "armor", "magic_defense"] else flat_scale)) * rng.randf_range(0.8, 1.2), 0.001 if key in rates else 1.0)
	var id := StringName("gear_%d" % serial)

	var lines := PackedStringArray()
	for key in mods:
		var percent: bool = key in rates and key != "speed"
		lines.append("%s: +%.1f%s" % [STAT_LABELS.get(key, key), float(mods[key]) * (100.0 if percent else 1.0), "%" if percent else ""])
	instances[id] = {"name": "%s do viajante [%s]" % [template[0], RARITIES[rank]], "description": "Nv. %d | %s" % [level, ", ".join(lines)], "category": "equipment", "slot": StringName(template[1]), "modifiers": mods, "hero": template[4], "rarity": rank, "primary": primary, "two_handed": two_handed, "level": level, "icon": ITEM_DEFINITIONS[&"training_armor"]["icon"] if template[1] == "armor" else ITEM_DEFINITIONS[&"training_accessory"]["icon"]}
	return id


static func is_two_handed(item_id: StringName) -> bool:
	var data: Dictionary = instances.get(item_id, {})
	return bool(data.get("two_handed", data.get("hero", "") == "brutus" and str(data.get("slot", "")) == "weapon"))


static func canonical_slot(slot: StringName) -> StringName:
	return &"amulet" if slot in [&"accessory", &"necklace"] else slot


static func required_hero(item_id: StringName) -> StringName:
	var data: Dictionary = instances.get(item_id, ITEM_DEFINITIONS.get(item_id, {}))
	var required := StringName(data.get("hero", ""))
	if required != &"":
		return required
	# Previously migrated training gear did not carry ownership metadata.
	match str(data.get("name", "")):
		"Espada de treino":
			return &"tigran"
		"Foco de treino":
			return &"fyra"
	return &""

static func compatible_with(item_id: StringName, hero_id: StringName) -> bool:
	var item := get_item(item_id)
	if item == null or item.category != "equipment":
		return false
	var required := required_hero(item_id)
	if item.equipment_slot in [&"weapon", &"offhand"]:
		return required != &"" and required == hero_id
	return required == &"" or required == hero_id
