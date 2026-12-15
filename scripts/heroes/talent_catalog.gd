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
	"bastion": {"max": 5, "requires": "guard"},
	"trail": {"max": 1, "requires": "breath", "percent": {"speed": 0.05}},
	"roots": {"max": 5, "requires": "trail"},
	"wild": {"max": 1, "requires": "roots", "flat": {"healing_done": 0.10}},
	"wall": {"max": 1, "requires": "bastion", "percent": {"hp": 0.08}},
	"energy": {"max":5,"requires":"step","flat":{"cooldown":0.01}},
	"duelist": {"max":1,"requires":"blood","flat":{"physical_pen":0.08,"magic_pen":0.08}},
	"king": {"max":1,"requires":"duelist","percent":{"physical":0.1,"magic":0.1}},
	"brutal": {"max":4,"requires":"edge"},
	"quake": {"max":4,"requires":"skin"},
	"rush": {"max":4,"requires":"energy"},
	"frenzy": {"max":1,"requires":"focus"},
	"blood": {"max":5,"requires":"frenzy"},
	"last": {"max":1,"requires":"guard"},
	"hunt": {"max":1,"requires":"trail"},
	"steel": {"max":1,"requires":"force"},
	"rhythm": {"max":1,"requires":"quake"},
	"accord": {"max":1,"requires":"blood"},
	"brutal-force": {"max":1,"requires":"brutal"},
	"double": {"max":1,"requires":"brutal"},
	"bleed": {"max":1,"requires":"blood"},
	"long-bleed": {"max":1,"requires":"blood"},
	"area": {"max":1,"requires":"quake"},
	"stun": {"max":1,"requires":"quake"},
	"quick": {"max":1,"requires":"rush"},
	"break": {"max":1,"requires":"rush"},
	"bastion-strength": {"max": 1, "requires": "bastion"},
	"bastion-duration": {"max": 1, "requires": "bastion"},
	"roots-power": {"max": 1, "requires": "roots"},
	"roots-quick": {"max": 1, "requires": "roots"},
}

# Level-based progression. Stable IDs retain existing allocations and combat effects.
const TIERS := [[1,["force","vigor","step","armor"],["brutal","quake","rush"]],[10,["edge","balance","breath","energy","steel","brutal-force"],[]],[20,["skin","focus","guard","trail","rhythm","area","quick"],["blood"]],[30,["frenzy","last","hunt","double","bleed","stun","break"],["bastion"]],[40,["wild","wall","duelist","accord","long-bleed","bastion-strength","bastion-duration"],["roots"]],[50,["king","roots-power","roots-quick"],[]]]

static func required_level(id: String) -> int:
	for tier in TIERS:
		if id in tier[1] or id in tier[2]:
			return int(tier[0])
	return 999999

static func spent(ranks: Dictionary) -> int:
	var total := 0
	for rank in ranks.values():
		total += int(rank)
	return total

static func can_invest(ranks: Dictionary, id: String, level: int) -> bool:
	if not DEFINITIONS.has(id) or spent(ranks) >= maxi(0, level - 1):
		return false
	var definition: Dictionary = DEFINITIONS[id]
	return level >= required_level(id) and int(ranks.get(id, 0)) < int(definition["max"])

static func sanitize(raw: Variant, level: int) -> Dictionary:
	var result := {}
	if not raw is Dictionary:
		return result
	var changed := true
	while changed:
		changed = false
		for id in DEFINITIONS:
			var rank: Variant = raw.get(id, 0)
			if not rank is int:
				continue
			if int(result.get(id, 0)) < clampi(rank, 0, int(DEFINITIONS[id]["max"])) and spent(result) < maxi(0, level - 1):
				result[id] = int(result.get(id, 0)) + 1
				changed = true
	return result

