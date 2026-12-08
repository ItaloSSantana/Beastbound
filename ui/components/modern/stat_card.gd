extends Control

const Design = preload("res://scripts/ui/modern_design.gd")

var _value: Label

func configure(title: String, title_font: Font, value_font: Font, artwork: Texture2D) -> void:
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_override("font", title_font)
	heading.add_theme_font_size_override("font_size", 34)
	heading.add_theme_color_override("font_color", Color("ceb8d6"))
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text_width := title_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	var left := (size.x - text_width - 48.0) * 0.5
	var icon := TextureRect.new()
	icon.texture = artwork
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	icon.position = Vector2(left, 15)
	icon.size = Vector2(38, 38)
	add_child(heading)
	heading.position = Vector2(left + 48, 14)
	heading.size = Vector2(text_width + 4, 40)
	_value = Label.new()
	_value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_value.add_theme_font_override("font", value_font)
	_value.add_theme_font_size_override("font_size", 50)
	_value.add_theme_color_override("font_color", Color("ffe4b4"))
	add_child(_value)
	_value.position = Vector2(0, 48)
	_value.size = Vector2(size.x, 56)

func set_value(value: String) -> void:
	if is_instance_valid(_value):
		_value.text = value
