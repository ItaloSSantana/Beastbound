extends Node

const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")

signal progression_changed
signal phase_completed(difficulty_id: StringName, phase_id: StringName, first_clear: bool, chapter_complete: bool, difficulty_complete: bool)
signal difficulty_unlocked(difficulty_id: StringName)
signal campaign_completed(difficulty_id: StringName)

const SAVE_PATH := "user://map_progression.cfg"
const SAVE_VERSION := 3
const DIFFICULTY_IDS: Array[StringName] = [&"normal", &"hard", &"extreme"]
const DIFFICULTY_NAMES := {&"normal": "Normal", &"hard": "Difícil", &"extreme": "Extremo"}
var persistence_test_path := ""
const MapDataScript = preload("res://scripts/map/map_data.gd")
const StateCodec = preload("res://scripts/map/map_progression_state_codec.gd")

var _chapters: Dictionary = {}
var _campaigns: Dictionary = {}
var _unlocked_difficulties: Dictionary = {}
var _difficulty_by_phase: Dictionary = {}
var _pending_milestones: Array[Dictionary] = []
var _active_difficulty: StringName = &"normal"

var _account_initialized := false

func _ready() -> void:
	if OS.get_cmdline_user_args().has("--auth-scoped-dev"):
		var bootstrap := get_node_or_null("/root/AuthBootstrap")
		if bootstrap == null or not bool(bootstrap.call("is_account_prepared")):
			return
	initialize_account_runtime()

func initialize_account_runtime() -> void:
	if _account_initialized:
		return
	_account_initialized = true
	if preload("res://scripts/heroes/talent_test_mode.gd").enabled():
		persistence_test_path = "user://map_progression_talent_test.cfg"
	reset_session()
	_load_progress()

func reset_session() -> void:
	_chapters.clear()
	for chapter in MapDataScript.create_chapters():
		_chapters[int(chapter.chapter_id)] = chapter
	_campaigns.clear()
	for difficulty_id in DIFFICULTY_IDS:
		_campaigns[difficulty_id] = _new_campaign_state()
	_unlocked_difficulties = {&"normal": true}
	_difficulty_by_phase.clear()
	_pending_milestones.clear()
	_active_difficulty = &"normal"
	progression_changed.emit()

func _new_campaign_state() -> Dictionary:
	var first_chapter_id := _first_chapter_id()
	return {
		"unlocked_chapters": {first_chapter_id: true},
		"completed_chapters": {},
		"completed_phases": {},
		"rewards_claimed": {},
		"current_phase": _phase_id_for(first_chapter_id, 1),
	}

func _first_chapter_id() -> int:
	var ids := get_chapter_ids()
	return ids[0] if not ids.is_empty() else 1

func _phase_id_for(chapter_id: int, phase_number: int) -> StringName:
	return StringName("%d-%d" % [chapter_id, phase_number])

func get_difficulty_ids() -> Array[StringName]:
	return DIFFICULTY_IDS.duplicate()

func get_difficulty_name(difficulty_id: StringName) -> String:
	return String(DIFFICULTY_NAMES.get(difficulty_id, "Dificuldade indisponível"))

func get_active_difficulty() -> StringName:
	return _active_difficulty

func set_active_difficulty(difficulty_id: StringName) -> bool:
	if not is_difficulty_unlocked(difficulty_id):
		return false
	if _active_difficulty == difficulty_id:
		return true
	_active_difficulty = difficulty_id
	_save_progress()
	progression_changed.emit()
	return true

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
	return get_current_phase_id_for(_active_difficulty)

func get_current_phase_id_for(difficulty_id: StringName) -> StringName:
	var state := _get_campaign(difficulty_id)
	return StringName(state.get("current_phase", &""))

# Sequential play follows the active battle, not the campaign frontier.
func get_next_playable_phase_id(phase_id: StringName, difficulty_id: StringName) -> StringName:
	var phase: Variant = get_phase(phase_id)
	if phase == null or not can_start_phase(phase_id, difficulty_id):
		return &""
	var chapter: Variant = get_chapter(int(phase.chapter_id))
	var next_number := int(phase.phase_number) + 1
	var candidate := &""
	if next_number <= chapter.phases.size():
		candidate = _phase_id_for(int(phase.chapter_id), next_number)
	else:
		var next_chapter := _next_chapter_id(int(phase.chapter_id))
		if next_chapter > 0:
			candidate = _phase_id_for(next_chapter, 1)
	return candidate if not candidate.is_empty() and can_start_phase(candidate, difficulty_id) else &""