static func modifiers(ranks: Dictionary, hero_id: StringName = &"tigran") -> Dictionary:
	var result := {}
	var percentages := {}
	for id in ranks:
		if not DEFINITIONS.has(id):
			continue
		var definition := get_definition(hero_id, str(id))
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
	"bastion": "Desbloqueia a ativa defensiva; +8% de potência por melhoria",
	"trail": "+5% de velocidade de ataque",
	"roots": "Desbloqueia a ativa utilitária; +8% de potência por melhoria",
	"wild": "+10 p.p. de cura realizada",
	"wall": "+8% de vida",
	"energy": "+1 p.p. de redução de recarga",
	"duelist": "+8 p.p. de penetração física e mágica",
	"king": "+10% de ataque físico e mágico",
	"brutal": "+8% de potência base",
	"quake": "+8% de potência base",
	"rush": "+8% de potência base",
	"blood": "Desbloqueia a quarta ativa; +8% de potência por melhoria",
	"frenzy": "+10% de ataque abaixo de 40% da própria vida",
	"last": "+8 p.p. de redução de dano abaixo de 30% da própria vida",
	"hunt": "+10% de dano contra alvo abaixo de 35% da vida",
	"steel": "+4 p.p. de redução de dano com aliado vivo",
	"rhythm": "+6% de velocidade de ataque com aliado vivo",
	"accord": "+8% de ataque com aliado vivo",
	"brutal-force": "+15% de dano da primeira ativa",
	"double": "+25% de dano da primeira ativa",
	"bleed": "+20% de potência da quarta ativa",
	"long-bleed": "+2 s de efeito ou −15% de recarga para cura",
	"area": "+15% de dano em área",
	"stun": "+35 p.p. de chance de atordoar (substitui lentidão)",
	"quick": "−20% de recarga da investida",
	"break": "+15% de dano da investida",
	"bastion-strength": "+5 p.p. de redução de dano da proteção",
	"bastion-duration": "+2 s de duração da proteção",
	"roots-power": "+20% de potência da ativa utilitária",
	"roots-quick": "−20% de recarga da ativa utilitária",
}

