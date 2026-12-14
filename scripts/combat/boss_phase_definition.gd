class_name BossPhaseDefinition
extends Resource

@export var phase_id: StringName = &""
@export var display_name: String = ""
@export_range(0.0, 1.0, 0.01) var enter_at_hp_ratio := 0.5
@export_range(0.1, 10.0, 0.05) var attack_multiplier := 1.0
@export_range(0.1, 10.0, 0.05) var defense_multiplier := 1.0
@export_range(0.0, 10000000.0, 1.0) var shield_amount := 0.0
@export_range(0.0, 30.0, 0.1) var immunity_seconds := 0.0
@export_range(0.0, 10.0, 0.05) var telegraph_seconds := 0.0
@export var ability_id: StringName = &""
