extends Control

@onready var _header: Control = $Cabecalho
@onready var _region: Control = $Regiao
@onready var _combat: Control = $Combate
@onready var _skills: Control = $Habilidades
@onready var _navigation: Control = $Navegacao

var _base_layout: Dictionary = {}

func _ready() -> void:
	_capture_base_layout()
	get_viewport().size_changed.connect(_update_device_safe_area)
	_update_device_safe_area()

func _capture_base_layout() -> void:
	_base_layout = {
		"header_position": _header.position,
		"header_size": _header.size,
		"region_position": _region.position,
		"region_size": _region.size,
		"combat_position": _combat.position,
		"combat_size": _combat.size,
		"skills_position": _skills.position,
		"skills_size": _skills.size,
		"navigation_position": _navigation.position,
		"navigation_size": _navigation.size,
	}

func _update_device_safe_area() -> void:
	var insets := Vector2.ZERO
	if OS.has_feature("android"):
		insets = _get_safe_area_insets()
	apply_safe_area_insets(insets.x, insets.y)

func _get_safe_area_insets() -> Vector2:
	var safe_area: Rect2i = DisplayServer.get_display_safe_area()
	if safe_area.size.x <= 0 or safe_area.size.y <= 0:
		return Vector2.ZERO

	# DisplayServer reports screen coordinates; convert them to the scene's 1080x1920 canvas.
	var window_origin: Vector2i = DisplayServer.window_get_position()
	var safe_area_in_window := Rect2(
		Vector2(safe_area.position - window_origin),
		Vector2(safe_area.size)
	)
	var window_to_canvas: Transform2D = get_viewport().get_screen_transform().affine_inverse()
	var safe_top_left: Vector2 = window_to_canvas * safe_area_in_window.position
	var safe_bottom_right: Vector2 = window_to_canvas * safe_area_in_window.end
	var canvas_rect: Rect2 = get_viewport().get_visible_rect()

	var top_inset := maxf(0.0, safe_top_left.y - canvas_rect.position.y)
	var bottom_inset := maxf(0.0, canvas_rect.end.y - safe_bottom_right.y)
	return Vector2(top_inset, bottom_inset)

func apply_safe_area_insets(top_inset: float, bottom_inset: float) -> void:
	if _base_layout.is_empty():
		_capture_base_layout()

	var safe_top := maxf(0.0, top_inset)
	var safe_bottom := maxf(0.0, bottom_inset)
	var combat_size: Vector2 = _base_layout["combat_size"]
	var total_inset := safe_top + safe_bottom
	if total_inset > combat_size.y and total_inset > 0.0:
		var ratio := combat_size.y / total_inset
		safe_top *= ratio
		safe_bottom *= ratio

	_header.position = _base_layout["header_position"] + Vector2(0.0, safe_top)
	_header.size = _base_layout["header_size"]

	_region.position = _base_layout["region_position"] + Vector2(0.0, safe_top)
	_region.size = _base_layout["region_size"]

	_combat.position = _base_layout["combat_position"] + Vector2(0.0, safe_top)
	_combat.size = Vector2(combat_size.x, maxf(0.0, combat_size.y - safe_top - safe_bottom))

	_skills.position = _base_layout["skills_position"] - Vector2(0.0, safe_bottom)
	_skills.size = _base_layout["skills_size"]

	_navigation.position = _base_layout["navigation_position"] - Vector2(0.0, safe_bottom)
	_navigation.size = _base_layout["navigation_size"]