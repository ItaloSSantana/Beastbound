extends Node

const SharedDesign = preload("res://scripts/ui/modern_design.gd")

const BUTTON_PRESS_SCALE := SharedDesign.PRESS_SCALE
const SKILL_PRESS_SCALE := Vector2(0.975, 0.975)
const NAV_PRESS_SCALE := Vector2(0.97, 0.97)
const HIGHLIGHT_PULSE_SCALE := Vector2(1.025, 1.025)
const PRESS_DURATION := SharedDesign.PRESS_DURATION
const RELEASE_DURATION := SharedDesign.RELEASE_DURATION
const NAV_TRANSITION_DURATION := SharedDesign.FAST_TRANSITION
const SELECTED_LABEL_COLOR := Color(1.0, 0.886275, 0.682353, 1.0)
const IDLE_LABEL_COLOR := Color(0.803922, 0.705882, 0.831373, 1.0)
const HEROES_SCENE_PATH := "res://Heroes.tscn"
const MAP_SCENE_PATH := "res://scenes/map/Map.tscn"
const MAP_BUTTON_DEFAULT_TEXTURE = preload("res://map_assets/ui/button_map.svg")
const MAP_BUTTON_PRESSED_TEXTURE = preload("res://map_assets/ui/button_map_pressed.svg")

@onready var _root: Control = get_parent() as Control
@onready var _navigation: Control = _root.get_node_or_null("Navegacao") as Control
@onready var _map_button: TextureRect = _root.get_node("Regiao/Painel_Regiao/Botao_Mapa") as TextureRect

var _navigation_items: Array[Control] = []
var _skill_slots: Array[Control] = []
var _interactive_targets: Array[Control] = []
var _navigation_labels: Array[Label] = []
var _pressed_by_pointer: Dictionary = {}
var _active_tweens: Dictionary = {}
var _selected_navigation: Control
var _selection_highlight: TextureRect

func _ready() -> void:
	if _navigation == null:
		_initialize_content_feedback()
		return
	_navigation_items = [
		_navigation.get_node("Destino_Aventura") as Control,
		_navigation.get_node("Destino_Herois") as Control,
		_navigation.get_node("Destino_Equipamentos") as Control,
		_navigation.get_node("Destino_Missoes") as Control,
		_navigation.get_node("Destino_Loja") as Control,
	]
	_skill_slots = [
		_root.get_node("Habilidades/Painel_Habilidades/Habilidades_do_Heroi_Tigran/Habilidade_Rasgar/Espaco_da_Habilidade") as Control,
		_root.get_node("Habilidades/Painel_Habilidades/Habilidades_do_Heroi_Tigran/Habilidade_Baluarte/Espaco_da_Habilidade") as Control,
		_root.get_node("Habilidades/Painel_Habilidades/Habilidades_do_Heroi_Fyra/Habilidade_Brasa/Espaco_da_Habilidade") as Control,
		_root.get_node("Habilidades/Painel_Habilidades/Habilidades_do_Heroi_Fyra/Habilidade_Faisca/Espaco_da_Habilidade") as Control,
	]
	_navigation_labels = [
		_navigation_items[0].get_node("Aventura") as Label,
		_navigation_items[1].get_node("Herois") as Label,
		_navigation_items[2].get_node("Equipamentos") as Label,
		_navigation_items[3].get_node("Missoes") as Label,
		_navigation_items[4].get_node("Loja") as Label,
	]
	_selection_highlight = _navigation_items[0].get_node("nav_selected") as TextureRect
	_selected_navigation = _navigation_items[0]

	_interactive_targets.append_array(_navigation_items)
	_interactive_targets.append_array(_skill_slots)
	_interactive_targets.append(_map_button)
	for target in _interactive_targets:
		target.pivot_offset = target.size * 0.5
		target.scale = Vector2.ONE

	_prepare_navigation_highlight()
	_apply_navigation_label_colors()

func _initialize_content_feedback() -> void:
	_skill_slots = [
		_root.get_node("Habilidades/Painel_Habilidades/Habilidades_do_Heroi_Tigran/Habilidade_Rasgar/Espaco_da_Habilidade") as Control,
		_root.get_node("Habilidades/Painel_Habilidades/Habilidades_do_Heroi_Tigran/Habilidade_Baluarte/Espaco_da_Habilidade") as Control,
		_root.get_node("Habilidades/Painel_Habilidades/Habilidades_do_Heroi_Fyra/Habilidade_Brasa/Espaco_da_Habilidade") as Control,
		_root.get_node("Habilidades/Painel_Habilidades/Habilidades_do_Heroi_Fyra/Habilidade_Faisca/Espaco_da_Habilidade") as Control,
	]
	_interactive_targets.append_array(_skill_slots)
	_interactive_targets.append(_map_button)
	for target in _interactive_targets:
		target.pivot_offset = target.size * 0.5

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_pointer("mouse", event.position, event.pressed)
	elif event is InputEventScreenTouch:
		_handle_pointer("touch_%d" % event.index, event.position, event.pressed)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		for pressed in _pressed_by_pointer.values():
			var target := pressed["target"] as Control
			if is_instance_valid(target):
				_animate_scale(target, Vector2.ONE, RELEASE_DURATION)
		_pressed_by_pointer.clear()

