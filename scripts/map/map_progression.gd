extends Node

signal progression_changed

const SAVE_PATH := "user://map_progression.cfg"
var persistence_test_path := ""
const MapDataScript = preload("res://scripts/map/map_data.gd")

var _chapters: Dictionary = {}
var _unlocked_chapters: Dictionary = {}
var _completed_chapters: Dictionary = {}
var _completed_phases: Dictionary = {}
var _unlocked_difficulties: Dictionary = {}
var _difficulty_by_phase: Dictionary = {}
var _current_phase_id: StringName = &""

func _ready() -> void:
	if preload("res://scripts/heroes/talent_test_mode.gd").enabled():
		persistence_test_path = "user://map_progression_talent_test.cfg"
	reset_session()
	_load_progress()

func reset_session() -> void:
	_chapters.clear()
	for chapter in MapDataScript.create_chapters():
		_chapters[int(chapter.chapter_id)] = chapter
	_unlocked_chapters = {1: true}
	_completed_chapters.clear()
	_completed_phases.clear()
	_unlocked_difficulties = {&"normal": true}
	_difficulty_by_phase.clear()
	_current_phase_id = &"1-1"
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
	_save_progress()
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
	_save_progress()
	progression_changed.emit()
	return true

func is_difficulty_unlocked(difficulty_id: StringName) -> bool:
	return bool(_unlocked_difficulties.get(difficulty_id, false))

func unlock_difficulty(difficulty_id: StringName) -> bool:
	if difficulty_id not in [&"normal", &"hard", &"extreme"]:
		return false
	_unlocked_difficulties[difficulty_id] = true
	_save_progress()
	progression_changed.emit()
	return true

func get_selected_difficulty(phase_id: StringName) -> StringName:
	return StringName(_difficulty_by_phase.get(phase_id, &"normal"))

func select_difficulty(phase_id: StringName, difficulty_id: StringName) -> bool:
	if not can_start_phase(phase_id) or not is_difficulty_unlocked(difficulty_id):
		return false
	_difficulty_by_phase[phase_id] = difficulty_id
	_save_progress()
	progression_changed.emit()
	return true

func get_chapter_requirement(chapter_id: int) -> String:
	var chapter: Variant = get_chapter(chapter_id)
	return String(chapter.unlock_requirement) if chapter != null else "Capítulo indisponível."


func _save_progress() -> void:
	if persistence_test_path.is_empty() and (OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s")):
		return
	var cfg := ConfigFile.new()
	cfg.set_value("campaign", "version", 1)
	cfg.set_value("campaign", "current", String(_current_phase_id))
	cfg.set_value("campaign", "completed", _completed_phases.keys())
	cfg.set_value("campaign", "chapters", _unlocked_chapters.keys())
	cfg.set_value("campaign", "difficulties", _unlocked_difficulties.keys())
	cfg.set_value("campaign", "selection", _difficulty_by_phase)
	var err := cfg.save(SAVE_PATH if persistence_test_path.is_empty() else persistence_test_path)
	if err != OK:
		push_warning("Campaign save failed: %s" % err)

func _load_progress() -> void:
	if persistence_test_path.is_empty() and (OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s")):
		return
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH if persistence_test_path.is_empty() else persistence_test_path) != OK or cfg.get_value("campaign", "version", 0) != 1:
		return
	var completed: Variant = cfg.get_value("campaign", "completed", [])
	var chapters: Variant = cfg.get_value("campaign", "chapters", [])
	var difficulties: Variant = cfg.get_value("campaign", "difficulties", [])
	var selection: Variant = cfg.get_value("campaign", "selection", {})
	var current: Variant = cfg.get_value("campaign", "current", "1-1")
	if not completed is Array or not chapters is Array or not difficulties is Array or not selection is Dictionary or not current is String:
		return
	var valid_completed := {}
	var valid_chapters := {1: true}
	var valid_difficulties := {&"normal": true}
	var valid_selection := {}
	for id in completed:
		if not (id is String or id is StringName) or get_phase(StringName(id)) == null:
			return
		valid_completed[StringName(id)] = true
	for id in chapters:
		if not id is int or not _chapters.has(id):
			return
		valid_chapters[id] = true
	for id in difficulties:
		if not (id is String or id is StringName) or StringName(id) not in [&"normal", &"hard", &"extreme"]:
			return
		valid_difficulties[StringName(id)] = true
	if not current.is_empty() and get_phase(StringName(current)) == null:
		return
	if not current.is_empty():
		var phase: Variant = get_phase(StringName(current))
		if not valid_chapters.has(int(phase.chapter_id)) or valid_completed.has(StringName(current)):
			return
	for id in selection:
		if not (id is String or id is StringName) or get_phase(StringName(id)) == null:
			continue
		var difficulty: Variant = selection[id]
		if (difficulty is String or difficulty is StringName) and valid_difficulties.has(StringName(difficulty)):
			valid_selection[StringName(id)] = StringName(difficulty)
	_completed_phases = valid_completed
	_unlocked_chapters = valid_chapters
	_unlocked_difficulties = valid_difficulties
	_difficulty_by_phase = valid_selection
	_current_phase_id = StringName(current)
	_completed_chapters.clear()
	for chapter_id in _chapters:
		if get_completed_phase_count(chapter_id) == 10:
			_completed_chapters[chapter_id] = true
	progression_changed.emit()
