extends Node

const COMBAT_SCENE_PATH := "res://Gameplay_Mobile_1080x1920.tscn"
const HEROES_SCENE_PATH := "res://Heroes.tscn"
const EQUIPMENT_SCENE_PATH := "res://Equipment.tscn"

const NAVIGATION_TARGETS := {
	&"adventure": {"nodes": ["NavTab1", "Aba_Aventura", "Destino_Aventura", "Aventura"], "scene": COMBAT_SCENE_PATH},
	&"heroes": {"nodes": ["NavTab2", "Aba_Herois", "Destino_Herois", "Herois"], "scene": HEROES_SCENE_PATH},
	&"equipment": {"nodes": ["NavTab3", "Aba_Equipamentos", "Destino_Equipamentos", "Equipamentos"], "scene": EQUIPMENT_SCENE_PATH},
}
const INERT_NAVIGATION_TABS := {
	&"missions": ["NavTab4", "Aba_Missoes", "Destino_Missoes", "Missoes"],
	&"shop": ["NavTab5", "Aba_Loja", "Destino_Loja", "Loja"],
}

var _tabs: Dictionary = {}
var _pressed_tabs: Dictionary = {}
var _press_feedback: Node

func _ready() -> void:
	var parent := get_parent()
	_press_feedback = parent.get_node_or_null("PressFeedback")
	if _press_feedback == null:
		_press_feedback = parent.get_node_or_null("VisualFeedback/PressFeedback")
	get_tree().root.focus_exited.connect(_cancel_pressed_tabs)
	tree_exiting.connect(_cancel_pressed_tabs)
	var navigation := parent.get_node_or_null("Navegacao") as Control
	if navigation == null:
		navigation = parent.get_node_or_null("GlobalTabBar") as Control
	if navigation == null:
		navigation = parent.get_node_or_null("Equipamentos_Ao_Fundo/Navegacao") as Control
	if navigation == null:
		return
	for target_variant in NAVIGATION_TARGETS:
		var target: Dictionary = NAVIGATION_TARGETS[target_variant]
		var tab := _find_first_tab(navigation, target["nodes"])
		if tab != null:
			_tabs[StringName(target_variant)] = tab
	for tab_id_variant in INERT_NAVIGATION_TABS:
		var tab := _find_first_tab(navigation, INERT_NAVIGATION_TABS[tab_id_variant])
		if tab != null:
			_tabs[StringName(tab_id_variant)] = tab

func _find_first_tab(navigation: Control, names: Array) -> Control:
	for node_name in names:
		var tab := navigation.get_node_or_null(str(node_name)) as Control
		if tab != null:
			return tab
	return null

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_pointer("mouse", event.position, event.pressed)
	elif event is InputEventScreenTouch:
		if event.canceled:
			_cancel_pressed_tabs()
			return
		_handle_pointer("touch_%d" % event.index, event.position, event.pressed)

func _handle_pointer(pointer_id: String, point: Vector2, is_pressed: bool) -> void:
	if get_parent().has_method("navigation_blocked") and get_parent().call("navigation_blocked"):
		_cancel_pressed_tabs()
		return
	if is_pressed:
		if _pressed_tabs.has(pointer_id):
			_release_pointer(pointer_id, Vector2(-INF, -INF))
		var tab_id := _tab_at(point)
		if tab_id == &"":
			return
		var tab := _tabs[tab_id] as Control
		_pressed_tabs[pointer_id] = {
			"tab_id": tab_id,
			"node": tab,
			"pressed_rect": tab.get_global_rect(),
		}
		if _press_feedback != null:
			_press_feedback.call("press", tab, pointer_id, Vector2(0.97, 0.97))
		var viewport_on_press := get_viewport()
		if viewport_on_press != null:
			viewport_on_press.set_input_as_handled()
		return

	if not _pressed_tabs.has(pointer_id):
		return
	_release_pointer(pointer_id, point)
	var viewport_on_release := get_viewport()
	if viewport_on_release != null:
		viewport_on_release.set_input_as_handled()

func _release_pointer(pointer_id: String, point: Vector2) -> void:
	var pressed: Dictionary = _pressed_tabs[pointer_id]
	_pressed_tabs.erase(pointer_id)
	var tab := pressed.get("node") as Control
	if _press_feedback != null and is_instance_valid(tab):
		_press_feedback.call("release", tab, pointer_id)
	var started_tab := StringName(pressed.get("tab_id", &""))
	var pressed_rect: Rect2 = pressed.get("pressed_rect", Rect2())
	if started_tab == &"" or not pressed_rect.has_point(point):
		return
	activate_tab(started_tab)

func _cancel_pressed_tabs() -> void:
	for pressed_variant in _pressed_tabs.values():
		var pressed: Dictionary = pressed_variant
		var tab := pressed.get("node") as Control
		if _press_feedback != null and is_instance_valid(tab):
			_press_feedback.call("cancel", tab)
	_pressed_tabs.clear()

func activate_tab(tab_id: StringName) -> void:
	if not NAVIGATION_TARGETS.has(tab_id):
		return
	var target: Dictionary = NAVIGATION_TARGETS[tab_id]
	var target_path := str(target["scene"])
	if get_parent().has_method("navigate"):
		get_parent().call("navigate", tab_id)
		return
	var current := get_tree().current_scene
	if current != null and current.scene_file_path == target_path:
		return
	var error := get_tree().change_scene_to_file(target_path)
	if error != OK:
		push_error("Não foi possível abrir a cena %s: %s" % [target_path, error_string(error)])

func _tab_at(point: Vector2) -> StringName:
	for tab_id_variant in _tabs:
		var tab := _tabs[tab_id_variant] as Control
		if is_instance_valid(tab) and tab.is_visible_in_tree() and tab.get_global_rect().has_point(point):
			return StringName(tab_id_variant)
	return &""

