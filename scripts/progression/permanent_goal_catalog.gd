class_name PermanentGoalCatalog
extends RefCounted

const DEFINITION := preload("res://scripts/progression/permanent_goal_definition.gd")
const ROOTS := ["res://resources/achievements", "res://resources/long_term_objectives"]
static var _definitions: Dictionary = {}
static var _loaded := false

static func reload() -> void:
	_definitions.clear()
	_loaded = false
	_ensure_loaded()

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for directory in ROOTS:
		var dir := DirAccess.open(directory)
		if dir == null:
			continue
		dir.list_dir_begin()
		var file := dir.get_next()
		while not file.is_empty():
			if not dir.current_is_dir() and file.ends_with(".tres"):
				var definition := load(directory.path_join(file)) as PermanentGoalDefinition
				if definition != null and not definition.goal_id.is_empty() and not definition.milestones.is_empty():
					_definitions[definition.goal_id] = definition
			file = dir.get_next()
		dir.list_dir_end()

static func get_definition(goal_id: StringName) -> PermanentGoalDefinition:
	_ensure_loaded()
	return _definitions.get(goal_id) as PermanentGoalDefinition

static func get_definitions(kind: String = "", category: StringName = &"") -> Array[PermanentGoalDefinition]:
	_ensure_loaded()
	var result: Array[PermanentGoalDefinition] = []
	for raw_id in _definitions:
		var definition := _definitions[raw_id] as PermanentGoalDefinition
		if definition == null:
			continue
		if not kind.is_empty() and definition.kind != kind:
			continue
		if not category.is_empty() and definition.category != category:
			continue
		result.append(definition)
	result.sort_custom(func(a: PermanentGoalDefinition, b: PermanentGoalDefinition) -> bool: return String(a.goal_id) < String(b.goal_id))
	return result

static func get_categories(kind: String = "") -> Array[StringName]:
	var categories: Array[StringName] = []
	for definition in get_definitions(kind):
		if definition.category not in categories:
			categories.append(definition.category)
	categories.sort()
	return categories
