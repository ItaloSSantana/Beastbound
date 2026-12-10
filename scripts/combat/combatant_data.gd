class_name CombatantData
extends RefCounted

var id: StringName
var species_id: StringName
var attacks_performed := 0
var display_name: String
var is_enemy: bool
var max_hp: int
var current_hp: int
var attack: int
var defense: int
var attack_speed: float # Ataques por segundo.
var level: int

func _init(
	p_id: StringName,
	p_display_name: String,
	p_is_enemy: bool,
	p_max_hp: int,
	p_attack: int,
	p_defense: int,
	p_attack_speed: float,
	p_level: int,
	p_current_hp: int = -1
) -> void:
	id = p_id
	species_id = p_id
	display_name = p_display_name
	is_enemy = p_is_enemy
	max_hp = maxi(1, p_max_hp)
	current_hp = clampi(p_current_hp if p_current_hp >= 0 else max_hp, 0, max_hp)
	attack = maxi(0, p_attack)
	defense = maxi(0, p_defense)
	attack_speed = maxf(0.1, p_attack_speed)
	level = maxi(1, p_level)

func is_alive() -> bool:
	return current_hp > 0

func damage_against(target: CombatantData) -> int:
	return maxi(1, attack - target.defense)

func receive_damage(amount: int) -> int:
	if not is_alive():
		return 0
	var applied_damage := mini(current_hp, maxi(1, amount))
	current_hp -= applied_damage
	return applied_damage
