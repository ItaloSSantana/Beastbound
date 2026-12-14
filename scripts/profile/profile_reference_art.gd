extends RefCounted
# Profile-only raster artwork, imported from the approved concept.
# Safe fallback while the external PNG pack has not been installed.
const Royal = preload("res://scripts/ui/emerald_royal_secondary.gd")
const ROOT := "res://ui/emerald/profile_reference/"

static func texture(key: String) -> Texture2D:
	var path := ROOT + key + ".png"
	if ResourceLoader.exists(path, "Texture2D"):
		return load(path) as Texture2D
	return null

static func icon(key: String, fallback: Texture2D) -> Texture2D:
	var raster := texture("icon_" + key)
	return raster if raster != null else fallback

static func panel(control: Control, key: String, margin: float = 0.0) -> void:
	var raster := texture(key)
	if raster != null:
		control.add_theme_stylebox_override("panel", Royal.surface(raster, margin))

static func header(frame: Panel) -> void:
	var raster_frame := texture("frame")
	var raster_title := texture("title")
	if raster_frame != null:
		frame.add_theme_stylebox_override("panel", Royal.surface(raster_frame, 0.0))
	var title := frame.get_node_or_null("RoyalTitlePlate") as TextureRect
	if raster_title != null and title != null:
		title.texture = raster_title
		title.position = Vector2(124, -20)
		title.size = Vector2(778, 150)
	for child in frame.get_children():
		if child is TextureRect and child.texture == Royal.GEM:
			if (child.position.y < 0.0 and raster_title != null) or (child.position.y > 100.0 and raster_frame != null):
				child.hide()
		if child is ColorRect and raster_title != null:
			child.hide()
	var emblem := frame.get_node_or_null("RoyalEmblemPlate") as TextureRect
	var raster_emblem := texture("emblem")
	if emblem != null and raster_emblem != null:
		emblem.texture = raster_emblem
		var symbol := emblem.get_node_or_null("RoyalEmblem") as Control
		if symbol != null:
			symbol.hide()

static func close_button(control: Button) -> void:
	var raster := texture("close")
	if raster == null:
		return
	for state in ["normal", "hover", "pressed"]:
		var tint := Color("#e4ffcf") if state == "hover" else Color("#abc9ad") if state == "pressed" else Color.WHITE
		control.add_theme_stylebox_override(state, Royal.surface(raster, 0.0, tint))

static func action_button(control: Button) -> void:
	var raster := texture("action_tile")
	if raster == null:
		return
	for state in ["normal", "hover", "pressed"]:
		var tint := Color("#e4ffcf") if state == "hover" else Color("#abc9ad") if state == "pressed" else Color.WHITE
		var style := Royal.surface(raster, 16.0, tint)
		style.content_margin_left = 10.0
		style.content_margin_right = 10.0
		style.content_margin_top = 5.0
		style.content_margin_bottom = 5.0
		control.add_theme_stylebox_override(state, style)

static func shortcut(control: Button, key: String) -> void:
	var raster := texture("shortcut_" + key)
	if raster == null:
		return
	control.tooltip_text = control.text
	control.icon = null
	for state in ["normal", "hover", "pressed", "disabled"]:
		var tint := Color("#dcffd7") if state == "hover" else Color("#93b9a0") if state == "pressed" else Color("#859889") if state == "disabled" else Color.WHITE
		control.add_theme_stylebox_override(state, Royal.surface(raster, 0.0, tint))
	# The approved art already contains the static caption; keep the real
	# Button text for accessibility, signals and tests without drawing twice.
	for key_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color", "font_outline_color"]:
		control.add_theme_color_override(key_name, Color.TRANSPARENT)
	control.add_theme_constant_override("outline_size", 0)
