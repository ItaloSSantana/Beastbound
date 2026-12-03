extends Node

const COMBAT_SCENE_PATH := "res://Gameplay_Mobile_1080x1920.tscn"
const HEROES_SCENE_PATH := "res://Heroes.tscn"
const EQUIPMENT_SCENE_PATH := "res://Equipment.tscn"

const NAVIGATION_TARGETS := {
	&"adventure": {"node": "Aba_Aventura", "scene": COMBAT_SCENE_PATH},
	&"heroes": {"node": "Aba_Herois", "scene": HEROES_SCENE_PATH},
	&"equipment": {"node": "Aba_Equipamentos", "scene": EQUIPMENT_SCENE_PATH},
}

var _tabs: Dictionary = {}
var _pressed_tabs: Dictionary = {}

func _ready() -> void:
	var parent := get_parent()
	var navigation := parent.get_node_or_null("Navegacao") as Control
	if navigation == null:
		navigation = parent.get_node_or_null("Equipamentos_Ao_Fundo/Navegacao") as Control
	if navigation == null:
		return
	for target_variant in NAVIGATION_TARGETS:
		var target: Dictionary = NAVIGATION_TARGETS[target_variant]
		var tab := navigation.get_node_or_null(str(target["node"])) as Control
		if tab != null:
			_tabs[StringName(target_variant)] = tab

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_pointer("mouse", event.position, event.pressed)
	elif event is InputEventScreenTouch:
		_handle_pointer("touch_%d" % event.index, event.position, event.pressed)

func _handle_pointer(pointer_id: String, point: Vector2, is_pressed: bool) -> void:
	if is_pressed:
		_pressed_tabs[pointer_id] = _tab_at(point)
		return

	if not _pressed_tabs.has(pointer_id):
		return

	var started_tab: StringName = StringName(_pressed_tabs[pointer_id])
	_pressed_tabs.erase(pointer_id)
	if started_tab == &"" or _tab_at(point) != started_tab:
		return

	activate_tab(started_tab)

func activate_tab(tab_id: StringName) -> void:
	if not NAVIGATION_TARGETS.has(tab_id):
		return
	var target: Dictionary = NAVIGATION_TARGETS[tab_id]
	var error := get_tree().change_scene_to_file(str(target["scene"]))
	if error != OK:
		push_error("Não foi possível abrir a cena %s: %s" % [str(target["scene"]), error_string(error)])

func _tab_at(point: Vector2) -> StringName:
	for tab_id_variant in _tabs:
		var tab := _tabs[tab_id_variant] as Control
		if tab.get_global_rect().has_point(point):
			return StringName(tab_id_variant)
	return &""