func get_last_completed_phase_id(difficulty_id: StringName) -> StringName:
	var latest := &""
	for chapter_id in get_chapter_ids():
		if not is_chapter_unlocked(chapter_id, difficulty_id):
			continue
		var chapter: Variant = get_chapter(chapter_id)
		for phase in chapter.phases:
			if is_phase_completed(difficulty_id, phase.phase_id):
				latest = phase.phase_id
	return latest

func get_pending_milestones() -> Array[Dictionary]:
	return _pending_milestones.duplicate(true)

func consume_pending_milestone(kind: StringName, difficulty_id: StringName) -> bool:
	for index in range(_pending_milestones.size()):
		var event: Dictionary = _pending_milestones[index]
		if event.get("kind") == kind and event.get("difficulty_id") == difficulty_id:
			_pending_milestones.remove_at(index)
			_save_progress()
			return true
	return false

func _queue_milestone(kind: StringName, difficulty_id: StringName) -> void:
	for event in _pending_milestones:
		if event.get("kind") == kind and event.get("difficulty_id") == difficulty_id:
			return
	_pending_milestones.append({"kind": kind, "difficulty_id": difficulty_id})

func get_phase_state(phase_id: StringName, difficulty_id: StringName = &"") -> StringName:
	var selected_difficulty := _resolve_difficulty(difficulty_id)
	var phase: Variant = get_phase(phase_id)
	if phase == null or not is_chapter_unlocked(int(phase.chapter_id), selected_difficulty):
		return &"locked"
	if is_phase_completed(selected_difficulty, phase_id):
		return &"completed"
	if phase_id == get_current_phase_id_for(selected_difficulty):
		return &"current"
	return &"locked"

func get_chapter_state(chapter_id: int, difficulty_id: StringName = &"") -> StringName:
	var selected_difficulty := _resolve_difficulty(difficulty_id)
	if not _chapters.has(chapter_id):
		return &"locked"
	var state := _get_campaign(selected_difficulty)
	if bool(state["completed_chapters"].get(chapter_id, false)):
		return &"completed"
	if bool(state["unlocked_chapters"].get(chapter_id, false)):
		return &"unlocked"
	return &"locked"

func is_chapter_unlocked(chapter_id: int, difficulty_id: StringName = &"") -> bool:
	return get_chapter_state(chapter_id, difficulty_id) != &"locked"

func can_start_phase(phase_id: StringName, difficulty_id: StringName = &"") -> bool:
	var selected_difficulty := _resolve_difficulty(difficulty_id)
	var phase: Variant = get_phase(phase_id)
	return is_difficulty_unlocked(selected_difficulty) and phase != null and is_chapter_unlocked(int(phase.chapter_id), selected_difficulty) and get_phase_state(phase_id, selected_difficulty) != &"locked"

func is_phase_completed(difficulty_id: StringName, phase_id: StringName) -> bool:
	if not _campaigns.has(difficulty_id) or get_phase(phase_id) == null:
		return false
	return bool(_get_campaign(difficulty_id)["completed_phases"].get(phase_id, false))

func is_first_clear_reward_claimed(difficulty_id: StringName, phase_id: StringName) -> bool:
	if not _campaigns.has(difficulty_id) or get_phase(phase_id) == null:
		return false
	return bool(_get_campaign(difficulty_id)["rewards_claimed"].get(phase_id, false))

func mark_first_clear_reward_claimed(difficulty_id: StringName, phase_id: StringName) -> bool:
	if not _campaigns.has(difficulty_id) or not is_phase_completed(difficulty_id, phase_id):
		return false
	var state := _get_campaign(difficulty_id)
	if bool(state["rewards_claimed"].get(phase_id, false)):
		return false
	state["rewards_claimed"][phase_id] = true
	_save_progress()
	progression_changed.emit()
	return true

