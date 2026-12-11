extends RefCounted

# Provisional first set of atlas talents with real combat consumers.
# Other atlas nodes remain previews until their mechanics are implemented.
const DEFINITIONS := {
	"force": {"max": 5, "requires": "", "percent": {"physical": 0.02, "magic": 0.02}},
	"edge": {"max": 5, "requires": "force", "flat": {"crit": 0.02}},
	"vigor": {"max": 5, "requires": "", "percent": {"hp": 0.03}},
	"armor": {"max": 5, "requires": "vigor", "percent": {"armor": 0.03, "magic_defense": 0.03}},
	"balance": {"max": 5, "requires": "armor", "flat": {"block": 0.02}},
	"skin": {"max": 1, "requires": "armor", "flat": {"reduction": 0.03}},
	"step": {"max": 1, "requires": "", "percent": {"speed": 0.03}},
	"breath": {"max": 5, "requires": "step", "flat": {"cooldown": 0.02}},
	"focus": {"max": 1, "requires": "edge", "flat": {"crit_damage": 0.10}},
	"guard": {"max": 1, "requires": "skin", "flat": {"block_efficiency": 0.05}},
	"bastion": {"max": 1, "requires": "guard", "flat": {"reduction": 0.03}},
	"trail": {"max": 1, "requires": "breath", "percent": {"speed": 0.05}},
	"roots": {"max": 1, "requires": "trail", "flat": {"healing_received": 0.10}},
	"wild": {"max": 1, "requires": "roots", "flat": {"healing_done": 0.10}},
	"wall": {"max": 1, "requires": "bastion", "percent": {"hp": 0.08}},
}

static func spent(ranks: Dictionary) -> int:
	var total := 0
	for rank in ranks.values():
		total += int(rank)
	return total

static func can_invest(ranks: Dictionary, id: String, level: int) -> bool:
	if not DEFINITIONS.has(id) or spent(ranks) >= maxi(0, level - 1):
		return false
	var definition: Dictionary = DEFINITIONS[id]
	var prerequisite := str(definition["requires"])
	return int(ranks.get(id, 0)) < int(definition["max"]) and (prerequisite.is_empty() or int(ranks.get(prerequisite, 0)) > 0)

static func sanitize(raw: Variant, level: int) -> Dictionary:
	var result := {}
	if not raw is Dictionary:
		return result
	# Definitions are ordered with prerequisites before dependents.
	for id in DEFINITIONS:
		var rank: Variant = raw.get(id, 0)
		if not rank is int:
			continue
		for i in range(clampi(rank, 0, int(DEFINITIONS[id]["max"]))):
			if can_invest(result, id, level):
				result[id] = int(result.get(id, 0)) + 1
	return result

static func modifiers(ranks: Dictionary) -> Dictionary:
	var result := {}
	var percentages := {}
	for id in ranks:
		if not DEFINITIONS.has(id):
			continue
		var definition: Dictionary = DEFINITIONS[id]
		var rank := clampi(int(ranks[id]), 0, int(definition["max"]))
		var flat: Dictionary = definition.get("flat", {})
		for stat in flat:
			result[stat] = float(result.get(stat, 0.0)) + float(flat[stat]) * rank
		var percent: Dictionary = definition.get("percent", {})
		for stat in percent:
			percentages[stat] = float(percentages.get(stat, 0.0)) + float(percent[stat]) * rank
	if not percentages.is_empty():
		result["percent"] = percentages
	return result

const EFFECT_TEXT := {
	"force": "+2% ataque físico e mágico",
	"edge": "+2 p.p. de crítico",
	"vigor": "+3% de vida",
	"armor": "+3% de ambas as defesas",
	"balance": "+2 p.p. de bloqueio",
	"skin": "+3 p.p. de redução de dano",
	"step": "+3% de velocidade de ataque",
	"breath": "+2 p.p. de redução de recarga",
	"focus": "+10 p.p. de dano crítico",
	"guard": "+5 p.p. de eficiência de bloqueio",
	"bastion": "+3 p.p. de redução de dano",
	"trail": "+5% de velocidade de ataque",
	"roots": "+10 p.p. de cura recebida",
	"wild": "+10 p.p. de cura realizada",
	"wall": "+8% de vida",
}
