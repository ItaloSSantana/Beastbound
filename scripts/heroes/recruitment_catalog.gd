class_name RecruitmentCatalog
extends RefCounted

## Declarative recruitment requirements. The `type` field makes the catalog
## extensible without embedding character-specific rules in HeroRoster.
const DEFINITIONS := {
	&"tigran": {
		"type": &"starting", "requirement_text": "Disponível desde o início",
		"description": "Um cavaleiro dedicado à proteção de seus companheiros.", "specialization": "Linha de frente",
	},
	&"fyra": {
		"type": &"starting", "requirement_text": "Disponível desde o início",
		"description": "Uma maga que canaliza poder arcano contra seus inimigos.", "specialization": "Magia arcana",
	},
	&"luma": {
		"type": &"phase_completed", "difficulty": &"normal", "phase_id": &"1-3",
		"requirement_text": "Conclua Normal 1-3", "description": "Uma druida conectada à energia viva da floresta.", "specialization": "Suporte natural",
	},
	&"brutus": {
		"type": &"phase_completed", "difficulty": &"normal", "phase_id": &"1-5",
		"requirement_text": "Conclua Normal 1-5", "description": "Um guardião resistente que protege a equipe.", "specialization": "Defesa",
	},
	&"niko": {
		"type": &"phase_completed", "difficulty": &"normal", "phase_id": &"1-7",
		"requirement_text": "Conclua Normal 1-7", "description": "Um assassino ágil que ataca alvos vulneráveis.", "specialization": "Ataque preciso",
	},
}

static func get_requirement(hero_id: StringName) -> Dictionary:
	var requirement: Variant = DEFINITIONS.get(hero_id, {})
	return (requirement as Dictionary).duplicate(true) if requirement is Dictionary else {}

static func get_hero_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for hero_id in DEFINITIONS:
		result.append(StringName(hero_id))
	return result

static func is_starting_hero(hero_id: StringName) -> bool:
	return StringName(get_requirement(hero_id).get("type", &"")) == &"starting"
