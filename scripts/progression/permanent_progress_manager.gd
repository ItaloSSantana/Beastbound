extends Node

const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")

signal progress_changed
signal goal_milestone_completed(goal_id: StringName, milestone_index: int, completed_at: int)

const SAVE_PATH := "user://permanent_progress.cfg"
const SAVE_VERSION := 1
const MAX_EVENTS := 8192
const MAX_EVENT_ID_LENGTH := 160
const Catalog := preload("res://scripts/progression/permanent_goal_catalog.gd")

@export_file("*.cfg") var persistence_test_path := ""
var _metrics: Dictionary = {}
var _processed_events: Dictionary = {}
var _completed: Dictionary = {}
var last_load_error := ""

func save_path() -> String:
	return persistence_test_path if not persistence_test_path.is_empty() else SavePaths.resolve(SAVE_PATH)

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
	load_state()

func load_state() -> bool:
	_metrics.clear()
	_processed_events.clear()
	_completed.clear()
	last_load_error = ""
	var config := ConfigFile.new()
	var error := config.load(save_path())
	if error == ERR_FILE_NOT_FOUND:
		return true
	if error != OK or int(config.get_value("permanent_progress", "version", -1)) != SAVE_VERSION:
		last_load_error = "invalid_save"
		return false
	var metrics: Variant = config.get_value("permanent_progress", "metrics", {})
	var processed: Variant = config.get_value("permanent_progress", "processed_events", {})
	var completed: Variant = config.get_value("permanent_progress", "completed", {})
	if not metrics is Dictionary or not processed is Dictionary or not completed is Dictionary:
		last_load_error = "invalid_schema"
		return false
	for key in metrics:
		var value: int = int(metrics[key])
		if value >= 0:
			_metrics[StringName(key)] = value
	_processed_events = processed.duplicate(true)
	_trim_event_receipts()
	for raw_id in completed:
		var goal_id := StringName(raw_id)
		var definition := Catalog.get_definition(goal_id)
		if definition == null or not completed[raw_id] is Dictionary:
			continue
		var row: Dictionary = completed[raw_id]
		var level := clampi(int(row.get("milestone", -1)), -1, definition.milestones.size() - 1)
		if level >= 0:
			_completed[goal_id] = {"milestone": level, "completed_at": maxi(0, int(row.get("completed_at", 0)))}
	return true

## Feed this API only from authoritative gameplay events. The stable event ID
## is shared by retries so the same reward/completion can never add progress twice.
func record_event(event_id: String, metric_deltas: Dictionary) -> Dictionary:
	if not _valid_event_id(event_id) or metric_deltas.is_empty():
		return {"ok": false, "reason": "invalid_event"}
	if _processed_events.has(event_id):
		return {"ok": true, "duplicate": true, "completed": []}
	var normalized: Dictionary = {}
	for raw_metric in metric_deltas:
		var metric := StringName(raw_metric)
		var amount := int(metric_deltas[raw_metric])
		if metric.is_empty() or amount <= 0 or amount > 1000000:
			return {"ok": false, "reason": "invalid_metric_delta"}
		normalized[metric] = amount
	var old_metrics := _metrics.duplicate(true)
	var old_receipts := _processed_events.duplicate(true)
	var old_completed := _completed.duplicate(true)
	for metric in normalized:
		_metrics[metric] = int(_metrics.get(metric, 0)) + int(normalized[metric])
	_processed_events[event_id] = true
	_trim_event_receipts()
	var now := int(Time.get_unix_time_from_system())
	var newly_completed: Array[Dictionary] = []
	var changed := true
	while changed:
		changed = false
		for definition in Catalog.get_definitions():
			var prior_level := int(_completed.get(definition.goal_id, {}).get("milestone", -1))
			var unlocked_level := _highest_qualified_milestone(definition)
			if unlocked_level <= prior_level:
				continue
			var completion := {"milestone": unlocked_level, "completed_at": now if prior_level < 0 else int(_completed[definition.goal_id].get("completed_at", now))}
			_completed[definition.goal_id] = completion
			for milestone_index in range(prior_level + 1, unlocked_level + 1):
				newly_completed.append({"goal_id": definition.goal_id, "milestone": milestone_index, "completed_at": now})
			changed = true
	if not _save_state():
		_metrics = old_metrics
		_processed_events = old_receipts
		_completed = old_completed
		return {"ok": false, "reason": "save_failed"}
	for row in newly_completed:
		goal_milestone_completed.emit(row["goal_id"], int(row["milestone"]), int(row["completed_at"]))
	progress_changed.emit()
	return {"ok": true, "duplicate": false, "completed": newly_completed}

