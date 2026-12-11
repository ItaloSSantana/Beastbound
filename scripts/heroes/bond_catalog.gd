extends RefCounted

const HERO_IDS := ["tigran", "brutus", "fyra", "luma", "niko"]
const THRESHOLDS := [0, 500, 2000, 8000, 25000]
# Wave count is a weighting for a completed phase, never an individual award.
const XP_PER_PHASE_WAVE := 4
const BOSS_PHASE_XP := 90 # Preserve R1 chapter-final reward after reducing boss phases to one wave.

static func phase_xp(total_waves: int, boss: bool = false) -> int:
	if total_waves <= 0:
		return 0
	return BOSS_PHASE_XP if boss else total_waves * XP_PER_PHASE_WAVE
# Sorted stable IDs; display names are resolved from the roster.
const DEFINITIONS := {
	"brutus|tigran": {"name": "Bastião de Guerra", "kind": "block_charge", "max": 0.25, "description": "Bloqueio de Bramor fortalece o próximo golpe de Maeron"},
	"fyra|tigran": {"name": "Lança Celestial", "kind": "direct_damage", "max": 0.10, "description": "Ambos causam mais dano"},
	"luma|tigran": {"name": "Juramento da Vida", "kind": "heal_damage", "max": 0.15, "description": "Cura de Serenna fortalece o alvo curado por 5 s"},
	"niko|tigran": {"name": "Caçada Implacável", "kind": "execution", "max": 0.20, "description": "Mais dano contra inimigos abaixo de 30% de vida"},
	"brutus|fyra": {"name": "Fortaleza Astral", "kind": "armor_break", "max": 0.15, "description": "Bloqueio de Bramor reduz ambas as defesas do atacante por 5 s"},
	"brutus|luma": {"name": "Refúgio Ancestral", "kind": "heal_retaliation", "max": 0.25, "description": "Cura de Serenna fortalece a próxima retaliação de Bramor"},
	"brutus|niko": {"name": "Guarda Sombria", "kind": "block_critical", "max": 0.15, "description": "Inimigos bloqueados por Bramor recebem mais dano crítico por 5 s"},
	"fyra|luma": {"name": "Convergência Mística", "kind": "effect_power", "max": 0.20, "description": "Aumenta a potência dos efeitos negativos"},
	"fyra|niko": {"name": "Eclipse Carmesim", "kind": "afflicted_damage", "max": 0.15, "description": "Mais dano contra inimigos com efeitos negativos"},
	"luma|niko": {"name": "Pacto do Crepúsculo", "kind": "critical_mark", "max": 0.10, "description": "Crítico de Dastan marca o alvo para receber mais dano por 4 s"},
}

static func pair_key(first: StringName, second: StringName) -> String:
	if first == second:
		return ""
	var ids: Array[String] = [String(first), String(second)]
	ids.sort()
	var key := "|".join(ids)
	return key if DEFINITIONS.has(key) else ""

static func level_for_xp(xp: int) -> int:
	var result := 1
	for index in range(THRESHOLDS.size()):
		if xp >= int(THRESHOLDS[index]):
			result = index + 1
	return result

static func power(key: String, xp: int) -> float:
	if not DEFINITIONS.has(key):
		return 0.0
	return float(DEFINITIONS[key]["max"]) * float(level_for_xp(xp) - 1) / 4.0