# Stable atlas node IDs preserve existing version-3 saves. Each hero supplies its own effects and names.
const HERO_VARIANTS := {
	"tigran": {
		"force": {
			"name": "Força",
			"effect": "+2% ataque físico e mágico",
			"percent": {
				"physical": 0.02,
				"magic": 0.02
			}
		},
		"focus": {
			"name": "Ímpeto preciso",
			"effect": "+10 p.p. de dano crítico",
			"flat": {
				"crit_damage": 0.1
			}
		},
		"trail": {
			"name": "Marcha do cavaleiro",
			"effect": "+5% de velocidade de ataque",
			"percent": {
				"speed": 0.05
			}
		},
		"wild": {
			"name": "Ímpeto soberano",
			"effect": "+8% de ataque físico",
			"percent": {
				"physical": 0.08
			}
		}
	},
	"brutus": {
		"force": {
			"name": "Força ancestral",
			"effect": "+3% de armadura",
			"percent": {
				"armor": 0.03
			}
		},
		"edge": {
			"name": "Runas afiadas",
			"effect": "+2 p.p. de bloqueio",
			"flat": {
				"block": 0.02
			}
		},
		"vigor": {
			"name": "Casco ancestral",
			"effect": "+4% de vida",
			"percent": {
				"hp": 0.04
			}
		},
		"armor": {
			"name": "Carapaça rúnica",
			"effect": "+3% de ambas as defesas",
			"percent": {
				"armor": 0.03,
				"magic_defense": 0.03
			}
		},
		"balance": {
			"name": "Postura firme",
			"effect": "+3 p.p. de eficiência de bloqueio",
			"flat": {
				"block_efficiency": 0.03
			}
		},
		"skin": {
			"name": "Escamas de pedra",
			"effect": "+4 p.p. de redução de dano",
			"flat": {
				"reduction": 0.04
			}
		},
		"step": {
			"name": "Passo do guardião",
			"effect": "+3% de velocidade de ataque",
			"percent": {
				"speed": 0.03
			}
		},
		"breath": {
			"name": "Fôlego de rocha",
			"effect": "+2 p.p. de redução de recarga",
			"flat": {
				"cooldown": 0.02
			}
		},
		"focus": {
			"name": "Retaliação ancestral",
			"effect": "+6% de armadura",
			"percent": {
				"armor": 0.06
			}
		},
		"guard": {
			"name": "Égide rúnica",
			"effect": "+8 p.p. de eficiência de bloqueio",
			"flat": {
				"block_efficiency": 0.08
			}
		},
		"bastion": {
			"name": "Fortaleza viva",
			"effect": "+4 p.p. de redução de dano",
			"flat": {
				"reduction": 0.04
			}
		},
		"trail": {
			"name": "Vigília",
			"effect": "+5 p.p. de bloqueio",
			"flat": {
				"block": 0.05
			}
		},
		"roots": {
			"name": "Vínculo pétreo",
			"effect": "+12 p.p. de cura recebida",
			"flat": {
				"healing_received": 0.12
			}
		},
		"wild": {
			"name": "Guardião das runas",
			"effect": "+10% de armadura",
			"percent": {
				"armor": 0.1
			}
		},
		"wall": {
			"name": "Muralha ancestral",
			"effect": "+10% de vida",
			"percent": {
				"hp": 0.1
			}
		}
	},
	"fyra": {
		"force": {
			"name": "Centelha astral",
			"effect": "+3% de ataque mágico",
			"percent": {
				"magic": 0.03
			}
		},
		"edge": {
			"name": "Fenda estelar",
			"effect": "+2 p.p. de penetração mágica",
			"flat": {
				"magic_pen": 0.02
			}
		},
		"vigor": {
			"name": "Véu celeste",
			"effect": "+3% de vida",
			"percent": {
				"hp": 0.03
			}
		},
		"armor": {
			"name": "Manto sideral",
			"effect": "+4% de defesa mágica",
			"percent": {
				"magic_defense": 0.04
			}
		},
		"balance": {
			"name": "Órbita evasiva",
			"effect": "+2 p.p. de esquiva",
			"flat": {
				"dodge": 0.02
			}
		},
		"skin": {
			"name": "Escudo nebular",
			"effect": "+3 p.p. de redução de dano",
			"flat": {
				"reduction": 0.03
			}
		},
		"step": {
			"name": "Passo lunar",
			"effect": "+4% de velocidade de ataque",
			"percent": {
				"speed": 0.04
			}
		},
		"breath": {
			"name": "Fluxo astral",
			"effect": "+3 p.p. de redução de recarga",
			"flat": {
				"cooldown": 0.03
			}
		},
		"focus": {
			"name": "Alinhamento",
			"effect": "+8 p.p. de crítico",
			"flat": {
				"crit": 0.08
			}
		},
		"guard": {
			"name": "Refração",
			"effect": "+5 p.p. de esquiva",
			"flat": {
				"dodge": 0.05
			}
		},
		"bastion": {
			"name": "Horizonte distante",
			"effect": "+8 p.p. de resistência a gelo",
			"flat": {
				"resist_ice": 0.08
			}
		},
		"trail": {
			"name": "Órbita veloz",
			"effect": "+6% de velocidade de ataque",
			"percent": {
				"speed": 0.06
			}
		},
		"roots": {
			"name": "Canalização",
			"effect": "+8 p.p. de redução de recarga",
			"flat": {
				"cooldown": 0.08
			}
		},
		"wild": {
			"name": "Constelação soberana",
			"effect": "+10% de ataque mágico",
			"percent": {
				"magic": 0.1
			}
		},
		"wall": {
			"name": "Cúpula estelar",
			"effect": "+10% de defesa mágica",
			"percent": {
				"magic_defense": 0.1
			}
		}
	},
	"luma": {
		"force": {
			"name": "Seiva vital",
			"effect": "+3% de ataque mágico",
			"percent": {
				"magic": 0.03
			}
		},
		"edge": {
			"name": "Toque restaurador",
			"effect": "+3 p.p. de cura realizada",
			"flat": {
				"healing_done": 0.03
			}
		},
		"vigor": {
			"name": "Raiz vital",
			"effect": "+3% de vida",
			"percent": {
				"hp": 0.03
			}
		},
		"armor": {
			"name": "Casca espiritual",
			"effect": "+3% de ambas as defesas",
			"percent": {
				"armor": 0.03,
				"magic_defense": 0.03
			}
		},
		"balance": {
			"name": "Harmonia",
			"effect": "+3 p.p. de cura recebida",
			"flat": {
				"healing_received": 0.03
			}
		},
		"skin": {
			"name": "Manto do bosque",
			"effect": "+3 p.p. de redução de dano",
			"flat": {
				"reduction": 0.03
			}
		},
		"step": {
			"name": "Dança das folhas",
			"effect": "+4% de velocidade de ataque",
			"percent": {
				"speed": 0.04
			}
		},
		"breath": {
			"name": "Renovação",
			"effect": "+3 p.p. de redução de recarga",
			"flat": {
				"cooldown": 0.03
			}
		},
		"focus": {
			"name": "Florescer",
			"effect": "+12 p.p. de cura realizada",
			"flat": {
				"healing_done": 0.12
			}
		},
		"guard": {
			"name": "Proteção da floresta",
			"effect": "+5 p.p. de redução de dano",
			"flat": {
				"reduction": 0.05
			}
		},
		"bastion": {
			"name": "Seiva protetora",
			"effect": "+10 p.p. de cura recebida",
			"flat": {
				"healing_received": 0.1
			}
		},
		"trail": {
			"name": "Ciclo da vida",
			"effect": "+6% de velocidade de ataque",
			"percent": {
				"speed": 0.06
			}
		},
		"roots": {
			"name": "Primavera",
			"effect": "+15 p.p. de cura realizada",
			"flat": {
				"healing_done": 0.15
			}
		},
		"wild": {
			"name": "Bosque espiritual",
			"effect": "+20 p.p. de cura realizada",
			"flat": {
				"healing_done": 0.2
			}
		},
		"wall": {
			"name": "Árvore ancestral",
			"effect": "+8% de vida",
			"percent": {
				"hp": 0.08
			}
		}
	},
	"niko": {
		"force": {
			"name": "Lâmina crepuscular",
			"effect": "+3% de ataque físico",
			"percent": {
				"physical": 0.03
			}
		},
		"edge": {
			"name": "Fio carmesim",
			"effect": "+3 p.p. de crítico",
			"flat": {
				"crit": 0.03
			}
		},
		"vigor": {
			"name": "Instinto de sobrevivência",
			"effect": "+3% de vida",
			"percent": {
				"hp": 0.03
			}
		},
		"armor": {
			"name": "Manto sombrio",
			"effect": "+1,5 p.p. de esquiva",
			"flat": {
				"dodge": 0.015
			}
		},
		"balance": {
			"name": "Reflexos",
			"effect": "+2 p.p. de esquiva",
			"flat": {
				"dodge": 0.02
			}
		},
		"skin": {
			"name": "Sombra protetora",
			"effect": "+3 p.p. de redução de dano",
			"flat": {
				"reduction": 0.03
			}
		},
		"step": {
			"name": "Passo furtivo",
			"effect": "+5% de velocidade de ataque",
			"percent": {
				"speed": 0.05
			}
		},
		"breath": {
			"name": "Ritmo da caçada",
			"effect": "+2 p.p. de redução de recarga",
			"flat": {
				"cooldown": 0.02
			}
		},
		"focus": {
			"name": "Golpe oportunista",
			"effect": "+15 p.p. de dano crítico",
			"flat": {
				"crit_damage": 0.15
			}
		},
		"guard": {
			"name": "Evasão sombria",
			"effect": "+6 p.p. de esquiva",
			"flat": {
				"dodge": 0.06
			}
		},
		"bastion": {
			"name": "Fuga noturna",
			"effect": "+4 p.p. de redução de dano",
			"flat": {
				"reduction": 0.04
			}
		},
		"trail": {
			"name": "Caçador veloz",
			"effect": "+7% de velocidade de ataque",
			"percent": {
				"speed": 0.07
			}
		},
		"wild": {
			"name": "Crepúsculo carmesim",
			"effect": "+15 p.p. de dano crítico",
			"flat": {
				"crit_damage": 0.15
			}
		},
		"wall": {
			"name": "Asas da noite",
			"effect": "+8 p.p. de esquiva",
			"flat": {
				"dodge": 0.08
			}
		}
	}
}

