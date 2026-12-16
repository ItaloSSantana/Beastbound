extends RefCounted
signal selected_hero_changed(hero_id: StringName)
signal team_changed
signal hero_progress_changed(hero_id: StringName)
var _roster: Node
func configure(roster: Node) -> void:
	disconnect_roster()
	_roster = roster
	if not is_instance_valid(_roster):
		return
	_roster.selected_hero_changed.connect(_on_selected)
	_roster.team_changed.connect(_on_team)
	_roster.hero_progress_changed.connect(_on_progress)

func disconnect_roster() -> void:
	if is_instance_valid(_roster):
		if _roster.selected_hero_changed.is_connected(_on_selected):
			_roster.selected_hero_changed.disconnect(_on_selected)
		if _roster.team_changed.is_connected(_on_team):
			_roster.team_changed.disconnect(_on_team)
		if _roster.hero_progress_changed.is_connected(_on_progress):
			_roster.hero_progress_changed.disconnect(_on_progress)
	_roster = null

func selected_id() -> StringName:
	return StringName(_roster.call("get_selected_hero_id"))
func unlocked(hero_id: StringName) -> bool:
	return bool(_roster.call("is_unlocked", hero_id))
func select(hero_id: StringName) -> bool:
	if not unlocked(hero_id):
		return false
	_roster.call("select_hero", hero_id)
	return true
func team_ids() -> Array:
	return _roster.call("get_team_ids")
func team_capacity() -> int:
	return int(_roster.call("get_max_team_size"))
func action_state(hero_id: StringName) -> StringName:
	return StringName(_roster.call("get_action_state", hero_id))
func profile(hero_id: StringName):
	return _roster.call("get_profile", hero_id)
func recruitment(hero_id: StringName) -> Dictionary:
	return _roster.call("get_recruitment_details", hero_id)
func apply_selected_action() -> void:
	var id := selected_id()
	match action_state(id):
		&"in_team":
			_roster.call("remove_from_team", id)
		&"add":
			_roster.call("add_to_team", id)
func _on_selected(id: StringName) -> void:
	selected_hero_changed.emit(id)
func _on_team() -> void:
	team_changed.emit()
func _on_progress(id: StringName) -> void:
	hero_progress_changed.emit(id)
