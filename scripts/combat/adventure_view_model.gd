extends RefCounted
var _rewards: Node
var _game: Node
var _history: Node

func configure(rewards: Node, game: Node, history: Node) -> void:
	_rewards = rewards
	_game = game
	_history = history

func live_stats() -> String:
	if not is_instance_valid(_history):
		return ""
	var report: Dictionary = _history.call("get_current_report")
	var summary: Dictionary = report.get("team_summary", {})
	return "DPS efetivo %.1f  •  Dano %d\nCura efetiva %d  •  Onda %d/%d" % [float(summary.get("dps_combat_time", 0.0)), int(summary.get("damage_dealt", 0)), int(summary.get("healing_effective", 0)), int(report.get("current_wave", 0)), int(report.get("total_waves", 0))]

func use_skill(hero_id: StringName, skill_id: StringName) -> void:
	_game.call("use_manual_skill", hero_id, skill_id)

func chests() -> Dictionary:
	return _rewards.call("get_chests")

func can_claim_chest(final: bool) -> bool:
	return not final or int(_rewards.call("get_energy")) >= 10

func final_chest_text() -> String:
	return "Baú final · 10 energia · %ds" % int(_game.call("get_final_chest_seconds_left"))

func claim_chest(id: String, final: bool) -> void:
	if final:
		_game.call("resolve_final_chest", true)
	else:
		_rewards.call("claim_chest", id)

func skip_final_chest() -> void:
	_game.call("resolve_final_chest", false)

func format_currency(balance: int) -> String:
	return str(_rewards.call("format_currency", balance))

func paused() -> bool:
	return bool(_game.call("is_paused"))

func repeating() -> bool:
	return bool(_game.call("is_repeat_enabled"))

func total_waves() -> int:
	return int(_game.call("get_total_waves"))
