extends SceneTree

var failures := 0

func _init() -> void:
	var settlement := load("res://scripts/rewards/reward_settlement_service.gd") as Script
	_check(settlement != null, "reward settlement service loads")
	if settlement != null:
		var planned: Dictionary = settlement.plan(100, {}, {}, 2, 2, 25, {&"slime_jelly": 3})
		_check(bool(planned.get("success", false)), "valid reward settlement plans")
		_check(int(planned.get("currency", -1)) == 125, "currency delta is planned once")
		_check(int(planned.get("inventory", {}).get(&"slime_jelly", 0)) == 3, "items use storage service")
		var full: Dictionary = settlement.plan(100, {&"slime_jelly": 1, &"mushroom_spore": 1}, {}, 2, 0, 10, {&"training_staff": 1})
		_check(not bool(full.get("success", false)), "full storage rejects atomically")
		_check(int(full.get("currency", -1)) == -1, "failed plan does not expose a new balance")
		var invalid: Dictionary = settlement.plan(100, {}, {}, 2, 2, -1, {})
		_check(not bool(invalid.get("success", false)), "negative currency is rejected")
	print("Reward settlement failures: ", failures)
	quit(1 if failures > 0 else 0)

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)
