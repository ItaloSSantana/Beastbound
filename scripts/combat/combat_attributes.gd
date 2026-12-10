extends RefCounted

const ELEMENTS := ["fire", "ice", "lightning", "nature", "poison", "light", "dark"]
const EFFECTS := ["stun", "freeze", "silence", "slow", "bleed", "burn", "root", "blind", "curse"]
const SOURCES := ["equipment", "skills", "affinity", "temporary"]

static func base_values(id: StringName, hp: int, attack: int, defense: int, speed: float) -> Dictionary:
	var s := {"physical": float(attack), "magic": 0.0, "hp": float(hp), "armor": float(defense), "magic_defense": float(defense), "speed": speed, "crit": 0.0, "crit_damage": 1.5, "physical_pen": 0.0, "magic_pen": 0.0, "accuracy": 1.0, "block": 0.0, "block_efficiency": 0.3, "dodge": 0.0, "reduction": 0.0, "element_multiplier": 1.0, "element_pen": 0.0, "effect_chance": 0.0, "effect_duration": 1.0, "effect_power": 1.0, "movement": 1.0, "cooldown": 0.0, "regen": 0.0, "lifesteal": 0.0, "healing_done": 1.0, "healing_received": 1.0, "energy": 0.0}
	for element in ELEMENTS:
		s["damage_" + element] = 0.0
		s["resist_" + element] = 0.0
	for effect in EFFECTS:
		s["resist_" + effect] = 0.0
	match id:
		&"fyra", &"luma":
			s["magic"] = float(attack)
			s["physical"] = 0.0
		&"brutus":
			s["block"] = 0.15
		&"niko":
			s["crit"] = 0.10
		&"tigran":
			s["crit"] = 0.05
		&"phoenix":
			s["resist_fire"] = 0.25
		&"glacial_guardian":
			s["resist_ice"] = 0.25
	return s

static func resolve(base: Dictionary, modifiers: Dictionary) -> Dictionary:
	var result := base.duplicate()
	var additive_percent := {}
	var multipliers := {}
	for source in SOURCES:
		var values: Dictionary = modifiers.get(source, {})
		for key in values:
			if key == "percent" or key == "multiply":
				var group: Variant = values[key]
				if not group is Dictionary:
					continue
				for stat in group:
					if result.has(stat):
						if key == "percent":
							additive_percent[stat] = float(additive_percent.get(stat, 0.0)) + float(group[stat])
						else:
							multipliers[stat] = float(multipliers.get(stat, 1.0)) * float(group[stat])
			elif result.has(key):
				result[key] = float(result[key]) + float(values[key])
	for stat in result:
		result[stat] = float(result[stat]) * (1.0 + float(additive_percent.get(stat, 0.0))) * float(multipliers.get(stat, 1.0))
	return result

# Approximate rating; the current combat model has no functional support-heal
# or ability DPS contribution, so those are deliberately excluded.
static func combat_power(stats: Dictionary) -> int:
	var offense := (maxf(0.0, float(stats.get("physical", 0.0))) + maxf(0.0, float(stats.get("magic", 0.0)))) * maxf(0.0, float(stats.get("speed", 0.0)))
	for element in ELEMENTS:
		offense += maxf(0.0, float(stats.get("damage_" + element, 0.0))) * maxf(0.0, float(stats.get("element_multiplier", 1.0))) * maxf(0.0, float(stats.get("speed", 0.0)))
	offense *= 1.0 + clampf(float(stats.get("crit", 0.0)), 0.0, 1.0) * (maxf(1.0, float(stats.get("crit_damage", 1.5))) - 1.0)
	var hp := maxf(0.0, float(stats.get("hp", 0.0)))
	var armor := maxf(0.0, float(stats.get("armor", 0.0)))
	var magic_defense := maxf(0.0, float(stats.get("magic_defense", 0.0)))
	var defense := hp * (1.0 + (armor + magic_defense) / 400.0)
	defense /= maxf(0.1, 1.0 - clampf(float(stats.get("reduction", 0.0)), 0.0, 0.9))
	defense /= maxf(0.1, 1.0 - clampf(float(stats.get("dodge", 0.0)), 0.0, 0.9))
	defense /= maxf(0.1, 1.0 - clampf(float(stats.get("block", 0.0)), 0.0, 1.0) * clampf(float(stats.get("block_efficiency", 0.0)), 0.0, 0.9))
	var average_resistance := 0.0
	for element in ELEMENTS:
		average_resistance += clampf(float(stats.get("resist_" + element, 0.0)), -0.75, 0.9) / ELEMENTS.size()
	defense *= 1.0 + average_resistance * 0.2
	return maxi(0, roundi(offense * 4.0 + defense * 0.5))

static func damage(a: Dictionary, b: Dictionary, hit_roll: float, crit_roll: float, block_roll: float) -> int:
	return int(resolve_attack(a, b, hit_roll, crit_roll, block_roll)["damage"])

static func resolve_attack(a: Dictionary, b: Dictionary, hit_roll: float, crit_roll: float, block_roll: float) -> Dictionary:
	var result := {"damage": 0, "missed": false, "dodged": false, "critical": false, "blocked": false, "physical": 0.0, "magic": 0.0, "elemental": {}}
	var accuracy := clampf(float(a["accuracy"]), 0.05, 1.0)
	var hit_threshold := clampf(accuracy - float(b["dodge"]), 0.05, 1.0)
	if hit_roll >= hit_threshold:
		result["missed"] = hit_roll >= accuracy
		result["dodged"] = not bool(result["missed"])
		return result
	var critical := crit_roll < clampf(float(a["crit"]), 0.0, 1.0)
	var critical_factor := maxf(1.0, float(a["crit_damage"])) if critical else 1.0
	var blocked := block_roll < clampf(float(b["block"]), 0.0, 1.0)
	var mitigation := (1.0 - clampf(float(b["block_efficiency"]), 0.0, 0.9) if blocked else 1.0) * (1.0 - clampf(float(b["reduction"]), 0.0, 0.9))
	var total := 0.0
	for pair in [["physical", "armor", "physical_pen"], ["magic", "magic_defense", "magic_pen"]]:
		var raw := maxf(0.0, float(a[pair[0]])) * critical_factor
		if raw > 0.0:
			var component := maxf(1.0, raw - maxf(0.0, float(b[pair[1]])) * (1.0 - clampf(float(a[pair[2]]), 0.0, 1.0))) * mitigation
			result[pair[0]] = component
			total += component
	for element in ELEMENTS:
		var component := maxf(0.0, float(a["damage_" + element])) * maxf(0.0, float(a["element_multiplier"])) * critical_factor * (1.0 - clampf(float(b["resist_" + element]) - float(a["element_pen"]), -0.75, 0.9)) * mitigation
		result["elemental"][element] = component
		total += component
	result["damage"] = maxi(1, roundi(total)) if total > 0.0 else 0
	result["critical"] = critical
	result["blocked"] = blocked
	return result
