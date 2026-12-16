extends Node

const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")

## Event-driven onboarding progress. Active screens resolve semantic anchors and
## own presentation; this manager owns eligibility, progress, and persistence.
signal step_presented(tutorial_id: StringName, step_index: int, step: Dictionary, target: Control)
signal tutorial_state_changed(state: Dictionary)
signal tutorial_finished(tutorial_id: StringName, skipped: bool)
signal help_requested(topic_id: StringName, topic: Dictionary)

const Catalog = preload("res://scripts/tutorial/tutorial_catalog.gd")
const SAVE_PATH := "user://tutorial_state.cfg"
const SAVE_VERSION := 1
@export var persistence_test_path := ""

var _state: Dictionary = {"version": SAVE_VERSION, "completed": {}, "active_id": "", "step_index": 0, "skipped": {}}
var _screen_id: StringName = &""
var _anchors: Dictionary = {}
var _active_definition: Dictionary = {}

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
	_load_state()

func has_seen_onboarding() -> bool:
	return bool(_state["completed"].get(String(Catalog.ONBOARDING_ID), false)) or bool(_state["skipped"].get(String(Catalog.ONBOARDING_ID), false))

func has_active_tutorial() -> bool:
	return not String(_state.get("active_id", "")).is_empty()

func current_tutorial_id() -> StringName:
	return StringName(_state.get("active_id", ""))

func current_step_index() -> int:
	return int(_state.get("step_index", 0))

func start_onboarding(is_new_player: bool) -> bool:
	if not is_new_player or has_seen_onboarding():
		return false
	return start_tutorial(Catalog.ONBOARDING_ID)

func start_tutorial(tutorial_id: StringName) -> bool:
	var definition := _definition_for(tutorial_id)
	if definition.is_empty() or bool(_state["completed"].get(String(tutorial_id), false)):
		return false
	if has_active_tutorial() and current_tutorial_id() != tutorial_id:
		return false
	_active_definition = definition
	var prior_id := StringName(_state.get("active_id", ""))
	_state["active_id"] = String(tutorial_id)
	_state["step_index"] = clampi(int(_state.get("step_index", 0)) if prior_id == tutorial_id else 0, 0, (definition["steps"] as Array).size())
	_persist()
	tutorial_state_changed.emit(get_state())
	_emit_current_step()
	return true

func resume_interrupted() -> bool:
	if not has_active_tutorial():
		return false
	_active_definition = _definition_for(current_tutorial_id())
	if _active_definition.is_empty():
		_clear_active()
		return false
	_emit_current_step()
	return true

## `anchors` maps stable semantic IDs to actual screen Controls.
func notify_screen_ready(screen_id: StringName, anchors: Dictionary = {}) -> void:
	_screen_id = screen_id
	_anchors = anchors.duplicate()
	_emit_current_step()

func record_event(event_id: StringName) -> bool:
	var step := _current_step()
	if step.is_empty() or StringName(step.get("completion_event", &"")) != event_id:
		return false
	return complete_current_step()

func continue_current_step() -> bool:
	var step := _current_step()
	if step.is_empty() or StringName(step.get("completion_event", &"")) != &"tutorial_continue":
		return false
	return complete_current_step()

func complete_current_step() -> bool:
	if not has_active_tutorial():
		return false
	var steps: Array = _active_definition.get("steps", [])
	if current_step_index() < 0 or current_step_index() >= steps.size():
		return false
	_state["step_index"] = current_step_index() + 1
	if current_step_index() >= steps.size():
		var finished_id := current_tutorial_id()
		_state["completed"][String(finished_id)] = true
		_clear_active(false)
		_persist()
		tutorial_state_changed.emit(get_state())
		tutorial_finished.emit(finished_id, false)
		return true
	_persist()
	tutorial_state_changed.emit(get_state())
	_emit_current_step()
	return true

func skip_tutorial() -> bool:
	if not has_active_tutorial():
		return false
	var skipped_id := current_tutorial_id()
	_state["skipped"][String(skipped_id)] = true
	_clear_active(false)
	_persist()
	tutorial_state_changed.emit(get_state())
	tutorial_finished.emit(skipped_id, true)
	return true

func close_current_guide() -> void:
	# Hides presentation only; current progress remains resumable.
	tutorial_state_changed.emit(get_state())

func request_help(topic_id: StringName) -> bool:
	var topic := Catalog.get_help(topic_id)
	if topic.is_empty():
		return false
	help_requested.emit(topic_id, topic)
	return true

func get_state() -> Dictionary:
	return _state.duplicate(true)

func _emit_current_step() -> void:
	if not has_active_tutorial():
		return
	if _active_definition.is_empty():
		_active_definition = _definition_for(current_tutorial_id())
	var step := _current_step()
	if step.is_empty() or StringName(step.get("screen", &"")) != _screen_id:
		return
	var target := _anchors.get(StringName(step.get("anchor", &"")), null) as Control
	step_presented.emit(current_tutorial_id(), current_step_index(), step.duplicate(true), target)

func _current_step() -> Dictionary:
	var steps: Array = _active_definition.get("steps", [])
	var index := current_step_index()
	return steps[index].duplicate(true) if index >= 0 and index < steps.size() else {}

func _definition_for(tutorial_id: StringName) -> Dictionary:
	return Catalog.onboarding() if tutorial_id == Catalog.ONBOARDING_ID else {}

func _clear_active(clear_definition: bool = true) -> void:
	_state["active_id"] = ""
	_state["step_index"] = 0
	if clear_definition:
		_active_definition.clear()

func _load_state() -> void:
	var config := ConfigFile.new()
	var error := config.load(_save_path())
	if error != OK:
		if error != ERR_FILE_NOT_FOUND:
			push_warning("TutorialManager: estado inválido; usando estado inicial seguro (%s)." % error)
		return
	var raw: Variant = config.get_value("tutorial", "state", {})
	if not raw is Dictionary or int(raw.get("version", 0)) > SAVE_VERSION:
		push_warning("TutorialManager: versão ou estrutura incompatível; usando estado inicial seguro.")
		return
	_state["completed"] = raw.get("completed", {}) if raw.get("completed", {}) is Dictionary else {}
	_state["skipped"] = raw.get("skipped", {}) if raw.get("skipped", {}) is Dictionary else {}
	_state["active_id"] = str(raw.get("active_id", ""))
	_state["step_index"] = maxi(0, int(raw.get("step_index", 0)))
	if not String(_state["active_id"]).is_empty():
		_active_definition = _definition_for(StringName(_state["active_id"]))
		if _active_definition.is_empty() or current_step_index() >= (_active_definition.get("steps", []) as Array).size():
			_clear_active()
	_state["version"] = SAVE_VERSION

func _persist() -> bool:
	var config := ConfigFile.new()
	config.set_value("tutorial", "state", _state)
	var target := _save_path()
	var tree := Engine.get_main_loop() as SceneTree
	var saver: Node = tree.root.get_node_or_null("SaveManager") if tree != null else null
	if saver != null and saver.has_method("save_config_atomic"):
		return bool(saver.call("save_config_atomic", config, target))
	return config.save(target) == OK

func _save_path() -> String:
	return persistence_test_path if not persistence_test_path.is_empty() else SavePaths.resolve(SAVE_PATH)
