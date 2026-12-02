class_name HeroProfile
extends RefCounted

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
	p_level: int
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