func get_completed_phase_count(chapter_id: int, difficulty_id: StringName = &"") -> int:
	var chapter: Variant = get_chapter(chapter_id)
	if chapter == null:
		return 0
	var completed := 0
	for phase in chapter.phases:
		if is_phase_completed(_resolve_difficulty(difficulty_id), phase.phase_id):
			completed += 1
	return completed

func get_total_phase_count() -> int:
	var total := 0
	for chapter_id in _chapters:
		var chapter: Variant = _chapters[chapter_id]
		total += chapter.phases.size()
	return total

func get_difficulty_summary(difficulty_id: StringName) -> Dictionary:
	var state := _get_campaign(difficulty_id)
	var completed := 0
	var total := get_total_phase_count()
	var completed_chapters := 0
	var chapter_summaries: Array[Dictionary] = []
	for chapter_id in get_chapter_ids():
		var chapter_count := get_completed_phase_count(chapter_id, difficulty_id)
		var chapter: Variant = get_chapter(chapter_id)
		completed += chapter_count
		if get_chapter_state(chapter_id, difficulty_id) == &"completed":
			completed_chapters += 1
		chapter_summaries.append({
			"chapter_id": chapter_id,
			"name": chapter.display_name,
			"completed": chapter_count,
			"total": chapter.phases.size(),
			"state": get_chapter_state(chapter_id, difficulty_id),
		})
	return {
		"id": difficulty_id,
		"name": get_difficulty_name(difficulty_id),
		"unlocked": is_difficulty_unlocked(difficulty_id),
		"completed_phases": completed,
		"total_phases": total,
		"completed_chapters": completed_chapters,
		"total_chapters": _chapters.size(),
		"current_phase": StringName(state.get("current_phase", &"")),
		"chapters": chapter_summaries,
		"campaign_completed": _is_campaign_complete(difficulty_id),
		"complete": _is_campaign_complete(difficulty_id),
	}

func complete_phase(phase_id: StringName, difficulty_id: StringName = &"") -> bool:
	# Phase completion synchronously triggers campaign rewards and recruitment.
	# Include those writes in the same journal as the map cursor.
	var saver := get_node_or_null("/root/SaveManager") if is_inside_tree() else null
	var script_fixture := OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s")
	if saver == null or bool(saver.call("is_transaction_active")) or (script_fixture and not OS.get_cmdline_user_args().has("--quality-transactions")):
		return _complete_phase(phase_id, difficulty_id)
	var previous_campaigns := _campaigns.duplicate(true)
	var previous_unlocks := _unlocked_difficulties.duplicate(true)
	var previous_selection := _difficulty_by_phase.duplicate(true)
	var previous_milestones := _pending_milestones.duplicate(true)
	var previous_difficulty := _active_difficulty
	var paths: PackedStringArray = saver.call("_domain_files")
	var result: Dictionary = saver.call("transaction", "phase:" + String(difficulty_id) + ":" + String(phase_id), paths, func() -> bool:
		return _complete_phase(phase_id, difficulty_id)
	)
	if bool(result.get("ok", false)):
		return true
	# Restore all synchronous consumers from the rolled-back files.
	_campaigns = previous_campaigns
	_unlocked_difficulties = previous_unlocks
	_difficulty_by_phase = previous_selection
	_pending_milestones = previous_milestones
	_active_difficulty = previous_difficulty
	for entry in [["RewardManager", "_load_economy"], ["HeroRoster", "_load_roster"], ["PlayerProfile", "_load_profile"], ["PermanentProgressManager", "load_state"], ["CollectionManager", "_load_state"], ["BestiaryManager", "_load_state"]]:
		var consumer := get_node_or_null("/root/" + String(entry[0]))
		if consumer != null and consumer.has_method(String(entry[1])):
			consumer.call(String(entry[1]))
	var bridge := get_node_or_null("/root/Stage6EventBridge")
	if bridge != null:
		bridge.call("resync_after_rollback")
	return false

