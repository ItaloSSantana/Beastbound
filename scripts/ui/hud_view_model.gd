extends RefCounted
var _rewards: Node
var _game: Node
var _progression: Node
func configure(rewards: Node, game: Node, progression: Node) -> void:
	_rewards = rewards
	_game = game
	_progression = progression
func pending_missions() -> int:
	var ready := 0
	for category in ["daily", "weekly", "journey"]:
		for mission in _rewards.call("get_missions", category):
			if bool(mission.get("ready", false)) and not bool(mission.get("claimed", false)):
				ready += 1
	return ready
func stage() -> Dictionary:
	var phase_id := StringName(_game.call("get_active_phase_id"))
	var phase: Variant = _progression.call("get_phase", phase_id)
	var chapter: Variant = _progression.call("get_chapter", int(phase.chapter_id)) if phase != null else null
	return {"phase_id": phase_id, "chapter": chapter}
func energy_text() -> String:
	var balance := int(_rewards.call("get_energy"))
	var seconds := int(_rewards.call("get_energy_seconds_left"))
	if balance >= 100:
		return "Energia: 100/100\nEnergia completa"
	var total := seconds + (99 - balance) * 300
	return "Energia: %d/100\nPróxima: %02d:%02d\nCompleta em: %dh %02dmin" % [balance, floori(float(seconds) / 60.0), seconds % 60, floori(float(total) / 3600.0), floori(float(total % 3600) / 60.0)]
static func experience_ratio(data: Dictionary) -> float:
	return clampf(float(data.get("experience", 0)) / float(maxi(1, int(data.get("experience_required", 1)))), 0.0, 1.0)
