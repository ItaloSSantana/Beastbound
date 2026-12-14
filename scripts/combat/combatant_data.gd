class_name CombatantData
extends RefCounted

const Attributes = preload("res://scripts/combat/combat_attributes.gd")
const StatusEffectsScript = preload("res://scripts/combat/status_effects.gd")
var attribute_modifiers: Dictionary = {}
const TalentCatalog = preload("res://scripts/heroes/talent_catalog.gd")
var talent_ranks: Dictionary = {}
var living_ally := false
var guard_remaining := 0.0
var guard_reduction := 0.0
var status_effects := StatusEffectsScript.new()
var attack_rate_revision := -1
var equipped_skills: Array[StringName] = []
var skill_modes: Dictionary = {}
var skill_cooldowns: Dictionary = {}
var regeneration_remainder := 0.0
var regeneration_rate := 0.0
var enemy_rank: StringName = &""
var enemy_family: StringName = &""
var enemy_region_ids: Array[int] = []
var enemy_reward_id: StringName = &""
var enemy_visual_key: StringName = &""
var enemy_visual_path := ""
var enemy_area_attack_interval := 0
var enemy_abilities: Array[EnemyAbilityDefinition] = []
var boss_phases: Array[Resource] = []
var boss_phase_index := -1
var boss_shield := 0.0
var boss_immunity_remaining := 0.0
var boss_attack_multiplier := 1.0
var boss_defense_multiplier := 1.0
var shield_absorbed_last_hit := 0.0
var last_regeneration_attempted := 0
var enemy_definition: EnemyDefinition

# Opt-in only for the isolated Balance Lab. Public callers still receive
# independent dictionaries; mutable inputs are checked against deep snapshots.
static var lab_cache_enabled := false
static var lab_fast_ticks := false
static var lab_cache_hits := 0
static var lab_cache_misses := 0
var _cache_key: Array = []
var _cache_modifiers: Dictionary = {}
var _cache_ranks: Dictionary = {}
var _cache_value: Dictionary = {}

func attributes() -> Dictionary:
	if not lab_cache_enabled:
		return _resolve_attributes()
	var ratio := float(current_hp) / float(maxi(1, max_hp))
	var key := [species_id, base_max_hp, attack, defense, attack_speed, living_ally, ratio <= 0.4, ratio <= 0.3, guard_remaining > 0.0, guard_reduction, status_effects.has(&"slow"), status_effects.potency(&"slow"), status_effects.has(&"blind"), status_effects.potency(&"blind"), status_effects.has(&"curse"), status_effects.potency(&"curse")]
	if not _cache_value.is_empty() and key == _cache_key and attribute_modifiers == _cache_modifiers and talent_ranks == _cache_ranks:
		lab_cache_hits += 1
		return _cache_value.duplicate()
	lab_cache_misses += 1
	_cache_key = key
	_cache_modifiers = attribute_modifiers.duplicate(true)
	_cache_ranks = talent_ranks.duplicate(true)
	_cache_value = _resolve_attributes()
	return _cache_value.duplicate()

func _resolve_attributes() -> Dictionary:
	var sources := attribute_modifiers
	if not talent_ranks.is_empty():
		sources = attribute_modifiers.duplicate(true)
		var extra := TalentCatalog.conditional_stats(talent_ranks, float(current_hp) / float(maxi(1, max_hp)), living_ally, species_id)
		var existing: Dictionary = sources.get("skills", {})
		for key in extra:
			if key == "percent":
				var percentages: Dictionary = existing.get(key, {})
				for stat in extra[key]:
					percentages[stat] = float(percentages.get(stat, 0.0)) + float(extra[key][stat])
				existing[key] = percentages
			else:
				existing[key] = float(existing.get(key, 0.0)) + float(extra[key])
		sources["skills"] = existing
	var result := Attributes.resolve(Attributes.base_values(species_id, base_max_hp, attack, defense, attack_speed), sources)
	if guard_remaining > 0.0:
		result["reduction"] = float(result["reduction"]) + guard_reduction
	if status_effects.has(&"slow"):
		result["speed"] = float(result["speed"]) * (1.0 - clampf(status_effects.potency(&"slow"), 0.0, 0.8))
		result["movement"] = float(result["movement"]) * (1.0 - clampf(status_effects.potency(&"slow"), 0.0, 0.8))
	if status_effects.has(&"blind"):
		result["accuracy"] = maxf(0.0, float(result["accuracy"]) - status_effects.potency(&"blind"))
	if status_effects.has(&"curse"):
		var factor := 1.0 - clampf(status_effects.potency(&"curse"), 0.0, 0.8)
		for key in ["physical", "magic", "armor", "magic_defense"]:
			result[key] = float(result[key]) * factor
	return result

var id: StringName
var species_id: StringName
var attacks_performed := 0
var passive_strikes := 0
var support_hits := 0
var display_name: String
var is_enemy: bool
var max_hp: int
var base_max_hp: int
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
	base_max_hp = max_hp
	current_hp = clampi(p_current_hp if p_current_hp >= 0 else max_hp, 0, max_hp)
	attack = maxi(0, p_attack)
	defense = maxi(0, p_defense)
	attack_speed = maxf(0.1, p_attack_speed)
	level = maxi(1, p_level)

