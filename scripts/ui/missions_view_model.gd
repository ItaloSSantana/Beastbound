extends RefCounted
var _rewards: Node
func configure(rewards: Node) -> void:
	_rewards = rewards
func entries(category: String) -> Array:
	return _rewards.call("get_missions", category)
func refresh_journey() -> void:
	_rewards.call("refresh_mission_journey")
func claim(id: String) -> Dictionary:
	return _rewards.call("claim_mission", id)
func action(category: String, id: String) -> Dictionary:
	for entry in entries(category):
		if str(entry["id"]) == id and not bool(entry["claimed"]):
			return {"claim": bool(entry["ready"]), "route": route_for(str(entry.get("metric", "")))}
	return {}
func has_pending(group: Array) -> bool:
	for mission in group:
		if bool(mission["ready"]) and not bool(mission["claimed"]):
			return true
	return false
func reset_text(category: String) -> String:
	if category == "journey":
		return "Objetivos permanentes · sem prazo"
	var seconds := int(_rewards.call("mission_reset_seconds", category))
	return "Renova em %dd %02dh %02dm" % [floori(float(seconds) / 86400.0), floori(float(seconds % 86400) / 3600.0), floori(float(seconds % 3600) / 60.0)]
static func route_for(metric: String) -> StringName:
	match metric:
		"kills", "waves", "phases", "unique_phases", "chapters", "chests":
			return &"adventure"
		"hero_level", "talents", "bond_level":
			return &"heroes"
		"reforges", "enhancements":
			return &"equipment"
		_:
			return &""
