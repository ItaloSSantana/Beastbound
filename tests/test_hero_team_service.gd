extends SceneTree

var failures := 0

func _init() -> void:
	var service := load("res://scripts/heroes/hero_team_service.gd") as Script
	_check(service != null, "hero team service loads")
	if service != null:
		var team: Array[StringName] = [&"tigran"]
		var full_team: Array[StringName] = [&"tigran", &"fyra"]
		var unlocked: Array[StringName] = [&"tigran", &"fyra"]
		var all_unlocked: Array[StringName] = [&"tigran", &"fyra", &"luma"]
		_check(service.evaluate_action(team, unlocked, &"fyra", 2) == &"add", "unlocked hero can be added")
		_check(service.evaluate_action(team, unlocked, &"tigran", 2) == &"in_team", "existing hero is not duplicated")
		_check(service.evaluate_action(full_team, all_unlocked, &"luma", 2) == &"full", "team limit is explicit")
		_check(service.evaluate_action(team, unlocked, &"luma", 2) == &"locked", "locked hero is rejected")
		_check(service.is_valid(full_team, unlocked, 2), "valid team accepted")
		var duplicate_team: Array[StringName] = [&"tigran", &"tigran"]
		var locked_team: Array[StringName] = [&"tigran", &"luma"]
		_check(not service.is_valid(duplicate_team, unlocked, 2), "duplicate team rejected")
		_check(not service.is_valid(locked_team, unlocked, 2), "locked team rejected")
	print("Hero team service failures: ", failures)
	quit(1 if failures > 0 else 0)

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)