func is_alive() -> bool:
	return current_hp > 0

func refresh_max_hp() -> void:
	var old_max := max_hp
	var alive := is_alive()
	max_hp = maxi(1, roundi(float(attributes()["hp"])))
	var effective := attributes()
	regeneration_rate = maxf(0.0, float(effective["regen"])) * maxf(0.0, float(effective["healing_received"]))
	current_hp = clampi(current_hp + max_hp - old_max, 0, max_hp) if alive else 0

func damage_against(target: CombatantData, multiplier: float = 1.0) -> int:
	return int(resolve_against(target, multiplier)["damage"])

func resolve_against(target: CombatantData, multiplier: float = 1.0, defense_scale: float = 1.0) -> Dictionary:
	var offense := attributes()
	if not is_enemy:
		passive_strikes += 1
		var target_ratio := float(target.current_hp) / float(target.max_hp)
		multiplier *= HeroPassives.attack_multiplier(species_id, passive_strikes, target_ratio)
		if talent_ranks.has("hunt") and target_ratio <= 0.35:
			multiplier *= TalentCatalog.hunt_multiplier(species_id)
	for key in ["physical", "magic"]:
		offense[key] = float(offense[key]) * maxf(0.0, multiplier)
	for element in Attributes.ELEMENTS:
		var key: String = "damage_" + element
		offense[key] = float(offense[key]) * maxf(0.0, multiplier)
	var target_stats := target.attributes()
	if defense_scale < 1.0:
		for key in ["armor", "magic_defense"]:
			target_stats[key] = float(target_stats[key]) * clampf(defense_scale, 0.0, 1.0)
	return Attributes.resolve_attack(offense, target_stats, randf(), randf(), randf())

func apply_skill_guard(amount: float, duration: float) -> void:
	if is_alive() and amount > 0.0 and duration > 0.0:
		# A stronger active protection replaces the previous one; no stacking.
		if guard_remaining <= 0.0 or amount >= guard_reduction:
			guard_reduction = clampf(amount, 0.0, 0.6)
			guard_remaining = duration

func advance_skill_cooldowns(delta: float) -> void:
	guard_remaining = maxf(0.0, guard_remaining - delta)
	boss_immunity_remaining = maxf(0.0, boss_immunity_remaining - delta)
	if lab_fast_ticks and delta >= 0.0:
		# Values may be updated while iterating; no keys are added or erased.
		for id in skill_cooldowns:
			var remaining := float(skill_cooldowns[id])
			if remaining != 0.0 or not skill_cooldowns[id] is float:
				skill_cooldowns[id] = maxf(0.0, remaining - delta)
		return
	for id in skill_cooldowns.keys():
		skill_cooldowns[id] = maxf(0.0, float(skill_cooldowns[id]) - delta)

func receive_damage(amount: int) -> int:
	shield_absorbed_last_hit = 0.0
	if not is_alive() or amount <= 0 or boss_immunity_remaining > 0.0:
		return 0
	var remaining := float(maxi(1, amount))
	if boss_shield > 0.0:
		shield_absorbed_last_hit = minf(boss_shield, remaining)
		boss_shield -= shield_absorbed_last_hit
		remaining -= shield_absorbed_last_hit
	var applied_damage := mini(current_hp, maxi(0, roundi(remaining)))
	current_hp -= applied_damage
	return applied_damage

func activate_boss_phase(phase_index: int) -> Resource:
	if phase_index <= boss_phase_index or phase_index < 0 or phase_index >= boss_phases.size():
		return null
	var phase := boss_phases[phase_index] as BossPhaseDefinition
	if phase == null:
		return null
	boss_phase_index = phase_index
	boss_attack_multiplier = phase.attack_multiplier
	boss_defense_multiplier = phase.defense_multiplier
	boss_shield += phase.shield_amount
	boss_immunity_remaining = maxf(boss_immunity_remaining, phase.immunity_seconds)
	return phase

func apply_enemy_ability(ability: EnemyAbilityDefinition) -> void:
	if ability == null:
		return
	boss_shield += ability.shield_amount
	boss_immunity_remaining = maxf(boss_immunity_remaining, ability.immunity_seconds)

func receive_healing(amount: float, source_efficiency: float = 1.0) -> int:
	if not is_alive() or amount <= 0.0:
		return 0
	var healing := maxi(0, roundi(amount * maxf(0.0, source_efficiency) * maxf(0.0, float(attributes()["healing_received"]))))
	var applied := mini(healing, max_hp - current_hp)
	current_hp += applied
	return applied

func advance_regeneration(delta: float) -> int:
	last_regeneration_attempted = 0
	if not is_alive() or delta <= 0.0 or current_hp >= max_hp or regeneration_rate <= 0.0:
		regeneration_remainder = 0.0
		return 0
	regeneration_remainder += regeneration_rate * delta
	var whole := floori(regeneration_remainder)
	regeneration_remainder -= whole
	last_regeneration_attempted = whole
	var applied := mini(whole, max_hp - current_hp)
	current_hp += applied
	return applied
