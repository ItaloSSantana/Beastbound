extends RefCounted
const Catalog = preload("res://scripts/heroes/bond_catalog.gd")
var _roster: Node
var _manager: Node
func configure(roster: Node, manager: Node) -> void:
	_roster = roster
	_manager = manager
func available() -> bool:
	return is_instance_valid(_roster) and is_instance_valid(_manager)
func profile(id: StringName) -> HeroProfile:
	return _roster.call("get_profile", id) as HeroProfile if is_instance_valid(_roster) else null
func team() -> Array:
	return _roster.call("get_team_ids")
func selected() -> StringName:
	return StringName(_roster.call("get_selected_hero_id"))
func default_partner(hero_id: StringName, order: Array) -> StringName:
	var members := team()
	if hero_id in members:
		for member in members:
			if member != hero_id and valid_pair(hero_id, member):
				return StringName(member)
	for member in order:
		if member != hero_id:
			return StringName(member)
	return &""
func valid_pair(hero_id: StringName, partner_id: StringName) -> bool:
	return not Catalog.pair_key(hero_id, partner_id).is_empty()
func unlocked(id: StringName) -> bool:
	return bool(_roster.call("is_unlocked", id))
func hero_name(id: StringName) -> String:
	var member := profile(id)
	return member.display_name if member != null else String(id)
func describe(hero_id: StringName, partner_id: StringName) -> Dictionary:
	return _manager.call("describe", hero_id, partner_id)
static func percent(value: float) -> String:
	var percent := value * 100.0
	return ("%d%%" % roundi(percent)) if is_equal_approx(percent, roundf(percent)) else ("%.2f" % percent).rstrip("0").rstrip(".").replace(".", ",") + "%"
