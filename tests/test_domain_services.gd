extends SceneTree
const Energy = preload("res://scripts/rewards/energy_service.gd")
const Storage = preload("res://scripts/rewards/storage_service.gd")
const Drop = preload("res://scripts/rewards/drop_service.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func _run() -> void:
	var state := Energy.refresh(95, 1000, 1600, 100, 300)
	_check(state["balance"] == 98 and state["next_at"] == 1900 and state["changed"], "energy catch-up")
	state = Energy.refresh(99, 1000, 1000, 100, 300)
	_check(state["balance"] == 100 and state["next_at"] == 0, "energy cap")
	state = Energy.refresh(50, 9000, 1000, 100, 300)
	_check(state["next_at"] == 1300 and state["save"] and not state["changed"], "invalid future clock normalized")
	var inventory := {&"example": 2}
	var reserve := {}
	var plan := Storage.plan_additions(inventory, reserve, 1, 1, {&"missing_test_item": 1})
	_check(not plan["success"] and inventory == {&"example": 2} and reserve.is_empty(), "failed plan does not mutate input")
	_check(Storage.used_slots({&"a": 1, &"b": 0}) == 1, "positive slots only")
	var drop := {"item_id": &"sample", "quantity_base": 2, "drop_chance_percent": 40.0, "critical_chance_percent": 10.0}
	_check(Drop.resolve_drop_rolls(drop, 40.0, 0.0)["quantity"] == 0, "drop boundary")
	_check(Drop.resolve_drop_rolls(drop, 39.9, 9.9)["quantity"] == 4, "critical drop")
	quit(1 if failures else 0)
