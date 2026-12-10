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
	for source in SOURCES:
		var values: Dictionary = modifiers.get(source, {})
		for key in values:
			if result.has(key):
				result[key] = float(result[key]) + float(values[key])
	return result

static func damage(a: Dictionary, b: Dictionary, hit_roll: float, crit_roll: float, block_roll: float) -> int:
	if hit_roll >= clampf(float(a["accuracy"]) - float(b["dodge"]), 0.05, 1.0):
		return 0
	var total := 0.0
	for pair in [["physical", "armor", "physical_pen"], ["magic", "magic_defense", "magic_pen"]]:
		var raw := maxf(0.0, float(a[pair[0]]))
		if raw > 0.0:
			total += maxf(1.0, raw - maxf(0.0, float(b[pair[1]])) * (1.0 - clampf(float(a[pair[2]]), 0.0, 1.0)))
	for element in ELEMENTS:
		total += maxf(0.0, float(a["damage_" + element])) * maxf(0.0, float(a["element_multiplier"])) * (1.0 - clampf(float(b["resist_" + element]) - float(a["element_pen"]), -0.75, 0.9))
	if crit_roll < clampf(float(a["crit"]), 0.0, 1.0):
		total *= maxf(1.0, float(a["crit_damage"]))
	if block_roll < clampf(float(b["block"]), 0.0, 1.0):
		total *= 1.0 - clampf(float(b["block_efficiency"]), 0.0, 0.9)
	total *= 1.0 - clampf(float(b["reduction"]), 0.0, 0.9)
	return maxi(1, roundi(total)) if total > 0.0 else 0
