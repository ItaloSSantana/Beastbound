extends RefCounted
class_name HeroTeamService

## Pure team formation rules. It has no SceneTree, persistence or signals.
const ACTION_IN_TEAM: StringName = &"in_team"
const ACTION_ADD: StringName = &"add"
const ACTION_FULL: StringName = &"full"
const ACTION_LOCKED: StringName = &"locked"

static func evaluate_action(team_ids: Array[StringName], unlocked_ids: Array[StringName], hero_id: StringName, max_size: int) -> StringName:
	if hero_id in team_ids:
		return ACTION_IN_TEAM
	if hero_id not in unlocked_ids:
		return ACTION_LOCKED
	if team_ids.size() >= maxi(1, max_size):
		return ACTION_FULL
	return ACTION_ADD

static func can_add(team_ids: Array[StringName], unlocked_ids: Array[StringName], hero_id: StringName, max_size: int) -> bool:
	return evaluate_action(team_ids, unlocked_ids, hero_id, max_size) == ACTION_ADD

static func is_valid(team_ids: Array[StringName], unlocked_ids: Array[StringName], max_size: int) -> bool:
	if team_ids.is_empty() or team_ids.size() > maxi(1, max_size):
		return false
	var unique := {}
	for hero_id in team_ids:
		if hero_id in unique or hero_id not in unlocked_ids:
			return false
		unique[hero_id] = true
	return true