func _complete_phase(phase_id: StringName, difficulty_id: StringName) -> bool:
	var selected_difficulty := _resolve_difficulty(difficulty_id)
	var phase: Variant = get_phase(phase_id)
	if not is_difficulty_unlocked(selected_difficulty) or phase == null:
		return false
	if not can_start_phase(phase_id, selected_difficulty):
		return false
	var state := _get_campaign(selected_difficulty)
	var first_clear := not bool(state["completed_phases"].get(phase_id, false))
	if first_clear:
		state["completed_phases"][phase_id] = true
	var chapter_id := int(phase.chapter_id)
	var chapter: Variant = get_chapter(chapter_id)
	var chapter_complete := false
	var difficulty_complete := false
	if first_clear and phase_id == StringName(state.get("current_phase", &"")):
		var next_phase_number := int(phase.phase_number) + 1
		if next_phase_number <= chapter.phases.size():
			state["current_phase"] = _phase_id_for(chapter_id, next_phase_number)
		elif _get_completed_count_in_chapter(state, chapter_id) >= chapter.phases.size():
			state["completed_chapters"][chapter_id] = true
			chapter_complete = true
			var next_chapter_id := _next_chapter_id(chapter_id)
			if next_chapter_id > 0:
				state["unlocked_chapters"][next_chapter_id] = true
				state["current_phase"] = _phase_id_for(next_chapter_id, 1)
			else:
				state["current_phase"] = &""
				difficulty_complete = true
	if difficulty_complete:
		_unlock_next_difficulty(selected_difficulty)
		if selected_difficulty == &"extreme":
			_queue_milestone(&"campaign", selected_difficulty)
	_save_progress()
	phase_completed.emit(selected_difficulty, phase_id, first_clear, chapter_complete, difficulty_complete)
	if difficulty_complete and selected_difficulty == &"extreme":
		campaign_completed.emit(selected_difficulty)
	progression_changed.emit()
	return true

func _get_completed_count_in_chapter(state: Dictionary, chapter_id: int) -> int:
	var chapter: Variant = get_chapter(chapter_id)
	if chapter == null:
		return 0
	var count := 0
	for phase in chapter.phases:
		if bool(state["completed_phases"].get(phase.phase_id, false)):
			count += 1
	return count

func _next_chapter_id(chapter_id: int) -> int:
	var ids := get_chapter_ids()
	var index := ids.find(chapter_id)
	return ids[index + 1] if index >= 0 and index + 1 < ids.size() else 0

func unlock_chapter(chapter_id: int, difficulty_id: StringName = &"") -> bool:
	var selected_difficulty := _resolve_difficulty(difficulty_id)
	if not _chapters.has(chapter_id) or not is_difficulty_unlocked(selected_difficulty):
		return false
	var state := _get_campaign(selected_difficulty)
	if bool(state["unlocked_chapters"].get(chapter_id, false)):
		return true
	state["unlocked_chapters"][chapter_id] = true
	if StringName(state.get("current_phase", &"")).is_empty():
		state["current_phase"] = _phase_id_for(chapter_id, 1)
	_save_progress()
	progression_changed.emit()
	return true

func is_difficulty_unlocked(difficulty_id: StringName) -> bool:
	return bool(_unlocked_difficulties.get(difficulty_id, false))

func unlock_difficulty(difficulty_id: StringName) -> bool:
	if not DIFFICULTY_IDS.has(difficulty_id):
		return false
	var difficulty_index := DIFFICULTY_IDS.find(difficulty_id)
	if difficulty_index <= 0 or not _is_campaign_complete(DIFFICULTY_IDS[difficulty_index - 1]):
		return false
	return _unlock_next_difficulty(DIFFICULTY_IDS[difficulty_index - 1])

func _unlock_next_difficulty(completed_difficulty: StringName) -> bool:
	var index := DIFFICULTY_IDS.find(completed_difficulty)
	if index < 0 or index + 1 >= DIFFICULTY_IDS.size():
		return false
	var next_id := DIFFICULTY_IDS[index + 1]
	if is_difficulty_unlocked(next_id):
		return false
	_unlocked_difficulties[next_id] = true
	_queue_milestone(&"difficulty", next_id)
	_save_progress()
	difficulty_unlocked.emit(next_id)
	return true

