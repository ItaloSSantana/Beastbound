class_name CharacterCatalog
extends RefCounted

const STARTING_TEAM_IDS := [&"tigran", &"fyra"]

const HERO_DEFINITIONS := {
	&"tigran": {
		"name": "Tigran",
		"class": "Guerreiro",
		"unlocked": true,
		"hp": 960,
		"current_hp": 840,
		"attack": 130,
		"defense": 48,
		"attack_speed": 0.95,
		"level": 12,
	},
	&"fyra": {
		"name": "Fyra",
		"class": "Maga",
		"unlocked": true,
		"hp": 780,
		"current_hp": 615,
		"attack": 142,
		"defense": 34,
		"attack_speed": 1.15,
		"level": 11,
	},
	&"luma": {
		"name": "Luma",
		"class": "Arqueira",
		"unlocked": false,
		"hp": 720,
		"current_hp": 720,
		"attack": 126,
		"defense": 31,
		"attack_speed": 1.05,
		"level": 1,
	},
	&"brutus": {
		"name": "Brutus",
		"class": "Guardião",
		"unlocked": false,
		"hp": 1200,
		"current_hp": 1200,
		"attack": 96,
		"defense": 64,
		"attack_speed": 0.72,
		"level": 1,
	},
	&"niko": {
		"name": "Niko",
		"class": "Alquimista",
		"unlocked": false,
		"hp": 840,
		"current_hp": 840,
		"attack": 116,
		"defense": 39,
		"attack_speed": 0.9,
		"level": 1,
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
		bool(values["unlocked"]),
		int(values["hp"]),
		int(values["current_hp"]),
		int(values["attack"]),
		int(values["defense"]),
		float(values["attack_speed"]),
		int(values["level"])
	)

static func create_party() -> Array[CombatantData]:
	var party: Array[CombatantData] = []
	for hero_id in STARTING_TEAM_IDS:
		var profile := create_profile(hero_id)
		if profile != null:
			party.append(profile.create_combatant())
	return party
