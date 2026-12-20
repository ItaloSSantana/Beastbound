extends RefCounted
## Deterministic reward resolution with injected rolls.

static func resolve_drop_rolls(
	drop_definition: Dictionary,
	drop_roll_percent: float,
	critical_roll_percent: float
) -> Dictionary:
	var item_id := StringName(drop_definition.get("item_id", &""))
	var quantity_base := maxi(0, int(drop_definition.get("quantity_base", 0)))
	var drop_chance := clampf(float(drop_definition.get("drop_chance_percent", 0.0)), 0.0, 100.0)
	if quantity_base <= 0 or drop_roll_percent >= drop_chance:
		return {"item_id": item_id, "quantity": 0, "critical": false}
	var critical_chance := clampf(float(drop_definition.get("critical_chance_percent", 0.0)), 0.0, 100.0)
	var is_critical := critical_roll_percent < critical_chance
	return {
		"item_id": item_id,
		"quantity": quantity_base * (2 if is_critical else 1),
		"critical": is_critical,
	}
