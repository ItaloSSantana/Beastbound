class_name SkillCatalog
extends RefCounted

# Initial tuning; the skill tree controls which of these can be selected.
const DEFINITIONS := {
	&"brutal": {"name": "Golpe brutal", "icon": "brutal", "multiplier": 1.4, "cooldown": 8.0, "area": false},
	&"quake": {"name": "Impacto sísmico", "icon": "quake", "multiplier": 1.0, "cooldown": 12.0, "area": true, "effect": &"slow", "duration": 2.0, "potency": 0.2, "chance": 0.5},
	&"rush": {"name": "Investida bestial", "icon": "rush", "multiplier": 1.2, "cooldown": 9.0, "area": false},
}

static func get_skill(id: StringName) -> Dictionary:
	return (DEFINITIONS.get(id, {}) as Dictionary).duplicate()
