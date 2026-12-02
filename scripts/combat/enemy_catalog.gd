class_name EnemyCatalog
extends RefCounted

const BASE_STATS := {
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

static func create_wave(wave_number: int) -> Array[CombatantData]:
	var enemies: Array[CombatantData] = []
	enemies.append(create_enemy(&"slime", wave_number))
	enemies.append(create_enemy(&"mushroom", wave_number))
	return enemies

static func create_enemy(enemy_id: StringName, wave_number: int) -> CombatantData:
	var base: Dictionary = BASE_STATS.get(enemy_id, BASE_STATS[&"slime"])
	var wave_level := maxi(1, wave_number)
	var wave_offset := float(wave_level - 1)
	var hp_scale := 1.0 + wave_offset * 0.025
	var attack_scale := 1.0 + wave_offset * 0.012
	var defense_bonus := floori(wave_offset / 5.0)
	var speed_scale := 1.0 + minf(wave_offset * 0.003, 0.12)
	var scaled_hp := roundi(float(base["hp"]) * hp_scale)
	var scaled_attack := roundi(float(base["attack"]) * attack_scale)
	var scaled_defense := int(base["defense"]) + defense_bonus
	var scaled_speed := float(base["attack_speed"]) * speed_scale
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