func get_overview(kind: String = "") -> Dictionary:
	var definitions := Catalog.get_definitions(kind)
	var complete_count := 0
	for definition in definitions:
		if int(_completed.get(definition.goal_id, {}).get("milestone", -1)) >= definition.milestones.size() - 1:
			complete_count += 1
	return {"available": definitions.size(), "completed": complete_count, "metrics": _metrics.duplicate(true)}

func get_entries(kind: String = "", category: StringName = &"") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for definition in Catalog.get_definitions(kind, category):
		result.append(_entry_for(definition))
	return result

func get_entry(goal_id: StringName) -> Dictionary:
	var definition := Catalog.get_definition(goal_id)
	return {} if definition == null else _entry_for(definition)

func _entry_for(definition: PermanentGoalDefinition) -> Dictionary:
	var stored: Dictionary = _completed.get(definition.goal_id, {})
	var completed_level := int(stored.get("milestone", -1))
	var next_index := mini(completed_level + 1, definition.milestones.size() - 1)
	var target: Dictionary = definition.milestones[next_index]
	var progress: Dictionary = {}
	for metric in target:
		progress[metric] = mini(int(target[metric]), int(_metrics.get(StringName(metric), 0)))
	var prereqs_met := _prerequisites_met(definition)
	var completed := completed_level >= definition.milestones.size() - 1
	var result := {
		"goal_id": definition.goal_id,
		"kind": definition.kind,
		"category": definition.category,
		"title": definition.title,
		"description": definition.description,
		"icon_path": definition.icon_path,
		"secret": definition.secret,
		"prerequisites_met": prereqs_met,
		"milestone": completed_level,
		"milestone_count": definition.milestones.size(),
		"complete": completed,
		"completed_at": int(stored.get("completed_at", 0)),
		"progress": progress,
		"requirements": target.duplicate(true),
		"next_milestone": definition.milestones[next_index].duplicate(true),
		"rewards": definition.rewards.duplicate(true),
		"locked": not prereqs_met,
	}
	if definition.secret and not completed:
		result["title"] = "???"
		result["description"] = "Continue jogando para descobrir este marco."
		result["requirements"] = {}
		result["next_milestone"] = {}
	return result

func _highest_qualified_milestone(definition: PermanentGoalDefinition) -> int:
	if not _prerequisites_met(definition):
		return -1
	var result := -1
	for index in range(definition.milestones.size()):
		var requirements: Dictionary = definition.milestones[index]
		var qualified := not requirements.is_empty()
		for metric in requirements:
			if int(_metrics.get(StringName(metric), 0)) < int(requirements[metric]):
				qualified = false
				break
		if qualified:
			result = index
	return result

func _prerequisites_met(definition: PermanentGoalDefinition) -> bool:
	for prerequisite in definition.prerequisites:
		var prereq := Catalog.get_definition(prerequisite)
		if prereq == null or int(_completed.get(prerequisite, {}).get("milestone", -1)) < prereq.milestones.size() - 1:
			return false
	return true

func _valid_event_id(event_id: String) -> bool:
	return not event_id.strip_edges().is_empty() and event_id.length() <= MAX_EVENT_ID_LENGTH

func _trim_event_receipts() -> void:
	while _processed_events.size() > MAX_EVENTS:
		_processed_events.erase(_processed_events.keys()[0])

func _save_state() -> bool:
	var config := ConfigFile.new()
	config.set_value("permanent_progress", "version", SAVE_VERSION)
	config.set_value("permanent_progress", "metrics", _metrics)
	config.set_value("permanent_progress", "processed_events", _processed_events)
	config.set_value("permanent_progress", "completed", _completed)
	var saver := get_node_or_null("/root/SaveManager")
	if saver != null and saver.has_method("save_config_atomic"):
		return bool(saver.call("save_config_atomic", config, save_path()))
	return config.save(save_path()) == OK
