class_name CombatantData
extends RefCounted

const Attributes = preload("res://scripts/combat/combat_attributes.gd")
var attribute_modifiers: Dictionary = {}

func attributes() -> Dictionary:
	return Attributes.resolve(Attributes.base_values(species_id, max_hp, attack, defense, attack_speed), attribute_modifiers)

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
	return Attributes.damage(attributes(), target.attributes(), randf(), randf(), randf())

func receive_damage(amount: int) -> int:
	if not is_alive() or amount <= 0:
		return 0
	var applied_damage := mini(current_hp, maxi(1, amount))
	current_hp -= applied_damage
	return applied_damage
