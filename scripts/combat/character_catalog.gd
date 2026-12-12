class_name CharacterCatalog
extends RefCounted

const TEMPORARY_UNLOCK_ALL := true
const STARTING_LEVEL := 1
const STARTING_EXPERIENCE := 0


const HERO_DEFINITIONS := {
	&"tigran": {
		"name": "Maeron",
		"class": "Cavaleiro",
		"unlocked": true,
		"hp": 960,
		"current_hp": 960,
		"attack": 130,
		"defense": 48,
		"attack_speed": 0.95,
		"level": STARTING_LEVEL,
		"experience": STARTING_EXPERIENCE,
	},
	&"fyra": {
		"name": "Nyrelle",
		"class": "Maga",
		"unlocked": true,
		"hp": 780,
		"current_hp": 780,
		"attack": 142,
		"defense": 34,
		"attack_speed": 1.15,
		"level": STARTING_LEVEL,
		"experience": STARTING_EXPERIENCE,
	},
	&"luma": {
		"name": "Serenna",
		"class": "Druida",
		"unlocked": false,
		"hp": 720,
		"current_hp": 720,
		"attack": 126,
		"defense": 31,
		"attack_speed": 1.05,
		"level": STARTING_LEVEL,
		"experience": STARTING_EXPERIENCE,
	},
	&"brutus": {
		"name": "Bramor",
		"class": "Guardião",
		"unlocked": false,
		"hp": 1200,
		"current_hp": 1200,
		"attack": 96,
		"defense": 64,
		"attack_speed": 0.72,
		"level": STARTING_LEVEL,
		"experience": STARTING_EXPERIENCE,
	},
	&"niko": {
		"name": "Dastan",
		"class": "Assassino",
		"unlocked": false,
		"hp": 840,
		"current_hp": 840,
		"attack": 116,
		"defense": 39,
		"attack_speed": 0.9,
		"level": STARTING_LEVEL,
		"experience": STARTING_EXPERIENCE,
	},
}

static func create_roster() -> Array[HeroProfile]:
	var roster: Array[HeroProfile] = []
	for hero_id in HERO_DEFINITIONS:
		roster.append(create_profile(hero_id))
	return roster

static func create_profile(hero_id: StringName) -> HeroProfile:
	if not HERO_DEFINITIONS.has(hero_id):
		return null
	var values: Dictionary = HERO_DEFINITIONS[hero_id]
	return HeroProfile.new(
		hero_id,
		str(values["name"]),
		str(values["class"]),
		bool(values["unlocked"]) or TEMPORARY_UNLOCK_ALL,
		int(values["hp"]),
		int(values["current_hp"]),
		int(values["attack"]),
		int(values["defense"]),
		float(values["attack_speed"]),
		STARTING_LEVEL,
		STARTING_EXPERIENCE
	)
