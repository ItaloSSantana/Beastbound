class_name EnemyCatalog
extends RefCounted

const Balance = preload("res://scripts/combat/combat_balance.gd")
const Content = preload("res://scripts/combat/enemy_content_catalog.gd")
const BASE_STATS := {
	&"emerald_guardian": {"name": "Guardião Esmeralda", "hp": 8000, "attack": 155, "defense": 30, "attack_speed": 0.65},
	&"crystal_guardian": {"name": "Guardião de Cristal", "hp": 7600, "attack": 150, "defense": 35, "attack_speed": 0.60},
	&"phoenix": {"name": "Fênix", "hp": 8300, "attack": 125, "defense": 28, "attack_speed": 0.75},
	&"glacial_guardian": {"name": "Guardião Glacial", "hp": 10000, "attack": 150, "defense": 35, "attack_speed": 0.60},
	&"slime": {
		"name": "Slime",
		"hp": 540,
		"attack": 78,
		"defense": 18,
		"attack_speed": 0.75,
	},
	&"mushroom": {
		"name": "Cogumelo",
		"hp": 630,
		"attack": 92,
		"defense": 28,
		"attack_speed": 0.65,
	},
}

static func create_wave(wave_number: int, chapter: int = 1, phase: int = 1, difficulty: StringName = &"normal") -> Array[CombatantData]:
	var enemies: Array[CombatantData] = []
	var default_ids: Array[StringName] = Balance.composition(chapter, phase, wave_number)
	var mushroom_index := 0
	for id in Content.compose(chapter, phase, wave_number, difficulty, default_ids):
		var variant := id
		if chapter == 1 and id == &"mushroom":
			variant = chapter_one_mushroom_variant(phase, wave_number, mushroom_index)
			mushroom_index += 1
		var enemy := create_enemy(variant, wave_number, chapter, phase, difficulty)
		for existing in enemies:
			if existing.id == enemy.id:
				enemy.id = StringName("%s_%d" % [String(id), enemies.size() + 1])
				break
		enemies.append(enemy)
	return enemies

# Deterministic mushroom variety; each variant has its own combat mechanic.
static func chapter_one_mushroom_variant(phase: int, wave: int, index: int = 0) -> StringName:
	return &"mushroom_red" if (phase + wave + index) % 2 == 0 else &"mushroom_green"

static func create_enemy(enemy_id: StringName, wave_number: int, chapter: int = 1, phase: int = 1, difficulty: StringName = &"normal") -> CombatantData:
	var variant := enemy_id
	if enemy_id in [&"mushroom_green", &"mushroom_red"]:
		enemy_id = &"mushroom"
	var definition := Content.get_enemy(enemy_id)
	var base: Dictionary = BASE_STATS.get(enemy_id, BASE_STATS[&"slime"])
	if definition != null:
		base = {"name": definition.display_name, "hp": definition.base_hp, "attack": definition.base_attack, "defense": definition.base_defense, "attack_speed": definition.base_attack_speed}
	# Bosses have dedicated base stats and do not depend on old wave-20 scaling.
	var wave_level := 1 if phase == 10 else maxi(1, wave_number)
	var scale := Balance.scales(chapter, phase, wave_level, difficulty)
	var scaled_hp := roundi(float(base["hp"]) * float(scale["hp"]))
	var scaled_attack := roundi(float(base["attack"]) * float(scale["attack"]))
	var scaled_defense := roundi(float(base["defense"]) * float(scale["defense"]))
	var scaled_speed := float(base["attack_speed"]) * float(scale["speed"])
	var stat_multipliers: Dictionary = definition.stat_multipliers if definition != null else {"hp": 1.0, "attack": 1.0, "defense": 1.5 if enemy_id == &"crystal_guardian" else 1.0, "speed": 1.5 if enemy_id == &"phoenix" else 1.0}
	scaled_hp = roundi(float(scaled_hp) * float(stat_multipliers.get("hp", 1.0)))
	scaled_attack = roundi(float(scaled_attack) * float(stat_multipliers.get("attack", 1.0)))
	scaled_defense = roundi(float(scaled_defense) * float(stat_multipliers.get("defense", 1.0)))
	scaled_speed *= float(stat_multipliers.get("speed", 1.0))
	var enemy := CombatantData.new(
		enemy_id,
		str(base["name"]),
		true,
		scaled_hp,
		scaled_attack,
		scaled_defense,
		scaled_speed,
		wave_level
	)
	if definition != null:
		enemy.enemy_definition = definition
		enemy.enemy_rank = definition.role
		enemy.enemy_family = definition.family_id
		enemy.enemy_region_ids = definition.region_ids.duplicate()
		enemy.enemy_reward_id = definition.reward_id if not definition.reward_id.is_empty() else definition.enemy_id
		enemy.enemy_visual_key = definition.visual_key
		enemy.enemy_visual_path = definition.visual_path
		enemy.enemy_area_attack_interval = definition.area_attack_interval
		enemy.boss_phases = definition.boss_phases.duplicate()
		var skill_modifiers := definition.resistances.duplicate(true)
		for weak_key in definition.weaknesses:
			skill_modifiers[weak_key] = -absf(float(definition.weaknesses[weak_key]))
		var passive_percentages: Dictionary = skill_modifiers.get("percent", {})
		for passive_id in definition.passive_ids:
			var passive := Content.get_passive(passive_id)
			if passive == null:
				continue
			for modifier_key in passive.stat_modifiers:
				if modifier_key == "percent":
					var percentages: Dictionary = passive.stat_modifiers[modifier_key]
					for stat in percentages:
						passive_percentages[stat] = float(passive_percentages.get(stat, 0.0)) + float(percentages[stat])
				else:
					skill_modifiers[modifier_key] = float(skill_modifiers.get(modifier_key, 0.0)) + float(passive.stat_modifiers[modifier_key])
		if not passive_percentages.is_empty():
			skill_modifiers["percent"] = passive_percentages
		if not skill_modifiers.is_empty():
			enemy.attribute_modifiers["skills"] = skill_modifiers
		for ability_id in definition.ability_ids:
			var ability := Content.get_ability(ability_id)
			if ability != null:
				enemy.enemy_abilities.append(ability)
	if variant in [&"mushroom_green", &"mushroom_red"]:
		enemy.enemy_visual_key = variant
		enemy.display_name = "Cogumelo Vermelho" if variant == &"mushroom_red" else "Cogumelo Verde"
		if variant == &"mushroom_green":
			var modifiers: Dictionary = enemy.attribute_modifiers.get("skills", {})
			modifiers["regen"] = float(scaled_hp) * 0.008
			enemy.attribute_modifiers["skills"] = modifiers
		else:
			var venom := Content.get_ability(&"mushroom_venom")
			if venom != null:
				enemy.enemy_abilities.append(venom)
				# Scale periodic damage with the enemy attack budget, without mutating the shared resource.
				var personal_venom := venom.duplicate() as EnemyAbilityDefinition
				personal_venom.effect_potency = float(scaled_attack) * 0.12
				enemy.enemy_abilities[enemy.enemy_abilities.size() - 1] = personal_venom
	enemy.refresh_max_hp()
	return enemy
