class_name HeroProfile
extends RefCounted

const ExperienceProgressionScript = preload("res://scripts/rewards/experience_progression.gd")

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
	return CombatantData.new(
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

func refresh_level_stats() -> void:
	var offset := maxi(0, level - 1)
	var previous_hp := max_hp
	max_hp = roundi(base_hp * (1.0 + 0.03 * offset))
	attack = roundi(base_attack * (1.0 + 0.025 * offset))
	defense = roundi(base_defense * (1.0 + 0.02 * offset))
	current_hp = clampi(current_hp + max_hp - previous_hp, 0, max_hp)