# R3: sustain is earned through defensive investment, not free base stats.
# Keep atlas IDs, maximum ranks and prerequisites so saved allocations remain valid.
const SUSTAIN_VARIANTS := {
	"tigran": {
		"vigor": {"name": "Vigor do cavaleiro", "effect": "+3% de vida e +2 HP/s de regeneração", "percent": {"hp": 0.03}, "flat": {"regen": 2.0}},
		"armor": {"name": "Armadura de campanha", "effect": "+4% de ambas as defesas", "percent": {"armor": 0.04, "magic_defense": 0.04}},
		"skin": {"name": "Resistência de ferro", "effect": "+4 p.p. de redução de dano e +3 HP/s de regeneração", "flat": {"reduction": 0.04, "regen": 3.0}},
		"guard": {"name": "Juramento de resistência", "effect": "+5 p.p. de eficiência de bloqueio e +5 p.p. de roubo de vida", "flat": {"block_efficiency": 0.05, "lifesteal": 0.05}},
	},
	"brutus": {
		"vigor": {"name": "Casco ancestral", "effect": "+4% de vida e +3 HP/s de regeneração", "percent": {"hp": 0.04}, "flat": {"regen": 3.0}},
		"armor": {"name": "Carapaça rúnica", "effect": "+4% de ambas as defesas", "percent": {"armor": 0.04, "magic_defense": 0.04}},
		"skin": {"name": "Escamas de pedra", "effect": "+5 p.p. de redução de dano e +4 HP/s de regeneração", "flat": {"reduction": 0.05, "regen": 4.0}},
	},
	"fyra": {
		"vigor": {"name": "Véu celeste", "effect": "+3% de vida e +2 HP/s de regeneração", "percent": {"hp": 0.03}, "flat": {"regen": 2.0}},
		"armor": {"name": "Manto sideral", "effect": "+3% de defesa física e +4% de defesa mágica", "percent": {"armor": 0.03, "magic_defense": 0.04}},
		"skin": {"name": "Escudo nebular", "effect": "+5 p.p. de redução de dano e +2 HP/s de regeneração", "flat": {"reduction": 0.05, "regen": 2.0}},
	},
	"niko": {
		"vigor": {"name": "Instinto de sobrevivência", "effect": "+3% de vida e +1 HP/s de regeneração", "percent": {"hp": 0.03}, "flat": {"regen": 1.0}},
		"armor": {"name": "Manto sombrio", "effect": "+1,5 p.p. de esquiva e +1 p.p. de roubo de vida", "flat": {"dodge": 0.015, "lifesteal": 0.01}},
		"skin": {"name": "Sede de combate", "effect": "+3 p.p. de redução de dano e +5 p.p. de roubo de vida", "flat": {"reduction": 0.03, "lifesteal": 0.05}},
	},
}

