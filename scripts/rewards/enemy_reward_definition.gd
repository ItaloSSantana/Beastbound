class_name EnemyRewardDefinition
extends Resource

@export var enemy_id: StringName = &""
@export_range(0, 1000000, 1) var coins_min := 0
@export_range(0, 1000000, 1) var coins_max := 0
@export_range(0, 1000000, 1) var experience := 0
@export var drops: Array[Resource] = []

func to_dictionary() -> Dictionary:
	var drop_rows: Array[Dictionary] = []
	for value in drops:
		var drop := value as EnemyDropDefinition
		if drop == null:
			continue
		drop_rows.append({"item_id": drop.item_id, "quantity_base": drop.quantity_base, "drop_chance_percent": drop.drop_chance_percent, "critical_chance_percent": drop.critical_chance_percent})
	return {"coins_min": coins_min, "coins_max": coins_max, "experience": experience, "drops": drop_rows}
