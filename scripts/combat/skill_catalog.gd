class_name SkillCatalog
extends RefCounted

# Initial tuning; the skill tree controls which of these can be selected.
const DEFINITIONS := {
	&"brutal": {"name": "Golpe brutal", "icon": "brutal", "multiplier": 1.4, "cooldown": 8.0, "area": false},
	&"quake": {"name": "Impacto sísmico", "icon": "quake", "multiplier": 1.0, "cooldown": 12.0, "area": true, "effect": &"slow", "duration": 2.0, "potency": 0.2, "chance": 0.5},
	&"rush": {"name": "Investida bestial", "icon": "rush", "multiplier": 1.2, "cooldown": 9.0, "area": false},
}

const HERO_VARIANTS := {
	"brutus": {
		"brutal": {
			"name": "Martelo rúnico",
			"multiplier": 1.45,
			"cooldown": 9
		},
		"quake": {
			"name": "Abalo ancestral",
			"multiplier": 1.05,
			"cooldown": 12,
			"chance": 0.7
		},
		"rush": {
			"name": "Investida de escudo",
			"multiplier": 1.25,
			"cooldown": 10,
			"effect": "stun",
			"duration": 1,
			"potency": 1,
			"chance": 0.25
		}
	},
	"fyra": {
		"brutal": {
			"name": "Cometa astral",
			"multiplier": 1.5,
			"cooldown": 8
		},
		"quake": {
			"name": "Nebulosa",
			"multiplier": 1.05,
			"cooldown": 12,
			"chance": 0.6
		},
		"rush": {
			"name": "Pulso estelar",
			"multiplier": 1.2,
			"cooldown": 7
		}
	},
	"luma": {
		"brutal": {
			"name": "Espinho ancestral",
			"multiplier": 1.35,
			"cooldown": 8
		},
		"quake": {
			"name": "Raízes vivas",
			"multiplier": 0.9,
			"cooldown": 11,
			"chance": 0.8
		},
		"rush": {
			"name": "Pulso vital",
			"multiplier": 1.15,
			"cooldown": 9
		}
	},
	"niko": {
		"brutal": {
			"name": "Corte carmesim",
			"multiplier": 1.55,
			"cooldown": 9
		},
		"quake": {
			"name": "Dança das lâminas",
			"multiplier": 1.05,
			"cooldown": 12,
			"chance": 0.35
		},
		"rush": {
			"name": "Passo sombrio",
			"multiplier": 1.3,
			"cooldown": 7
		}
	}
}

static func get_skill(id: StringName, hero_id: StringName = &"tigran") -> Dictionary:
	var result: Dictionary = (DEFINITIONS.get(id, {}) as Dictionary).duplicate(true)
	if not result.is_empty():
		var variants: Dictionary = HERO_VARIANTS.get(String(hero_id), {})
		result.merge(variants.get(String(id), {}), true)
	return result
