class_name EnemyAbilityDefinition
extends Resource

@export var ability_id: StringName = &""
@export var display_name: String = ""
@export var trigger: StringName = &"attack_interval" # attack_interval, hp_threshold
@export_range(1, 100, 1) var attack_interval := 3
@export_range(0.0, 1.0, 0.01) var hp_threshold := 0.5
@export_range(0.0, 60.0, 0.1) var cooldown := 8.0
@export_range(0.1, 10.0, 0.05) var damage_multiplier := 1.0
@export var area := false
@export var effect_id: StringName = &""
@export_range(0.0, 1.0, 0.01) var effect_chance := 0.0
@export_range(0.0, 60.0, 0.1) var effect_duration := 0.0
@export_range(0.0, 100000.0, 0.1) var effect_potency := 0.0
@export_range(0.0, 10000000.0, 1.0) var shield_amount := 0.0
@export_range(0.0, 30.0, 0.1) var immunity_seconds := 0.0
@export_range(0.0, 10.0, 0.05) var telegraph_seconds := 0.0
