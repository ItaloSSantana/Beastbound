extends Node

signal progression_changed

const MapDataScript = preload("res://scripts/map/map_data.gd")

var _chapters: Dictionary = {}
var _unlocked_chapters: Dictionary = {}
var _completed_chapters: Dictionary = {}
var _completed_phases: Dictionary = {}
var _unlocked_difficulties: Dictionary = {}
var _difficulty_by_phase: Dictionary = {}
var _current_phase_id: StringName = &""

func _ready() -> void:
	reset_session()

func reset_session() -> void:
	_chapters.clear()
	for chapter in MapDataScript.create_chapters():
		_chapters[int(chapter.chapter_id)] = chapter
	_unlocked_chapters = {1: true}
	_completed_chapters.clear()
	_completed_phases = {&"1-1": true, &"1-2": true}
	_unlocked_difficulties = {&"normal": true}
	_difficulty_by_phase.clear()
	_current_phase_id = &"1-3"
	progression_changed.emit()

func get_chapter_ids() -> Array[int]:
	var ids: Array[int] = []
	for id_variant in _chapters.keys():
		ids.append(int(id_variant))
	ids.sort()
	return ids

func get_chapter(chapter_id: int) -> Variant:
	return _chapters.get(chapter_id)

func get_phase(phase_id: StringName) -> Variant:
	var parts := String(phase_id).split("-")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return null
	var chapter: Variant = get_chapter(int(parts[0]))
	if chapter == null:
		return null
	return chapter.get_phase(int(parts[1]))

func get_current_phase_id() -> StringName:
	return _current_phase_id

func get_phase_state(phase_id: StringName) -> StringName:
	if get_phase(phase_id) == null:
		return &"locked"
	if bool(_completed_phases.get(phase_id, false)):
		return &"completed"
	if phase_id == _current_phase_id:
		return &"current"
	return &"locked"

func get_chapter_state(chapter_id: int) -> StringName:
	if not _chapters.has(chapter_id):
		return &"locked"
	if bool(_completed_chapters.get(chapter_id, false)):
		return &"completed"
	if bool(_unlocked_chapters.get(chapter_id, false)):
		return &"unlocked"
	return &"locked"

func is_chapter_unlocked(chapter_id: int) -> bool:
	return get_chapter_state(chapter_id) != &"locked"

func can_start_phase(phase_id: StringName) -> bool:
	var phase: Variant = get_phase(phase_id)
	return phase != null and is_chapter_unlocked(int(phase.chapter_id)) and get_phase_state(phase_id) != &"locked"

func get_completed_phase_count(chapter_id: int) -> int:
	var chapter: Variant = get_chapter(chapter_id)
	if chapter == null:
		return 0
	var completed := 0
	for phase in chapter.phases:
		if bool(_completed_phases.get(phase.phase_id, false)):
			completed += 1
	return completed

func complete_phase(phase_id: StringName) -> bool:
	var phase: Variant = get_phase(phase_id)
	if phase == null or not is_chapter_unlocked(int(phase.chapter_id)):
		return false
	if get_phase_state(phase_id) == &"locked":
		return false
	_completed_phases[phase_id] = true
	if phase_id == _current_phase_id:
		if int(phase.phase_number) < 10:
			_current_phase_id = StringName("%d-%d" % [int(phase.chapter_id), int(phase.phase_number) + 1])
		else:
			_completed_chapters[int(phase.chapter_id)] = true
			var next_chapter_id := int(phase.chapter_id) + 1
			if _chapters.has(next_chapter_id):
				_unlocked_chapters[next_chapter_id] = true
				_current_phase_id = StringName("%d-1" % next_chapter_id)
			else:
				_current_phase_id = &""
	progression_changed.emit()
	return true

func unlock_chapter(chapter_id: int) -> bool:
	if not _chapters.has(chapter_id):
		return false
	if is_chapter_unlocked(chapter_id):
		return true
	_unlocked_chapters[chapter_id] = true
	if _current_phase_id.is_empty():
		_current_phase_id = StringName("%d-1" % chapter_id)
	progression_changed.emit()
	return true

func is_difficulty_unlocked(difficulty_id: StringName) -> bool:
	return bool(_unlocked_difficulties.get(difficulty_id, false))

func unlock_difficulty(difficulty_id: StringName) -> bool:
	if difficulty_id not in [&"normal", &"hard", &"extreme"]:
		return false
	_unlocked_difficulties[difficulty_id] = true
	progression_changed.emit()
	return true

func get_selected_difficulty(phase_id: StringName) -> StringName:
	return StringName(_difficulty_by_phase.get(phase_id, &"normal"))

func select_difficulty(phase_id: StringName, difficulty_id: StringName) -> bool:
	if not can_start_phase(phase_id) or not is_difficulty_unlocked(difficulty_id):
		return false
	_difficulty_by_phase[phase_id] = difficulty_id
	progression_changed.emit()
	return true

func get_chapter_requirement(chapter_id: int) -> String:
	var chapter: Variant = get_chapter(chapter_id)
	return String(chapter.unlock_requirement) if chapter != null else "Capítulo indisponível."

