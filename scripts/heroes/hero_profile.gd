class_name HeroProfile
extends RefCounted

const ExperienceProgressionScript = preload("res://scripts/rewards/experience_progression.gd")
const CombatAttributes = preload("res://scripts/combat/combat_attributes.gd")

var attribute_modifiers: Dictionary = {}
var equipped_skills: Array[StringName] = []
var skill_modes: Dictionary = {}
const TalentCatalog = preload("res://scripts/heroes/talent_catalog.gd")
var talent_ranks: Dictionary = {}
const TalentTestMode = preload("res://scripts/heroes/talent_test_mode.gd")

func talent_budget_level() -> int:
	return level + (TalentTestMode.EXTRA_TALENT_POINTS if TalentTestMode.enabled() else 0)

func talent_points() -> int:
	return maxi(0, talent_budget_level() - 1 - TalentCatalog.spent(talent_ranks))

func restore_talents(raw: Variant) -> void:
	talent_ranks = TalentCatalog.sanitize(raw, talent_budget_level())
	attribute_modifiers["skills"] = TalentCatalog.modifiers(talent_ranks, id)

func invest_talent(talent_id: String) -> bool:
	if not TalentCatalog.can_invest(talent_ranks, talent_id, talent_budget_level()):
		return false
	talent_ranks[talent_id] = int(talent_ranks.get(talent_id, 0)) + 1
	attribute_modifiers["skills"] = TalentCatalog.modifiers(talent_ranks, id)
	return true

var id: StringName
var display_name: String
var hero_class: String
var is_unlocked: bool
var max_hp: int
var current_hp: int
var attack: int
var defense: int
var attack_speed: float
var level: int
var experience: int
var base_hp: int
var base_attack: int
var base_defense: int

func _init(
	p_id: StringName,
	p_display_name: String,
	p_hero_class: String,
	p_is_unlocked: bool,
	p_max_hp: int,
	p_current_hp: int,
	p_attack: int,
	p_defense: int,
	p_attack_speed: float,
	p_level: int,
	p_experience: int = 0
) -> void:
	id = p_id
	display_name = p_display_name
	hero_class = p_hero_class
	is_unlocked = p_is_unlocked
	max_hp = maxi(1, p_max_hp)
	current_hp = clampi(p_current_hp, 0, max_hp)
	attack = maxi(0, p_attack)
	defense = maxi(0, p_defense)
	attack_speed = maxf(0.1, p_attack_speed)
	level = maxi(1, p_level)
	experience = maxi(0, p_experience)
	base_hp = max_hp
	base_attack = attack
	base_defense = defense
	refresh_level_stats()

func experience_needed_for_next_level() -> int:
	return ExperienceProgressionScript.required_xp_for_level(level)

func award_experience(amount: int) -> Dictionary:
	var gained := maxi(0, amount)
	if gained <= 0:
		return {
			"experience_gained": 0,
			"levels_gained": 0,
			"level": level,
			"current_experience": experience,
			"experience_to_next_level": experience_needed_for_next_level(),
		}
	experience += gained
	var levels_gained := 0
	while experience >= experience_needed_for_next_level():
		experience -= experience_needed_for_next_level()
		level += 1
		levels_gained += 1
	refresh_level_stats()
	return {
		"experience_gained": gained,
		"levels_gained": levels_gained,
		"level": level,
		"current_experience": experience,
		"experience_to_next_level": experience_needed_for_next_level(),
	}

func create_combatant() -> CombatantData:
	var unit := CombatantData.new(
		id,
		display_name,
		false,
		max_hp,
		attack,
		defense,
		attack_speed,
		level,
		current_hp
	)
	unit.attribute_modifiers = attribute_modifiers.duplicate(true)
	unit.talent_ranks = talent_ranks.duplicate(true)
	unit.equipped_skills = equipped_skills.duplicate()
	unit.skill_modes = skill_modes.duplicate()
	unit.refresh_max_hp()
	return unit

func effective_attributes() -> Dictionary:
	return CombatAttributes.resolve(CombatAttributes.base_values(id, max_hp, attack, defense, attack_speed), attribute_modifiers)

func attribute_breakdown(key: String) -> Dictionary:
	var initial := CombatAttributes.base_values(id, base_hp, base_attack, base_defense, attack_speed)
	var leveled := CombatAttributes.base_values(id, max_hp, attack, defense, attack_speed)
	if not initial.has(key):
		return {}
	var base_value := float(initial[key])
	var previous := float(leveled[key])
	var result := {"base": base_value, "growth": previous - base_value}
	var applied := {}
	for source in CombatAttributes.SOURCES:
		applied[source] = attribute_modifiers.get(source, {})
		var next := float(CombatAttributes.resolve(leveled, applied)[key])
		result[source] = next - previous
		previous = next
	result["total"] = previous
	return result

func refresh_level_stats() -> void:
	var offset := maxi(0, level - 1)
	var growth := float(mini(offset, 20)) + float(maxi(0, offset - 20)) * 0.55
	var previous_hp := max_hp
	var was_alive := current_hp > 0
	max_hp = roundi(base_hp * (1.0 + 0.03 * growth))
	attack = roundi(base_attack * (1.0 + 0.025 * growth))
	defense = roundi(base_defense * (1.0 + 0.02 * growth))
	current_hp = clampi(current_hp + max_hp - previous_hp, 0, max_hp) if was_alive else 0
