extends RefCounted
var _roster: Node
var _progression: Node
var _game: Node

func configure(roster: Node, progression: Node, game: Node) -> void:
	_roster = roster
	_progression = progression
	_game = game

func pending_recruits() -> Array:
	return _roster.call("get_pending_recruits") if _roster.has_method("get_pending_recruits") else []

func pending_milestones() -> Array:
	return _progression.call("get_pending_milestones") if _progression.has_method("get_pending_milestones") else []

func consume_milestone(kind: StringName, difficulty_id: StringName) -> void:
	_progression.call("consume_pending_milestone", kind, difficulty_id)

func consume_recruit(hero_id: StringName) -> void:
	_roster.call("consume_pending_recruit", hero_id)

func profile(hero_id: StringName) -> HeroProfile:
	return _roster.call("get_profile", hero_id) as HeroProfile

func recruitment(hero_id: StringName) -> Dictionary:
	return _roster.call("get_recruitment_details", hero_id) if _roster.has_method("get_recruitment_details") else {}

func select_hero(hero_id: StringName) -> void:
	_roster.call("select_hero", hero_id)

func start_difficulty(difficulty_id: StringName) -> bool:
	var phase_id := StringName(_progression.call("get_current_phase_id_for", difficulty_id))
	if phase_id.is_empty():
		phase_id = &"1-1"
	return bool(_game.call("start_phase", phase_id, difficulty_id, true))

func resume_difficulty() -> bool:
	var difficulty_id := StringName(_progression.call("get_active_difficulty"))
	var phase_id := StringName(_progression.call("get_current_phase_id_for", difficulty_id))
	if phase_id.is_empty():
		phase_id = StringName(_progression.call("get_last_completed_phase_id", difficulty_id))
	return not phase_id.is_empty() and bool(_game.call("start_phase", phase_id, difficulty_id, true))
