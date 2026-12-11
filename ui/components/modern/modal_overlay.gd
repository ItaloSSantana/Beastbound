extends Control

const Design = preload("res://scripts/ui/modern_design.gd")

func mount_panel(panel: Control, dimensions: Vector2, viewport_size: Vector2, bottom_sheet: bool = false) -> void:
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	panel.size = dimensions
	panel.position = (viewport_size - dimensions) * 0.5
	if bottom_sheet:
		var shell := get_tree().current_scene
		var safe_bottom := float(shell.get("_safe_bottom")) if shell != null and shell.has_method("apply_navigation_safe_inset") else 0.0
		panel.position.y = maxf(0.0, viewport_size.y - dimensions.y - maxf(32.0, safe_bottom + 12.0))

func enter_sheet(panel: Control) -> void:
	var final_y := panel.position.y
	panel.position.y += 100.0
	panel.modulate.a = 0.0
	var tween := Design.motion(self, panel, true)
	tween.tween_property(panel, "position:y", final_y, Design.STANDARD_TRANSITION)
	tween.tween_property(panel, "modulate:a", 1.0, Design.FAST_TRANSITION)

func dismiss() -> void:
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
