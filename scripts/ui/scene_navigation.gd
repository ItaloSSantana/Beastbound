extends Node

const COMBAT_SCENE_PATH := "res://Gameplay_Mobile_1080x1920.tscn"

@onready var _adventure_tab: Control = get_parent().get_node("Navegacao/Aba_Aventura") as Control

var _pressed_over_adventure: Dictionary = {}

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_pointer("mouse", event.position, event.pressed)
	elif event is InputEventScreenTouch:
		_handle_pointer("touch_%d" % event.index, event.position, event.pressed)

func _handle_pointer(pointer_id: String, point: Vector2, is_pressed: bool) -> void:
	if is_pressed:
		_pressed_over_adventure[pointer_id] = _adventure_tab.get_global_rect().has_point(point)
		return

	if not _pressed_over_adventure.has(pointer_id):
		return

	var started_over_adventure: bool = _pressed_over_adventure[pointer_id]
	_pressed_over_adventure.erase(pointer_id)
	if not started_over_adventure or not _adventure_tab.get_global_rect().has_point(point):
		return

	var error := get_tree().change_scene_to_file(COMBAT_SCENE_PATH)
	if error != OK:
		push_error("Não foi possível abrir a cena de combate: %s" % error_string(error))
