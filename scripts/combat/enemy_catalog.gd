class_name EnemyCatalog
extends RefCounted

const Balance = preload("res://scripts/combat/combat_balance.gd")
const BASE_STATS := {
	&"emerald_guardian": {"name": "Guardião Esmeralda", "hp": 1500, "attack": 100, "defense": 30, "attack_speed": 0.65},
	&"crystal_guardian": {"name": "Guardião de Cristal", "hp": 1650, "attack": 105, "defense": 35, "attack_speed": 0.60},
	&"phoenix": {"name": "Fênix", "hp": 1500, "attack": 110, "defense": 28, "attack_speed": 0.75},
	&"glacial_guardian": {"name": "Guardião Glacial", "hp": 1800, "attack": 115, "defense": 35, "attack_speed": 0.60},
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
	for id in Balance.composition(chapter, phase, wave_number):
		var enemy := create_enemy(id, wave_number, chapter, phase, difficulty)
		for existing in enemies:
			if existing.id == enemy.id:
				enemy.id = StringName("%s_%d" % [String(id), enemies.size() + 1])
				break
		enemies.append(enemy)
	return enemies

static func create_enemy(enemy_id: StringName, wave_number: int, chapter: int = 1, phase: int = 1, difficulty: StringName = &"normal") -> CombatantData:
	var base: Dictionary = BASE_STATS.get(enemy_id, BASE_STATS[&"slime"])
	var wave_level := maxi(1, wave_number)
	var scale := Balance.scales(chapter, phase, wave_level, difficulty)
	var scaled_hp := roundi(float(base["hp"]) * float(scale["hp"]))
	var scaled_attack := roundi(float(base["attack"]) * float(scale["attack"]))
	var scaled_defense := roundi(float(base["defense"]) * float(scale["defense"]))
	var scaled_speed := float(base["attack_speed"]) * float(scale["speed"])
	if enemy_id == &"crystal_guardian":
		scaled_defense = roundi(scaled_defense * 1.5)
	if enemy_id == &"phoenix":
		scaled_speed *= 1.5
	return CombatantData.new(
		enemy_id,
		str(base["name"]),
		true,
		scaled_hp,
		scaled_attack,
		scaled_defense,
		scaled_speed,
		wave_level
	)
