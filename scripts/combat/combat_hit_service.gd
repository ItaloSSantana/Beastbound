class_name CombatHitService
extends RefCounted

## Application service for combat hit resolution.
## It owns no battle state; the manager supplies the party and combatants.
## Keeping bond modifiers behind this boundary makes the mathematical hit
## pipeline independently replaceable and testable without SceneTree access.
var _bond_manager: Node

func configure(bond_manager: Node) -> void:
	_bond_manager = bond_manager

func resolve(party: Array, attacker: CombatantData, target: CombatantData, multiplier: float = 1.0) -> Dictionary:
	if _bond_manager == null or attacker == null or target == null:
		return {"damage": 0, "raw_damage": 0.0, "calculated_damage": 0}
	var defense_scale: float = _bond_manager.call("defense_scale", party, attacker, target)
	if target.is_enemy:
		defense_scale *= target.boss_defense_multiplier
	var attack_multiplier := multiplier * attacker.boss_attack_multiplier if attacker.is_enemy else multiplier
	var result := attacker.resolve_against(target, attack_multiplier, defense_scale)
	return _bond_manager.call("modify_hit", party, attacker, target, result)