static func get_definition(hero_id: StringName, talent_id: String) -> Dictionary:
	var result: Dictionary = (DEFINITIONS.get(talent_id, {}) as Dictionary).duplicate(true)
	if result.is_empty() or talent_id in ["bastion", "roots"]:
		return result
	var hero: Dictionary = HERO_VARIANTS.get(String(hero_id), {})
	var variant: Dictionary = hero.get(talent_id, {})
	if not variant.is_empty():
		result.erase("flat")
		result.erase("percent")
		result.merge(variant, true)
	var extra: Dictionary = EXTRA_VARIANTS.get(String(hero_id), {}).get(talent_id, {})
	if extra.has("flat") or extra.has("percent"):
		result.erase("flat")
		result.erase("percent")
	result.merge(extra, true)
	var sustain: Dictionary = SUSTAIN_VARIANTS.get(String(hero_id), {}).get(talent_id, {})
	if not sustain.is_empty():
		result.erase("flat")
		result.erase("percent")
		result.merge(sustain, true)
	return result

static func get_effect(hero_id: StringName, talent_id: String) -> String:
	return str(get_definition(hero_id, talent_id).get("effect", EFFECT_TEXT.get(talent_id, "")))

const STARTER_ACTIVES := ["brutal", "quake", "rush"]
const ADVANCED_ACTIVES := ["blood", "bastion", "roots"]

