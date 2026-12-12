extends SceneTree

const Farm = preload("res://tools/farm_policy.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var farm := Farm.new()
	var cleared := {"2-7": {"wins": 1}, "2-8": {"wins": 1}, "2-9": {"wins": 1}, "1-10": {"wins": 1}}
	check(Farm.choose_farm("2-1", cleared).is_empty(), "Do not farm previous boss")
	check(Farm.choose_farm("2-10", cleared) == "2-9", "Highest completed regular phase")
	check(farm.decision("2-10", cleared, 5).is_empty(), "Disabled farm")
	farm.enabled = true
	for i in range(2):
		farm.on_defeat("2-10")
	check(farm.decision("2-10", cleared, 5).is_empty(), "Wait for loss threshold")
	farm.on_defeat("2-10")
	var transition := farm.decision("2-10", cleared, 5)
	check(transition.get("phase") == "2-9", "Farm after three strategic losses")
	farm.commit(transition, 5)
	for i in range(2):
		farm.on_defeat("2-9")
	transition = farm.decision("2-9", cleared, 5)
	check(transition.get("phase") == "2-8", "Retreat on repeated farm losses")
	farm.commit(transition, 5)
	for i in range(2):
		farm.on_win("2-8")
	transition = farm.decision("2-8", cleared, 5)
	check(transition.get("kind") == "retry" and transition.get("phase") == "2-10", "Retry original frontier")
	farm.commit(transition, 5)
	check(farm.farm_phase.is_empty() and farm.retries == 1 and farm.total_farm_wins == 2, "Reset and count farm metrics")
	for i in range(3):
		farm.on_defeat("2-10")
	farm.commit(farm.decision("2-10", cleared, 5), 5)
	check(farm.required_wins == 3, "Increase farm quota on repeated failed push")
	check(Farm.phase_id(40) == "4-10" and Farm.ordinal("4-10") == 40, "Phase conversion")
	print("Farm policy failures: %d" % failures)
	quit(1 if failures else 0)
