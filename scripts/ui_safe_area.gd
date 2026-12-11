extends Control

const Emerald = preload("res://scripts/ui/emerald_skin.gd")

@onready var _header: Control = get_node_or_null("Cabecalho") as Control
@onready var _region: Control = get_node_or_null("Regiao") as Control
@onready var _combat: Control = get_node_or_null("Combate") as Control
@onready var _skills: Control = get_node_or_null("Habilidades") as Control
@onready var _content: Control = get_node_or_null("Conteudo") as Control
@onready var _navigation: Control = get_node_or_null("Navegacao") as Control

var _base_layout: Dictionary = {}

func _ready() -> void:
	_capture_base_layout()
	get_viewport().size_changed.connect(_update_device_safe_area)
	_update_device_safe_area()

func _capture_base_layout() -> void:
	_base_layout.clear()
	_store_base_layout("header", _header)
	_store_base_layout("region", _region)
	_store_base_layout("combat", _combat)
	_store_base_layout("skills", _skills)
	_store_base_layout("content", _content)
	_store_base_layout("navigation", _navigation)

func _store_base_layout(section_name: String, section: Control) -> void:
	if section == null:
		return
	_base_layout[section_name] = {
		"position": section.position,
		"size": section.size,
	}

func _update_device_safe_area() -> void:
	var insets := Vector2.ZERO
	if OS.has_feature("android"):
		insets = _get_safe_area_insets()
	else:
		# Embedded desktop screens inherit the shell inset (including simulated
		# safe areas in regression tests) rather than resetting it on navigation.
		var container := get_parent()
		var shell := container.get_parent() if container != null else null
		if shell != null and shell.has_method("apply_navigation_safe_inset") and shell.get("screen") == self:
			insets = Vector2(float(shell.get("_safe_top")), float(shell.get("_safe_bottom")))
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
	var center_section := "combat" if _base_layout.has("combat") else "content" if _base_layout.has("content") else ""
	if center_section.is_empty():
		return
	var center_size: Vector2 = _base_layout[center_section]["size"]
	var total_inset := safe_top + safe_bottom
	if total_inset > center_size.y and total_inset > 0.0:
		var ratio := center_size.y / total_inset
		safe_top *= ratio
		safe_bottom *= ratio

	_apply_section_insets(_header, "header", Vector2(0.0, safe_top), Vector2.ZERO)
	_apply_section_insets(_region, "region", Vector2(0.0, safe_top), Vector2.ZERO)
	_apply_section_insets(
		_combat,
		"combat",
		Vector2(0.0, safe_top),
		Vector2(0.0, -safe_top - safe_bottom)
	)
	_apply_section_insets(
		_content,
		"content",
		Vector2(0.0, safe_top),
		Vector2(0.0, -safe_top - safe_bottom)
	)
	if has_meta("emerald_shared_header") and is_instance_valid(_content):
		var heroes := get_node_or_null("HeroSelectionController")
		var inventory := get_node_or_null("VisualFeedback")
		if heroes != null and heroes.has_method("apply_emerald_layout"):
			heroes.call("apply_emerald_layout", safe_top, safe_bottom)
		elif inventory != null and inventory.has_method("apply_emerald_layout"):
			inventory.call("apply_emerald_layout", safe_top, safe_bottom)
		else:
			_fit_emerald_content(safe_top, safe_bottom)
	_apply_section_insets(_skills, "skills", Vector2(0.0, -safe_bottom), Vector2.ZERO)
	_apply_section_insets(_navigation, "navigation", Vector2(0.0, -safe_bottom), Vector2.ZERO)
	var shell := get_tree().current_scene
	if shell != null and shell.has_method("apply_navigation_safe_inset"):
		shell.call("apply_navigation_safe_inset", safe_bottom)
	if shell != null and shell.has_method("apply_header_safe_inset"):
		shell.call("apply_header_safe_inset", safe_top)

func _apply_section_insets(
	section: Control,
	section_name: String,
	position_delta: Vector2,
	size_delta: Vector2
) -> void:
	if section == null or not _base_layout.has(section_name):
		return
	var base: Dictionary = _base_layout[section_name]
	section.position = base["position"] + position_delta
	section.size = base["size"] + size_delta

# Fit existing full-width layouts into the shared HUD's safe content rectangle.
# Uniform scale preserves icon proportions, hit targets and scroll coordinates.
func _fit_emerald_content(top: float, bottom: float) -> void:
	var base: Dictionary = _base_layout["content"]
	var original_size: Vector2 = base["size"]
	var content_top := Emerald.COMPACT_HEADER_HEIGHT + 18.0 + top
	var available := maxf(1.0, Emerald.NAV_TOP - bottom - content_top)
	var factor := minf(1.0, available / maxf(1.0, original_size.y))
	_content.size = original_size
	_content.scale = Vector2.ONE * factor
	_content.position = Vector2((1080.0 - original_size.x * factor) * 0.5, content_top)