static func active_unlocked(ranks: Dictionary, skill_id: StringName) -> bool:
	return String(skill_id) in STARTER_ACTIVES or (String(skill_id) in ADVANCED_ACTIVES and int(ranks.get(String(skill_id), 0)) > 0)

static func display_rank(ranks: Dictionary, id: String) -> int:
	return int(ranks.get(id, 0)) + (1 if id in STARTER_ACTIVES else 0)

static func display_max(id: String) -> int:
	return int(DEFINITIONS.get(id, {}).get("max", 0)) + (1 if id in STARTER_ACTIVES else 0)

static func conditional_stats(ranks: Dictionary, ratio: float, ally_alive: bool, hero_id: StringName = &"tigran") -> Dictionary:
	var tuning: Dictionary = CONDITIONAL_TUNING.get(String(hero_id), CONDITIONAL_TUNING["tigran"])
	var result := {}
	var percent := {}
	if ranks.has("frenzy") and ratio <= 0.4:
		percent["physical"] = float(tuning["frenzy"])
		percent["magic"] = float(tuning["frenzy"])
	if ranks.has("last") and ratio <= 0.3:
		result["reduction"] = float(tuning["last"])
	if ally_alive:
		if ranks.has("steel"):
			result["reduction"] = float(result.get("reduction", 0.0)) + float(tuning["steel"])
		if ranks.has("rhythm"):
			percent["speed"] = float(tuning["rhythm"])
		if ranks.has("accord"):
			percent["physical"] = float(percent.get("physical", 0.0)) + float(tuning["accord"])
			percent["magic"] = float(percent.get("magic", 0.0)) + float(tuning["accord"])
	if not percent.is_empty():
		result["percent"] = percent
	return result

