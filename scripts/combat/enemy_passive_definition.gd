class_name EnemyPassiveDefinition
extends Resource

## Passive stat modifier consumed when EnemyCatalog creates a combat instance.
@export var passive_id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var stat_modifiers: Dictionary = {}
