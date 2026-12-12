extends RefCounted
# Simulation strategy only; all rewards and battles still use production APIs.
const DEFEAT_LIMIT := [5, 4, 3, 3, 4, 3]
const BASE_WINS := [2, 2, 3, 3, 3, 2]
var enabled := false
var frontier := ""
var farm_phase := ""
var consecutive_losses := 0
var farm_losses := 0
var farm_wins := 0
var required_wins := 0
var cycles_at_frontier := 0
var last_frontier := ""
var cycles := 0
var total_farm_wins := 0
var total_farm_losses := 0
var retries := 0
var retreats := 0

static func ordinal(id: String) -> int:
	var parts := id.split("-")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return 0
	var chapter := int(parts[0])
	var phase := int(parts[1])
	return (chapter - 1) * 10 + phase if chapter in [1, 2, 3, 4] and phase >= 1 and phase <= 10 else 0

static func phase_id(number: int) -> String:
	return "%d-%d" % [int((number - 1) / 10.0) + 1, (number - 1) % 10 + 1]

static func choose_farm(before: String, completed: Dictionary) -> String:
	for number in range(ordinal(before) - 1, 0, -1):
		if number % 10 == 0:
			continue
		var id := phase_id(number)
		if int((completed.get(id, {}) as Dictionary).get("wins", 0)) > 0:
			return id
	return ""

func on_defeat(id: String) -> void:
	if not enabled:
		return
	if not farm_phase.is_empty() and id == farm_phase:
		farm_losses += 1
		total_farm_losses += 1
	else:
		consecutive_losses += 1

func on_win(id: String) -> void:
	if not enabled:
		return
	if not farm_phase.is_empty() and id == farm_phase:
		farm_wins += 1
		total_farm_wins += 1
		farm_losses = 0
	else:
		consecutive_losses = 0
		cycles_at_frontier = 0
		last_frontier = ""

# Called outside combat signals. Return an intended transition, then commit only
# after GameManager accepts the unlocked phase through its ordinary start API.
func decision(current: String, completed: Dictionary, profile: int) -> Dictionary:
	if not enabled:
		return {}
	if not farm_phase.is_empty():
		if farm_wins >= required_wins:
			return {"kind": "retry", "phase": frontier}
		if farm_losses >= 2:
			var earlier := choose_farm(farm_phase, completed)
			if not earlier.is_empty():
				return {"kind": "retreat", "phase": earlier}
		return {}
	if consecutive_losses < int(DEFEAT_LIMIT[profile]):
		return {}
	var target := choose_farm(current, completed)
	if target.is_empty():
		return {}
	return {"kind": "farm", "phase": target, "frontier": current}

func commit(transition: Dictionary, profile: int) -> void:
	match str(transition["kind"]):
		"farm":
			frontier = str(transition["frontier"])
			if last_frontier != frontier:
				cycles_at_frontier = 0
				last_frontier = frontier
			cycles_at_frontier += 1
			cycles += 1
			farm_phase = str(transition["phase"])
			farm_wins = 0
			farm_losses = 0
			required_wins = mini(6, int(BASE_WINS[profile]) + cycles_at_frontier - 1)
		"retreat":
			farm_phase = str(transition["phase"])
			farm_losses = 0
			retreats += 1
		"retry":
			frontier = ""
			farm_phase = ""
			farm_wins = 0
			farm_losses = 0
			consecutive_losses = 0
			retries += 1
