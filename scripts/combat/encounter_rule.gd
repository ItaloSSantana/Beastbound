class_name EncounterRule
extends Resource

## Optional override. No rule is installed for production campaign phases by default,
## so EnemyCatalog falls back to the established CombatBalance composition.
@export var rule_id: StringName = &""
@export var chapter_id := 0
@export var phase_id := 0
@export var difficulty_id: StringName = &"any"
@export var wave_number := 0 # 0 means every wave in this phase
@export var enemy_ids: Array[StringName] = []
@export_range(0, 1000, 1) var elite_every_n_waves := 0
@export var elite_pool: Array[StringName] = []
@export var special_encounter_ids: Array[StringName] = []
