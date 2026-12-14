class_name EnemyDropDefinition
extends Resource

@export var item_id: StringName = &""
@export_range(1, 999, 1) var quantity_base := 1
@export_range(0.0, 100.0, 0.1) var drop_chance_percent := 0.0
@export_range(0.0, 100.0, 0.1) var critical_chance_percent := 0.0
