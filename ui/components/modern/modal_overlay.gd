extends Control

const Design = preload("res://scripts/ui/modern_design.gd")

var _sheet_tween: Tween
var _sheet_final_y: float
var _sheet_panel: Control

func mount_panel(panel: Control, dimensions: Vector2, viewport_size: Vector2, bottom_sheet: bool = false) -> void:
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	panel.size = dimensions
	panel.position = (viewport_size - dimensions) * 0.5
	if bottom_sheet:
		panel.position.y = viewport_size.y - dimensions.y - 32.0

func enter_sheet(panel: Control) -> void:
	if _sheet_tween != null and _sheet_tween.is_running():
		_sheet_tween.kill()
		if is_instance_valid(_sheet_panel):
			_sheet_panel.position.y = _sheet_final_y
	_sheet_panel = panel
	_sheet_final_y = panel.position.y
	panel.position.y += 100.0
	_sheet_tween = Design.motion(self, panel)
	_sheet_tween.tween_property(panel, "position:y", _sheet_final_y, Design.STANDARD_TRANSITION)

func dismiss() -> void:
	if _sheet_tween != null and _sheet_tween.is_running():
		_sheet_tween.kill()
	hide()
	queue_free()


func mount_scroll(parent: Control, area: Rect2, scroll_name: String = "ContentScroll") -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = scroll_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	parent.add_child(scroll)
	scroll.position = area.position
	scroll.size = area.size
	return scroll
