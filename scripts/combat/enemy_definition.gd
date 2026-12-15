class_name EnemyDefinition
extends Resource

## Data-only enemy template. Combat instances remain CombatantData objects.
@export var enemy_id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var role: StringName = &"common" # common, elite, boss
@export var development_only := false
@export var family_id: StringName = &""
@export var region_ids: Array[int] = []
@export_range(1, 100000000, 1) var base_hp := 1
@export_range(0, 1000000, 1) var base_attack := 0
@export_range(0, 1000000, 1) var base_defense := 0
@export_range(0.1, 20.0, 0.05) var base_attack_speed := 1.0
@export var resistances: Dictionary = {}
@export var weaknesses: Dictionary = {}
@export var ability_ids: Array[StringName] = []
@export var passive_ids: Array[StringName] = []
@export var effect_ids: Array[StringName] = []
@export var reward_id: StringName = &""
@export var visual_key: StringName = &""
@export_file("*.svg", "*.png", "*.webp") var visual_path := ""
@export_file("*.png", "*.webp") var animation_sheet_path := ""
@export var area_attack_interval := 0
@export var boss_phases: Array[Resource] = []
@export var stat_multipliers: Dictionary = {"hp": 1.0, "attack": 1.0, "defense": 1.0, "speed": 1.0}