func _handle_pointer(pointer_id: String, point: Vector2, is_pressed: bool) -> void:
	if is_pressed:
		if _pressed_by_pointer.has(pointer_id):
			_release_pointer(pointer_id, Vector2(-INF, -INF))
		var target := _find_target_at(point)
		if target == null:
			return
		target.pivot_offset = target.size * 0.5
		_pressed_by_pointer[pointer_id] = {
			"target": target,
			"rect": target.get_global_rect(),
		}
		_animate_scale(target, _pressed_scale_for(target), PRESS_DURATION)
		if target == _map_button and not _map_button.has_meta("emerald_native"):
			_map_button.texture = MAP_BUTTON_PRESSED_TEXTURE
		var viewport_on_press := get_viewport()
		if viewport_on_press != null:
			viewport_on_press.set_input_as_handled()
	else:
		if _pressed_by_pointer.has(pointer_id):
			_release_pointer(pointer_id, point)
			var viewport_on_release := get_viewport()
			if viewport_on_release != null:
				viewport_on_release.set_input_as_handled()

func _release_pointer(pointer_id: String, point: Vector2) -> void:
	var pressed: Dictionary = _pressed_by_pointer[pointer_id]
	_pressed_by_pointer.erase(pointer_id)
	var target := pressed["target"] as Control
	if not is_instance_valid(target):
		return
	_animate_scale(target, Vector2.ONE, RELEASE_DURATION)
	if target == _map_button and not _map_button.has_meta("emerald_native"):
		_map_button.texture = MAP_BUTTON_DEFAULT_TEXTURE
	var pressed_rect: Rect2 = pressed["rect"]
	if pressed_rect.has_point(point) and target == _map_button:
		if get_tree().current_scene != null and get_tree().current_scene.has_method("navigate"):
			get_tree().current_scene.call("navigate", &"map")
			return
		get_tree().change_scene_to_file(MAP_SCENE_PATH)
		return
	if _navigation_items.has(target) and pressed_rect.has_point(point):
		if target == _navigation_items[1]:
			get_tree().change_scene_to_file(HEROES_SCENE_PATH)
			return
		if target == _navigation_items[2]:
			_root.get_node("Navegacao_Telas").call("activate_tab", &"equipment")
			return
		_select_navigation(target)
func _find_target_at(point: Vector2) -> Control:
	# Prioritize the small controls before broader navigation areas if the layout ever overlaps.
	for target in [_map_button]:
		if target.is_visible_in_tree() and target.get_global_rect().has_point(point):
			return target
	for target in _skill_slots:
		# Native skill buttons must receive their own press and release.
		if target.is_visible_in_tree() and target.get_parent().get_node_or_null("SkillInput") == null and target.get_global_rect().has_point(point):
			return target
	for target in _navigation_items:
		if target.is_visible_in_tree() and target.get_global_rect().has_point(point):
			return target
	return null

func _pressed_scale_for(target: Control) -> Vector2:
	if _navigation_items.has(target):
		return NAV_PRESS_SCALE
	if _skill_slots.has(target):
		return SKILL_PRESS_SCALE
	return BUTTON_PRESS_SCALE

func _animate_scale(target: Control, destination: Vector2, duration: float) -> void:
	_kill_tween(target)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	_active_tweens[target] = tween
	tween.tween_property(target, "scale", destination, duration)
	tween.finished.connect(_forget_tween.bind(target, tween.get_instance_id()))

func _prepare_navigation_highlight() -> void:
	# Keep the existing Figma marker art, but place it behind all tab icons and labels.
	_selection_highlight.reparent(_navigation, false)
	_selection_highlight.position = _navigation_items[0].position
	_selection_highlight.size = _navigation_items[0].size
	_selection_highlight.pivot_offset = _selection_highlight.size * 0.5
	_selection_highlight.z_index = 1
	_selection_highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for item in _navigation_items:
		item.z_index = 2

func _select_navigation(item: Control) -> void:
	if _selected_navigation == item:
		_pulse_highlight()
		return
	_selected_navigation = item
	_apply_navigation_label_colors()
	_kill_tween(_selection_highlight)
	_selection_highlight.scale = Vector2.ONE
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	_active_tweens[_selection_highlight] = tween
	tween.tween_property(_selection_highlight, "position", item.position, NAV_TRANSITION_DURATION)
	tween.parallel().tween_property(_selection_highlight, "scale", HIGHLIGHT_PULSE_SCALE, 0.08)
	tween.chain().tween_property(_selection_highlight, "scale", Vector2.ONE, 0.12)
	tween.finished.connect(_forget_tween.bind(_selection_highlight, tween.get_instance_id()))

func _pulse_highlight() -> void:
	_kill_tween(_selection_highlight)
	_selection_highlight.scale = Vector2.ONE
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	_active_tweens[_selection_highlight] = tween
	tween.tween_property(_selection_highlight, "scale", HIGHLIGHT_PULSE_SCALE, 0.08)
	tween.tween_property(_selection_highlight, "scale", Vector2.ONE, 0.12)
	tween.finished.connect(_forget_tween.bind(_selection_highlight, tween.get_instance_id()))

func _apply_navigation_label_colors() -> void:
	for index in range(_navigation_items.size()):
		_navigation_labels[index].add_theme_color_override(
			"font_color",
			SELECTED_LABEL_COLOR if _navigation_items[index] == _selected_navigation else IDLE_LABEL_COLOR
		)

func _kill_tween(target: Control) -> void:
	if not _active_tweens.has(target):
		return
	var tween := _active_tweens[target] as Tween
	if tween != null and tween.is_running():
		tween.kill()
	_active_tweens.erase(target)

func _forget_tween(target: Control, tween_id: int) -> void:
	if is_instance_valid(_active_tweens.get(target)) and (_active_tweens.get(target) as Tween).get_instance_id() == tween_id:
		_active_tweens.erase(target)



