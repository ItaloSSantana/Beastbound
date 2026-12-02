extends Node

var _battle_snapshot: Dictionary = {}

func store_battle_snapshot(snapshot: Dictionary) -> void:
	_battle_snapshot = snapshot.duplicate(true)

func take_battle_snapshot_for(team_ids: Array) -> Dictionary:
	if _battle_snapshot.is_empty():
		return {}
	var saved_team: Array = _battle_snapshot.get("team_ids", [])
	var same_formation := saved_team == team_ids
	var snapshot := _battle_snapshot
	_battle_snapshot = {}
	return snapshot if same_formation else {}

func clear_battle_snapshot() -> void:
	_battle_snapshot = {}
