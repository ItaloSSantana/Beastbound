extends RefCounted
const Talents = preload("res://scripts/heroes/talent_catalog.gd")
var _roster: Node
var _hero_id: StringName
var _read_only := false
func configure(roster: Node, hero_id: StringName, read_only: bool) -> void:
	_roster = roster
	_hero_id = hero_id
	_read_only = read_only
func profile() -> HeroProfile:
	return _roster.call("get_profile", _hero_id) as HeroProfile
func can_invest(id: String) -> bool:
	var current := profile()
	return not _read_only and current != null and Talents.can_invest(current.talent_ranks, id, current.talent_budget_level())
func invest(id: String) -> bool:
	return can_invest(id) and bool(_roster.call("invest_talent", _hero_id, id))
func equip(id: StringName, slot: int) -> bool:
	if _read_only:
		return false
	var current := profile()
	if current == null:
		return false
	var slots: Array = current.equipped_skills.duplicate()
	if slot < 0:
		slots.erase(id)
	elif slot < slots.size():
		slots[slot] = id
	else:
		slots.append(id)
	return bool(_roster.call("set_equipped_skills", _hero_id, slots))
func set_mode(id: StringName, automatic: bool) -> bool:
	return not _read_only and bool(_roster.call("set_skill_mode", _hero_id, id, automatic))
func reset() -> bool:
	return not _read_only and bool(_roster.call("reset_talents", _hero_id))
