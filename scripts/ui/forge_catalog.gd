class_name ForgeCatalog
extends RefCounted

## Provisional values for the Forge UI. RewardManager remains authoritative
## for previews, costs, consumption and generated results.
const RECIPES: Array[Dictionary] = [
	{
		"id": &"craft_training_sword",
		"name": "Espada de treino",
		"description": "Uma arma simples para praticar os primeiros golpes.",
		"category": "equipment",
		"output": &"training_sword",
		"template_index": 0,
		"rarity_rank": 0,
		"possible_attributes": ["Dano físico"],
		"materials": {&"slime_jelly": 2, &"mushroom_spore": 1},
		"currency_cost": 20,
		"requirements": [],
		"level_rule": "Nível da campanha atual",
		"rarity_rule": "Comum",
		"provisional": true,
	},
	{
		"id": &"craft_training_staff",
		"name": "Foco de treino",
		"description": "Um foco simples para praticar magia.",
		"category": "equipment",
		"output": &"training_staff",
		"template_index": 2,
		"rarity_rank": 0,
		"possible_attributes": ["Dano mágico"],
		"materials": {&"slime_jelly": 1, &"mushroom_spore": 2},
		"currency_cost": 20,
		"requirements": [],
		"level_rule": "Nível da campanha atual",
		"rarity_rule": "Comum",
		"provisional": true,
	},
	{
		"id": &"craft_training_armor",
		"name": "Armadura de treino",
		"description": "Uma proteção básica para aventureiros iniciantes.",
		"category": "equipment",
		"output": &"training_armor",
		"template_index": 6,
		"rarity_rank": 0,
		"possible_attributes": ["Vida", "Defesa física"],
		"materials": {&"slime_jelly": 3, &"mushroom_spore": 1},
		"currency_cost": 30,
		"requirements": [],
		"level_rule": "Nível da campanha atual",
		"rarity_rule": "Comum",
		"provisional": true,
	},
]

## Returns are intentionally provisional until economy review.
const DISASSEMBLY_RETURNS_BY_RARITY := [
	{&"slime_jelly": 1},
	{&"slime_jelly": 2},
	{&"slime_jelly": 3, &"mushroom_spore": 1},
	{&"slime_jelly": 4, &"mushroom_spore": 2},
	{&"slime_jelly": 6, &"mushroom_spore": 3},
	{&"slime_jelly": 8, &"mushroom_spore": 4},
]

static func get_recipes() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for recipe in RECIPES:
		result.append(recipe.duplicate(true))
	return result

static func recipe_for(recipe_id: StringName) -> Dictionary:
	for recipe in RECIPES:
		if StringName(recipe.get("id", &"")) == recipe_id:
			return recipe.duplicate(true)
	return {}

static func provisional_disassembly_returns(rarity: int, quantity: int = 1) -> Dictionary:
	var source: Dictionary = DISASSEMBLY_RETURNS_BY_RARITY[clampi(rarity, 0, DISASSEMBLY_RETURNS_BY_RARITY.size() - 1)]
	var result: Dictionary = {}
	for material_id in source:
		result[material_id] = int(source[material_id]) * maxi(1, quantity)
	return result