func _is_campaign_complete(difficulty_id: StringName) -> bool:
	if not _campaigns.has(difficulty_id):
		return false
	var total := get_total_phase_count()
	var complete := 0
	for chapter_id in _chapters:
		complete += _get_completed_count_in_chapter(_get_campaign(difficulty_id), int(chapter_id))
	return total > 0 and complete >= total

func get_selected_difficulty(phase_id: StringName) -> StringName:
	var chosen := StringName(_difficulty_by_phase.get(phase_id, _active_difficulty))
	return chosen if is_difficulty_unlocked(chosen) else _active_difficulty

func select_difficulty(phase_id: StringName, difficulty_id: StringName) -> bool:
	if not can_start_phase(phase_id, difficulty_id):
		return false
	_active_difficulty = difficulty_id
	_difficulty_by_phase[phase_id] = difficulty_id
	_save_progress()
	progression_changed.emit()
	return true

func get_chapter_requirement(chapter_id: int) -> String:
	var chapter: Variant = get_chapter(chapter_id)
	return String(chapter.unlock_requirement) if chapter != null else "Capítulo indisponível."

func _resolve_difficulty(difficulty_id: StringName) -> StringName:
	return _active_difficulty if difficulty_id == &"" else difficulty_id

func _get_campaign(difficulty_id: StringName) -> Dictionary:
	return _campaigns.get(difficulty_id, {}) as Dictionary

