extends RefCounted
var _progression: Node
var _manager: Node
func configure(progression: Node, manager: Node) -> void:
	_progression = progression
	_manager = manager
func active_difficulty() -> StringName:
	return StringName(_progression.call("get_active_difficulty"))
func current_phase(difficulty_id: StringName) -> StringName:
	return StringName(_progression.call("get_current_phase_id_for", difficulty_id))
func start_decision(phase_id: StringName, difficulty_id: StringName) -> StringName:
	if not bool(_progression.call("can_start_phase", phase_id, difficulty_id)) or not bool(_progression.call("is_difficulty_unlocked", difficulty_id)):
		return &"blocked"
	if bool(_manager.call("is_battle_active")) and (StringName(_manager.call("get_active_phase_id")) != phase_id or StringName(_manager.call("get_active_difficulty_id")) != difficulty_id):
		return &"confirm"
	return &"start"
func start(phase_id: StringName, difficulty_id: StringName, confirmed: bool = false) -> bool:
	return bool(_manager.call("start_phase", phase_id, difficulty_id, confirmed))
func focus_active_phase() -> StringName:
	var phase_id := StringName(_manager.call("get_active_phase_id"))
	var difficulty_id := StringName(_manager.call("get_active_difficulty_id"))
	if bool(_progression.call("is_difficulty_unlocked", difficulty_id)):
		_progression.call("set_active_difficulty", difficulty_id)
	if not bool(_progression.call("can_start_phase", phase_id, difficulty_id)):
		phase_id = current_phase(difficulty_id)
	return last_available_phase(difficulty_id) if phase_id.is_empty() else phase_id
func choose_difficulty(difficulty_id: StringName) -> StringName:
	if not bool(_progression.call("set_active_difficulty", difficulty_id)):
		return &""
	var phase_id := current_phase(difficulty_id)
	return last_available_phase(difficulty_id) if phase_id.is_empty() else phase_id

func last_available_phase(difficulty_id: StringName) -> StringName:
	var latest := &""
	for chapter_id in _progression.call("get_chapter_ids"):
		if not bool(_progression.call("is_chapter_unlocked", int(chapter_id), difficulty_id)):
			continue
		var chapter: Variant = _progression.call("get_chapter", int(chapter_id))
		for phase in chapter.phases:
			if StringName(_progression.call("get_phase_state", phase.phase_id, difficulty_id)) == &"completed":
				latest = phase.phase_id
	return latest

func phase_to_display(chapter_id: int) -> StringName:
	var chapter: Variant = _progression.call("get_chapter", chapter_id)
	if chapter == null:
		return StringName("%d-1" % chapter_id)
	var phase_to_show := StringName("%d-1" % chapter_id)
	for phase in chapter.phases:
		var phase_state: StringName = _progression.call("get_phase_state", phase.phase_id, active_difficulty())
		if phase_state == &"current":
			return phase.phase_id
		if phase_state == &"completed":
			phase_to_show = phase.phase_id
	return phase_to_show