const EXTRA_VARIANTS := {
	"tigran": {
		"energy": {
			"name": "Disciplina da lança",
			"effect": "+1 p.p. de redução de recarga",
			"flat": {
				"cooldown": 0.01
			}
		},
		"duelist": {
			"name": "Veterano de duelo",
			"effect": "+8 p.p. de penetração física",
			"flat": {
				"physical_pen": 0.08
			}
		},
		"king": {
			"name": "Coroa do cavaleiro",
			"effect": "+10% de ataque físico",
			"percent": {
				"physical": 0.1
			}
		},
		"frenzy": {
			"name": "Ímpeto de batalha",
			"effect": "+10% de ataque abaixo de 40% da própria vida"
		},
		"last": {
			"name": "Último juramento",
			"effect": "+8 p.p. de redução de dano abaixo de 30% da própria vida"
		},
		"hunt": {
			"name": "Caçada honrada",
			"effect": "+10% de dano contra alvo abaixo de 35% da vida"
		},
		"steel": {
			"name": "Juramento de aço",
			"effect": "+4 p.p. de redução de dano com aliado vivo"
		},
		"rhythm": {
			"name": "Marcha conjunta",
			"effect": "+6% de velocidade de ataque com aliado vivo"
		},
		"accord": {
			"name": "Aliança de lanças",
			"effect": "+8% de ataque com aliado vivo"
		},
		"brutal-force": {
			"name": "Lança pesada"
		},
		"double": {
			"name": "Impacto duplo"
		},
		"bleed": {
			"name": "Ferida profunda"
		},
		"long-bleed": {
			"name": "Sangue prolongado"
		},
		"area": {
			"name": "Abalo amplo"
		},
		"stun": {
			"name": "Impacto atordoante"
		},
		"quick": {
			"name": "Investida rápida"
		},
		"break": {
			"name": "Quebra de defesa"
		}
	},
	"brutus": {
		"energy": {
			"name": "Pulso rúnico",
			"effect": "+1 p.p. de redução de recarga",
			"flat": {
				"cooldown": 0.01
			}
		},
		"duelist": {
			"name": "Escamas ancestrais",
			"effect": "+8 p.p. de eficiência de bloqueio",
			"flat": {
				"block_efficiency": 0.08
			}
		},
		"king": {
			"name": "Soberano da égide",
			"effect": "+10% de armadura",
			"percent": {
				"armor": 0.1
			}
		},
		"frenzy": {
			"name": "Fúria das runas",
			"effect": "+8% de ataque abaixo de 40% da própria vida"
		},
		"last": {
			"name": "Última muralha",
			"effect": "+12 p.p. de redução de dano abaixo de 30% da própria vida"
		},
		"hunt": {
			"name": "Punição rúnica",
			"effect": "+8% de dano contra alvo abaixo de 35% da vida"
		},
		"steel": {
			"name": "Égide compartilhada",
			"effect": "+6 p.p. de redução de dano com aliado vivo"
		},
		"rhythm": {
			"name": "Vigília conjunta",
			"effect": "+4% de velocidade de ataque com aliado vivo"
		},
		"accord": {
			"name": "Pacto pétreo",
			"effect": "+6% de ataque com aliado vivo"
		},
		"brutal-force": {
			"name": "Peso das runas"
		},
		"double": {
			"name": "Eco do escudo"
		},
		"bleed": {
			"name": "Sentença profunda"
		},
		"long-bleed": {
			"name": "Prisão prolongada"
		},
		"area": {
			"name": "Ruptura ampla"
		},
		"stun": {
			"name": "Abalo rúnico"
		},
		"quick": {
			"name": "Escudo veloz"
		},
		"break": {
			"name": "Aríete ancestral"
		}
	},
	"fyra": {
		"energy": {
			"name": "Mana sideral",
			"effect": "+2 p.p. de redução de recarga",
			"flat": {
				"cooldown": 0.02
			}
		},
		"duelist": {
			"name": "Ruptura cósmica",
			"effect": "+8 p.p. de penetração mágica",
			"flat": {
				"magic_pen": 0.08
			}
		},
		"king": {
			"name": "Coroa das estrelas",
			"effect": "+10% de ataque mágico",
			"percent": {
				"magic": 0.1
			}
		},
		"frenzy": {
			"name": "Explosão astral",
			"effect": "+14% de ataque abaixo de 40% da própria vida"
		},
		"last": {
			"name": "Última órbita",
			"effect": "+6 p.p. de redução de dano abaixo de 30% da própria vida"
		},
		"hunt": {
			"name": "Estrela moribunda",
			"effect": "+12% de dano contra alvo abaixo de 35% da vida"
		},
		"steel": {
			"name": "Órbita protetora",
			"effect": "+3 p.p. de redução de dano com aliado vivo"
		},
		"rhythm": {
			"name": "Constelação dupla",
			"effect": "+8% de velocidade de ataque com aliado vivo"
		},
		"accord": {
			"name": "Convergência astral",
			"effect": "+10% de ataque com aliado vivo"
		},
		"brutal-force": {
			"name": "Núcleo do cometa"
		},
		"double": {
			"name": "Cometa gêmeo"
		},
		"bleed": {
			"name": "Calor da supernova"
		},
		"long-bleed": {
			"name": "Chama estelar"
		},
		"area": {
			"name": "Nebulosa ampla"
		},
		"stun": {
			"name": "Colapso astral"
		},
		"quick": {
			"name": "Pulso rápido"
		},
		"break": {
			"name": "Ruptura do véu"
		}
	},
	"luma": {
		"energy": {
			"name": "Sopro da primavera",
			"effect": "+2 p.p. de redução de recarga",
			"flat": {
				"cooldown": 0.02
			}
		},
		"duelist": {
			"name": "Sementes de vida",
			"effect": "+12 p.p. de cura realizada",
			"flat": {
				"healing_done": 0.12
			}
		},
		"king": {
			"name": "Coração da floresta",
			"effect": "+15 p.p. de cura realizada",
			"flat": {
				"healing_done": 0.15
			}
		},
		"frenzy": {
			"name": "Seiva de emergência",
			"effect": "+10% de ataque abaixo de 40% da própria vida"
		},
		"last": {
			"name": "Última raiz",
			"effect": "+9 p.p. de redução de dano abaixo de 30% da própria vida"
		},
		"hunt": {
			"name": "Espinhos da colheita",
			"effect": "+6% de dano contra alvo abaixo de 35% da vida"
		},
		"steel": {
			"name": "Bosque protetor",
			"effect": "+5 p.p. de redução de dano com aliado vivo"
		},
		"rhythm": {
			"name": "Dança das copas",
			"effect": "+5% de velocidade de ataque com aliado vivo"
		},
		"accord": {
			"name": "Pacto de renovação",
			"effect": "+6% de ataque com aliado vivo"
		},
		"brutal-force": {
			"name": "Espinho robusto"
		},
		"double": {
			"name": "Espinho gêmeo"
		},
		"bleed": {
			"name": "Renovação intensa"
		},
		"long-bleed": {
			"name": "Ciclo restaurador"
		},
		"area": {
			"name": "Raízes amplas"
		},
		"stun": {
			"name": "Raízes paralisantes"
		},
		"quick": {
			"name": "Pulso ligeiro"
		},
		"break": {
			"name": "Espinhos do pulso"
		}
	},
	"niko": {
		"energy": {
			"name": "Concentração sombria",
			"effect": "+1 p.p. de redução de recarga",
			"flat": {
				"cooldown": 0.01
			}
		},
		"duelist": {
			"name": "Executor",
			"effect": "+8 p.p. de penetração física",
			"flat": {
				"physical_pen": 0.08
			}
		},
		"king": {
			"name": "Rei das sombras",
			"effect": "+20 p.p. de dano crítico",
			"flat": {
				"crit_damage": 0.2
			}
		},
		"frenzy": {
			"name": "Fúria carmesim",
			"effect": "+12% de ataque abaixo de 40% da própria vida"
		},
		"last": {
			"name": "Última sombra",
			"effect": "+6 p.p. de redução de dano abaixo de 30% da própria vida"
		},
		"hunt": {
			"name": "Execução oportunista",
			"effect": "+16% de dano contra alvo abaixo de 35% da vida"
		},
		"steel": {
			"name": "Sombras unidas",
			"effect": "+3 p.p. de redução de dano com aliado vivo"
		},
		"rhythm": {
			"name": "Caçada em dupla",
			"effect": "+9% de velocidade de ataque com aliado vivo"
		},
		"accord": {
			"name": "Pacto crepuscular",
			"effect": "+9% de ataque com aliado vivo"
		},
		"brutal-force": {
			"name": "Fio profundo"
		},
		"double": {
			"name": "Corte gêmeo"
		},
		"bleed": {
			"name": "Execução profunda"
		},
		"long-bleed": {
			"name": "Hemorragia longa"
		},
		"area": {
			"name": "Dança ampla"
		},
		"stun": {
			"name": "Corte atordoante"
		},
		"quick": {
			"name": "Passo ligeiro"
		},
		"break": {
			"name": "Corte perfurante"
		}
	}
}
const CONDITIONAL_TUNING := {
	"tigran": {
		"frenzy": 0.1,
		"last": 0.08,
		"hunt": 0.1,
		"steel": 0.04,
		"rhythm": 0.06,
		"accord": 0.08
	},
	"brutus": {
		"frenzy": 0.08,
		"last": 0.12,
		"hunt": 0.08,
		"steel": 0.06,
		"rhythm": 0.04,
		"accord": 0.06
	},
	"fyra": {
		"frenzy": 0.14,
		"last": 0.06,
		"hunt": 0.12,
		"steel": 0.03,
		"rhythm": 0.08,
		"accord": 0.1
	},
	"luma": {
		"frenzy": 0.1,
		"last": 0.09,
		"hunt": 0.06,
		"steel": 0.05,
		"rhythm": 0.05,
		"accord": 0.06
	},
	"niko": {
		"frenzy": 0.12,
		"last": 0.06,
		"hunt": 0.16,
		"steel": 0.03,
		"rhythm": 0.09,
		"accord": 0.09
	}
}

static func hunt_multiplier(hero_id: StringName) -> float:
	return 1.0 + float(CONDITIONAL_TUNING.get(String(hero_id), CONDITIONAL_TUNING["tigran"])["hunt"])