func _save_progress() -> void:
	if persistence_test_path.is_empty() and (OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s")) and not OS.get_cmdline_user_args().has("--quality-transactions"):
		return
	var cfg := ConfigFile.new()
	cfg.set_value("campaign", "version", SAVE_VERSION)
	cfg.set_value("campaign", "active_difficulty", String(_active_difficulty))
	cfg.set_value("campaign", "unlocked_difficulties", _unlocked_difficulties.keys())
	cfg.set_value("campaign", "states", _serialize_campaigns())
	cfg.set_value("campaign", "selection", _difficulty_by_phase)
	cfg.set_value("campaign", "pending_milestones", _pending_milestones)
	var target := SavePaths.resolve(SAVE_PATH) if persistence_test_path.is_empty() else persistence_test_path
	var saver := get_node_or_null("/root/SaveManager") if is_inside_tree() else null
	var saved := bool(saver.call("save_config_atomic", cfg, target)) if saver != null else cfg.save(target) == OK
	if not saved:
		push_warning("Campaign save failed: %s" % target)

func _serialize_campaigns() -> Dictionary:
	return StateCodec.encode_campaigns(_campaigns, DIFFICULTY_IDS)

func _load_progress() -> void:
	if persistence_test_path.is_empty() and (OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s")):
		return
	var cfg := ConfigFile.new()
	var path := SavePaths.resolve(SAVE_PATH) if persistence_test_path.is_empty() else persistence_test_path
	if cfg.load(path) != OK:
		return
	var version: Variant = cfg.get_value("campaign", "version", 0)
	if version == 1:
		_load_legacy_v1(cfg)
		return
	if version not in [2, SAVE_VERSION]:
		return
	var states: Variant = cfg.get_value("campaign", "states", {})
	var unlocked: Variant = cfg.get_value("campaign", "unlocked_difficulties", [])
	var active: Variant = cfg.get_value("campaign", "active_difficulty", "normal")
	var selection: Variant = cfg.get_value("campaign", "selection", {})
	var pending_milestones: Variant = cfg.get_value("campaign", "pending_milestones", [])
	if not states is Dictionary or not unlocked is Array or not (active is String or active is StringName) or not selection is Dictionary:
		return
	if version >= 3 and not pending_milestones is Array:
		return
	var loaded_campaigns := {}
	for difficulty_id in DIFFICULTY_IDS:
		var encoded: Variant = states.get(String(difficulty_id), {})
		if not encoded is Dictionary:
			return
		var decoded := _decode_campaign(encoded)
		if decoded.is_empty():
			return
		loaded_campaigns[difficulty_id] = decoded
	var loaded_unlocked := {&"normal": true}
	for id_variant in unlocked:
		if not (id_variant is String or id_variant is StringName):
			return
		var difficulty_id := StringName(id_variant)
		if not DIFFICULTY_IDS.has(difficulty_id):
			continue
		loaded_unlocked[difficulty_id] = true
	for index in range(1, DIFFICULTY_IDS.size()):
		var required_previous := DIFFICULTY_IDS[index - 1]
		var difficulty_id := DIFFICULTY_IDS[index]
		if not _is_campaign_complete_from(loaded_campaigns, required_previous):
			loaded_unlocked.erase(difficulty_id)
	if not loaded_unlocked.has(StringName(active)):
		active = &"normal"
	var loaded_selection := {}
	for phase_id_variant in selection:
		if not (phase_id_variant is String or phase_id_variant is StringName):
			continue
		var phase_id := StringName(phase_id_variant)
		if get_phase(phase_id) == null:
			continue
		var selected_variant: Variant = selection[phase_id_variant]
		if (selected_variant is String or selected_variant is StringName) and loaded_unlocked.has(StringName(selected_variant)):
			loaded_selection[phase_id] = StringName(selected_variant)
	_campaigns = loaded_campaigns
	_unlocked_difficulties = loaded_unlocked
	_active_difficulty = StringName(active)
	_difficulty_by_phase = loaded_selection
	_pending_milestones.clear()
	if version >= 3:
		for value in pending_milestones:
			if not value is Dictionary:
				continue
			var kind := StringName(value.get("kind", &""))
			var difficulty_id := StringName(value.get("difficulty_id", &""))
			if kind not in [&"difficulty", &"campaign"] or not DIFFICULTY_IDS.has(difficulty_id):
				continue
			if kind == &"difficulty" and not is_difficulty_unlocked(difficulty_id):
				continue
			if kind == &"campaign" and difficulty_id != &"extreme":
				continue
			_queue_milestone(kind, difficulty_id)
	if version < SAVE_VERSION:
		_save_progress()
	progression_changed.emit()

func _decode_campaign(encoded: Dictionary) -> Dictionary:
	var completed: Variant = encoded.get("completed_phases", [])
	var unlocked: Variant = encoded.get("unlocked_chapters", [])
	var completed_chapters: Variant = encoded.get("completed_chapters", [])
	var rewards_claimed: Variant = encoded.get("rewards_claimed", [])
	var current: Variant = encoded.get("current", "")
	if not completed is Array or not unlocked is Array or not completed_chapters is Array or not rewards_claimed is Array or not (current is String or current is StringName):
		return {}
	var state := _new_campaign_state()
	for chapter_id_variant in unlocked:
		if not chapter_id_variant is int or not _chapters.has(chapter_id_variant):
			return {}
		state["unlocked_chapters"][chapter_id_variant] = true
	for phase_id_variant in completed:
		if not (phase_id_variant is String or phase_id_variant is StringName):
			return {}
		var phase_id := StringName(phase_id_variant)
		var phase: Variant = get_phase(phase_id)
		if phase == null or not bool(state["unlocked_chapters"].get(int(phase.chapter_id), false)):
			return {}
		state["completed_phases"][phase_id] = true
	for chapter_id_variant in completed_chapters:
		if not chapter_id_variant is int or not _chapters.has(chapter_id_variant):
			return {}
		state["completed_chapters"][chapter_id_variant] = true
	for phase_id_variant in rewards_claimed:
		if not (phase_id_variant is String or phase_id_variant is StringName):
			return {}
		var phase_id := StringName(phase_id_variant)
		if not state["completed_phases"].has(phase_id):
			return {}
		state["rewards_claimed"][phase_id] = true
	for chapter_id in _chapters:
		var chapter: Variant = _chapters[chapter_id]
		if _get_completed_count_in_chapter(state, int(chapter_id)) == chapter.phases.size():
			state["completed_chapters"][int(chapter_id)] = true
	var next_phase := StringName(current)
	if next_phase != &"":
		var phase: Variant = get_phase(next_phase)
		if phase == null or not bool(state["unlocked_chapters"].get(int(phase.chapter_id), false)) or bool(state["completed_phases"].get(next_phase, false)):
			return {}
	state["current_phase"] = next_phase
	return state

func _is_campaign_complete_from(campaigns: Dictionary, difficulty_id: StringName) -> bool:
	var state: Dictionary = campaigns.get(difficulty_id, {})
	if state.is_empty():
		return false
	var count := 0
	for chapter_id in _chapters:
		count += _get_completed_count_in_chapter(state, int(chapter_id))
	return count >= get_total_phase_count() and get_total_phase_count() > 0

func _load_legacy_v1(cfg: ConfigFile) -> void:
	var completed: Variant = cfg.get_value("campaign", "completed", [])
	var chapters: Variant = cfg.get_value("campaign", "chapters", [])
	var current: Variant = cfg.get_value("campaign", "current", "1-1")
	var selection: Variant = cfg.get_value("campaign", "selection", {})
	if not completed is Array or not chapters is Array or not (current is String or current is StringName) or not selection is Dictionary:
		return
	var migrated: Dictionary = _new_campaign_state()
	for phase_id_variant in completed:
		if not (phase_id_variant is String or phase_id_variant is StringName):
			return
		var phase_id := StringName(phase_id_variant)
		if get_phase(phase_id) == null:
			return
		migrated["completed_phases"][phase_id] = true
	for chapter_id_variant in chapters:
		if not chapter_id_variant is int or not _chapters.has(chapter_id_variant):
			return
		migrated["unlocked_chapters"][chapter_id_variant] = true
	for chapter_id in _chapters:
		var chapter: Variant = _chapters[chapter_id]
		if _get_completed_count_in_chapter(migrated, int(chapter_id)) == chapter.phases.size():
			migrated["completed_chapters"][int(chapter_id)] = true
	var legacy_current := StringName(current)
	if legacy_current != &"":
		var current_phase: Variant = get_phase(legacy_current)
		if current_phase == null or not bool(migrated["unlocked_chapters"].get(int(current_phase.chapter_id), false)):
			legacy_current = _first_available_phase(migrated)
		elif bool(migrated["completed_phases"].get(legacy_current, false)):
			legacy_current = _next_uncompleted_after(migrated, legacy_current)
	migrated["current_phase"] = legacy_current
	_campaigns = {}
	for difficulty_id in DIFFICULTY_IDS:
		_campaigns[difficulty_id] = _new_campaign_state()
	_campaigns[&"normal"] = migrated
	_unlocked_difficulties = {&"normal": true}
	if _is_campaign_complete(&"normal"):
		_unlocked_difficulties[&"hard"] = true
	var legacy_difficulties: Variant = cfg.get_value("campaign", "difficulties", [])
	if legacy_difficulties is Array and legacy_difficulties.has(&"hard") and _is_campaign_complete(&"normal"):
		_unlocked_difficulties[&"hard"] = true
	# Old records of difficulty selection do not prove that the campaign was completed.
	_active_difficulty = &"normal"
	_difficulty_by_phase.clear()
	_save_progress()
	progression_changed.emit()

func _first_available_phase(state: Dictionary) -> StringName:
	for chapter_id in get_chapter_ids():
		if bool(state["unlocked_chapters"].get(chapter_id, false)):
			var chapter: Variant = get_chapter(chapter_id)
			for phase in chapter.phases:
				if not bool(state["completed_phases"].get(phase.phase_id, false)):
					return phase.phase_id
	return &""

func _next_uncompleted_after(state: Dictionary, phase_id: StringName) -> StringName:
	var phase: Variant = get_phase(phase_id)
	if phase == null:
		return _first_available_phase(state)
	var chapter: Variant = get_chapter(int(phase.chapter_id))
	for next_number in range(int(phase.phase_number) + 1, chapter.phases.size() + 1):
		var candidate := _phase_id_for(int(phase.chapter_id), next_number)
		if not bool(state["completed_phases"].get(candidate, false)):
			return candidate
	var next_chapter := _next_chapter_id(int(phase.chapter_id))
	while next_chapter > 0:
		if bool(state["unlocked_chapters"].get(next_chapter, false)):
			var next_data: Variant = get_chapter(next_chapter)
			for next_phase in next_data.phases:
				if not bool(state["completed_phases"].get(next_phase.phase_id, false)):
					return next_phase.phase_id
		next_chapter = _next_chapter_id(next_chapter)
	return &""
