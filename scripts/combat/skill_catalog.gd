class_name SkillCatalog
extends RefCounted

# Initial tuning; the skill tree controls which of these can be selected.
const DEFINITIONS := {
	&"brutal": {"name": "Golpe brutal", "icon": "brutal", "multiplier": 1.4, "cooldown": 8.0, "area": false},
	&"quake": {"name": "Impacto sísmico", "icon": "quake", "multiplier": 1.0, "cooldown": 12.0, "area": true, "effect": &"slow", "duration": 2.0, "potency": 0.2, "chance": 0.5},
	&"rush": {"name": "Investida bestial", "icon": "rush", "multiplier": 1.2, "cooldown": 9.0, "area": false},
	&"blood": {"name": "Lança sangrenta", "icon": "blood", "multiplier": 1.55, "cooldown": 10.0, "area": false, "effect": &"bleed", "duration": 3.0, "potency": 30.0, "chance": 0.85},
	&"bastion": {"name": "Juramento de ferro", "icon": "shield", "multiplier": 1.0, "cooldown": 14.0, "area": false, "guard_factor": 0.18, "guard_duration": 5.0},
	&"roots": {"name": "Marcha triunfal", "icon": "wild", "multiplier": 1.25, "cooldown": 11.0, "area": true, "effect": &"slow", "duration": 3.0, "potency": 0.25, "chance": 0.65},
}

const HERO_VARIANTS := {
	"brutus": {
		"bastion": {"name":"Fortaleza rúnica","multiplier":0.85,"cooldown":15,"guard_factor":0.22,"guard_duration":5,"guard_party":true},
		"roots": {"name":"Selo de contenção","multiplier":1,"cooldown":11,"effect":"root","duration":2,"potency":1,"chance":0.65},
		"blood": {"name":"Sentença de pedra","multiplier":1.35,"cooldown":12,"effect":"stun","duration":1.5,"potency":1,"chance":0.7},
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
		"bastion": {"name":"Véu constelar","multiplier":1,"cooldown":13,"guard_factor":0.16,"guard_duration":5},
		"roots": {"name":"Eclipse","multiplier":1.15,"cooldown":12,"effect":"curse","duration":3,"potency":0.2,"chance":0.65},
		"blood": {"name":"Supernova","multiplier":1.2,"cooldown":14,"area":true,"effect":"burn","duration":3,"potency":25,"chance":0.8},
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
		"bastion": {"name":"Casulo espiritual","multiplier":0.8,"cooldown":15,"guard_factor":0.15,"guard_duration":5,"guard_party":true},
		"roots": {"name":"Primavera eterna","multiplier":0,"cooldown":14,"heal_factor":0.65,"heal_all":true},
		"blood": {"name":"Renovação ancestral","multiplier":0,"cooldown":12,"heal_factor":1.1},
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
		"bastion": {"name":"Manto do crepúsculo","multiplier":1.15,"cooldown":13,"guard_factor":0.16,"guard_duration":4},
		"roots": {"name":"Névoa carmesim","multiplier":1.2,"cooldown":11,"effect":"blind","duration":3,"potency":0.2,"chance":0.65},
		"blood": {"name":"Execução carmesim","multiplier":1.75,"cooldown":11,"effect":"bleed","duration":4,"potency":25,"chance":0.9},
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

static func get_skill(id: StringName, hero_id: StringName = &"tigran", ranks: Dictionary = {}) -> Dictionary:
	var result: Dictionary = (DEFINITIONS.get(id, {}) as Dictionary).duplicate(true)
	if not result.is_empty():
		var variants: Dictionary = HERO_VARIANTS.get(String(hero_id), {})
		result.merge(variants.get(String(id), {}), true)
		var upgrades := maxi(0, int(ranks.get(String(id), 0)) - (1 if id in [&"blood", &"bastion", &"roots"] else 0))
		var rank_factor := 1.0 + 0.08 * upgrades
		if result.has("heal_factor"):
			result["heal_factor"] = float(result["heal_factor"]) * rank_factor
			result.erase("effect")
		else:
			result["multiplier"] = float(result["multiplier"]) * rank_factor
		match id:
			&"brutal":
				if ranks.has("brutal-force"):
					result["multiplier"] = float(result["multiplier"]) * 1.15
				if ranks.has("double"):
					result["multiplier"] = float(result["multiplier"]) * 1.25
			&"quake":
				if ranks.has("area"):
					result["multiplier"] = float(result["multiplier"]) * 1.15
				if ranks.has("stun"):
					result.merge({"effect": &"stun", "duration": 1.0, "potency": 1.0, "chance": minf(1.0, float(result.get("chance", 0.0)) + 0.35)}, true)
			&"rush":
				if ranks.has("quick"):
					result["cooldown"] = float(result["cooldown"]) * 0.8
				if ranks.has("break"):
					result["multiplier"] = float(result["multiplier"]) * 1.15
			&"bastion":
				result["guard_factor"] = float(result["guard_factor"]) * rank_factor
				if ranks.has("bastion-strength"):
					result["guard_factor"] = float(result["guard_factor"]) + 0.05
				if ranks.has("bastion-duration"):
					result["guard_duration"] = float(result["guard_duration"]) + 2.0
			&"roots":
				if ranks.has("roots-power"):
					var potency_key := "heal_factor" if result.has("heal_factor") else "multiplier"
					result[potency_key] = float(result[potency_key]) * 1.2
				if ranks.has("roots-quick"):
					result["cooldown"] = float(result["cooldown"]) * 0.8
			&"blood":
				if ranks.has("bleed"):
					var key := "heal_factor" if result.has("heal_factor") else "multiplier"
					result[key] = float(result[key]) * 1.2
				if ranks.has("long-bleed"):
					if result.has("heal_factor"):
						result["cooldown"] = float(result["cooldown"]) * 0.85
					else:
						result["duration"] = float(result.get("duration", 0.0)) + 2.0
	return result
