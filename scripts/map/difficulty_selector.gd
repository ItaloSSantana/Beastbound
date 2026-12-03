extends Control

signal difficulty_selected(difficulty_id: StringName)

const MapProgressionPath := "/root/MapProgression"
const ICON_ROOT := "res://map_assets/ui/difficulty/"

var _progression: Node
var _phase_id: StringName = &""
var _menu_open := false

@onready var _trigger: TextureRect = get_node("trigger") as TextureRect
@onready var _trigger_icon: TextureRect = get_node("normal") as TextureRect
@onready var _trigger_label: Label = get_node("NORMAL") as Label
@onready var _menu: TextureRect = get_node("menu") as TextureRect
@onready var _selected_row: TextureRect = get_node("option_selected") as TextureRect
@onready var _normal_row: TextureRect = get_node("normal_2") as TextureRect
@onready var _hard_row: TextureRect = get_node("option_locked") as TextureRect
@onready var _extreme_row: TextureRect = get_node("option_locked_2") as TextureRect

func _ready() -> void:
	_progression = get_node(MapProgressionPath)
	_set_menu_open(false)
	_update_visuals()

func set_phase_id(phase_id: StringName) -> void:
	_phase_id = phase_id
	_set_menu_open(false)
	_update_visuals()

func get_phase_id() -> StringName:
	return _phase_id

func get_selected_difficulty() -> StringName:
	if _progression == null or _phase_id.is_empty():
		return &"normal"
	return StringName(_progression.call("get_selected_difficulty", _phase_id))

func is_menu_open() -> bool:
	return _menu_open

func get_trigger_control() -> Control:
	return _trigger

func get_option_controls() -> Array[Control]:
	return [_normal_row, _hard_row, _extreme_row]

func toggle_menu() -> bool:
	if _phase_id.is_empty() or not bool(_progression.call("can_start_phase", _phase_id)):
		return false
	_set_menu_open(not _menu_open)
	return true

func choose_difficulty(difficulty_id: StringName) -> bool:
	if _phase_id.is_empty():
		return false
	if not bool(_progression.call("select_difficulty", _phase_id, difficulty_id)):
		return false
	_update_visuals()
	_set_menu_open(false)
	difficulty_selected.emit(difficulty_id)
	return true

func _set_menu_open(open: bool) -> void:
	_menu_open = open
	_menu.visible = open
	for node_name in [
		"option_selected",
		"normal_2",
		"NORMAL_2",
		"Disponivel_desde_o_inicio",
		"heroes_check",
		"option_locked",
		"hard",
		"DIFICIL",
		"Desbloqueia_com_a_progressao",
		"heroes_lock",
		"option_locked_2",
		"extreme",
		"EXTREMO",
		"Continue_avancando_para_desbloquear",
		"heroes_lock_2",
	]:
		var control := get_node_or_null(node_name) as Control
		if control != null:
			control.visible = open
	_update_visuals()

func _update_visuals() -> void:
	if _progression == null or _phase_id.is_empty():
		return
	var selected := get_selected_difficulty()
	var icon := get_node_or_null(String(selected)) as TextureRect
	if icon != null:
		_trigger_icon.texture = icon.texture
	_trigger_label.text = String(selected).to_upper().replace("HARD", "DIFÍCIL").replace("EXTREME", "EXTREMO")
	_selected_row.visible = _menu_open and selected == &"normal"
	_normal_row.visible = _menu_open
	_hard_row.visible = _menu_open and not bool(_progression.call("is_difficulty_unlocked", &"hard"))
	_extreme_row.visible = _menu_open and not bool(_progression.call("is_difficulty_unlocked", &"extreme"))
	var normal_check := get_node("heroes_check") as TextureRect
	var hard_lock := get_node("heroes_lock") as TextureRect
	var extreme_lock := get_node("heroes_lock_2") as TextureRect
	normal_check.visible = _menu_open and selected == &"normal"
	hard_lock.visible = _menu_open and not bool(_progression.call("is_difficulty_unlocked", &"hard"))
	extreme_lock.visible = _menu_open and not bool(_progression.call("is_difficulty_unlocked", &"extreme"))
	if _menu_open and selected == &"hard" and bool(_progression.call("is_difficulty_unlocked", &"hard")):
		_selected_row.position = _hard_row.position
		_selected_row.size = _hard_row.size
	elif _menu_open and selected == &"extreme" and bool(_progression.call("is_difficulty_unlocked", &"extreme")):
		_selected_row.position = _extreme_row.position
		_selected_row.size = _extreme_row.size
	else:
		var original_normal_position := Vector2(0.0, 0.0)
		var original_normal_size := Vector2.ZERO
		if _normal_row != null:
			original_normal_position = _normal_row.position
			original_normal_size = _normal_row.size
		if selected == &"normal":
			_selected_row.position = original_normal_position
			_selected_row.size = original_normal_size
	_trigger.mouse_filter = Control.MOUSE_FILTER_IGNORE


