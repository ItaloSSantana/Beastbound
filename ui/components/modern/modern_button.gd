@tool
extends Button

const Design = preload("res://scripts/ui/modern_design.gd")

@export_enum("Primary", "Secondary", "Tertiary", "Destructive") var variant: int = 1:
	set(value):
		variant = value
		if is_node_ready():
			_apply_style()

func _ready() -> void:
	_apply_style()

func _apply_style() -> void:
	var fill := Design.ELEVATED
	var outline := Design.ACTION_OUTLINE
	var ink := Design.TEXT
	match variant:
		0:
			fill = Color("#b18a55")
			outline = Design.GOLD
		2:
			fill = Color.TRANSPARENT
			outline = Design.BORDER
		3:
			fill = Color("#382630")
			outline = Color("#79505b")
			ink = Color("#d98888")
	add_theme_stylebox_override("normal", Design.surface(fill, outline))
	add_theme_stylebox_override("hover", Design.surface(fill.lightened(0.08), outline))
	add_theme_stylebox_override("pressed", Design.surface(fill.darkened(0.15), Design.GOLD))
	add_theme_stylebox_override("disabled", Design.surface(Design.SURFACE, Design.BORDER))
	var focus_style := Design.surface(Color.TRANSPARENT, Design.GOLD)
	focus_style.set_border_width_all(3)
	add_theme_stylebox_override("focus", focus_style)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		add_theme_color_override(state, ink)
	add_theme_color_override("font_disabled_color", Design.MUTED.darkened(0.25))
	add_theme_constant_override("h_separation", 12)
	add_theme_constant_override("icon_max_width", 48)


# Center the icon and caption as one group, including on legacy input targets.
func set_centered_content(caption: String, artwork: Texture2D, caption_font: Font, caption_size: int) -> void:
	text = ""
	icon = null
	var previous := get_node_or_null("CenteredContent")
	if previous != null:
		remove_child(previous)
		previous.queue_free()
	var center := CenterContainer.new()
	center.name = "CenteredContent"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	center.add_child(row)
	if artwork != null:
		var picture := TextureRect.new()
		picture.texture = artwork
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(42, 42)
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(picture)
	var label := Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", caption_font)
	label.add_theme_font_size_override("font_size", caption_size)
	label.add_theme_color_override("font_color", Design.GOLD.lightened(0.35))
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
