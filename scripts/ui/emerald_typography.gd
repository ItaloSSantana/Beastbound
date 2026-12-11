extends RefCounted
# Shared Emerald typography roles. Bundled variable fonts, no OS font dependency.
const FONT_DISPLAY = preload("res://fonts/emerald/display.tres")
const FONT_TITLE = preload("res://fonts/emerald/heading.tres")
const FONT_CHAPTER = preload("res://fonts/emerald/chapter.tres")
const FONT_BODY = preload("res://fonts/emerald/body.tres")
const FONT_NUMERIC = preload("res://fonts/emerald/numeric.tres")
const FONT_SMALL = preload("res://fonts/emerald/small.tres")
const INK := Color("#f3f0df")
const SECONDARY := Color("#cbd7c9")
const GOLD_INK := Color("#f2d492")

static func label(node: Label, font: Font, size_value: int, ink: Color = INK, shadow: bool = false) -> void:
	node.add_theme_font_override("font", font)
	node.add_theme_font_size_override("font_size", size_value)
	node.add_theme_color_override("font_color", ink)
	node.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.08, 0.7))
	node.add_theme_constant_override("outline_size", 1 if shadow else 0)
	node.add_theme_color_override("font_shadow_color", Color(0.02, 0.07, 0.07, 0.7) if shadow else Color.TRANSPARENT)
	node.add_theme_constant_override("shadow_offset_x", 1 if shadow else 0)
	node.add_theme_constant_override("shadow_offset_y", 2 if shadow else 0)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.modulate = Color.WHITE
	node.self_modulate = Color.WHITE

static func measured_width(node: Label) -> float:
	return node.get_theme_font("font").get_string_size(node.text, HORIZONTAL_ALIGNMENT_LEFT, -1, node.get_theme_font_size("font_size")).x

static func fit_width(node: Label, width: float, preferred: int, minimum: int = 16) -> void:
	var font := node.get_theme_font("font")
	var selected := preferred
	while selected > minimum and font.get_string_size(node.text, HORIZONTAL_ALIGNMENT_LEFT, -1, selected).x > width:
		selected -= 1
	node.add_theme_font_size_override("font_size", selected)
